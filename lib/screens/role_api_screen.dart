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
/// wali kelas aktif (TKJ XI, 16 siswa) termasuk API baru
/// Antigravity: data orang tua/wali, attendance_today cocok,
/// /homeroom/grades + notes + payments hidup, pengumuman kelas
/// 422 bila kosong, edit/hapus catatan 404 bila id tidak ada.
/// Endpoint admin kontrol baru ada (403 untuk wali, 401 tanpa
/// token) tetapi jalur positif admin belum teruji (akun admin
/// contoh belum ada). Semua data asli, kosong ditampilkan jujur,
/// tidak ada tombol pajangan.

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

  /// Pengumuman khusus kelas wali (/homeroom/announcements).
  final bool homeroom;

  /// 'pengumuman' | 'berita' (berita = kategori pengumuman).
  final String initialCategory;
  const CreateAnnouncementScreen(
      {super.key,
      required this.admin,
      this.homeroom = false,
      this.initialCategory = 'pengumuman'});
  @override
  State<CreateAnnouncementScreen> createState() => _CreateAnnouncementState();
}

class _CreateAnnouncementState extends State<CreateAnnouncementScreen> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _form = GlobalKey<FormState>();
  String _audience = 'semua';
  late String _category = widget.initialCategory;
  bool get _isBerita => _category == 'berita';
  DateTime? _expires;
  bool _saving = false;
  List<Map<String, dynamic>> _classes = [];
  Map<String, dynamic>? _class;

  @override
  void initState() {
    super.initState();
    if (widget.admin) {
      ApiClient.instance.getAdminList('/admin/classes').then((v) {
        if (mounted) {
          setState(() {
            _classes = v.map(_m).toList();
            _class = _classes.isNotEmpty ? _classes.first : null;
          });
        }
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_audience == 'kelas' && _class == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih kelas sasarannya dulu.')));
      return;
    }
    final target = widget.homeroom
        ? 'kelas wali Anda'
        : _audience == 'guru'
            ? 'guru saja'
            : _audience == 'siswa'
                ? 'siswa saja'
                : _audience == 'orang_tua'
                    ? 'orang tua/wali murid saja'
                : _audience == 'kelas'
                    ? 'kelas ${_class == null ? '' : (_class!['name'] ?? _class!['class_name'] ?? '')}'
                    : 'semua pengguna';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(_isBerita ? 'Terbitkan berita?' : 'Terbitkan pengumuman?'),
        content: Text('"${_title.text.trim()}" akan tampil untuk $target.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya, Terbitkan')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      if (widget.homeroom) {
        await ApiClient.instance.createHomeroomAnnouncement(
            title: _title.text,
            body: _body.text,
            expiresAt: _expires == null ? null : _fmtDate(_expires!));
      } else if (widget.admin) {
        await ApiClient.instance.createAdminAnnouncement(
            title: _title.text,
            body: _body.text,
            audience: _audience,
            category: _category,
            classId:
                _audience == 'kelas' && _class != null ? _class!['id'] : null,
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
          SnackBar(
              content: Text(_isBerita
                  ? 'Berita berhasil diterbitkan'
                  : 'Pengumuman berhasil dibuat')));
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
      appBar: _appBar(widget.homeroom
          ? 'Pengumuman Kelas Saya'
          : _isBerita
              ? 'Buat Berita'
              : 'Buat Pengumuman'),
      body: ResponsiveContent(
        child: Form(
          key: _form,
          child: ListView(
            padding: AppResponsive.pagePadding(context),
            children: [
              if (widget.admin) ...[
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _category,
                  decoration: _dec('Jenis'),
                  items: const [
                    DropdownMenuItem(
                        value: 'pengumuman', child: Text('Pengumuman')),
                    DropdownMenuItem(value: 'berita', child: Text('Berita')),
                  ],
                  onChanged: (v) =>
                      setState(() => _category = v ?? 'pengumuman'),
                ),
                const SizedBox(height: 10),
              ],
              TextFormField(
                controller: _title,
                maxLength: 200,
                decoration:
                    _dec(_isBerita ? 'Judul berita' : 'Judul pengumuman'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _body,
                maxLines: 5,
                decoration: _dec(_isBerita ? 'Isi berita' : 'Isi pengumuman'),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Isi wajib diisi' : null,
              ),
              const SizedBox(height: 10),
              if (!widget.homeroom)
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _audience,
                  decoration: _dec('Sasaran'),
                  items: [
                    const DropdownMenuItem(
                        value: 'semua', child: Text('Semua')),
                    const DropdownMenuItem(
                        value: 'guru', child: Text('Guru saja')),
                    const DropdownMenuItem(
                        value: 'siswa', child: Text('Siswa saja')),
                    if (widget.admin)
                      const DropdownMenuItem(
                          value: 'orang_tua',
                          child: Text('Orang tua/wali murid saja')),
                    if (widget.admin)
                      const DropdownMenuItem(
                          value: 'kelas', child: Text('Kelas tertentu')),
                  ],
                  onChanged: (v) => setState(() => _audience = v ?? 'semua'),
                ),
              if (widget.admin && _audience == 'kelas') ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<Map<String, dynamic>>(
                  isExpanded: true,
                  value: _class,
                  decoration: _dec('Kelas Sasaran'),
                  items: [
                    for (final c in _classes)
                      DropdownMenuItem(
                          value: c,
                          child: Text('${c['name'] ?? c['class_name'] ?? '-'}',
                              maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() => _class = v),
                ),
              ],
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
                label: Text(
                    _isBerita ? 'Terbitkan Berita' : 'Terbitkan Pengumuman',
                    style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 8),
              const Text(
                  'Langsung tampil di dashboard & notifikasi aplikasi '
                  'sasaran. Server mengirim notifikasi dorong (FCM) '
                  'ke HP sasaran saat diterbitkan.',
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
    final contacts = list
        .where((x) =>
            (x['parent_phone'] ?? '').toString().isNotEmpty ||
            (x['guardian_phone'] ?? '').toString().isNotEmpty)
        .length;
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
    var parent = (s['parent_name'] ?? '').toString().trim();
    if (parent.isEmpty) {
      parent =
          (s['father_name'] ?? s['mother_name'] ?? s['guardian_name'] ?? '')
              .toString()
              .trim();
    }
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
    var phone = (s['parent_phone'] ?? '').toString().trim();
    if (phone.isEmpty) phone = (s['guardian_phone'] ?? '').toString().trim();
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
    var phone = (s['parent_phone'] ?? '').toString().trim();
    if (phone.isEmpty) phone = (s['guardian_phone'] ?? '').toString().trim();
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
                  row('Kehadiran',
                      '${_pct(s).toStringAsFixed(1)}% semester ini'),
                  row('Hadir / Izin / Sakit / Alpa',
                      '${att['hadir'] ?? '-'} / ${att['izin'] ?? '-'} / ${att['sakit'] ?? '-'} / ${att['alpa'] ?? '-'}'),
                  row('Rata-rata nilai',
                      '${s['average_final_grade'] ?? 'belum ada'}'),
                  row(
                      'Ayah',
                      (s['father_name'] ?? s['parent_name'] ?? '')
                              .toString()
                              .isEmpty
                          ? 'belum terisi'
                          : '${s['father_name'] ?? s['parent_name']}${(s['father_job'] ?? '').toString().isEmpty ? '' : ' • ${s['father_job']}'}'),
                  row(
                      'Ibu',
                      (s['mother_name'] ?? '').toString().isEmpty
                          ? 'belum terisi'
                          : '${s['mother_name']}${(s['mother_job'] ?? '').toString().isEmpty ? '' : ' • ${s['mother_job']}'}'),
                  if ((s['guardian_name'] ?? '').toString().isNotEmpty)
                    row('Wali santri',
                        '${s['guardian_name']}${(s['guardian_relation'] ?? '').toString().isEmpty ? '' : ' (${s['guardian_relation']})'}'),
                  if ((s['parent_address'] ?? '').toString().isNotEmpty)
                    row('Alamat orang tua', '${s['parent_address']}'),
                  row('HP orang tua', phone.isEmpty ? 'belum terisi' : phone),
                  if ((s['guardian_phone'] ?? '').toString().isNotEmpty)
                    row('HP wali', '${s['guardian_phone']}'),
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
        .where((x) =>
            (x['parent_phone'] ?? '').toString().isNotEmpty ||
            (x['guardian_phone'] ?? '').toString().isNotEmpty)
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
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const HomeroomGradesScreen())),
                      icon: const Icon(Icons.school_rounded, size: 17),
                      label: const Text('Nilai Kelas',
                          maxLines: 1, overflow: TextOverflow.ellipsis))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const CreateAnnouncementScreen(
                                  admin: false, homeroom: true))),
                      icon: const Icon(Icons.campaign_rounded, size: 17),
                      label: const Text('Info Kelas',
                          maxLines: 1, overflow: TextOverflow.ellipsis))),
              const SizedBox(width: 8),
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const HomeroomAllNotesScreen())),
                      icon: const Icon(Icons.note_alt_rounded, size: 17),
                      label: const Text('Semua Catatan',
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
                        'Rata-rata nilai kelas belum ada dari server. Nilai per mata pelajaran bisa dilihat di Nilai Kelas.',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondary))),
              ])),
            ],
            _section('Siswa Kelas Saya', Icons.people_rounded),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: _dec('Cari nama siswa / NIS')
                  .copyWith(prefixIcon: const Icon(Icons.search_rounded)),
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
              _card(const Text(
                  'Tidak ada siswa yang cocok dengan pencarian/saringan.',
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
  dynamic _editingId;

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
      if (_editingId != null) {
        await ApiClient.instance.updateHomeroomStudentNote(
            widget.studentId, _editingId, _type, _note.text);
        snack('Catatan diperbarui');
      } else {
        await ApiClient.instance
            .createHomeroomStudentNote(widget.studentId, _type, _note.text);
        snack('Catatan tersimpan');
      }
      _note.clear();
      _editingId = null;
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
                      Row(children: [
                        TextButton.icon(
                            onPressed: () => setState(() {
                                  _editingId = raw['id'];
                                  _type = '${raw['type'] ?? 'bimbingan'}';
                                  _note.text = '${raw['note'] ?? ''}';
                                }),
                            icon: const Icon(Icons.edit_rounded, size: 15),
                            label: const Text('Ubah')),
                        TextButton.icon(
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                        title: const Text('Hapus catatan?'),
                                        content: const Text(
                                            'Catatan ini akan dihapus dari server.'),
                                        actions: [
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(false),
                                              child: const Text('Batal')),
                                          TextButton(
                                              onPressed: () =>
                                                  Navigator.of(ctx).pop(true),
                                              child: const Text('Hapus')),
                                        ],
                                      ));
                              if (ok != true) return;
                              try {
                                await ApiClient.instance
                                    .deleteHomeroomStudentNote(
                                        widget.studentId, raw['id']);
                                snack('Catatan dihapus');
                                await load();
                              } catch (e) {
                                snack('$e');
                              }
                            },
                            icon: const Icon(Icons.delete_rounded, size: 15),
                            label: const Text('Hapus')),
                      ]),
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
// Wali kelas: nilai semua mapel, SPP kelas, semua catatan
// (API baru Antigravity, terverifikasi hidup 2026-12-18)
// ------------------------------------------------------------------

