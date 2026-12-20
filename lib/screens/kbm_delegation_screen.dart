import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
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
  bool _sessionsLoading = false;
  dynamic _decidingId;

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

  /// Muat sesi 7 hari PARALEL. Hasil: (sesi, adaHariGagal) agar
  /// form bisa membedakan "gagal memuat" vs "memang tak ada jadwal".
  /// Sesi hari ini yang sudah lewat dibuang.
  Future<(List<Map<String, dynamic>>, bool)> _loadMySessions() async {
    final now = DateTime.now();
    String fmt(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    bool alreadyPassed(Map<String, dynamic> m, DateTime day) {
      if (day.year != now.year ||
          day.month != now.month ||
          day.day != now.day) {
        return false;
      }
      final raw = (m['end_time'] ??
              m['jam_selesai'] ??
              m['start_time'] ??
              m['jam_mulai'] ??
              '')
          .toString();
      final parts = raw.split(':');
      if (parts.length < 2) return false;
      final h = int.tryParse(parts[0]);
      final min = int.tryParse(parts[1].substring(0, 2));
      if (h == null || min == null) return false;
      return !DateTime(now.year, now.month, now.day, h, min).isAfter(now);
    }

    final perDay = await Future.wait([
      for (var i = 0; i < 7; i++)
        () async {
          final d = now.add(Duration(days: i));
          try {
            final res =
                await ApiClient.instance.getTeacherSessions(date: fmt(d));
            final rows = <Map<String, dynamic>>[];
            for (final raw in academicItems(res)) {
              if (raw is! Map) continue;
              final m = Map<String, dynamic>.from(raw);
              if (m['is_break'] == true || m['type'] == 'break') continue;
              if (alreadyPassed(m, d)) continue;
              m['_date'] = (m['date'] ?? m['tanggal'] ?? fmt(d)).toString();
              rows.add(m);
            }
            return (rows, false);
          } catch (_) {
            return (<Map<String, dynamic>>[], true);
          }
        }(),
    ]);
    return (
      [for (final r in perDay) ...r.$1],
      perDay.any((r) => r.$2),
    );
  }

  Future<void> _openForm() async {
    if (_sessionsLoading) return;
    setState(() => _sessionsLoading = true);
    final (sessions, sessionsFailed) = await _loadMySessions();
    if (!mounted) return;
    setState(() => _sessionsLoading = false);
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KbmDelegationForm(
        sessions: sessions,
        sessionsLoadFailed: sessionsFailed,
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

  /// Titip MASUK: saya guru penggantinya (bukan penitipnya),
  /// atau server menandai direction/is_incoming/can_respond.
  bool _isIncoming(dynamic raw) {
    if (raw is! Map) return false;
    final m = Map<String, dynamic>.from(raw);
    final dir = (m['direction'] ?? m['type'] ?? '').toString().toLowerCase();
    if (dir.contains('outgoing') || dir.contains('keluar')) return false;
    if (dir.contains('incoming') || dir.contains('masuk')) return true;
    if (m['is_incoming'] == true || m['can_respond'] == true) return true;
    final user = ApiClient.instance.currentUser ?? {};
    final teacher = user['teacher'] is Map
        ? Map<String, dynamic>.from(user['teacher'] as Map)
        : const <String, dynamic>{};
    final myIds = {
      '${user['id'] ?? ''}',
      '${teacher['id'] ?? ''}',
      '${user['teacher_id'] ?? ''}',
      '${user['username'] ?? ''}',
    }..remove('');
    String nestedId(dynamic v) =>
        v is Map ? '${v['id'] ?? v['teacher_id'] ?? v['username'] ?? ''}' : '';
    final subIds = {
      '${m['substitute_teacher_id'] ?? ''}',
      '${m['substitute_id'] ?? ''}',
      '${m['substitute_username'] ?? ''}',
      nestedId(m['substitute_teacher']),
      nestedId(m['substitute']),
    }..remove('');
    final fromIds = {
      '${m['teacher_id'] ?? ''}',
      '${m['from_teacher_id'] ?? ''}',
      '${m['requester_id'] ?? ''}',
      nestedId(m['from_teacher']),
      nestedId(m['teacher']),
    }..remove('');
    return subIds.any(myIds.contains) && !fromIds.any(myIds.contains);
  }

  /// Terima/Tolak titip masuk: dialog catatan premium, lalu
  /// POST /teacher/kbm-delegations/{id}/decision. Endpoint belum
  /// terbukti ada: 404/405/501 ditampilkan jujur menunggu server,
  /// status daftar tidak diubah pura-pura.
  Future<void> _decide(dynamic raw, bool accept) async {
    if (raw is! Map || _decidingId != null) return;
    final item = Map<String, dynamic>.from(raw);
    final id = item['id'] ?? item['delegation_id'];
    if (id == null) return;
    final noteCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => PremiumDialog(
        icon: accept ? Icons.check_circle_rounded : Icons.cancel_rounded,
        title: accept ? 'Terima Titip KBM?' : 'Tolak Titip KBM?',
        subtitle: kbmSessionLabel(item),
        primaryLabel: accept ? 'Ya, Terima' : 'Ya, Tolak',
        primaryIcon: accept ? Icons.check_rounded : Icons.close_rounded,
        danger: !accept,
        onPrimary: () => Navigator.pop(context, true),
        child: TextField(
          controller: noteCtrl,
          maxLines: 2,
          maxLength: 300,
          decoration: premiumFieldDecoration(
            label: 'Catatan (boleh kosong)',
            icon: Icons.sticky_note_2_rounded,
            hint: accept
                ? 'Contoh: siap, tugas siswa saya kerjakan'
                : 'Contoh: bentrok dengan jam mengajar saya',
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _decidingId = id);
    try {
      await ApiClient.instance
          .decideKbmDelegation(id, accept: accept, note: noteCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(accept
              ? 'Titip KBM diterima. Terima kasih sudah membantu.'
              : 'Titip KBM ditolak. Guru penitip perlu mencari pengganti lain.')));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      final waitingServer =
          e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 501;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(waitingServer
              ? 'Keputusan belum terkirim: server belum menyediakan endpoint Terima/Tolak Titip KBM. Status belum berubah — konfirmasi manual ke guru penitip/admin dulu.'
              : 'Keputusan gagal terkirim: ${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Keputusan gagal terkirim: $e')));
    } finally {
      noteCtrl.dispose();
      if (mounted) setState(() => _decidingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Titip KBM'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading || _sessionsLoading ? null : _openForm,
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        icon: _sessionsLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: Colors.white))
            : const Icon(Icons.forward_to_inbox_rounded, size: 20),
        label: Text(_sessionsLoading ? 'Memuat jadwal…' : 'Titip KBM',
            style: const TextStyle(fontWeight: FontWeight.w900)),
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
                          itemBuilder: (_, i) => kbmDelegationCard(
                            _items[i],
                            incoming: _isIncoming(_items[i]),
                            deciding: _decidingId != null &&
                                _decidingId ==
                                    (_items[i] is Map
                                        ? (_items[i]['id'] ??
                                            _items[i]['delegation_id'])
                                        : null),
                            onDecision: (accept) => _decide(_items[i], accept),
                          ),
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
  // Dedupe: id kosong/null dibuang (dropdown tak bisa nilai null
  // berulang), id sama hanya satu — sisanya form nama manual.
  final seen = <String>{};
  final out = <Map<String, dynamic>>[];
  for (final m in list.whereType<Map>()) {
    final row = Map<String, dynamic>.from(m);
    final id = row['id'] ?? row['teacher_id'];
    if (id == null || '$id'.trim().isEmpty || '$id' == 'null') continue;
    if (!seen.add('$id')) continue;
    out.add(row);
  }
  return out;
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
      final s = (status ?? '').toString().trim();
      // Status kosong = '-', bukan dikarang "Menunggu".
      return s.isEmpty || s == 'null' ? '-' : s;
  }
}

String _kbmNestedName(dynamic v) {
  if (v is Map) {
    return (v['name'] ?? v['nama'] ?? v['title'] ?? '').toString().trim();
  }
  return (v ?? '').toString().trim();
}

Widget kbmDelegationCard(
  dynamic raw, {
  bool incoming = false,

  /// Dipanggil saat Terima (true) / Tolak (false) ditekan.
  /// Null = tombol tidak tampil (mis. pratinjau/tes lama).
  void Function(bool accept)? onDecision,

  /// Keputusan item ini sedang dikirim: tombol nonaktif.
  bool deciding = false,
}) {
  final item =
      raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  // Field bersarang subject.name/class.name/substitute.name didukung.
  final subject = [
    item['subject_name'],
    item['nama_mapel'],
    _kbmNestedName(item['subject']),
    item['title'],
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => 'Titip KBM');
  final cls = [
    item['class_name'],
    item['nama_kelas'],
    _kbmNestedName(item['class']),
    _kbmNestedName(item['school_class']),
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => '');
  final substitute = [
    item['substitute_teacher_name'],
    item['substitute_name'],
    _kbmNestedName(item['substitute_teacher']),
    _kbmNestedName(item['substitute']),
    item['nama_guru_pengganti'],
    if (!incoming) item['teacher_name'],
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => '');
  final fromTeacher = [
    item['from_teacher_name'],
    item['requester_name'],
    _kbmNestedName(item['from_teacher']),
    if (incoming) item['teacher_name'],
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => '');
  final reason = stripHtml(item['reason'] ?? item['alasan']);
  final task = stripHtml(item['task_for_students'] ??
      item['student_task'] ??
      item['message'] ??
      item['pesan']);
  final isPending = const {'pending', 'menunggu', 'requested'}
      .contains((item['status'] ?? '').toString().toLowerCase());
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
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                if (incoming && fromTeacher.isNotEmpty) 'Dari: $fromTeacher',
                if (!incoming && substitute.isNotEmpty)
                  'Pengganti: $substitute',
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
      if (incoming && isPending) ...[
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.goldLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Titip masuk ini menunggu keputusan Anda.',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.goldDark),
              ),
              if (onDecision != null &&
                  (item['id'] ?? item['delegation_id']) != null) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: PremiumPrimaryButton(
                      label: 'Terima',
                      icon: Icons.check_rounded,
                      loading: deciding,
                      onPressed: deciding ? null : () => onDecision(true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PremiumPrimaryButton(
                      label: 'Tolak',
                      icon: Icons.close_rounded,
                      danger: true,
                      onPressed: deciding ? null : () => onDecision(false),
                    ),
                  ),
                ]),
              ] else ...[
                const SizedBox(height: 4),
                const Text(
                  'Konfirmasi manual ke guru penitip/admin dulu.',
                  style: TextStyle(fontSize: 10.8, height: 1.4),
                ),
              ],
            ],
          ),
        ),
      ],
    ]),
  );
}

