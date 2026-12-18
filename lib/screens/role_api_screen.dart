import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import 'api_features_screen.dart';

/// Layar API kepala sekolah / wali kelas / admin — endpoint
/// /principal/*, /homeroom/*, /admin/* terverifikasi hidup
/// 2026-12-18 (peran salah 403, tanpa token 401, POST kosong 422).
/// Jalur positif wali kelas + admin belum bisa dites karena akun
/// contoh wali kelas aktif dan admin belum ada; parsing dibuat
/// tahan bentuk data sesuai API_REQUEST.md. Semua data asli,
/// kosong ditampilkan jujur, tidak ada tombol pajangan.

Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

int _n(dynamic v) => v is num ? v.round() : int.tryParse('${v ?? ''}') ?? 0;

String _fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Widget _card(Widget child) => Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0D053D2E), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: child,
    );

Widget _chip(String label, Color fg, Color bg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Text(label,
          style:
              TextStyle(fontSize: 9.8, fontWeight: FontWeight.w900, color: fg)),
    );

Widget _section(String title, IconData icon) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 7),
      child: Row(children: [
        Icon(icon, size: 17, color: AppColors.emeraldMain),
        const SizedBox(width: 7),
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary))),
      ]),
    );

Widget _kpi(String value, String label, IconData icon, Color fg, Color bg) =>
    Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(height: 3),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w900, color: fg)),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 9.3, color: AppColors.textSecondary)),
        ]),
      ),
    );

Widget _barRow(String label, int value, int total, String right) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        SizedBox(
            width: 64,
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w900))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : value / total,
              minHeight: 10,
              backgroundColor: AppColors.emeraldSoft,
              valueColor: const AlwaysStoppedAnimation(AppColors.emeraldMain),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(right,
            style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDeep)),
      ]),
    );

abstract class _LoadState<T extends StatefulWidget> extends State<T> {
  bool loading = true;
  String? error;

  Future<void> load();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> run(Future<void> Function() fn) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget body(Widget child) {
    if (loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.emeraldMain));
    }
    if (error != null) {
      return ListView(padding: const EdgeInsets.all(24), children: [
        const SizedBox(height: 56),
        const Icon(Icons.cloud_off_rounded,
            size: 50, color: AppColors.textMuted),
        const SizedBox(height: 10),
        Text(error!, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Center(
            child: ElevatedButton(
                onPressed: load, child: const Text('Muat Ulang'))),
      ]);
    }
    return RefreshIndicator(onRefresh: load, child: child);
  }

  void snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