class HomeroomGradesScreen extends StatefulWidget {
  const HomeroomGradesScreen({super.key});
  @override
  State<HomeroomGradesScreen> createState() => _HomeroomGradesState();
}

class _HomeroomGradesState extends _LoadState<HomeroomGradesScreen> {
  Map<String, dynamic> data = {};
  @override
  Future<void> load() => run(() async {
        data = await ApiClient.instance.getHomeroomGrades();
      });

  @override
  Widget build(BuildContext context) {
    final students = (data['students'] is List)
        ? (data['students'] as List).map(_m).toList()
        : <Map<String, dynamic>>[];
    return Scaffold(
      appBar: _appBar('Nilai Kelas ${data['class_name'] ?? ''}'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            Row(children: [
              _kpi(
                  '${data['class_average'] ?? '-'}',
                  'Rata-rata Kelas',
                  Icons.bar_chart_rounded,
                  AppColors.goldDark,
                  const Color(0xFFFFFBEB)),
              const SizedBox(width: 8),
              _kpi('${students.length}', 'Siswa', Icons.groups_rounded,
                  AppColors.emeraldDeep, AppColors.emeraldSoft),
              const SizedBox(width: 8),
              _kpi(
                  '${data['semester'] ?? '-'}',
                  'Semester',
                  Icons.calendar_month_rounded,
                  const Color(0xFF2563EB),
                  const Color(0xFFEFF6FF)),
            ]),
            _section('Nilai per Siswa', Icons.school_rounded),
            if (students.isEmpty)
              _card(const Text('Belum ada data nilai kelas dari server.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final st in students) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text('${st['student_name'] ?? '-'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900))),
                        _chip('Rata-rata ${st['average_grade'] ?? '-'}',
                            AppColors.emeraldDeep, AppColors.emeraldSoft),
                      ]),
                      const SizedBox(height: 6),
                      if (st['subjects'] is List)
                        for (final sub in (st['subjects'] as List).map(_m))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(children: [
                              Expanded(
                                  child: Text('${sub['subject_name'] ?? '-'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11))),
                              Text(
                                  'Tugas ${sub['assignment_avg'] ?? '-'} • UTS ${sub['midterm'] ?? '-'} • UAS ${sub['final'] ?? '-'} • ${sub['effective_score'] ?? sub['final_grade'] ?? '-'}',
                                  style: const TextStyle(
                                      fontSize: 10.3,
                                      color: AppColors.textSecondary)),
                            ]),
                          ),
                    ])),
                const SizedBox(height: 8),
              ],
          ],
        )),
      ),
    );
  }
}

