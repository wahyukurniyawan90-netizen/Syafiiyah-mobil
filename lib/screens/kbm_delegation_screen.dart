import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import 'academic_module_screen.dart' show academicItems;
import 'api_features_screen.dart' show fmtDateId;
import '../widgets/premium_form.dart';

/// Titip KBM: guru menitipkan jam mengajarnya ke guru pengganti.
/// Alur: tombol Titip KBM -> pilih jadwal mengajar sendiri ->
/// pilih/tulis guru pengganti -> alasan -> tugas/pesan siswa ->
/// POST /teacher/kbm-delegations -> daftar tampil statusnya.
class KbmDelegationScreen extends StatefulWidget {
  const KbmDelegationScreen({super.key});

  @override
  State<KbmDelegationScreen> createState() => _KbmDelegationScreenState();
}

class _KbmDelegationScreenState extends State<KbmDelegationScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _items = [];
  List<Map<String, dynamic>> _teachers = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getKbmDelegations();
      if (!mounted) return;
      setState(() {
        _items = academicItems(res);
        _teachers = kbmTeacherOptions(res);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _loadMySessions() async {
    final out = <Map<String, dynamic>>[];
    final now = DateTime.now();
    for (var i = 0; i < 7; i++) {
      final d = now.add(Duration(days: i));
      final date =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      try {
        final res = await ApiClient.instance.getTeacherSessions(date: date);
        for (final raw in academicItems(res)) {
          if (raw is Map) {
            final m = Map<String, dynamic>.from(raw);
            if (m['is_break'] == true) continue;
            m['_date'] = (m['date'] ?? m['tanggal'] ?? date).toString();
            out.add(m);
          }
        }
      } catch (_) {
        // Hari tanpa sesi / gagal: lanjut hari berikutnya.
      }
    }
    return out;
  }

  Future<void> _openForm() async {
    final sessions = await _loadMySessions();
    if (!mounted) return;
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KbmDelegationForm(
        sessions: sessions,
        teachers: _teachers,
        onSubmit: (body) => ApiClient.instance.createKbmDelegation(body),
      ),
    );
    if (sent == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Titip KBM terkirim. Statusnya tampil di daftar.')));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Titip KBM',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading ? null : _openForm,
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.forward_to_inbox_rounded, size: 20),
        label: const Text('Titip KBM',
            style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep))
              : _error != null
                  ? ListView(padding: const EdgeInsets.all(24), children: [
                      const SizedBox(height: 58),
                      const Icon(Icons.cloud_off_rounded,
                          size: 52, color: AppColors.textMuted),
                      const SizedBox(height: 10),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      Center(
                          child: ElevatedButton(
                              onPressed: _load,
                              child: const Text('Muat Ulang'))),
                    ])
                  : _items.isEmpty
                      ? ListView(padding: const EdgeInsets.all(24), children: [
                          const SizedBox(height: 64),
                          const Icon(Icons.forward_to_inbox_rounded,
                              size: 56, color: AppColors.textMuted),
                          const SizedBox(height: 10),
                          const Text(
                            'Belum ada titip KBM.\nTekan tombol Titip KBM di bawah untuk menitipkan jam mengajar ke guru pengganti.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                                height: 1.45),
                          ),
                        ])
                      : ListView.separated(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 96),
                          itemCount: _items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) => kbmDelegationCard(_items[i]),
                        ),
        ),
      ),
    );
  }
}

/// Pilihan guru pengganti bila server mengirimnya di respons GET
/// (teachers / substitute_teachers / options.teachers).
List<Map<String, dynamic>> kbmTeacherOptions(dynamic res) {
  if (res is! Map) return [];
  dynamic list = res['teachers'] ?? res['substitute_teachers'];
  final options = res['options'];
  if (list == null && options is Map) list = options['teachers'];
  if (list is! List) return [];
  return list
      .whereType<Map>()
      .map((m) => Map<String, dynamic>.from(m))
      .toList();
}