AppBar _appBar(String title) => AppBar(
      title: Text(title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
    );

InputDecoration _dec(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      isDense: true,
    );

// ------------------------------------------------------------------
// Kepala sekolah: pantau sekolah + buat pengumuman
// ------------------------------------------------------------------

class PrincipalMonitorScreen extends StatefulWidget {
  const PrincipalMonitorScreen({super.key});
  @override
  State<PrincipalMonitorScreen> createState() => _PrincipalMonitorState();
}

class _PrincipalMonitorState extends _LoadState<PrincipalMonitorScreen> {
  Map<String, dynamic> summary = {};
  List<dynamic> journals = [];
  Map<String, dynamic> attendance = {};

  @override
  Future<void> load() => run(() async {
        final r = await Future.wait<dynamic>([
          ApiClient.instance.getPrincipalSummary(),
          ApiClient.instance.getPrincipalJournals(),
          ApiClient.instance.getPrincipalAttendance(),
        ]);
        summary = _m(r[0]);
        journals = r[1] as List<dynamic>;
        attendance = _m(r[2]);
      });

  @override
  Widget build(BuildContext context) {
    final attS = _m(summary['attendance_students']);
    final attT = _m(summary['attendance_teachers']);
    final jr = _m(summary['journals']);
    final classes =
        attendance['classes'] is List ? attendance['classes'] as List : [];
    final sorted = [...journals.map(_m)]..sort((a, b) {
        final af = a['journal_filled'] == true ? 1 : 0;
        final bf = b['journal_filled'] == true ? 1 : 0;
        if (af != bf) return af - bf;
        return '${a['start_time']}'.compareTo('${b['start_time']}');
      });
    return Scaffold(
      appBar: _appBar('Pantau Sekolah'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.emeraldMain,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('Buat Pengumuman',
            style: TextStyle(fontWeight: FontWeight.w800)),
        onPressed: () async {
          final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
              builder: (_) => const CreateAnnouncementScreen(admin: false)));
          if (ok == true) load();
        },
      ),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 96),
          children: [
            _section('Ringkasan Hari Ini', Icons.school_rounded),
            Row(children: [
              _kpi(
                  '${summary['students_total'] ?? 0}',
                  'Siswa',
                  Icons.groups_rounded,
                  AppColors.emeraldDeep,
                  AppColors.emeraldSoft),
              const SizedBox(width: 8),
              _kpi(
                  '${summary['teachers_total'] ?? 0}',
                  'Guru',
                  Icons.badge_rounded,
                  const Color(0xFF2563EB),
                  const Color(0xFFEFF6FF)),
              const SizedBox(width: 8),
              _kpi(
                  '${summary['classes_total'] ?? 0}',
                  'Kelas',
                  Icons.meeting_room_rounded,
                  AppColors.goldDark,
                  const Color(0xFFFFFBEB)),
              const SizedBox(width: 8),
              _kpi(
                  '${summary['permissions_pending'] ?? 0}',
                  'Izin Menunggu',
                  Icons.event_busy_rounded,
                  const Color(0xFF0891B2),
                  const Color(0xFFECFEFF)),
            ]),
            const SizedBox(height: 8),
            _card(
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  'Kehadiran siswa: hadir ${_n(attS['hadir'])} • izin ${_n(attS['izin'])} • sakit ${_n(attS['sakit'])} • alpa ${_n(attS['alpa'])} • belum ${_n(attS['belum'])}',
                  style: const TextStyle(
                      fontSize: 11.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                  'Kehadiran guru: hadir ${_n(attT['hadir'])} • izin ${_n(attT['izin'])} • sakit ${_n(attT['sakit'])} • alpa ${_n(attT['alpa'])} • belum ${_n(attT['belum'])}',
                  style: const TextStyle(
                      fontSize: 11.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                  'Jurnal guru: ${_n(jr['filled'])} dari ${_n(jr['total_sessions'])} sesi terisi • ujian hari ini ${summary['exams_today'] ?? 0} • pengumuman aktif ${summary['announcements_active'] ?? 0}',
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.textSecondary)),
            ])),
            _section('Kehadiran per Kelas', Icons.fact_check_rounded),
            _card(classes.isEmpty
                ? const Text('Belum ada data kehadiran kelas hari ini.',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary))
                : Column(children: [
                    for (final raw in classes.map(_m))
                      _barRow(
                          '${raw['class_name'] ?? 'Kelas'}',
                          _n(raw['hadir']),
                          _n(raw['total']),
                          '${_n(raw['hadir'])}/${_n(raw['total'])} hadir'),
                  ])),
            _section('Jurnal Semua Guru Hari Ini', Icons.edit_note_rounded),
            if (sorted.isEmpty)
              _card(const Text('Tidak ada sesi mengajar hari ini.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final j in sorted) ...[
                _card(Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${j['subject_name'] ?? '-'} • ${j['class_name'] ?? '-'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w900)),
                          Text(
                              '${j['teacher_name'] ?? '-'} • ${j['start_time'] ?? ''}–${j['end_time'] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary)),
                          if ((j['journal_note'] ?? '').toString().isNotEmpty)
                            Text('${j['journal_note']}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5)),
                        ]),
                  ),
                  const SizedBox(width: 8),
                  j['journal_filled'] == true
                      ? _chip('Terisi', AppColors.emeraldMain,
                          AppColors.emeraldSoft)
                      : _chip('Belum diisi', AppColors.goldDark,
                          AppColors.goldSoft),
                ])),
                const SizedBox(height: 8),
              ],
          ],
        )),
      ),
    );
  }
}

class CreateAnnouncementScreen extends StatefulWidget {
  final bool admin;
  const CreateAnnouncementScreen({super.key, required this.admin});
  @override
  State<CreateAnnouncementScreen> createState() => _CreateAnnouncementState();
}