class HomeroomPaymentsScreen extends StatefulWidget {
  const HomeroomPaymentsScreen({super.key});
  @override
  State<HomeroomPaymentsScreen> createState() => _HomeroomPaymentsState();
}

class _HomeroomPaymentsState extends _LoadState<HomeroomPaymentsScreen> {
  Map<String, dynamic> data = {};
  @override
  Future<void> load() => run(() async {
        data = await ApiClient.instance.getHomeroomPayments();
      });

  @override
  Widget build(BuildContext context) {
    final summary = _m(data['summary']);
    final students = (data['students'] is List)
        ? (data['students'] as List).map(_m).toList()
        : <Map<String, dynamic>>[];
    return Scaffold(
      appBar: _appBar('SPP Kelas ${data['class_name'] ?? ''}'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            Row(children: [
              _kpi(
                  '${summary['paid_count'] ?? 0}',
                  'Lunas',
                  Icons.check_circle_rounded,
                  AppColors.emeraldDeep,
                  AppColors.emeraldSoft),
              const SizedBox(width: 8),
              _kpi(
                  '${summary['unpaid_count'] ?? 0}',
                  'Belum Lunas',
                  Icons.hourglass_bottom_rounded,
                  AppColors.goldDark,
                  const Color(0xFFFFFBEB)),
              const SizedBox(width: 8),
              _kpi(
                  '${summary['overdue_count'] ?? 0}',
                  'Terlambat',
                  Icons.warning_amber_rounded,
                  const Color(0xFFDC2626),
                  const Color(0xFFFEF2F2)),
            ]),
            _section('Status SPP per Siswa', Icons.payments_rounded),
            if (students.isEmpty)
              _card(const Text('Belum ada data SPP kelas dari server.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final st in students) ...[
                _card(Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text('${st['student_name'] ?? '-'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w900)),
                        Text(
                            'NIS ${st['nis'] ?? '-'} • tagihan lunas ${st['paid_bills'] ?? 0} • belum ${st['unpaid_bills'] ?? 0}',
                            maxLines: 2,
                            style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary)),
                      ])),
                  _n(st['unpaid_bills']) > 0
                      ? _chip('Belum Lunas', AppColors.goldDark,
                          const Color(0xFFFFFBEB))
                      : _chip('Lunas / Belum Ada Tagihan',
                          AppColors.emeraldDeep, AppColors.emeraldSoft),
                ])),
                const SizedBox(height: 8),
              ],
          ],
        )),
      ),
    );
  }
}

