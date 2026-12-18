import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/reminder_service.dart';
import 'api_features_screen.dart';

/// Layar API kepala sekolah / wali kelas / admin — endpoint
/// /principal/*, /homeroom/*, /admin/* terverifikasi hidup
/// 2026-12-18 (peran salah 403, tanpa token 401, POST kosong 422).
/// Jalur positif wali kelas terverifikasi 2026-12-18 dengan akun
/// wali kelas aktif (TKJ XI, 16 siswa): /homeroom/class, students,
/// attendance, notes GET hidup, POST catatan kosong 422. Admin
/// belum dites jalur positifnya. Semua data asli, kosong
/// ditampilkan jujur, tidak ada tombol pajangan.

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
  final _search = TextEditingController();
  bool _onlyAttention = false;

  /// Urutan daftar siswa: nama | rendah (kehadiran terendah dulu) |
  /// tinggi (kehadiran tertinggi dulu).
  String _sort = 'nama';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Future<void> load() => run(() async {
        final now = DateTime.now();
        final r = await Future.wait<dynamic>([
          ApiClient.instance.getHomeroomClass(),
          ApiClient.instance.getHomeroomStudents(),
          // Semester berjalan kira-kira 6 bulan terakhir agar
          // persen kehadiran bermakna, bukan hanya bulan ini.
          ApiClient.instance.getHomeroomAttendance(
              startDate: _fmtDate(DateTime(now.year, now.month - 5, 1)),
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

  double _pct(Map<String, dynamic> x) =>
      double.tryParse('${x['attendance_percent'] ?? ''}') ?? 0;

  Map<String, dynamic> _attOf(dynamic studentId) {
    for (final a in attendance.map(_m)) {
      if ('${a['student_id']}' == '$studentId') return a;
    }
    return {};
  }

  /// Ringkasan kelas teks dari data asli, untuk dibagikan/disalin
  /// wali kelas (mis. ke grup guru/kepala sekolah).
  String _summaryText() {
    final list = students.map(_m).toList();
    final avg = list.isEmpty
        ? '-'
        : '${(list.map(_pct).reduce((a, b) => a + b) / list.length).toStringAsFixed(1)}%';
    final low = list.where((x) => _pct(x) > 0 && _pct(x) < 90).toList()
      ..sort((a, b) => _pct(a).compareTo(_pct(b)));
    final contacts =
        list.where((x) => (x['parent_phone'] ?? '').toString().isNotEmpty).length;
    final b = StringBuffer()
      ..writeln('Ringkasan Wali Kelas ${cls['class_name'] ?? ''}')
      ..writeln('Siswa: ${list.length} • Rata-rata hadir: $avg')
      ..writeln('Izin menunggu persetujuan: ${cls['permissions_pending'] ?? 0}')
      ..writeln('Kontak orang tua terisi: $contacts dari ${list.length}');
    if (low.isEmpty) {
      b.writeln('Kehadiran semua siswa di atas 90%. Alhamdulillah.');
    } else {
      b.writeln('Perlu perhatian (hadir di bawah 90%):');
      for (final x in low) {
        b.writeln('- ${x['student_name']} (${_pct(x).toStringAsFixed(1)}%)');
      }
    }
    b.write('— Syafiiyah Mobile');
    return b.toString();
  }

  Future<void> _copyText(String text, String msg) async {
    await Clipboard.setData(ClipboardData(text: text));
    snack(msg);
  }

  /// Template pesan WhatsApp untuk orang tua. Tombol kirim hanya
  /// aktif bila nomor orang tua ada di server; menyalin pesan
  /// selalu bisa agar wali kelas tetap terbantu.
  void _waTemplateSheet(Map<String, dynamic> s) {
    final name = '${s['student_name'] ?? 'Siswa'}';
    final parent = (s['parent_name'] ?? '').toString().trim();
    final greet = parent.isEmpty
        ? 'Assalamu’alaikum Bapak/Ibu,'
        : 'Assalamu’alaikum Bapak/Ibu $parent,';
    final pct = _pct(s).toStringAsFixed(1);
    final templates = <String, String>{
      'Kehadiran':
          '$greet saya wali kelas ${cls['class_name'] ?? ''}. Kehadiran ananda $name semester ini $pct%. Mohon bantuan Bapak/Ibu agar ananda lebih rajin masuk. Terima kasih.',
      'Izin / Sakit':
          '$greet saya wali kelas ${cls['class_name'] ?? ''}. Bagaimana kabar ananda $name? Semoga lekas sehat dan bisa kembali belajar. Mohon kabari bila ada kendala.',
      'Apresiasi':
          '$greet saya wali kelas ${cls['class_name'] ?? ''}. Alhamdulillah ananda $name menunjukkan perkembangan yang baik di sekolah. Mohon dukungan Bapak/Ibu di rumah agar terus semangat.',
      'Umum':
          '$greet saya wali kelas ${cls['class_name'] ?? ''} dari ananda $name. Ada hal yang ingin saya sampaikan terkait ananda di sekolah. Terima kasih.',
    };
    var selected = 'Kehadiran';
    final phone = (s['parent_phone'] ?? '').toString().trim();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 14, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Pesan WA Orang Tua — $name',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 7, runSpacing: 7, children: [
                    for (final t in templates.keys)
                      ChoiceChip(
                        label: Text(t),
                        selected: selected == t,
                        onSelected: (_) => setSheet(() => selected = t),
                      ),
                  ]),
                  const SizedBox(height: 10),
                  _card(Text(templates[selected]!,
                      style: const TextStyle(fontSize: 12, height: 1.35))),
                  if (phone.isEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                        'Nomor HP orang tua belum terisi di server, jadi tombol Kirim WA belum aktif. Pesan tetap bisa disalin.',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ],
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: OutlinedButton.icon(
                            onPressed: () => _copyText(
                                templates[selected]!, 'Pesan disalin'),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Salin Pesan',
                                maxLines: 1, overflow: TextOverflow.ellipsis))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: ElevatedButton.icon(
                            onPressed: phone.isEmpty
                                ? null
                                : () => _open(Uri.parse(
                                    'https://wa.me/${_waNumber(phone)}?text=${Uri.encodeComponent(templates[selected]!)}')),
                            icon: const Icon(Icons.chat_rounded, size: 16),
                            label: const Text('Kirim WA',
                                maxLines: 1, overflow: TextOverflow.ellipsis))),
                  ]),
                ]),
          ),
        ),
      ),
    );
  }

  /// Pengingat tindak lanjut lokal besok pukul 07.00 di HP wali kelas.
  Future<void> _followUpReminder(Map<String, dynamic> s) async {
    final now = DateTime.now();
    final when = DateTime(now.year, now.month, now.day + 1, 7);
    final ok = await ReminderService.scheduleOne(ReminderItem(
      id: 700000 + (_n(s['student_id']) % 90000),
      title: 'Tindak Lanjut Wali Kelas',
      body:
          'Hubungi orang tua ${s['student_name'] ?? 'siswa'} (${cls['class_name'] ?? ''}), kehadiran ${_pct(s).toStringAsFixed(1)}%.',
      when: when,
      kind: 'wali',
    ));
    snack(ok
        ? 'Pengingat tindak lanjut dipasang besok pukul 07.00'
        : 'Pengingat belum bisa dipasang (cek izin/saklar pengingat di Profil)');
  }

  void _openNotes(Map<String, dynamic> s,
      {String? initialNote, String? initialType}) {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => HomeroomNotesScreen(
              studentId: s['student_id'],
              studentName: '${s['student_name'] ?? 'Siswa'}',
              initialNote: initialNote,
              initialType: initialType,
            )));
  }

  /// Detail siswa ringkas dari data asli + jalan pintas tindakan.
  void _studentDetailSheet(Map<String, dynamic> s) {
    final att = _attOf(s['student_id']);
    final phone = (s['parent_phone'] ?? '').toString().trim();
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                flex: 2,
                child: Text(label,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary))),
            Expanded(
                flex: 3,
                child: Text(value,
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w800))),
          ]),
        );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${s['student_name'] ?? '-'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                _card(Column(children: [
                  row('NIS / Kelas',
                      '${s['nis'] ?? '-'} • ${cls['class_name'] ?? '-'}'),
                  row('Kehadiran', '${_pct(s).toStringAsFixed(1)}% semester ini'),
                  row('Hadir / Izin / Sakit / Alpa',
                      '${att['hadir'] ?? '-'} / ${att['izin'] ?? '-'} / ${att['sakit'] ?? '-'} / ${att['alpa'] ?? '-'}'),
                  row('Rata-rata nilai', '${s['average_final_grade'] ?? 'belum ada'}'),
                  row('Orang tua',
                      (s['parent_name'] ?? '').toString().isEmpty
                          ? 'belum terisi'
                          : '${s['parent_name']}'),
                  row('HP orang tua', phone.isEmpty ? 'belum terisi' : phone),
                ])),
                const SizedBox(height: 10),
                const Text('Catatan cepat (tersimpan setelah tombol Simpan):',
                    style: TextStyle(
                        fontSize: 11, color: AppColors.textSecondary)),
                const SizedBox(height: 7),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  ActionChip(
                      label: const Text('Tindak lanjut kehadiran'),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openNotes(s,
                            initialType: 'bimbingan',
                            initialNote:
                                'Perlu tindak lanjut kehadiran (${_pct(s).toStringAsFixed(1)}%): hubungi orang tua.');
                      }),
                  ActionChip(
                      label: const Text('Prestasi hari ini'),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openNotes(s,
                            initialType: 'prestasi',
                            initialNote: 'Prestasi/perkembangan baik: ');
                      }),
                  ActionChip(
                      label: const Text('Perlu bimbingan'),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openNotes(s,
                            initialType: 'bimbingan',
                            initialNote: 'Perlu bimbingan: ');
                      }),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _waTemplateSheet(s);
                          },
                          icon: const Icon(Icons.chat_rounded, size: 16),
                          label: const Text('Pesan WA',
                              maxLines: 1, overflow: TextOverflow.ellipsis))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: OutlinedButton.icon(
                          onPressed: () => _followUpReminder(s),
                          icon: const Icon(Icons.alarm_rounded, size: 16),
                          label: const Text('Ingatkan Besok',
                              maxLines: 1, overflow: TextOverflow.ellipsis))),
                ]),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _openNotes(s);
                      },
                      icon: const Icon(Icons.note_alt_rounded, size: 16),
                      label: const Text('Catatan Siswa',
                          maxLines: 1, overflow: TextOverflow.ellipsis)),
                ),
              ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    double pctOf(Map<String, dynamic> x) =>
        double.tryParse('${x['attendance_percent'] ?? ''}') ?? 0;
    final shown = students.map(_m).where((x) {
      final name = '${x['student_name'] ?? ''}'.toLowerCase();
      final nis = '${x['nis'] ?? ''}';
      if (q.isNotEmpty && !name.contains(q) && !nis.contains(q)) return false;
      if (_onlyAttention && pctOf(x) >= 90) return false;
      return true;
    }).toList()
      ..sort((a, b) {
        if (_onlyAttention || _sort == 'rendah') {
          return pctOf(a).compareTo(pctOf(b));
        }
        if (_sort == 'tinggi') return pctOf(b).compareTo(pctOf(a));
        return '${a['student_name']}'.compareTo('${b['student_name']}');
      });
    final contacts = students
        .map(_m)
        .where((x) => (x['parent_phone'] ?? '').toString().isNotEmpty)
        .length;
    final lowCount =
        students.map(_m).where((x) => pctOf(x) > 0 && pctOf(x) < 90).length;
    final attById = {
      for (final a in attendance.map(_m)) '${a['student_id']}': a
    };
    // Agregat kehadiran kelas semester ini (data asli /homeroom/attendance).
    int sumAtt(String k) =>
        attendance.map(_m).fold(0, (acc, a) => acc + _n(a[k]));
    final totHadir = sumAtt('hadir');
    final totIzin = sumAtt('izin');
    final totSakit = sumAtt('sakit');
    final totAlpa = sumAtt('alpa');
    final totAtt = totHadir + totIzin + totSakit + totAlpa;
    final attention = students
        .map(_m)
        .where((x) => pctOf(x) > 0 && pctOf(x) < 90)
        .toList()
      ..sort((a, b) => pctOf(a).compareTo(pctOf(b)));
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
                  students.isEmpty
                      ? '-'
                      : '${(students.map(_m).map(pctOf).reduce((a, b) => a + b) / students.length).toStringAsFixed(1)}%',
                  'Rata-rata Hadir',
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
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: students.isEmpty
                          ? null
                          : () => Share.share(_summaryText(),
                              subject:
                                  'Ringkasan Wali Kelas ${cls['class_name'] ?? ''}'),
                      icon: const Icon(Icons.share_rounded, size: 17),
                      label: const Text('Bagikan Ringkasan',
                          maxLines: 1, overflow: TextOverflow.ellipsis))),
              const SizedBox(width: 8),
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: students.isEmpty
                          ? null
                          : () => _copyText(
                              _summaryText(), 'Ringkasan kelas disalin'),
                      icon: const Icon(Icons.copy_rounded, size: 17),
                      label: const Text('Salin Ringkasan',
                          maxLines: 1, overflow: TextOverflow.ellipsis))),
            ]),
            _section('Daftar Perhatian', Icons.warning_amber_rounded),
            if (attention.isEmpty)
              _card(const Text(
                  'Alhamdulillah, kehadiran semua siswa di atas 90% semester ini.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              _card(Column(children: [
                for (final x in attention) ...[
                  InkWell(
                    onTap: () => _studentDetailSheet(x),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        const Icon(Icons.person_search_rounded,
                            size: 18, color: Color(0xFFDC2626)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text('${x['student_name'] ?? '-'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900)),
                              Text(
                                  'Izin ${attById['${x['student_id']}']?['izin'] ?? '-'} • Sakit ${attById['${x['student_id']}']?['sakit'] ?? '-'} • Alpa ${attById['${x['student_id']}']?['alpa'] ?? '-'} — ketuk untuk detail & tindak lanjut',
                                  maxLines: 2,
                                  style: const TextStyle(
                                      fontSize: 10.3,
                                      color: AppColors.textSecondary)),
                            ])),
                        const SizedBox(width: 8),
                        _chip('${pctOf(x).toStringAsFixed(1)}%',
                            const Color(0xFFDC2626), const Color(0xFFFEF2F2)),
                      ]),
                    ),
                  ),
                ],
              ])),
            _section('Grafik Kehadiran Kelas', Icons.bar_chart_rounded),
            _card(totAtt == 0
                ? const Text('Belum ada rekap kehadiran semester ini.',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary))
                : Column(children: [
                    _barRow('Hadir', totHadir, totAtt, '$totHadir'),
                    _barRow('Izin', totIzin, totAtt, '$totIzin'),
                    _barRow('Sakit', totSakit, totAtt, '$totSakit'),
                    _barRow('Alpa', totAlpa, totAtt, '$totAlpa'),
                    const SizedBox(height: 2),
                    Text(
                        'Semester ini: izin $totIzin, sakit $totSakit, alpa $totAlpa dari $totAtt catatan. Izin menunggu persetujuan: ${cls['permissions_pending'] ?? 0}.',
                        style: const TextStyle(
                            fontSize: 10.8, color: AppColors.textSecondary)),
                  ])),
            if (contacts < students.length) ...[
              const SizedBox(height: 8),
              _card(Row(children: [
                const Icon(Icons.contact_phone_rounded,
                    size: 18, color: AppColors.goldDark),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Kontak orang tua baru terisi $contacts dari ${students.length} siswa di server. Tombol WhatsApp/telepon aktif otomatis setelah nomor HP orang tua diisi admin.',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary))),
              ])),
            ],
            if (cls['average_final_grade'] == null) ...[
              const SizedBox(height: 8),
              _card(const Row(children: [
                Icon(Icons.bar_chart_rounded,
                    size: 18, color: AppColors.emeraldMain),
                SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Rata-rata nilai kelas belum ada dari server. Nilai per mata pelajaran bisa dilihat di Nilai & Kehadiran.',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondary))),
              ])),
            ],
            _section('Siswa Kelas Saya', Icons.people_rounded),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: _dec('Cari nama siswa / NIS').copyWith(
                  prefixIcon: const Icon(Icons.search_rounded)),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 7, runSpacing: 7, children: [
              ChoiceChip(
                label: Text('Semua (${students.length})'),
                selected: !_onlyAttention,
                onSelected: (_) => setState(() => _onlyAttention = false),
              ),
              ChoiceChip(
                label: Text('Perlu Perhatian <90% ($lowCount)'),
                selected: _onlyAttention,
                onSelected: (_) => setState(() => _onlyAttention = true),
              ),
            ]),
            const SizedBox(height: 7),
            Wrap(spacing: 7, runSpacing: 7, children: [
              ChoiceChip(
                label: const Text('Urut: Nama'),
                selected: _sort == 'nama',
                onSelected: (_) => setState(() => _sort = 'nama'),
              ),
              ChoiceChip(
                label: const Text('Hadir Terendah'),
                selected: _sort == 'rendah',
                onSelected: (_) => setState(() => _sort = 'rendah'),
              ),
              ChoiceChip(
                label: const Text('Hadir Tertinggi'),
                selected: _sort == 'tinggi',
                onSelected: (_) => setState(() => _sort = 'tinggi'),
              ),
            ]),
            const SizedBox(height: 8),
            if (shown.isEmpty)
              _card(const Text('Tidak ada siswa yang cocok dengan pencarian/saringan.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final raw in shown) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: ApiClient.resolveMediaUrl(
                                raw['photo_url']?.toString()),
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                            placeholder: (_, __) => Container(
                                width: 38,
                                height: 38,
                                color: AppColors.emeraldSoft),
                            errorWidget: (_, __, ___) => Container(
                              width: 38,
                              height: 38,
                              color: AppColors.emeraldSoft,
                              alignment: Alignment.center,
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
                          ),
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
                                onPressed: () => _waTemplateSheet(raw),
                                icon: const Icon(Icons.chat_rounded, size: 16),
                                label: const Text('WA Ortu',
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
                                onPressed: () => _studentDetailSheet(raw),
                                icon: const Icon(Icons.badge_rounded, size: 16),
                                label: const Text('Detail',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis))),
                      ]),
                    ])),
                const SizedBox(height: 8),
              ],
            _section('Kehadiran Semester Ini', Icons.calendar_month_rounded),
            _card(attendance.isEmpty
                ? const Text('Belum ada rekap kehadiran semester ini.',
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

  /// Isian awal dari catatan cepat (wali kelas tetap menekan Simpan).
  final String? initialNote;
  final String? initialType;
  const HomeroomNotesScreen(
      {super.key,
      required this.studentId,
      required this.studentName,
      this.initialNote,
      this.initialType});
  @override
  State<HomeroomNotesScreen> createState() => _HomeroomNotesState();
}

class _HomeroomNotesState extends _LoadState<HomeroomNotesScreen> {
  List<dynamic> notes = [];
  final _note = TextEditingController();
  String _type = 'bimbingan';
  bool _saving = false;

  @override
  void initState() {
    if (widget.initialNote != null) _note.text = widget.initialNote!;
    if (widget.initialType != null) _type = widget.initialType!;
    super.initState(); // _LoadState: mulai load()
  }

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