class _CreateAnnouncementState extends State<CreateAnnouncementScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _form = GlobalKey<FormState>();
  String _audience = 'semua';
  DateTime? _expires;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (widget.admin) {
        await ApiClient.instance.createAdminAnnouncement(
            title: _title.text,
            body: _body.text,
            audience: _audience,
            expiresAt: _expires == null ? null : _fmtDate(_expires!));
      } else {
        await ApiClient.instance.createPrincipalAnnouncement(
            title: _title.text,
            body: _body.text,
            audience: _audience,
            expiresAt: _expires == null ? null : _fmtDate(_expires!));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengumuman berhasil dibuat')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Buat Pengumuman'),
      body: ResponsiveContent(
        child: Form(
          key: _form,
          child: ListView(
            padding: AppResponsive.pagePadding(context),
            children: [
              TextFormField(
                controller: _title,
                maxLength: 200,
                decoration: _dec('Judul pengumuman'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _body,
                maxLines: 5,
                decoration: _dec('Isi pengumuman'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Isi wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _audience,
                decoration: _dec('Sasaran'),
                items: const [
                  DropdownMenuItem(value: 'semua', child: Text('Semua')),
                  DropdownMenuItem(value: 'guru', child: Text('Guru saja')),
                  DropdownMenuItem(value: 'siswa', child: Text('Siswa saja')),
                ],
                onChanged: (v) => setState(() => _audience = v ?? 'semua'),
              ),
              const SizedBox(height: 10),
              _card(Row(children: [
                const Icon(Icons.event_rounded,
                    size: 18, color: AppColors.emeraldMain),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                        _expires == null
                            ? 'Tanpa tanggal kedaluwarsa'
                            : 'Berlaku sampai ${fmtDateId(_fmtDate(_expires!))}',
                        style: const TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w800))),
                TextButton(
                  onPressed: () async {
                    final d = await showDatePicker(
                        context: context,
                        initialDate:
                            DateTime.now().add(const Duration(days: 7)),
                        firstDate: DateTime.now(),
                        lastDate:
                            DateTime.now().add(const Duration(days: 365)));
                    if (d != null) setState(() => _expires = d);
                  },
                  child: const Text('Pilih Tanggal'),
                ),
                if (_expires != null)
                  IconButton(
                      onPressed: () => setState(() => _expires = null),
                      icon: const Icon(Icons.close_rounded, size: 18)),
              ])),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.campaign_rounded),
                label: const Text('Terbitkan Pengumuman',
                    style: TextStyle(fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 8),
              const Text(
                  'Pengumuman langsung tampil di aplikasi sasaran. '
                  'Notifikasi dorong ke HP aktif setelah kunci Firebase '
                  'dipasang di server sekolah.',
                  style: TextStyle(
                      fontSize: 10.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------
// Wali kelas
// ------------------------------------------------------------------

class HomeroomScreen extends StatefulWidget {
  const HomeroomScreen({super.key});
  @override
  State<HomeroomScreen> createState() => _HomeroomState();
}

class _HomeroomState extends _LoadState<HomeroomScreen> {
  Map<String, dynamic> cls = {};
  List<dynamic> students = [];
  List<dynamic> attendance = [];

  @override
  Future<void> load() => run(() async {
        final now = DateTime.now();
        final r = await Future.wait<dynamic>([
          ApiClient.instance.getHomeroomClass(),
          ApiClient.instance.getHomeroomStudents(),
          ApiClient.instance.getHomeroomAttendance(
              startDate: _fmtDate(DateTime(now.year, now.month, 1)),
              endDate: _fmtDate(now)),
        ]);
        cls = _m(r[0]);
        students = r[1] as List<dynamic>;
        attendance = r[2] as List<dynamic>;
      });

  String _waNumber(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('0')) d = '62${d.substring(1)}';
    return d;
  }

  Future<void> _open(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      snack('Tidak bisa membuka aplikasi tujuan');
    }
  }

  @override
  Widget build(BuildContext context) {
    final att = _m(cls['attendance_today']);
    final attById = {
      for (final a in attendance.map(_m)) '${a['student_id']}': a
    };
    return Scaffold(
      appBar: _appBar('Kelas Saya — Wali Kelas'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            _section(
                '${cls['class_name'] ?? 'Kelas Saya'}', Icons.groups_rounded),
            Row(children: [
              _kpi(
                  '${cls['student_count'] ?? students.length}',
                  'Siswa',
                  Icons.groups_rounded,
                  AppColors.emeraldDeep,
                  AppColors.emeraldSoft),
              const SizedBox(width: 8),
              _kpi(
                  '${_n(att['hadir'])}',
                  'Hadir Hari Ini',
                  Icons.fact_check_rounded,
                  const Color(0xFF2563EB),
                  const Color(0xFFEFF6FF)),
              const SizedBox(width: 8),
              _kpi(
                  '${cls['permissions_pending'] ?? 0}',
                  'Izin Menunggu',
                  Icons.event_busy_rounded,
                  const Color(0xFF0891B2),
                  const Color(0xFFECFEFF)),
              const SizedBox(width: 8),
              _kpi(
                  '${cls['average_final_grade'] ?? '-'}',
                  'Rata-rata Nilai',
                  Icons.bar_chart_rounded,
                  AppColors.goldDark,
                  const Color(0xFFFFFBEB)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  const TeacherPermissionsScreen())),
                      icon: const Icon(Icons.event_busy_rounded, size: 17),
                      label: const Text('Izin Siswa',
                          maxLines: 1, overflow: TextOverflow.ellipsis))),
              const SizedBox(width: 8),
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  const TeacherClassReportScreen())),
                      icon: const Icon(Icons.bar_chart_rounded, size: 17),
                      label: const Text('Nilai & Kehadiran',
                          maxLines: 1, overflow: TextOverflow.ellipsis))),
            ]),
            _section('Siswa Kelas Saya', Icons.people_rounded),
            if (students.isEmpty)
              _card(const Text('Belum ada data siswa dari server.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final raw in students.map(_m)) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        CircleAvatar(
                          radius: 19,
                          backgroundColor: AppColors.emeraldSoft,
                          child: Text(
                              (raw['student_name'] ?? '?')
                                  .toString()
                                  .trim()
                                  .split(' ')
                                  .take(2)
                                  .map((w) => w.isEmpty ? '' : w[0])
                                  .join()
                                  .toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.emeraldDeep)),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${raw['student_name'] ?? '-'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900)),
                                Text(
                                    'NIS ${raw['nis'] ?? '-'} • hadir ${raw['attendance_percent'] ?? attById['${raw['student_id']}']?['attendance_percent'] ?? '-'}% • rata-rata ${raw['average_final_grade'] ?? '-'}',
                                    maxLines: 2,
                                    style: const TextStyle(
                                        fontSize: 10.3,
                                        color: AppColors.textSecondary)),
                                if ((raw['parent_name'] ?? '')
                                    .toString()
                                    .isNotEmpty)
                                  Text('Orang tua: ${raw['parent_name']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10.3)),
                              ]),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: (raw['parent_phone'] ?? '')
                                        .toString()
                                        .isEmpty
                                    ? null
                                    : () => _open(Uri.parse(
                                        'https://wa.me/${_waNumber(raw['parent_phone'].toString())}')),
                                icon: const Icon(Icons.chat_rounded, size: 16),
                                label: const Text('WhatsApp Ortu',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis))),
                        const SizedBox(width: 7),
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: (raw['parent_phone'] ?? '')
                                        .toString()
                                        .isEmpty
                                    ? null
                                    : () => _open(Uri.parse(
                                        'tel:${raw['parent_phone']}')),
                                icon: const Icon(Icons.call_rounded, size: 16),
                                label: const Text('Telepon',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis))),
                        const SizedBox(width: 7),
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: () => Navigator.of(context)
                                    .push(MaterialPageRoute(
                                        builder: (_) => HomeroomNotesScreen(
                                              studentId: raw['student_id'],
                                              studentName:
                                                  '${raw['student_name'] ?? 'Siswa'}',
                                            ))),
                                icon: const Icon(Icons.note_alt_rounded,
                                    size: 16),
                                label: const Text('Catatan',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis))),
                      ]),
                    ])),
                const SizedBox(height: 8),
              ],
            _section('Kehadiran Bulan Ini', Icons.calendar_month_rounded),
            _card(attendance.isEmpty
                ? const Text('Belum ada rekap kehadiran bulan ini.',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary))
                : Column(children: [
                    for (final a in attendance.map(_m))
                      _barRow(
                          '${a['student_name'] ?? '-'}',
                          _n(a['hadir']),
                          _n(a['hadir']) +
                              _n(a['izin']) +
                              _n(a['sakit']) +
                              _n(a['alpa']),
                          '${a['attendance_percent'] ?? '-'}%'),
                  ])),
          ],
        )),
      ),
    );
  }
}