class HomeroomAllNotesScreen extends StatefulWidget {
  const HomeroomAllNotesScreen({super.key});
  @override
  State<HomeroomAllNotesScreen> createState() => _HomeroomAllNotesState();
}

class _HomeroomAllNotesState extends _LoadState<HomeroomAllNotesScreen> {
  List<dynamic> notes = [];
  @override
  Future<void> load() => run(() async {
        notes = await ApiClient.instance.getHomeroomAllNotes();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Semua Catatan Kelas'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            if (notes.isEmpty)
              _card(const Text(
                  'Belum ada catatan siswa di kelas ini. Catatan dibuat dari Detail siswa di Kelas Saya.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final raw in notes.map(_m)) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text(
                                '${raw['student_name'] ?? raw['student_id'] ?? '-'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900))),
                        _chip('${raw['type'] ?? 'lainnya'}',
                            AppColors.emeraldMain, AppColors.emeraldSoft),
                      ]),
                      const SizedBox(height: 5),
                      Text('${raw['note'] ?? ''}',
                          style: const TextStyle(fontSize: 11.5)),
                      const SizedBox(height: 4),
                      Text(
                          '${raw['created_by'] ?? ''} • ${fmtDateId(raw['created_at'])}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 10, color: AppColors.textSecondary)),
                    ])),
                const SizedBox(height: 8),
              ],
          ],
        )),
      ),
    );
  }
}

/// Daftar admin generik dari /admin/* (data induk, kehadiran,
/// jurnal, audit log, pengumuman/agenda daftar). Bentuk respons
/// jalur positif belum teruji (akun admin belum ada), jadi
/// tampilan membaca field umum secara aman.
class AdminListScreen extends StatefulWidget {
  final String title;
  final String path;
  final IconData icon;
  const AdminListScreen(
      {super.key,
      required this.title,
      required this.path,
      this.icon = Icons.list_rounded});
  @override
  State<AdminListScreen> createState() => _AdminListState();
}

class _AdminListState extends _LoadState<AdminListScreen> {
  List<dynamic> items = [];
  @override
  Future<void> load() => run(() async {
        items = await ApiClient.instance.getAdminList(widget.path);
      });

  String _titleOf(Map<String, dynamic> x) =>
      '${x['name'] ?? x['title'] ?? x['student_name'] ?? x['teacher_name'] ?? x['class_name'] ?? x['subject_name'] ?? x['action'] ?? x['username'] ?? '-'}';

  String _subOf(Map<String, dynamic> x) {
    const skip = {
      'id',
      'name',
      'title',
      'student_name',
      'teacher_name',
      'class_name',
      'subject_name',
      'action',
      'username',
      'photo_url',
      'password',
      'password_hash'
    };
    final parts = <String>[];
    for (final e in x.entries) {
      if (skip.contains(e.key) || e.value == null || '${e.value}'.isEmpty) {
        continue;
      }
      if (e.value is Map || e.value is List) continue;
      parts.add('${e.key}: ${e.value}');
      if (parts.length >= 4) break;
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar(widget.title),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            if (items.isEmpty)
              _card(Text('Belum ada data ${widget.title} dari server.',
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final raw in items.map(_m)) ...[
                _card(Row(children: [
                  Icon(widget.icon, size: 19, color: AppColors.emeraldMain),
                  const SizedBox(width: 9),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(_titleOf(raw),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w900)),
                        if (_subOf(raw).isNotEmpty)
                          Text(_subOf(raw),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppColors.textSecondary)),
                      ])),
                ])),
                const SizedBox(height: 8),
              ],
          ],
        )),
      ),
    );
  }
}

class AdminSystemScreen extends StatefulWidget {
  const AdminSystemScreen({super.key});
  @override
  State<AdminSystemScreen> createState() => _AdminSystemState();
}