String kbmStatusLabel(dynamic status) {
  switch ((status ?? '').toString().toLowerCase()) {
    case 'pending':
    case 'menunggu':
    case 'requested':
      return 'Menunggu';
    case 'approved':
    case 'disetujui':
    case 'accepted':
      return 'Disetujui';
    case 'rejected':
    case 'ditolak':
      return 'Ditolak';
    case 'completed':
    case 'done':
    case 'selesai':
      return 'Selesai';
    case 'cancelled':
    case 'canceled':
    case 'dibatalkan':
      return 'Dibatalkan';
    default:
      final s = (status ?? '').toString();
      return s.isEmpty ? 'Menunggu' : s;
  }
}

Widget kbmDelegationCard(dynamic raw) {
  final item =
      raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  final subject = (item['subject_name'] ??
          item['nama_mapel'] ??
          item['subject'] ??
          item['title'] ??
          'Titip KBM')
      .toString();
  final cls =
      (item['class_name'] ?? item['nama_kelas'] ?? item['class'] ?? '')
          .toString();
  final substitute = (item['substitute_teacher_name'] ??
          item['substitute_name'] ??
          item['teacher_name'] ??
          item['nama_guru_pengganti'] ??
          '')
      .toString();
  final reason = (item['reason'] ?? item['alasan'] ?? '').toString();
  final task = (item['task_for_students'] ??
          item['student_task'] ??
          item['message'] ??
          item['pesan'] ??
          '')
      .toString();
  final when = item['date'] ?? item['tanggal'] ?? item['created_at'];
  final time = [item['start_time'], item['end_time']]
      .where((v) => v != null && v.toString().isNotEmpty)
      .join('–');
  final status = kbmStatusLabel(item['status']);
  final statusColor = status == 'Disetujui' || status == 'Selesai'
      ? AppColors.emeraldMain
      : status == 'Ditolak' || status == 'Dibatalkan'
          ? const Color(0xFFB91C1C)
          : AppColors.goldDark;

  return Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.borderLight),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
          borderRadius: BorderRadius.circular(13),
        ),
        child: const Icon(Icons.forward_to_inbox_rounded,
            color: Colors.white, size: 22),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(cls.isEmpty ? subject : '$subject • $cls',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 3),
          Text(
            [
              if (when != null) fmtDateId(when),
              if (time.isNotEmpty) time,
              if (substitute.isNotEmpty) 'Pengganti: $substitute',
            ].join(' • '),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style:
                const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Alasan: $reason',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          ],
          if (task.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Tugas/pesan siswa: $task',
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.emeraldMain)),
          ],
        ]),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.goldLight),
          ),
          child: Text(status,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 9.8,
                  fontWeight: FontWeight.w900,
                  color: statusColor)),
        ),
      ),
    ]),
  );
}

String kbmSessionLabel(Map<String, dynamic> s) {
  final subject =
      (s['subject_name'] ?? s['nama_mapel'] ?? s['subject'] ?? 'Pelajaran')
          .toString();
  final cls = (s['class_name'] ?? s['nama_kelas'] ?? s['class'] ?? '')
      .toString();
  final time = [s['start_time'] ?? s['jam_mulai'], s['end_time'] ?? s['jam_selesai']]
      .where((v) => v != null && v.toString().isNotEmpty)
      .join('–');
  final date = fmtDateId(s['_date'] ?? s['date'] ?? s['tanggal']);
  return [
    if (date.isNotEmpty) date,
    if (time.isNotEmpty) time,
    cls.isEmpty ? subject : '$subject $cls',
  ].join(' • ');
}

/// Form Titip KBM (sheet bawah). Dipisah agar bisa dites tampilannya.
class KbmDelegationForm extends StatefulWidget {
  final List<Map<String, dynamic>> sessions;
  final List<Map<String, dynamic>> teachers;
  final Future<void> Function(Map<String, dynamic> body) onSubmit;

  const KbmDelegationForm({
    super.key,
    required this.sessions,
    required this.teachers,
    required this.onSubmit,
  });

  @override
  State<KbmDelegationForm> createState() => _KbmDelegationFormState();
}