class HomeroomNotesScreen extends StatefulWidget {
  final dynamic studentId;
  final String studentName;
  const HomeroomNotesScreen(
      {super.key, required this.studentId, required this.studentName});
  @override
  State<HomeroomNotesScreen> createState() => _HomeroomNotesState();
}

class _HomeroomNotesState extends _LoadState<HomeroomNotesScreen> {
  List<dynamic> notes = [];
  final _note = TextEditingController();
  String _type = 'bimbingan';
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Future<void> load() => run(() async {
        notes =
            await ApiClient.instance.getHomeroomStudentNotes(widget.studentId);
      });

  Future<void> _save() async {
    if (_note.text.trim().isEmpty) {
      snack('Catatan wajib diisi');
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiClient.instance
          .createHomeroomStudentNote(widget.studentId, _type, _note.text);
      _note.clear();
      snack('Catatan tersimpan');
      await load();
    } catch (e) {
      snack('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _typeLabel(String t) => switch (t) {
        'prestasi' => 'Prestasi',
        'pelanggaran' => 'Pelanggaran',
        'bimbingan' => 'Bimbingan',
        _ => 'Lainnya',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Catatan — ${widget.studentName}'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            _card(Column(children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
                value: _type,
                decoration: _dec('Jenis catatan'),
                items: const [
                  DropdownMenuItem(value: 'prestasi', child: Text('Prestasi')),
                  DropdownMenuItem(
                      value: 'pelanggaran', child: Text('Pelanggaran')),
                  DropdownMenuItem(
                      value: 'bimbingan', child: Text('Bimbingan')),
                  DropdownMenuItem(value: 'lainnya', child: Text('Lainnya')),
                ],
                onChanged: (v) => setState(() => _type = v ?? 'bimbingan'),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: _note,
                  maxLines: 3,
                  decoration: _dec('Isi catatan')),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_rounded),
                    label: const Text('Simpan Catatan',
                        style: TextStyle(fontWeight: FontWeight.w900))),
              ),
            ])),
            _section('Riwayat Catatan', Icons.history_rounded),
            if (notes.isEmpty)
              _card(const Text('Belum ada catatan untuk siswa ini.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final raw in notes.map(_m)) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        _chip(_typeLabel('${raw['type']}'),
                            AppColors.emeraldMain, AppColors.emeraldSoft),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(
                                '${raw['created_by'] ?? ''} • ${fmtDateId(raw['created_at'])}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary))),
                      ]),
                      const SizedBox(height: 6),
                      Text('${raw['note'] ?? ''}',
                          style: const TextStyle(fontSize: 12)),
                    ])),
                const SizedBox(height: 8),
              ],
          ],
        )),
      ),
    );
  }
}