class _AdminSystemState extends _LoadState<AdminSystemScreen> {
  Map<String, dynamic> data = {};
  @override
  Future<void> load() => run(() async {
        data = await ApiClient.instance.getAdminSystem();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Status Sistem'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            if (data.isEmpty)
              _card(const Text('Status sistem belum tersedia dari server.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              _card(Column(children: [
                for (final e in data.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              flex: 2,
                              child: Text(e.key,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary))),
                          Expanded(
                              flex: 3,
                              child: Text('${e.value ?? '-'}',
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800))),
                        ]),
                  ),
              ])),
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
      // Diangkat di atas menu bawah lengkung shell (extendBody).
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 104),
        child: FloatingActionButton.extended(
          backgroundColor: AppColors.emeraldMain,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Tambah Akun',
              style: TextStyle(fontWeight: FontWeight.w800)),
          onPressed: () async {
            final ok = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const AdminUserFormScreen()));
            if (ok == true) load();
          },
        ),
      ),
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
                        AppResponsive.pagePadding(context).copyWith(bottom: 96),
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
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert_rounded),
                            onSelected: (action) async {
                              if (action == 'edit') {
                                final ok = await Navigator.of(context)
                                    .push<bool>(MaterialPageRoute(
                                        builder: (_) =>
                                            AdminUserFormScreen(existing: u)));
                                if (ok == true) load();
                                return;
                              }
                              try {
                                await ApiClient.instance
                                    .adminUserAction(u['id'], action);
                                snack('Berhasil: $action');
                                await load();
                              } catch (e) {
                                snack('$e');
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                  value: 'edit', child: Text('Edit Akun')),
                              if (u['is_active'] == false)
                                const PopupMenuItem(
                                    value: 'activate', child: Text('Aktifkan')),
                              if (u['is_active'] != false)
                                const PopupMenuItem(
                                    value: 'deactivate',
                                    child: Text('Nonaktifkan')),
                              const PopupMenuItem(
                                  value: 'reset-password',
                                  child: Text('Reset Kata Sandi')),
                            ],
                          ),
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

// ------------------------------------------------------------------
// Admin: form Tambah / Edit Akun
// ------------------------------------------------------------------

/// Form akun admin: Siswa, Guru, Wali Kelas, Kepala Sekolah, Admin.
/// POST /admin/users (baru) / PUT /admin/users/{id} (edit) — endpoint
/// ada 2026-12-18, jalur positif belum teruji (akun admin contoh
/// belum ada); error server ditampilkan apa adanya.
class AdminUserFormScreen extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const AdminUserFormScreen({super.key, this.existing});
  @override
  State<AdminUserFormScreen> createState() => _AdminUserFormState();
}