String kbmSessionLabel(Map<String, dynamic> s) {
  final subject = [
    s['subject_name'],
    s['nama_mapel'],
    _kbmNestedName(s['subject']),
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => 'Pelajaran');
  final cls = [
    s['class_name'],
    s['nama_kelas'],
    _kbmNestedName(s['class']),
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => '');
  final time = [
    s['start_time'] ?? s['jam_mulai'],
    s['end_time'] ?? s['jam_selesai']
  ].where((v) => v != null && v.toString().isNotEmpty).join('–');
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

  /// True bila sebagian hari gagal dimuat: kosong belum tentu
  /// memang tidak ada jadwal.
  final bool sessionsLoadFailed;

  const KbmDelegationForm({
    super.key,
    required this.sessions,
    required this.teachers,
    required this.onSubmit,
    this.sessionsLoadFailed = false,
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
      'subject_name': (s['subject_name'] ?? s['nama_mapel']) ??
          _kbmNestedName(s['subject']),
      'class_name':
          (s['class_name'] ?? s['nama_kelas']) ?? _kbmNestedName(s['class']),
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

  /// Guru pengganti unik ber-id (jaring aman walau pemanggil
  /// mengirim daftar mentah ber-id null/sama).
  List<Map<String, dynamic>> get _uniqueTeachers {
    final seen = <String>{};
    return [
      for (final t in widget.teachers)
        if ((t['id'] ?? t['teacher_id']) != null &&
            seen.add('${t['id'] ?? t['teacher_id']}'))
          t,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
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
              if (widget.sessionsLoadFailed && widget.sessions.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.goldLight),
                  ),
                  child: const Text(
                    'Sebagian hari gagal dimuat, daftar jadwal di bawah mungkin belum lengkap.',
                    style: TextStyle(fontSize: 11.5, height: 1.4),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              if (widget.sessions.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.goldLight),
                  ),
                  child: Text(
                    widget.sessionsLoadFailed
                        ? 'Jadwal mengajar gagal dimuat dari server, jadi belum bisa dipastikan ada/tidak ada jadwal. Tutup lalu coba lagi; bila tetap gagal, hubungi admin.'
                        : 'Jadwal mengajar 7 hari ke depan belum ditemukan. Coba lagi nanti, atau hubungi admin bila jadwalmu belum terdaftar.',
                    style: const TextStyle(fontSize: 11.5, height: 1.4),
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
              if (_uniqueTeachers.isNotEmpty)
                DropdownButtonFormField<dynamic>(
                  value: _teacherId,
                  isExpanded: true,
                  decoration:
                      _dec('Guru pengganti', Icons.person_search_rounded),
                  items: [
                    for (final t in _uniqueTeachers)
                      DropdownMenuItem(
                        value: t['id'] ?? t['teacher_id'],
                        child: Text(
                            (t['name'] ?? t['nama'] ?? 'Guru').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  validator: (v) => v == null ? 'Pilih guru pengganti' : null,
                  onChanged: (v) => setState(() => _teacherId = v),
                )
              else
                TextFormField(
                  controller: _substituteNameCtrl,
                  decoration: _dec(
                      'Nama guru pengganti', Icons.person_search_rounded,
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
                decoration: _dec(
                    'Tugas / pesan untuk siswa', Icons.assignment_rounded,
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