// ------------------------------------------------------------------
// Admin
// ------------------------------------------------------------------

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersState();
}

class _AdminUsersState extends _LoadState<AdminUsersScreen> {
  List<dynamic> users = [];
  String _role = '';
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Future<void> load() => run(() async {
        users = await ApiClient.instance.getAdminUsers(
            role: _role.isEmpty ? null : _role,
            search: _search.text.trim().isEmpty ? null : _search.text.trim());
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Pengguna'),
      body: ResponsiveContent(
        child: Column(children: [
          Padding(
            padding: AppResponsive.pagePadding(context).copyWith(bottom: 0),
            child: Column(children: [
              TextField(
                controller: _search,
                decoration: _dec('Cari nama / username').copyWith(
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                        onPressed: load,
                        icon: const Icon(Icons.arrow_forward_rounded))),
                onSubmitted: (_) => load(),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 7, children: [
                for (final (v, label) in const [
                  ('', 'Semua'),
                  ('siswa', 'Siswa'),
                  ('guru', 'Guru'),
                  ('admin', 'Admin'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _role == v,
                    onSelected: (_) {
                      setState(() => _role = v);
                      load();
                    },
                  ),
              ]),
            ]),
          ),
          Expanded(
            child: body(users.isEmpty
                ? ListView(padding: const EdgeInsets.all(24), children: const [
                    SizedBox(height: 48),
                    Icon(Icons.people_outline_rounded,
                        size: 50, color: AppColors.textMuted),
                    SizedBox(height: 10),
                    Text('Tidak ada pengguna yang cocok.',
                        textAlign: TextAlign.center),
                  ])
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding:
                        AppResponsive.pagePadding(context).copyWith(bottom: 32),
                    itemCount: users.length,
                    itemBuilder: (_, i) {
                      final u = _m(users[i]);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _card(Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${u['name'] ?? '-'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900)),
                                  Text(
                                      '@${u['username'] ?? '-'} • ${u['role'] ?? '-'}${(u['class_name'] ?? '').toString().isEmpty ? '' : ' • ${u['class_name']}'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AppColors.textSecondary)),
                                  if ((u['last_login_at'] ?? '')
                                      .toString()
                                      .isNotEmpty)
                                    Text(
                                        'Terakhir masuk ${fmtDateId(u['last_login_at'])}',
                                        style: const TextStyle(
                                            fontSize: 10,
                                            color: AppColors.textSecondary)),
                                ]),
                          ),
                          u['is_active'] == false
                              ? _chip('Nonaktif', const Color(0xFFDC2626),
                                  const Color(0xFFFEF2F2))
                              : _chip('Aktif', AppColors.emeraldMain,
                                  AppColors.emeraldSoft),
                        ])),
                      );
                    },
                  )),
          ),
        ]),
      ),
    );
  }
}

class AdminAgendaScreen extends StatefulWidget {
  const AdminAgendaScreen({super.key});
  @override
  State<AdminAgendaScreen> createState() => _AdminAgendaState();
}