class _AdminUserFormState extends State<AdminUserFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _nis = TextEditingController();
  final _teacherCode = TextEditingController();
  final _nuptk = TextEditingController();
  final _classIdManual = TextEditingController();

  // siswa | guru | wali_kelas | kepala_sekolah | admin
  String _roleChoice = 'siswa';
  bool _showPass = false;
  bool _showConfirm = false;
  bool _saving = false;
  String? _serverError;
  List<Map<String, dynamic>> _classes = [];
  bool _classesLoading = true;
  String? _classId; // kelas siswa / kelas wali
  String? _className;

  bool get _editing => widget.existing != null;
  bool get _isStudent => _roleChoice == 'siswa';
  bool get _isTeacher =>
      _roleChoice == 'guru' ||
      _roleChoice == 'wali_kelas' ||
      _roleChoice == 'kepala_sekolah';
  bool get _needsClass => _isStudent || _roleChoice == 'wali_kelas';
  bool get _isParent => _roleChoice == 'orang_tua';
  // Anak terhubung untuk akun orang tua (1+ siswa).
  List<Map<String, dynamic>> _students = [];
  bool _studentsLoading = false;
  final Set<String> _childIds = {};

  static const _roles = [
    ('siswa', 'Siswa', Icons.school_rounded),
    ('guru', 'Guru', Icons.badge_rounded),
    ('wali_kelas', 'Wali Kelas', Icons.groups_rounded),
    ('kepala_sekolah', 'Kepala Sekolah', Icons.workspace_premium_rounded),
    ('admin', 'Admin', Icons.admin_panel_settings_rounded),
    ('orang_tua', 'Orang Tua', Icons.family_restroom_rounded),
  ];

  String get _roleLabel =>
      _roles.firstWhere((r) => r.$1 == _roleChoice, orElse: () => _roles[0]).$2;

  @override
  void initState() {
    super.initState();
    final u = widget.existing;
    if (u != null) {
      _name.text = '${u['name'] ?? ''}';
      _username.text = '${u['username'] ?? ''}';
      _email.text = '${u['email'] ?? ''}';
      _phone.text = '${u['phone'] ?? u['phone_number'] ?? ''}';
      _nis.text = '${u['nis'] ?? ''}';
      _teacherCode.text = '${u['teacher_code'] ?? u['kode_guru'] ?? ''}';
      _nuptk.text = '${u['nuptk'] ?? ''}';
      final role = '${u['role'] ?? ''}'.toLowerCase();
      final school = '${u['school_role'] ?? ''}'.toLowerCase();
      if (role == 'orang_tua' || role == 'wali_murid' || role == 'parent') {
        _roleChoice = 'orang_tua';
        final kids = u['children'] ?? u['child_ids'] ?? u['student_ids'];
        if (kids is List) {
          for (final k in kids) {
            _childIds.add('${k is Map ? (k['id'] ?? k['student_id']) : k}');
          }
        }
      } else if (role == 'siswa' || role == 'admin') {
        _roleChoice = role;
      } else if (school == 'wali_kelas' || school == 'kepala_sekolah') {
        _roleChoice = school;
      } else {
        _roleChoice = 'guru';
      }
      final cid = u['class_id'] ?? u['homeroom_class_id'];
      if (cid != null && '$cid'.isNotEmpty && '$cid' != 'null') {
        _classId = '$cid';
        _classIdManual.text = '$cid';
      }
      _className = (u['class_name'] ?? u['homeroom_class_name'])?.toString();
    }
    _loadClasses();
    _loadStudents();
  }

  Future<void> _loadClasses() async {
    try {
      final list = await ApiClient.instance.getAdminList('/admin/classes');
      if (!mounted) return;
      setState(() {
        _classes = list.map(_m).where((c) => c['id'] != null).toList();
        _classesLoading = false;
        // Samakan pilihan awal edit dengan daftar kelas asli.
        if (_classId != null &&
            !_classes.any((c) => '${c['id']}' == _classId)) {
          _classId = null;
        }
      });
    } catch (_) {
      // Daftar kelas gagal dimuat: form tetap bisa dipakai dengan
      // isian ID kelas manual, error kirim tampil apa adanya.
      if (mounted) setState(() => _classesLoading = false);
    }
  }

  Future<void> _loadStudents() async {
    setState(() => _studentsLoading = true);
    try {
      final list = await ApiClient.instance.getAdminList('/admin/students');
      if (!mounted) return;
      setState(() {
        _students = list.map(_m).where((e) => e['id'] != null).toList();
        _studentsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _studentsLoading = false);
    }
  }

  Widget _childPicker() {
    if (_studentsLoading) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Row(children: [
          SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 10),
          Expanded(child: Text('Memuat daftar siswa…')),
        ]),
      );
    }
    if (_students.isEmpty) {
      return _bannerText(
          'Daftar siswa belum termuat dari server. Akun orang tua tetap bisa dibuat, anak dihubungkan admin sesudahnya lewat Edit Akun.');
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Pilih Anak Terhubung (${_childIds.length} dipilih)',
            style:
                const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(maxHeight: 240),
          decoration: BoxDecoration(
              border: Border.all(color: AppColors.borderLight),
              borderRadius: BorderRadius.circular(14)),
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _students.length,
            itemBuilder: (_, i) {
              final st = _students[i];
              final id = '${st['id']}';
              return CheckboxListTile(
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: _childIds.contains(id),
                title: Text('${st['name'] ?? st['nama'] ?? 'Siswa'}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                    'NIS ${st['nis'] ?? '-'} • ${st['class_name'] ?? st['kelas'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _childIds.add(id);
                  } else {
                    _childIds.remove(id);
                  }
                }),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _bannerText(String text) => Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.all(11),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.goldMain)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline_rounded,
              color: AppColors.goldDark, size: 19),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 11.5, height: 1.3, color: AppColors.goldDark))),
        ]),
      );

  @override
  void dispose() {
    for (final c in [
      _name,
      _username,
      _password,
      _confirm,
      _email,
      _phone,
      _nis,
      _teacherCode,
      _nuptk,
      _classIdManual,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v, String label) =>
      (v ?? '').trim().isEmpty ? '$label wajib diisi' : null;

  Map<String, dynamic> _payload() {
    final classId = _classes.isNotEmpty
        ? (int.tryParse(_classId ?? '') ?? _classId)
        : (int.tryParse(_classIdManual.text.trim()) ??
            (_classIdManual.text.trim().isEmpty
                ? null
                : _classIdManual.text.trim()));
    return {
      'name': _name.text.trim(),
      'username': _username.text.trim(),
      if (_password.text.isNotEmpty) 'password': _password.text,
      if (_password.text.isNotEmpty) 'password_confirmation': _confirm.text,
      'role': _isStudent
          ? 'siswa'
          : _roleChoice == 'admin'
              ? 'admin'
              : _isParent
                  ? 'orang_tua'
                  : 'guru',
      if (_isParent)
        'child_ids': _childIds.map((e) => int.tryParse(e) ?? e).toList(),
      if (_isTeacher) 'school_role': _roleChoice,
      'email': _email.text.trim(),
      'phone': _phone.text.trim(),
      if (_isStudent) 'nis': _nis.text.trim(),
      if (_isStudent) 'class_id': classId,
      if (_isTeacher) 'teacher_code': _teacherCode.text.trim(),
      if (_isTeacher) 'nuptk': _nuptk.text.trim(),
      if (_roleChoice == 'wali_kelas') 'is_homeroom': true,
      if (_roleChoice == 'wali_kelas') 'homeroom_class_id': classId,
      if (_roleChoice == 'wali_kelas') 'class_id': classId,
    };
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_isParent && _students.isNotEmpty && _childIds.isEmpty) {
      setState(() => _serverError =
          'Pilih minimal satu anak yang terhubung ke akun orang tua ini.');
      return;
    }
    if (_needsClass &&
        _classes.isNotEmpty &&
        (_classId == null || _classId!.isEmpty)) {
      setState(() => _serverError =
          _isStudent ? 'Pilih kelas siswa dulu.' : 'Pilih kelas wali dulu.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(children: [
          const Icon(Icons.person_add_alt_1_rounded,
              color: AppColors.emeraldMain),
          const SizedBox(width: 8),
          Expanded(
              child: Text(_editing ? 'Simpan Perubahan?' : 'Buat Akun Ini?',
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        content: Text(
            '${_name.text.trim()} (@${_username.text.trim()}) sebagai $_roleLabel'
            '${_needsClass && (_className ?? '').isNotEmpty ? ' — $_className' : ''}'
            '${_isParent ? ' — ${_childIds.length} anak terhubung' : ''}.'
            '${_editing && _password.text.isEmpty ? '\nKata sandi tidak diubah.' : ''}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(_editing ? 'Simpan' : 'Buat Akun')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _saving = true;
      _serverError = null;
    });
    try {
      if (_editing) {
        await ApiClient.instance
            .updateAdminUser(widget.existing!['id'], _payload());
      } else {
        await ApiClient.instance.createAdminUser(_payload());
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_editing
              ? 'Akun ${_name.text.trim()} berhasil diubah'
              : 'Akun ${_name.text.trim()} ($_roleLabel) berhasil dibuat')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _serverError = '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(
    TextEditingController c,
    String label, {
    String? hint,
    IconData? icon,
    TextInputType? keyboard,
    bool obscure = false,
    bool show = false,
    VoidCallback? onToggleShow,
    String? Function(String?)? validator,
    bool enabled = true,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          controller: c,
          enabled: enabled,
          obscureText: obscure && !show,
          keyboardType: keyboard,
          textInputAction: TextInputAction.next,
          decoration: _dec(label, hint: hint).copyWith(
            prefixIcon: icon == null ? null : Icon(icon, size: 19),
            suffixIcon: onToggleShow == null
                ? null
                : IconButton(
                    tooltip: show ? 'Sembunyikan' : 'Lihat',
                    onPressed: onToggleShow,
                    icon: Icon(
                        show
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        size: 20)),
          ),
          validator: validator,
        ),
      );

  Widget _classPicker() {
    if (_classesLoading) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: Row(children: [
          SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 10),
          Expanded(child: Text('Memuat daftar kelas…')),
        ]),
      );
    }
    if (_classes.isEmpty) {
      return _field(
          _classIdManual, _isStudent ? 'ID Kelas Siswa' : 'ID Kelas Wali',
          hint: 'Daftar kelas belum termuat, isi ID kelas',
          icon: Icons.meeting_room_rounded,
          keyboard: TextInputType.number,
          validator: (v) => _required(v, 'Kelas'));
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButtonFormField<String>(
        value: _classId,
        isExpanded: true,
        decoration: _dec(_isStudent ? 'Kelas Siswa' : 'Kelas Wali').copyWith(
            prefixIcon: const Icon(Icons.meeting_room_rounded, size: 19)),
        items: [
          for (final c in _classes)
            DropdownMenuItem(
              value: '${c['id']}',
              child: Text(
                  '${c['name'] ?? c['class_name'] ?? 'Kelas ${c['id']}'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => setState(() {
          _classId = v;
          final hit = _classes.where((c) => '${c['id']}' == v);
          _className = hit.isEmpty
              ? null
              : '${hit.first['name'] ?? hit.first['class_name'] ?? ''}';
        }),
        validator: (v) =>
            (v == null || v.isEmpty) ? 'Kelas wajib dipilih' : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar(_editing ? 'Edit Akun' : 'Tambah Akun'),
      body: ResponsiveContent(
        child: Form(
          key: _form,
          child: ListView(
            padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
            children: [
              _card(Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [
                        AppColors.emeraldMain,
                        AppColors.emeraldDeep
                      ]),
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.person_add_alt_1_rounded,
                      color: Colors.white, size: 23),
                ),
                const SizedBox(width: 11),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(_editing ? 'Edit Akun Pengguna' : 'Akun Baru',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w900)),
                      const Text(
                          'Pilih peran, isi data, lalu konfirmasi sebelum dikirim ke server.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textSecondary,
                              height: 1.25)),
                    ])),
              ])),
              _section('Peran Akun', Icons.switch_account_rounded),
              Wrap(spacing: 7, runSpacing: 7, children: [
                for (final r in _roles)
                  ChoiceChip(
                    avatar: Icon(r.$3,
                        size: 16,
                        color: _roleChoice == r.$1
                            ? Colors.white
                            : AppColors.emeraldMain),
                    label: Text(r.$2),
                    selected: _roleChoice == r.$1,
                    selectedColor: AppColors.emeraldMain,
                    labelStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _roleChoice == r.$1
                            ? Colors.white
                            : AppColors.textPrimary),
                    onSelected: (_) => setState(() {
                      _roleChoice = r.$1;
                      _serverError = null;
                    }),
                  ),
              ]),
              _section('Data Akun', Icons.badge_rounded),
              _field(_name, 'Nama Lengkap',
                  icon: Icons.person_rounded,
                  validator: (v) => _required(v, 'Nama')),
              _field(_username, 'Username',
                  hint: 'Tanpa spasi, contoh: budi123',
                  icon: Icons.alternate_email_rounded, validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return 'Username wajib diisi';
                if (t.contains(' ')) return 'Username tidak boleh ada spasi';
                if (t.length < 3) return 'Username minimal 3 huruf';
                return null;
              }),
              _field(
                  _password,
                  _editing
                      ? 'Kata Sandi Baru (kosongkan bila tetap)'
                      : 'Kata Sandi',
                  icon: Icons.lock_rounded,
                  obscure: true,
                  show: _showPass,
                  onToggleShow: () => setState(() => _showPass = !_showPass),
                  validator: (v) {
                    final t = v ?? '';
                    if (!_editing && t.isEmpty) {
                      return 'Kata sandi wajib diisi';
                    }
                    if (t.isNotEmpty && t.length < 6) {
                      return 'Kata sandi minimal 6 huruf';
                    }
                    return null;
                  }),
              _field(_confirm, 'Ulangi Kata Sandi',
                  icon: Icons.lock_outline_rounded,
                  obscure: true,
                  show: _showConfirm,
                  onToggleShow: () =>
                      setState(() => _showConfirm = !_showConfirm),
                  validator: (v) {
                    if (_password.text.isEmpty) return null;
                    if ((v ?? '') != _password.text) {
                      return 'Ulangi kata sandi tidak sama';
                    }
                    return null;
                  }),
              _field(_email, 'Email (boleh kosong)',
                  icon: Icons.mail_rounded,
                  keyboard: TextInputType.emailAddress, validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return null;
                if (!t.contains('@') || !t.contains('.')) {
                  return 'Format email belum benar';
                }
                return null;
              }),
              _field(
                  _phone,
                  _isParent
                      ? 'No. HP / WhatsApp (wajib)'
                      : 'No. HP / WhatsApp (boleh kosong)',
                  icon: Icons.phone_rounded,
                  keyboard: TextInputType.phone, validator: (v) {
                final t = (v ?? '').trim().replaceAll(RegExp(r'[\s-]'), '');
                if (t.isEmpty) {
                  return _isParent ? 'No. HP orang tua wajib diisi' : null;
                }
                if (!RegExp(r'^\+?\d{9,15}$').hasMatch(t)) {
                  return 'No. HP 9–15 digit';
                }
                return null;
              }),
              if (_isStudent) ...[
                _section('Data Siswa', Icons.school_rounded),
                _field(_nis, 'NIS',
                    icon: Icons.numbers_rounded,
                    keyboard: TextInputType.number,
                    validator: (v) => _required(v, 'NIS')),
                _classPicker(),
              ],
              if (_isTeacher) ...[
                _section('Data Guru', Icons.co_present_rounded),
                _field(_teacherCode, 'Kode Guru (boleh kosong)',
                    icon: Icons.badge_rounded),
                _field(_nuptk, 'NUPTK (boleh kosong)',
                    icon: Icons.numbers_rounded,
                    keyboard: TextInputType.number),
                if (_roleChoice == 'wali_kelas') _classPicker(),
              ],
              if (_isParent) ...[
                _section('Anak Terhubung', Icons.family_restroom_rounded),
                _bannerText(
                    'Orang tua hanya bisa melihat data anak yang dipilih di sini. No. HP/WhatsApp di atas wajib diisi agar bisa dihubungi wali kelas.'),
                _childPicker(),
              ],
              if (_serverError != null) ...[
                const SizedBox(height: 4),
                Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFCA5A5))),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: Color(0xFFDC2626), size: 19),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(_serverError!,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    height: 1.3,
                                    color: Color(0xFF991B1B)))),
                      ]),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emeraldMain,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Icon(_editing
                          ? Icons.save_rounded
                          : Icons.person_add_alt_1_rounded),
                  label: Text(
                      _saving
                          ? 'Mengirim…'
                          : _editing
                              ? 'Simpan Perubahan'
                              : 'Buat Akun $_roleLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 13)),
                ),
              ),
            ],
          ),
        ),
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
                          if (r['resolved_at'] == null &&
                              r['is_resolved'] != true)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                  onPressed: () async {
                                    try {
                                      await ApiClient.instance
                                          .resolveAdminCrashReport(r['id']);
                                      snack('Log ditandai sudah ditangani');
                                      await load();
                                    } catch (e) {
                                      snack('$e');
                                    }
                                  },
                                  icon: const Icon(Icons.check_circle_rounded,
                                      size: 15),
                                  label: const Text('Tandai Ditangani')),
                            ),
                        ])),
                  );
                },
              )),
      ),
    );
  }
}