class _KbmDelegationFormState extends State<KbmDelegationForm> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController();
  final _taskCtrl = TextEditingController();
  final _substituteNameCtrl = TextEditingController();
  int? _sessionIndex;
  dynamic _teacherId;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _taskCtrl.dispose();
    _substituteNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final s = widget.sessions[_sessionIndex!];
    final body = <String, dynamic>{
      'schedule_id': s['schedule_id'] ?? s['id'],
      'session_id': s['id'],
      'date': s['_date'] ?? s['date'] ?? s['tanggal'],
      'start_time': s['start_time'] ?? s['jam_mulai'],
      'end_time': s['end_time'] ?? s['jam_selesai'],
      'subject_name': s['subject_name'] ?? s['nama_mapel'],
      'class_name': s['class_name'] ?? s['nama_kelas'],
      'class_id': s['class_id'],
      'subject_id': s['subject_id'],
      if (_teacherId != null) 'substitute_teacher_id': _teacherId,
      if (_teacherId == null)
        'substitute_teacher_name': _substituteNameCtrl.text.trim(),
      'reason': _reasonCtrl.text.trim(),
      'task_for_students': _taskCtrl.text.trim(),
      'message': _taskCtrl.text.trim(),
    }..removeWhere((_, v) => v == null || (v is String && v.isEmpty));
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSubmit(body);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = e.toString();
      });
    }
  }

  InputDecoration _dec(String label, IconData icon, {String? hint}) {
    return premiumFieldDecoration(label: label, icon: icon, hint: hint);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + bottom),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PremiumSheetHeader(
                icon: Icons.forward_to_inbox_rounded,
                title: 'Titip KBM',
                subtitle:
                    'Titipkan jam mengajar ke guru pengganti, lengkap dengan tugas untuk siswa. Guru pengganti menerima notifikasi.',
              ),
              const SizedBox(height: 14),
              if (widget.sessions.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.goldLight),
                  ),
                  child: const Text(
                    'Jadwal mengajar 7 hari ke depan belum ditemukan. Coba lagi nanti, atau hubungi admin bila jadwalmu belum terdaftar.',
                    style: TextStyle(fontSize: 11.5, height: 1.4),
                  ),
                )
              else
                DropdownButtonFormField<int>(
                  value: _sessionIndex,
                  isExpanded: true,
                  decoration:
                      _dec('Jadwal mengajar saya', Icons.schedule_rounded),
                  items: [
                    for (var i = 0; i < widget.sessions.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(kbmSessionLabel(widget.sessions[i]),
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  validator: (v) =>
                      v == null ? 'Pilih jadwal yang dititipkan' : null,
                  onChanged: (v) => setState(() => _sessionIndex = v),
                ),
              const SizedBox(height: 10),
              if (widget.teachers.isNotEmpty)
                DropdownButtonFormField<dynamic>(
                  value: _teacherId,
                  isExpanded: true,
                  decoration: _dec(
                      'Guru pengganti', Icons.person_search_rounded),
                  items: [
                    for (final t in widget.teachers)
                      DropdownMenuItem(
                        value: t['id'] ?? t['teacher_id'],
                        child: Text(
                            (t['name'] ?? t['nama'] ?? 'Guru').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  validator: (v) =>
                      v == null ? 'Pilih guru pengganti' : null,
                  onChanged: (v) => setState(() => _teacherId = v),
                )
              else
                TextFormField(
                  controller: _substituteNameCtrl,
                  decoration: _dec('Nama guru pengganti',
                      Icons.person_search_rounded,
                      hint: 'Contoh: Ust. Ahmad'),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Isi nama guru pengganti'
                      : null,
                ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _reasonCtrl,
                maxLines: 2,
                maxLength: 300,
                decoration: _dec('Alasan titip', Icons.info_outline_rounded,
                    hint: 'Contoh: ada keperluan keluarga'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Isi alasan titip' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _taskCtrl,
                maxLines: 3,
                maxLength: 1000,
                decoration: _dec('Tugas / pesan untuk siswa',
                    Icons.assignment_rounded,
                    hint: 'Contoh: kerjakan LKS halaman 12, dikumpul besok'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Isi tugas/pesan untuk siswa'
                    : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!,
                    style: const TextStyle(
                        fontSize: 11.5, color: Color(0xFFB91C1C))),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: PremiumPrimaryButton(
                  label: 'Kirim Titip KBM',
                  icon: Icons.send_rounded,
                  loading: _sending,
                  onPressed:
                      _sending || widget.sessions.isEmpty ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