class _AdminAgendaState extends State<AdminAgendaScreen> {
  final _title = TextEditingController();
  final _location = TextEditingController();
  final _desc = TextEditingController();
  final _form = GlobalKey<FormState>();
  DateTime _start = DateTime.now().add(const Duration(days: 1));
  DateTime _end = DateTime.now().add(const Duration(days: 1, hours: 2));
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _desc.dispose();
    super.dispose();
  }

  String _iso(DateTime d) =>
      '${_fmtDate(d)}T${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:00+07:00';

  Future<DateTime?> _pick(DateTime initial) async {
    final d = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime.now().subtract(const Duration(days: 30)),
        lastDate: DateTime.now().add(const Duration(days: 730)));
    if (d == null || !mounted) return null;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (!_end.isAfter(_start)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Waktu selesai harus sesudah waktu mulai')));
      return;
    }
    setState(() => _saving = true);
    try {
      await ApiClient.instance.createAdminAgenda(
          title: _title.text,
          location: _location.text,
          startAt: _iso(_start),
          endAt: _iso(_end),
          description: _desc.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Agenda berhasil dibuat')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _timeRow(String label, DateTime value, VoidCallback onTap) => _card(
        InkWell(
          onTap: onTap,
          child: Row(children: [
            const Icon(Icons.schedule_rounded,
                size: 18, color: AppColors.emeraldMain),
            const SizedBox(width: 8),
            Expanded(
                child: Text(
                    '$label: ${fmtDateId(_fmtDate(value))} ${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')} WIB',
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w800))),
            const Icon(Icons.edit_calendar_rounded,
                size: 17, color: AppColors.textSecondary),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Buat Agenda'),
      body: ResponsiveContent(
        child: Form(
          key: _form,
          child: ListView(
            padding: AppResponsive.pagePadding(context),
            children: [
              TextFormField(
                  controller: _title,
                  decoration: _dec('Judul agenda'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Judul wajib diisi' : null),
              const SizedBox(height: 10),
              TextFormField(controller: _location, decoration: _dec('Lokasi')),
              const SizedBox(height: 10),
              _timeRow('Mulai', _start, () async {
                final d = await _pick(_start);
                if (d != null) setState(() => _start = d);
              }),
              const SizedBox(height: 8),
              _timeRow('Selesai', _end, () async {
                final d = await _pick(_end);
                if (d != null) setState(() => _end = d);
              }),
              const SizedBox(height: 10),
              TextFormField(
                  controller: _desc,
                  maxLines: 3,
                  decoration: _dec('Keterangan')),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.event_rounded),
                  label: const Text('Simpan Agenda',
                      style: TextStyle(fontWeight: FontWeight.w900))),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminDocumentsScreen extends StatefulWidget {
  const AdminDocumentsScreen({super.key});
  @override
  State<AdminDocumentsScreen> createState() => _AdminDocumentsState();
}

class _AdminDocumentsState extends _LoadState<AdminDocumentsScreen> {
  List<dynamic> docs = [];

  @override
  Future<void> load() => run(() async {
        docs = await ApiClient.instance.getAdminDocuments();
      });

  String _typeLabel(String t) => switch (t) {
        'report_card' => 'Rapor',
        'certificate' => 'Sertifikat',
        'letter' => 'Surat',
        'student_card' => 'Kartu Pelajar',
        _ => 'Lainnya',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Dokumen Siswa'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.emeraldMain,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Unggah Dokumen',
            style: TextStyle(fontWeight: FontWeight.w800)),
        onPressed: () async {
          final ok = await Navigator.of(context).push<bool>(MaterialPageRoute(
              builder: (_) => const _AdminUploadDocumentScreen()));
          if (ok == true) load();
        },
      ),
      body: ResponsiveContent(
        child: body(docs.isEmpty
            ? ListView(padding: const EdgeInsets.all(24), children: const [
                SizedBox(height: 48),
                Icon(Icons.folder_open_rounded,
                    size: 50, color: AppColors.textMuted),
                SizedBox(height: 10),
                Text('Belum ada dokumen dari server.',
                    textAlign: TextAlign.center),
              ])
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding:
                    AppResponsive.pagePadding(context).copyWith(bottom: 96),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final d = _m(docs[i]);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _card(Row(children: [
                      const Icon(Icons.description_rounded,
                          color: AppColors.emeraldMain),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${d['title'] ?? 'Dokumen'}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900)),
                              Text(
                                  '${d['student_name'] ?? 'Siswa #${d['student_id'] ?? '-'}'} • ${fmtDateId(d['issued_at'] ?? d['created_at'])}',
                                  style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.textSecondary)),
                            ]),
                      ),
                      _chip(_typeLabel('${d['type']}'), AppColors.emeraldMain,
                          AppColors.emeraldSoft),
                    ])),
                  );
                },
              )),
      ),
    );
  }
}

class _AdminUploadDocumentScreen extends StatefulWidget {
  const _AdminUploadDocumentScreen();
  @override
  State<_AdminUploadDocumentScreen> createState() =>
      _AdminUploadDocumentState();
}

class _AdminUploadDocumentState extends State<_AdminUploadDocumentScreen> {
  final _title = TextEditingController();
  final _search = TextEditingController();
  List<dynamic> _students = [];
  Map<String, dynamic>? _student;
  String _type = 'report_card';
  XFile? _file;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _findStudents() async {
    setState(() => _busy = true);
    try {
      _students = await ApiClient.instance.getAdminUsers(
          role: 'siswa',
          search: _search.text.trim().isEmpty ? null : _search.text.trim());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickFile() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f != null) setState(() => _file = f);
  }

  Future<void> _save() async {
    if (_student == null || _title.text.trim().isEmpty || _file == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pilih siswa, isi judul, dan pilih foto dokumen')));
      return;
    }
    setState(() => _busy = true);
    try {
      final bytes = await _file!.readAsBytes();
      await ApiClient.instance.uploadAdminDocument(
          studentId: _student!['id'],
          title: _title.text,
          type: _type,
          fileBytes: bytes,
          fileName: _file!.name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dokumen berhasil diunggah')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Unggah Dokumen'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            TextField(
              controller: _search,
              decoration: _dec('Cari siswa').copyWith(
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                      onPressed: _busy ? null : _findStudents,
                      icon: const Icon(Icons.arrow_forward_rounded))),
              onSubmitted: (_) => _findStudents(),
            ),
            const SizedBox(height: 8),
            if (_student != null)
              _card(Row(children: [
                const Icon(Icons.check_circle_rounded,
                    color: AppColors.emeraldMain),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Siswa: ${_student!['name']} (${_student!['class_name'] ?? '-'})',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w900))),
              ])),
            for (final raw in _students.map(_m).take(8))
              ListTile(
                dense: true,
                title: Text('${raw['name'] ?? '-'}',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800)),
                subtitle: Text(
                    '@${raw['username'] ?? '-'} • ${raw['class_name'] ?? '-'}',
                    style: const TextStyle(fontSize: 10.5)),
                trailing: _student?['id'] == raw['id']
                    ? const Icon(Icons.check_rounded,
                        color: AppColors.emeraldMain)
                    : null,
                onTap: () => setState(() => _student = raw),
              ),
            const SizedBox(height: 10),
            TextField(controller: _title, decoration: _dec('Judul dokumen')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              isExpanded: true,
              value: _type,
              decoration: _dec('Jenis dokumen'),
              items: const [
                DropdownMenuItem(value: 'report_card', child: Text('Rapor')),
                DropdownMenuItem(
                    value: 'certificate', child: Text('Sertifikat')),
                DropdownMenuItem(value: 'letter', child: Text('Surat')),
                DropdownMenuItem(
                    value: 'student_card', child: Text('Kartu Pelajar')),
                DropdownMenuItem(value: 'other', child: Text('Lainnya')),
              ],
              onChanged: (v) => setState(() => _type = v ?? 'report_card'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
                onPressed: _busy ? null : _pickFile,
                icon: const Icon(Icons.photo_library_rounded),
                label: Text(_file == null
                    ? 'Pilih Foto Dokumen'
                    : 'Terpilih: ${_file!.name}')),
            const SizedBox(height: 6),
            const Text(
                'Dari aplikasi bisa unggah foto dokumen (jpg/png). '
                'File PDF diunggah lewat portal admin sekolah.',
                style:
                    TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Unggah Sekarang',
                    style: TextStyle(fontWeight: FontWeight.w900))),
          ],
        ),
      ),
    );
  }
}

class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});
  @override
  State<AdminPaymentsScreen> createState() => _AdminPaymentsState();
}

class _AdminPaymentsState extends _LoadState<AdminPaymentsScreen> {
  Map<String, dynamic> data = {};
  String _status = '';

  @override
  Future<void> load() => run(() async {
        data = await ApiClient.instance
            .getAdminPayments(status: _status.isEmpty ? null : _status);
      });

  @override
  Widget build(BuildContext context) {
    final summary = _m(data['summary']);
    final items = data['items'] is List ? data['items'] as List : [];
    return Scaffold(
      appBar: _appBar('SPP Semua Siswa'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            Row(children: [
              _kpi(
                  fmtRupiah(summary['total_billed']),
                  'Total Tagihan',
                  Icons.receipt_long_rounded,
                  AppColors.emeraldDeep,
                  AppColors.emeraldSoft),
              const SizedBox(width: 8),
              _kpi(
                  fmtRupiah(summary['total_paid']),
                  'Sudah Dibayar',
                  Icons.payments_rounded,
                  const Color(0xFF2563EB),
                  const Color(0xFFEFF6FF)),
              const SizedBox(width: 8),
              _kpi(
                  fmtRupiah(summary['total_remaining']),
                  'Sisa',
                  Icons.hourglass_bottom_rounded,
                  AppColors.goldDark,
                  const Color(0xFFFFFBEB)),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 7, children: [
              for (final (v, label) in const [
                ('', 'Semua'),
                ('unpaid', 'Belum Bayar'),
                ('paid', 'Lunas'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _status == v,
                  onSelected: (_) {
                    setState(() => _status = v);
                    load();
                  },
                ),
            ]),
            _section('Rincian Tagihan', Icons.list_alt_rounded),
            if (items.isEmpty)
              _card(const Text('Tidak ada tagihan pada saringan ini.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final raw in items.map(_m)) ...[
                _card(Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${raw['student_name'] ?? '-'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w900)),
                          Text(
                              '${raw['title'] ?? '-'} • ${raw['class_name'] ?? '-'} • jatuh tempo ${fmtDateId(raw['due_date'])}',
                              maxLines: 2,
                              style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary)),
                          Text(
                              '${fmtRupiah(raw['paid_amount'])} dari ${fmtRupiah(raw['amount'])}',
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w800)),
                        ]),
                  ),
                  '${raw['status']}' == 'paid'
                      ? _chip(
                          'Lunas', AppColors.emeraldMain, AppColors.emeraldSoft)
                      : _chip('Belum bayar', AppColors.goldDark,
                          AppColors.goldSoft),
                ])),
                const SizedBox(height: 8),
              ],
          ],
        )),
      ),
    );
  }
}

class AdminAppVersionScreen extends StatefulWidget {
  const AdminAppVersionScreen({super.key});
  @override
  State<AdminAppVersionScreen> createState() => _AdminAppVersionState();
}

class _AdminAppVersionState extends _LoadState<AdminAppVersionScreen> {
  final _latest = TextEditingController();
  final _min = TextEditingController();
  final _msg = TextEditingController();
  bool _force = false;
  bool _saving = false;

  @override
  void dispose() {
    _latest.dispose();
    _min.dispose();
    _msg.dispose();
    super.dispose();
  }

  @override
  Future<void> load() => run(() async {
        final d = await ApiClient.instance.getAdminAppVersion();
        _latest.text = '${d['latest_version'] ?? ''}';
        _min.text = '${d['min_version'] ?? ''}';
        _msg.text = '${d['update_message'] ?? ''}';
        _force = d['force_update'] == true;
      });

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ApiClient.instance.updateAdminAppVersion(
          latestVersion: _latest.text,
          minVersion: _min.text,
          updateMessage: _msg.text,
          forceUpdate: _force);
      snack('Versi aplikasi berhasil disimpan');
    } catch (e) {
      snack('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Versi Aplikasi'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context),
          children: [
            TextField(
                controller: _latest,
                decoration: _dec('Versi terbaru', hint: 'contoh 2.6.0')),
            const SizedBox(height: 10),
            TextField(
                controller: _min,
                decoration: _dec('Versi minimum', hint: 'contoh 2.5.0')),
            const SizedBox(height: 10),
            TextField(
                controller: _msg,
                maxLines: 3,
                decoration: _dec('Pesan pembaruan')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Wajib perbarui (force update)',
                  style:
                      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
              subtitle: const Text(
                  'Pengguna versi lama dipaksa memperbarui aplikasi',
                  style: TextStyle(fontSize: 10.5)),
              value: _force,
              activeColor: AppColors.emeraldMain,
              onChanged: (v) => setState(() => _force = v),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Simpan Versi',
                    style: TextStyle(fontWeight: FontWeight.w900))),
          ],
        )),
      ),
    );
  }
}

class AdminCrashReportsScreen extends StatefulWidget {
  const AdminCrashReportsScreen({super.key});
  @override
  State<AdminCrashReportsScreen> createState() => _AdminCrashReportsState();
}

class _AdminCrashReportsState extends _LoadState<AdminCrashReportsScreen> {
  List<dynamic> reports = [];

  @override
  Future<void> load() => run(() async {
        reports = await ApiClient.instance.getAdminCrashReports();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Log Error Aplikasi'),
      body: ResponsiveContent(
        child: body(reports.isEmpty
            ? ListView(padding: const EdgeInsets.all(24), children: const [
                SizedBox(height: 48),
                Icon(Icons.verified_rounded,
                    size: 50, color: AppColors.emeraldMain),
                SizedBox(height: 10),
                Text('Tidak ada log error. Aplikasi sehat.',
                    textAlign: TextAlign.center),
              ])
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding:
                    AppResponsive.pagePadding(context).copyWith(bottom: 32),
                itemCount: reports.length,
                itemBuilder: (_, i) {
                  final r = _m(reports[i]);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _card(Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            _chip(
                                '${r['error_type'] ?? 'Error'}',
                                const Color(0xFFDC2626),
                                const Color(0xFFFEF2F2)),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(
                                    '${r['user_name'] ?? '-'} • v${r['app_version'] ?? '-'} • ${fmtDateId(r['created_at'])}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 10,
                                        color: AppColors.textSecondary))),
                          ]),
                          const SizedBox(height: 6),
                          Text('${r['message'] ?? '-'}',
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5)),
                          if ((r['page'] ?? '').toString().isNotEmpty)
                            Text('Halaman: ${r['page']}',
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary)),
                        ])),
                  );
                },
              )),
      ),
    );
  }
}
