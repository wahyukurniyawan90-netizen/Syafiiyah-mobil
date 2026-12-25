import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/phone_number.dart';
import '../core/reminder_service.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';
import 'api_features_screen.dart';
import 'homeroom_parent_contacts_screen.dart';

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

/// Angka nullable: hilang/tidak terbaca = null (tampil '-'),
/// bukan 0 yang mengarang data.
num? _numOrNull(dynamic v) =>
    v is num ? v : num.tryParse('${v ?? ''}'.replaceAll(',', '.'));

/// Penyebut kehadiran guru = guru TERJADWAL mengajar hari itu
/// (Sandi 2026-12-25: tidak semua guru tiap hari ke sekolah).
/// Field server dicari berurutan; belum ada = null, jangan
/// mengarang dari total semua guru.
int? _scheduledTeacherTotal(Map<String, dynamic> att) {
  for (final k in const [
    'scheduled_total',
    'total_terjadwal',
    'terjadwal',
    'scheduled',
    'guru_terjadwal',
    'scheduled_teachers',
    'total_scheduled',
  ]) {
    final v = _numOrNull(att[k]);
    if (v != null) return v.round();
  }
  return null;
}

/// Keterangan kehadiran guru terjadwal hari ini. Bila server
/// belum mengirim penyebut terjadwal, jujur menunggu data itu
/// dan tidak menampilkan "belum" dari semua guru.
String _guruTerjadwalSubtitle(Map<String, dynamic> attT) {
  if (attT.isEmpty) return 'Belum termuat dari server.';
  final hadir = _numOrNull(attT['hadir'] ?? attT['present']);
  final terjadwal = _scheduledTeacherTotal(attT);
  if (terjadwal == null) {
    return 'Hadir ${hadir?.round() ?? '-'} \u2022 menunggu data terjadwal '
        'server; guru tidak terjadwal tidak dihitung belum/alpa.';
  }
  final tercatat = (hadir ?? 0) +
      (_numOrNull(attT['izin'] ?? attT['permit']) ?? 0) +
      (_numOrNull(attT['sakit'] ?? attT['sick']) ?? 0) +
      (_numOrNull(attT['alpa'] ?? attT['absent']) ?? 0);
  var belum = _numOrNull(attT['belum']) ?? (terjadwal - tercatat);
  if (belum < 0) belum = 0;
  return 'Hadir ${hadir?.round() ?? '-'} dari $terjadwal guru terjadwal '
      '\u2022 belum ${belum.round()} \u2022 guru tidak terjadwal tidak dihitung';
}

/// Truthy server yang konsisten: true / 1 / '1' / 'true'.
bool _truthy(dynamic v) =>
    v == true ||
    v == 1 ||
    '${v ?? ''}'.trim().toLowerCase() == '1' ||
    '${v ?? ''}'.trim().toLowerCase() == 'true';

/// Aktif konsisten: false / 0 / '0' / 'false' = nonaktif.
bool _isActiveUser(Map<String, dynamic> u) {
  final v = u['is_active'] ?? u['active'];
  if (v == null) return true;
  if (v == false || v == 0) return false;
  final s = '$v'.trim().toLowerCase();
  return s != '0' && s != 'false' && s != 'nonaktif' && s != 'inactive';
}

/// Teks field datar atau bersarang 1 level (class.name,
/// user.name, parent.phone, student.name, teacher.name...).
String _field(Map<String, dynamic> x, List<String> keys) {
  for (final k in keys) {
    final v = stripHtmlInline(x[k]);
    if (v.isNotEmpty) return v;
  }
  for (final nest in const [
    'student',
    'user',
    'teacher',
    'class',
    'school_class',
    'parent',
    'guardian',
    'subject',
  ]) {
    final m = x[nest];
    if (m is Map) {
      for (final k in keys) {
        final v = stripHtmlInline(m[k]);
        if (v.isNotEmpty) return v;
      }
    }
  }
  return '';
}

String _personName(Map<String, dynamic> x, [String fallback = '-']) {
  final v = _field(x, ['student_name', 'teacher_name', 'name', 'full_name']);
  return v.isEmpty ? fallback : v;
}

String _classNameOf(Map<String, dynamic> x) {
  final c = x['class'] ?? x['school_class'] ?? x['kelas'];
  if (c is Map) {
    final n = _field(_m(c), ['name', 'class_name']);
    if (n.isNotEmpty) return n;
  }
  return _field(x, ['class_name', 'kelas']);
}

/// Nomor WA/telepon orang tua: utama -> cadangan -> wali,
/// termasuk bersarang parent/guardian; hanya yang valid
/// (PhoneNumber.normalize) yang dikembalikan.
String _parentPhoneOf(Map<String, dynamic> x) {
  final candidates = <dynamic>[
    x['parent_phone'],
    x['phone_parent'],
    x['father_phone'],
    x['mother_phone'],
    x['guardian_phone'],
    if (x['parent'] is Map) _m(x['parent'])['phone'],
    if (x['parent'] is Map) _m(x['parent'])['phone_number'],
    if (x['guardian'] is Map) _m(x['guardian'])['phone'],
    if (x['guardian'] is Map) _m(x['guardian'])['phone_number'],
  ];
  for (final c in candidates) {
    final n = PhoneNumber.normalize('${c ?? ''}');
    if (n != null) return n;
  }
  return '';
}

/// Ada nomor mentah tapi tidak valid (untuk pesan jujur).
bool _hasRawParentPhone(Map<String, dynamic> x) =>
    _field(x, ['parent_phone', 'guardian_phone', 'phone']).isNotEmpty;

String _fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Kartu isi menu premium bersama (bukan putih polos berulang):
/// gradasi hijau-krem, aksen emas, adaptif terang/gelap.
Widget _card(Widget child) => PremiumCard(
      padding: const EdgeInsets.all(11),
      radius: 20,
      child: child,
    );

Widget _chip(String label, Color fg, Color bg) => Builder(
      builder: (context) {
        final dark = context.premium.dark;
        final tone = dark ? Color.lerp(fg, Colors.white, 0.42)! : fg;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              bg.withValues(alpha: dark ? 0.30 : 0.85),
              AppColors.goldMain.withValues(alpha: dark ? 0.14 : 0.10),
            ]),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: tone.withValues(alpha: 0.55)),
          ),
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: AppSizes.fontSmall, fontWeight: FontWeight.w900, color: tone)),
        );
      },
    );

Widget _section(String title, IconData icon) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: PremiumSectionTitle(icon: icon, title: title),
    );

Widget _kpi(String value, String label, IconData icon, Color fg, Color bg) =>
    Expanded(
      child: PremiumKpiTile(icon: icon, value: value, label: label, color: fg),
    );

Widget _barRow(String label, int value, int total, String right,
        {Color color = AppColors.emeraldMain}) =>
    Builder(
      builder: (context) {
        final pal = context.premium;
        return Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(children: [
            SizedBox(
                width: 62,
                child: Text(label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption,
                        fontWeight: FontWeight.w900,
                        color: pal.onSurface))),
            const SizedBox(width: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: total == 0 ? 0 : (value / total).clamp(0.0, 1.0),
                  minHeight: 10,
                  backgroundColor: pal.softGreen,
                  valueColor: AlwaysStoppedAnimation(
                      pal.dark ? Color.lerp(color, Colors.white, 0.25)! : color),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontCaption,
                      fontWeight: FontWeight.w900,
                      color: pal.dark
                          ? Color.lerp(color, Colors.white, 0.4)
                          : color)),
            ),
          ]),
        );
      },
    );

/// Ubin aksi premium lembut (pengganti tombol outlined polos
/// berulang di Kelas Saya): ikon lembut berwarna, label utuh
/// boleh 2-3 baris (tidak dipotong), sentuh >=48dp, adaptif
/// terang/gelap. prominent = gradasi hijau utama.
Widget _actionTile({
  required IconData icon,
  required String label,
  String? subtitle,
  required Color color,
  required VoidCallback? onTap,
  bool prominent = false,
}) =>
    Builder(builder: (context) {
      final pal = context.premium;
      final enabled = onTap != null;
      return Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: Opacity(
          opacity: enabled ? 1 : 0.55,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                constraints: const BoxConstraints(minHeight: 62),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: prominent
                        ? const [
                            AppColors.emeraldDeep,
                            AppColors.emeraldLight
                          ]
                        : [
                            color.withValues(alpha: pal.dark ? 0.30 : 0.13),
                            AppColors.goldMain
                                .withValues(alpha: pal.dark ? 0.12 : 0.07),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: prominent
                          ? AppColors.goldLight.withValues(alpha: 0.8)
                          : color.withValues(alpha: pal.dark ? 0.55 : 0.38),
                      width: 0.9),
                  boxShadow: [
                    BoxShadow(
                        color: (prominent ? AppColors.emeraldDeep : color)
                            .withValues(alpha: pal.dark ? 0.25 : 0.10),
                        blurRadius: 14,
                        spreadRadius: -4,
                        offset: const Offset(0, 6)),
                  ],
                ),
                child: Row(children: [
                  if (prominent)
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.goldMain.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.7)),
                      ),
                      child: Icon(icon, size: 19, color: AppColors.goldLight),
                    )
                  else
                    PremiumSoftIcon(icon: icon, color: color, size: 38),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(label,
                              maxLines: 3,
                              style: TextStyle(
                                  fontSize: AppSizes.fontCardTitle,
                                  height: 1.25,
                                  fontWeight: FontWeight.w900,
                                  color: prominent
                                      ? Colors.white
                                      : pal.onSurface)),
                          if (subtitle != null && subtitle.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: AppSizes.fontCaption,
                                    height: 1.3,
                                    color: prominent
                                        ? const Color(0xFFD1FAE5)
                                        : pal.muted)),
                          ],
                        ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
    });

/// Chip aksi ringkas premium (pengganti 3 tombol polos berulang
/// di kartu siswa + chip mentah di sheet): pil tint lembut,
/// label utuh, sentuh >=48dp, adaptif gelap.
Widget _actionChip({
  required IconData icon,
  required String label,
  required Color color,
  required VoidCallback? onTap,
}) =>
    Builder(builder: (context) {
      final pal = context.premium;
      final enabled = onTap != null;
      final fg = pal.dark ? Color.lerp(color, Colors.white, 0.42)! : color;
      return Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(99),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    color.withValues(alpha: pal.dark ? 0.30 : 0.13),
                    AppColors.goldMain
                        .withValues(alpha: pal.dark ? 0.12 : 0.08),
                  ]),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: color.withValues(alpha: pal.dark ? 0.6 : 0.42)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(label,
                        maxLines: 2,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            height: 1.2,
                            fontWeight: FontWeight.w900,
                            color: fg)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
    });

/// Legenda grafik: titik warna + label status.
Widget _legendItem(String label, Color color) => Builder(
      builder: (context) {
        final pal = context.premium;
        return Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: pal.dark ? Color.lerp(color, Colors.white, 0.2) : color,
              shape: BoxShape.circle,
              border: Border.all(
                  color: color.withValues(alpha: 0.55), width: 0.8),
            ),
          ),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  fontSize: AppSizes.fontCaption,
                  fontWeight: FontWeight.w800,
                  color: pal.onSurface)),
        ]);
      },
    );

/// Loading berlabel dalam kartu premium (PremiumLoading bersama
/// belum ada): spinner + keterangan jujur, bukan spinner telanjang.
Widget _loadingCard(String label) => Builder(
      builder: (context) {
        final pal = context.premium;
        return PremiumCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                  strokeWidth: 3, color: AppColors.emeraldMain),
            ),
            const SizedBox(height: 12),
            Text(label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                    fontSize: AppSizes.fontCardTitle,
                    fontWeight: FontWeight.w900,
                    color: pal.onSurface)),
            const SizedBox(height: 3),
            Text('Sebentar, data asli sedang diambil dari server.',
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    height: 1.35,
                    color: pal.muted)),
          ]),
        );
      },
    );

abstract class _LoadState<T extends StatefulWidget> extends State<T> {
  bool loading = true;
  bool _loadedOnce = false;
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
      _loadedOnce = true;
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget body(Widget child) {
    if (loading && !_loadedOnce) {
      return PremiumPageBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: _loadingCard('Memuat data…'),
          ),
        ),
      );
    }
    if (error != null && !_loadedOnce) {
      return PremiumPageBackground(
        child: RefreshIndicator(
          onRefresh: load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context).copyWith(top: 72),
            children: [
              PremiumEmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Belum bisa dimuat',
                message: error,
                color: AppColors.goldDark,
                actionLabel: 'Muat Ulang',
                actionIcon: Icons.refresh_rounded,
                onAction: load,
              ),
            ],
          ),
        ),
      );
    }
    final pal = context.premium;
    return PremiumPageBackground(
      child: RefreshIndicator(
        onRefresh: load,
        child: error == null
            ? child
            : Column(children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        pal.softGold,
                        AppColors.goldMain
                            .withValues(alpha: pal.dark ? 0.16 : 0.10),
                      ]),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.goldMain
                              .withValues(alpha: pal.dark ? 0.6 : 0.45))),
                  child: Row(children: [
                    const PremiumSoftIcon(
                        icon: Icons.cloud_off_rounded,
                        color: AppColors.goldDark,
                        size: 34),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                          'Pembaruan gagal, data terakhir tetap ditampilkan. Tarik ke bawah untuk coba lagi.',
                          style: TextStyle(
                              fontSize: AppSizes.fontBody,
                              height: 1.35,
                              color: pal.onSurface)),
                    ),
                  ]),
                ),
                Expanded(child: child),
              ]),
      ),
    );
  }

  void snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

PreferredSizeWidget _appBar(String title) => premiumAppBar(title: title);

InputDecoration _dec(String label,
        {String? hint, IconData icon = Icons.edit_note_rounded}) =>
    premiumFieldDecoration(label: label, hint: hint, icon: icon);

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
        final af = _truthy(a['journal_filled']) ? 1 : 0;
        final bf = _truthy(b['journal_filled']) ? 1 : 0;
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
            if (summary.isEmpty) ...[
              const PremiumEmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Ringkasan belum termuat',
                message:
                    'Ringkasan pantau sekolah belum termuat dari server. Angka bertanda - belum tentu kosong; tarik ke bawah untuk memuat ulang.',
                color: AppColors.goldDark,
              ),
              const SizedBox(height: 8),
            ],
            Row(children: [
              _kpi(
                  '${summary['students_total'] ?? '-'}',
                  'Siswa',
                  Icons.groups_rounded,
                  AppColors.emeraldDeep,
                  AppColors.emeraldSoft),
              const SizedBox(width: 8),
              _kpi(
                  '${summary['teachers_total'] ?? '-'}',
                  'Guru',
                  Icons.badge_rounded,
                  const Color(0xFF2563EB),
                  const Color(0xFFEFF6FF)),
              const SizedBox(width: 8),
              _kpi(
                  '${summary['classes_total'] ?? '-'}',
                  'Kelas',
                  Icons.meeting_room_rounded,
                  AppColors.goldDark,
                  const Color(0xFFFFFBEB)),
              const SizedBox(width: 8),
              _kpi(
                  '${summary['permissions_pending'] ?? '-'}',
                  'Izin Menunggu',
                  Icons.event_busy_rounded,
                  const Color(0xFF0891B2),
                  const Color(0xFFECFEFF)),
            ]),
            const SizedBox(height: 8),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(children: [
                PremiumListRow(
                  icon: Icons.groups_rounded,
                  iconColor: AppColors.emeraldMain,
                  title: 'Kehadiran siswa',
                  subtitle: attS.isEmpty
                      ? 'Belum termuat dari server.'
                      : 'Hadir ${_n(attS['hadir'] ?? attS['present'])} • izin ${_n(attS['izin'] ?? attS['permit'])} • sakit ${_n(attS['sakit'] ?? attS['sick'])} • alpa ${_n(attS['alpa'] ?? attS['absent'])} • belum ${_n(attS['belum'])}',
                ),
                PremiumListRow(
                  icon: Icons.badge_rounded,
                  iconColor: const Color(0xFF2563EB),
                  title: 'Kehadiran guru terjadwal hari ini',
                  subtitle: _guruTerjadwalSubtitle(attT),
                ),
                PremiumListRow(
                  icon: Icons.edit_note_rounded,
                  iconColor: AppColors.goldDark,
                  title: 'Jurnal guru',
                  subtitle: jr.isEmpty
                      ? 'Belum termuat dari server.'
                      : '${_n(jr['filled'])} dari ${_n(jr['total_sessions'])} sesi terisi • ujian hari ini ${summary['exams_today'] ?? '-'} • pengumuman aktif ${summary['announcements_active'] ?? '-'}',
                ),
              ]),
            ),
            _section('Kehadiran per Kelas', Icons.fact_check_rounded),
            if (classes.isEmpty)
              PremiumEmptyState(
                icon: Icons.fact_check_rounded,
                title: error != null
                    ? 'Kehadiran kelas gagal dimuat'
                    : 'Belum ada kehadiran kelas',
                message: error != null
                    ? 'Tarik ke bawah untuk mencoba lagi.'
                    : 'Belum ada data kehadiran kelas hari ini.',
              )
            else
              _card(Column(children: [
                for (final raw in classes.map(_m))
                  _barRow(
                      _classNameOf(raw).isEmpty ? 'Kelas' : _classNameOf(raw),
                      _n(raw['hadir'] ?? raw['present']),
                      _n(raw['total']),
                      '${_n(raw['hadir'] ?? raw['present'])}/${_n(raw['total'])} hadir'),
              ])),
            _section('Jurnal Semua Guru Hari Ini', Icons.edit_note_rounded),
            if (sorted.isEmpty)
              PremiumEmptyState(
                icon: Icons.edit_note_rounded,
                title: error != null
                    ? 'Jurnal guru gagal dimuat'
                    : 'Tidak ada sesi mengajar',
                message: error != null
                    ? 'Tarik ke bawah untuk mencoba lagi.'
                    : 'Tidak ada sesi mengajar hari ini.',
              )
            else
              for (final j in sorted) ...[
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  radius: 20,
                  child: PremiumListRow(
                    leading: PersonAvatar(
                        name: _personName(j, 'Guru'),
                        photo: PersonAvatar.photoOf(j),
                        size: 40),
                    title: '${_field(j, [
                          'subject_name'
                        ]).isEmpty ? '-' : _field(j, [
                            'subject_name'
                          ])} • ${_classNameOf(j).isEmpty ? '-' : _classNameOf(j)}',
                    subtitle: [
                      '${_personName(j)} • ${j['start_time'] ?? ''}–${j['end_time'] ?? ''}',
                      if (stripHtml(j['journal_note'] ?? j['note']).isNotEmpty)
                        stripHtml(j['journal_note'] ?? j['note']),
                    ].join('\n'),
                    badge:
                        _truthy(j['journal_filled']) ? 'Terisi' : 'Belum diisi',
                    badgeColor: _truthy(j['journal_filled'])
                        ? AppColors.emeraldMain
                        : AppColors.goldDark,
                  ),
                ),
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
  bool _classesLoading = false;
  String? _classesError;

  @override
  void initState() {
    super.initState();
    if (widget.admin) _loadClasses();
  }

  Future<void> _loadClasses() async {
    setState(() {
      _classesLoading = true;
      _classesError = null;
    });
    try {
      final v = await ApiClient.instance.getAdminList('/admin/classes');
      if (!mounted) return;
      setState(() {
        _classes = v.map(_m).toList();
        _class = _classes.isNotEmpty ? _classes.first : null;
        _classesLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _classesError = '$e';
        _classesLoading = false;
      });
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
      builder: (_) => PremiumDialog(
        icon: Icons.campaign_rounded,
        title: _isBerita ? 'Terbitkan berita?' : 'Terbitkan pengumuman?',
        subtitle: '"${_title.text.trim()}" akan tampil untuk $target.',
        primaryLabel: 'Ya, Terbitkan',
        primaryIcon: Icons.send_rounded,
        onPrimary: () => Navigator.pop(context, true),
        child: const SizedBox.shrink(),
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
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
      body: PremiumPageBackground(
        child: ResponsiveContent(
          child: Form(
            key: _form,
            child: ListView(
              padding: AppResponsive.pagePadding(context),
              children: [
                PremiumSectionTitle(
                    icon: Icons.campaign_rounded,
                    title: _isBerita ? 'Berita Sekolah' : 'Pengumuman Sekolah',
                    subtitle: 'Isi, pilih sasaran, lalu terbitkan.'),
                const SizedBox(height: 12),
                if (widget.admin) ...[
                  PremiumDropdownField<String>(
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
                  PremiumDropdownField<String>(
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
                  if (_classesLoading)
                    const Row(children: [
                      SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 9),
                      Expanded(
                          child: Text('Memuat daftar kelas…',
                              style: TextStyle(fontSize: AppSizes.fontBody))),
                    ])
                  else if (_classesError != null)
                    _card(Row(children: [
                      const Icon(Icons.cloud_off_rounded,
                          size: 18, color: AppColors.goldDark),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Daftar kelas gagal dimuat, sasaran kelas belum bisa dipilih. $_classesError',
                          style: TextStyle(
                              fontSize: AppSizes.fontCaption, color: context.premium.muted),
                        ),
                      ),
                      TextButton(
                          onPressed: _loadClasses,
                          child: const Text('Coba Lagi')),
                    ]))
                  else if (_classes.isEmpty)
                    const PremiumEmptyState(
                      icon: Icons.groups_rounded,
                      title: 'Belum ada kelas dari server',
                      message:
                          'Kelas sasaran pengumuman tampil setelah data kelas termuat.',
                      color: AppColors.goldDark,
                    )
                  else
                    PremiumDropdownField<Map<String, dynamic>>(
                      isExpanded: true,
                      value: _class,
                      decoration: _dec('Kelas Sasaran'),
                      items: [
                        for (final c in _classes)
                          DropdownMenuItem(
                              value: c,
                              child: Text(
                                  '${c['name'] ?? c['class_name'] ?? '-'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                      ],
                      onChanged: (v) => setState(() => _class = v),
                    ),
                ],
                const SizedBox(height: 10),
                _card(Row(children: [
                  const PremiumSoftIcon(
                      icon: Icons.event_rounded,
                      color: AppColors.goldDark,
                      size: 36),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(
                          _expires == null
                              ? 'Tanpa tanggal kedaluwarsa'
                              : 'Berlaku sampai ${fmtDateId(_fmtDate(_expires!))}',
                          style: const TextStyle(
                              fontSize: AppSizes.fontBody, fontWeight: FontWeight.w800))),
                  TextButton(
                    onPressed: () async {
                      final d = await showPremiumDatePicker(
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
                PremiumPrimaryButton(
                  label:
                      _isBerita ? 'Terbitkan Berita' : 'Terbitkan Pengumuman',
                  icon: Icons.campaign_rounded,
                  loading: _saving,
                  onPressed: _saving ? null : _save,
                ),
                const SizedBox(height: 8),
                Text(
                    'Langsung tampil di dashboard & notifikasi aplikasi '
                    'sasaran. Server mengirim notifikasi dorong (FCM) '
                    'ke HP sasaran saat diterbitkan.',
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption, color: context.premium.muted)),
              ],
            ),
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

  Future<void> _open(Uri uri) async {
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok) snack('Tidak bisa membuka aplikasi tujuan');
  }

  dynamic _studentIdOf(Map<String, dynamic> x) =>
      x['student_id'] ?? x['id'] ?? _m(x['student'])['id'];

  Map<String, dynamic> _attOf(dynamic studentId) {
    for (final a in attendance.map(_m)) {
      if ('${a['student_id'] ?? a['id']}' == '$studentId') return a;
    }
    return {};
  }

  double? _pctValue(Map<String, dynamic> x) {
    for (final k in const [
      'attendance_percent',
      'attendance_percentage',
      'percent',
      'persentase',
      'hadir_percent',
    ]) {
      final v = _numOrNull(x[k]);
      if (v != null) return v.toDouble();
    }
    return null;
  }

  /// Persen kehadiran nullable: hilang = null (bukan 0%).
  /// Fallback: persen dari rekap attendance, lalu hitungan
  /// hadir/total rekap — dipakai SEMUA hitungan wali.
  double? _pct(Map<String, dynamic> x) {
    final direct = _pctValue(x);
    if (direct != null) return direct;
    final att = _attOf(_studentIdOf(x));
    final fromAtt = _pctValue(att);
    if (fromAtt != null) return fromAtt;
    final hadir = _numOrNull(att['hadir'] ?? att['present']);
    final total = _numOrNull(att['total']) ??
        ((hadir ?? 0) +
            (_numOrNull(att['izin'] ?? att['permit']) ?? 0) +
            (_numOrNull(att['sakit'] ?? att['sick']) ?? 0) +
            (_numOrNull(att['alpa'] ?? att['absent']) ?? 0));
    if (hadir != null && total > 0) return hadir / total * 100;
    return null;
  }

  String _pctText(Map<String, dynamic> x) {
    final p = _pct(x);
    return p == null ? '-' : '${p.toStringAsFixed(1)}%';
  }

  /// Ringkasan kelas teks dari data asli, untuk dibagikan/disalin
  /// wali kelas (mis. ke grup guru/kepala sekolah).
  String _summaryText() {
    final list = students.map(_m).toList();
    final pcts = list.map(_pct).whereType<double>().toList();
    final avg = pcts.isEmpty
        ? '-'
        : '${(pcts.reduce((a, b) => a + b) / pcts.length).toStringAsFixed(1)}%';
    final low = list.where((x) => (_pct(x) ?? 100) < 90).toList()
      ..sort((a, b) => (_pct(a) ?? 100).compareTo(_pct(b) ?? 100));
    final unknown = list.length - pcts.length;
    final contacts = list.where((x) => _parentPhoneOf(x).isNotEmpty).length;
    final b = StringBuffer()
      ..writeln('Ringkasan Wali Kelas ${cls['class_name'] ?? ''}')
      ..writeln('Siswa: ${list.length} • Rata-rata hadir: $avg')
      ..writeln(
          'Izin menunggu persetujuan: ${cls['permissions_pending'] ?? '-'}')
      ..writeln('Kontak orang tua terisi: $contacts dari ${list.length}');
    if (low.isEmpty && unknown == 0 && pcts.isNotEmpty) {
      b.writeln('Kehadiran semua siswa di atas 90%. Alhamdulillah.');
    } else if (low.isEmpty) {
      b.writeln(
          'Belum ada siswa di bawah 90% dari data yang termuat; persen $unknown siswa belum ada dari server.');
    } else {
      b.writeln('Perlu perhatian (hadir di bawah 90%):');
      for (final x in low) {
        b.writeln('- ${_personName(x)} (${_pctText(x)})');
      }
      if (unknown > 0) {
        b.writeln('Persen $unknown siswa belum ada dari server.');
      }
    }
    b.write('— Syafiiyah Mobile');
    return b.toString();
  }

  Future<void> _copyText(String text, String msg) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      snack(msg);
    } catch (e) {
      snack('Gagal menyalin: $e');
    }
  }

  Future<void> _shareSummary() async {
    try {
      await Share.share(_summaryText(),
          subject: 'Ringkasan Wali Kelas ${cls['class_name'] ?? ''}');
    } catch (e) {
      snack('Gagal membagikan ringkasan: $e');
    }
  }

  /// Template pesan WhatsApp untuk orang tua. Tombol kirim hanya
  /// aktif bila nomor orang tua ada di server; menyalin pesan
  /// selalu bisa agar wali kelas tetap terbantu.
  void _waTemplateSheet(Map<String, dynamic> s) {
    final name = _personName(s, 'Siswa');
    var parent = _field(s, ['parent_name']);
    if (parent.isEmpty) {
      parent = _field(s, ['father_name', 'mother_name', 'guardian_name']);
    }
    final greet = parent.isEmpty
        ? 'Assalamu’alaikum Bapak/Ibu,'
        : 'Assalamu’alaikum Bapak/Ibu $parent,';
    final pct = _pct(s);
    final templates = <String, String>{
      'Kehadiran': pct == null
          ? '$greet saya wali kelas ${cls['class_name'] ?? ''}. Saya ingin menyampaikan kabar kehadiran ananda $name semester ini. Mohon bantuan Bapak/Ibu agar ananda lebih rajin masuk. Terima kasih.'
          : '$greet saya wali kelas ${cls['class_name'] ?? ''}. Kehadiran ananda $name semester ini ${pct.toStringAsFixed(1)}%. Mohon bantuan Bapak/Ibu agar ananda lebih rajin masuk. Terima kasih.',
      'Izin / Sakit':
          '$greet saya wali kelas ${cls['class_name'] ?? ''}. Bagaimana kabar ananda $name? Semoga lekas sehat dan bisa kembali belajar. Mohon kabari bila ada kendala.',
      'Apresiasi':
          '$greet saya wali kelas ${cls['class_name'] ?? ''}. Alhamdulillah ananda $name menunjukkan perkembangan yang baik di sekolah. Mohon dukungan Bapak/Ibu di rumah agar terus semangat.',
      'Umum':
          '$greet saya wali kelas ${cls['class_name'] ?? ''} dari ananda $name. Ada hal yang ingin saya sampaikan terkait ananda di sekolah. Terima kasih.',
    };
    var selected = 'Kehadiran';
    final phone = _parentPhoneOf(s);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppSizes.sheetRadius))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumSheetHeader(
                    icon: Icons.chat_rounded,
                    title: 'Pesan WA Orang Tua',
                    subtitle:
                        '$name${(cls['class_name'] ?? '').toString().isEmpty ? '' : ' • ${cls['class_name']}'} — pilih template, lalu salin atau kirim.',
                  ),
                  const SizedBox(height: 12),
                  Wrap(spacing: 7, runSpacing: 7, children: [
                    for (final t in templates.keys)
                      PremiumFilterChip(
                        label: t,
                        selected: selected == t,
                        onTap: () => setSheet(() => selected = t),
                      ),
                  ]),
                  const SizedBox(height: 10),
                  _card(Text(templates[selected]!,
                      style: const TextStyle(fontSize: AppSizes.fontBody, height: 1.35))),
                  if (phone.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                        _hasRawParentPhone(s)
                            ? 'Nomor HP orang tua di server tidak valid, jadi tombol Kirim WA belum aktif. Pesan tetap bisa disalin.'
                            : 'Nomor HP orang tua belum terisi di server, jadi tombol Kirim WA belum aktif. Pesan tetap bisa disalin.',
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption, color: context.premium.muted)),
                  ],
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    _actionChip(
                      icon: Icons.copy_rounded,
                      label: 'Salin Pesan',
                      color: AppColors.goldDark,
                      onTap: () =>
                          _copyText(templates[selected]!, 'Pesan disalin'),
                    ),
                    _actionChip(
                      icon: Icons.chat_rounded,
                      label: 'Kirim WA',
                      color: AppColors.emeraldMain,
                      onTap: phone.isEmpty
                          ? null
                          : () => _open(Uri.parse(
                              'https://wa.me/$phone?text=${Uri.encodeComponent(templates[selected]!)}')),
                    ),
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
      id: 700000 + (_n(_studentIdOf(s)) % 90000),
      title: 'Tindak Lanjut Wali Kelas',
      body:
          'Hubungi orang tua ${_personName(s, 'siswa')} (${cls['class_name'] ?? ''})${_pct(s) == null ? '' : ', kehadiran ${_pctText(s)}'}.',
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
              studentId: _studentIdOf(s),
              studentName: _personName(s, 'Siswa'),
              initialNote: initialNote,
              initialType: initialType,
            )));
  }

  /// Detail siswa ringkas dari data asli + jalan pintas tindakan.
  void _studentDetailSheet(Map<String, dynamic> s) {
    final att = _attOf(_studentIdOf(s));
    final phone = _parentPhoneOf(s);
    Widget row(String label, String value) => Builder(
          builder: (ctx) {
            final pal = ctx.premium;
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    flex: 2,
                    child: Text(label,
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            color: pal.muted))),
                Expanded(
                    flex: 3,
                    child: Text(value,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            fontWeight: FontWeight.w800,
                            color: pal.onSurface))),
              ]),
            );
          },
        );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppSizes.sheetRadius))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header premium: gradasi hijau-emas + foto cincin
                // emas + lencana kehadiran, bukan baris polos.
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.emeraldDark,
                        AppColors.emeraldDeep,
                        AppColors.emeraldMain,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: AppColors.goldMain.withValues(alpha: 0.75)),
                  ),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppColors.goldLight, width: 1.6),
                      ),
                      child: PersonAvatar(
                          name: _personName(s),
                          photo: PersonAvatar.photoOf(s),
                          size: 44),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_personName(s),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: AppSizes.fontTitle,
                                    height: 1.2,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white)),
                            const SizedBox(height: 2),
                            Text(
                                'NIS ${s['nis'] ?? '-'} • ${cls['class_name'] ?? '-'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: AppSizes.fontCaption,
                                    color: Color(0xFFD1FAE5))),
                          ]),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.goldMain.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.8)),
                      ),
                      child: Text('Hadir ${_pctText(s)}',
                          maxLines: 1,
                          style: const TextStyle(
                              fontSize: AppSizes.fontBadge,
                              fontWeight: FontWeight.w900,
                              color: AppColors.goldLight)),
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
                _card(Column(children: [
                  row('NIS / Kelas',
                      '${s['nis'] ?? '-'} • ${cls['class_name'] ?? '-'}'),
                  row(
                      'Kehadiran',
                      _pct(s) == null
                          ? 'belum ada rekap dari server'
                          : '${_pctText(s)} semester ini'),
                  row('Hadir / Izin / Sakit / Alpa',
                      '${att['hadir'] ?? att['present'] ?? '-'} / ${att['izin'] ?? att['permit'] ?? '-'} / ${att['sakit'] ?? att['sick'] ?? '-'} / ${att['alpa'] ?? att['absent'] ?? '-'}'),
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
                  row(
                      'HP orang tua/wali',
                      phone.isEmpty
                          ? (_hasRawParentPhone(s)
                              ? 'tidak valid di server'
                              : 'belum terisi')
                          : PhoneNumber.format(phone)),
                ])),
                const SizedBox(height: 10),
                Text('Catatan cepat (tersimpan setelah tombol Simpan):',
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption, color: context.premium.muted)),
                const SizedBox(height: 7),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  _actionChip(
                      icon: Icons.fact_check_rounded,
                      label: 'Tindak lanjut kehadiran',
                      color: const Color(0xFFDC2626),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openNotes(s,
                            initialType: 'bimbingan',
                            initialNote: _pct(s) == null
                                ? 'Perlu tindak lanjut kehadiran: hubungi orang tua.'
                                : 'Perlu tindak lanjut kehadiran (${_pctText(s)}): hubungi orang tua.');
                      }),
                  _actionChip(
                      icon: Icons.emoji_events_rounded,
                      label: 'Prestasi hari ini',
                      color: AppColors.goldDark,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openNotes(s,
                            initialType: 'prestasi',
                            initialNote: 'Prestasi/perkembangan baik: ');
                      }),
                  _actionChip(
                      icon: Icons.favorite_rounded,
                      label: 'Perlu bimbingan',
                      color: AppColors.emeraldMain,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openNotes(s,
                            initialType: 'bimbingan',
                            initialNote: 'Perlu bimbingan: ');
                      }),
                ]),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                      child: _actionTile(
                    icon: Icons.chat_rounded,
                    label: 'Pesan WA',
                    color: AppColors.emeraldMain,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _waTemplateSheet(s);
                    },
                  )),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _actionTile(
                    icon: Icons.alarm_rounded,
                    label: 'Ingatkan Besok',
                    color: AppColors.goldDark,
                    onTap: () => _followUpReminder(s),
                  )),
                ]),
                const SizedBox(height: 8),
                _actionTile(
                  icon: Icons.note_alt_rounded,
                  label: 'Catatan Siswa',
                  subtitle: 'Prestasi, bimbingan, dan tindak lanjut',
                  color: AppColors.emeraldMain,
                  prominent: true,
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _openNotes(s);
                  },
                ),
              ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    // Persen hilang = null: tidak masuk perhatian/rata-rata,
    // urutan persen menaruhnya paling akhir (bukan terendah).
    int cmpPct(Map<String, dynamic> a, Map<String, dynamic> b,
        {bool desc = false}) {
      final pa = _pct(a);
      final pb = _pct(b);
      if (pa == null && pb == null) return 0;
      if (pa == null) return 1;
      if (pb == null) return -1;
      return desc ? pb.compareTo(pa) : pa.compareTo(pb);
    }

    final shown = students.map(_m).where((x) {
      final name = _personName(x, '').toLowerCase();
      final nis = '${x['nis'] ?? ''}';
      if (q.isNotEmpty && !name.contains(q) && !nis.contains(q)) return false;
      if (_onlyAttention && (_pct(x) == null || _pct(x)! >= 90)) return false;
      return true;
    }).toList()
      ..sort((a, b) {
        if (_onlyAttention || _sort == 'rendah') return cmpPct(a, b);
        if (_sort == 'tinggi') return cmpPct(a, b, desc: true);
        return _personName(a, '').compareTo(_personName(b, ''));
      });
    final contacts =
        students.map(_m).where((x) => _parentPhoneOf(x).isNotEmpty).length;
    final lowCount =
        students.map(_m).where((x) => _pct(x) != null && _pct(x)! < 90).length;
    final pctsKnown = students.map(_m).map(_pct).whereType<double>().toList();
    final attById = {
      for (final a in attendance.map(_m)) '${a['student_id'] ?? a['id']}': a
    };
    // Agregat kehadiran kelas semester ini (data asli /homeroom/attendance).
    int sumAtt(List<String> keys) => attendance.map(_m).fold(
        0,
        (acc, a) =>
            acc +
            _n(keys
                .map((k) => a[k])
                .firstWhere((v) => v != null, orElse: () => null)));
    final totHadir = sumAtt(['hadir', 'present']);
    final totIzin = sumAtt(['izin', 'permit']);
    final totSakit = sumAtt(['sakit', 'sick']);
    final totAlpa = sumAtt(['alpa', 'absent']);
    final totAtt = totHadir + totIzin + totSakit + totAlpa;
    final attention = students
        .map(_m)
        .where((x) => _pct(x) != null && _pct(x)! < 90)
        .toList()
      ..sort(cmpPct);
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
                  '${cls['student_count'] ?? (students.isEmpty ? '-' : students.length)}',
                  'Siswa',
                  Icons.groups_rounded,
                  AppColors.emeraldDeep,
                  AppColors.emeraldSoft),
              const SizedBox(width: 8),
              _kpi(
                  pctsKnown.isEmpty
                      ? '-'
                      : '${(pctsKnown.reduce((a, b) => a + b) / pctsKnown.length).toStringAsFixed(1)}%',
                  'Rata-rata Hadir',
                  Icons.fact_check_rounded,
                  const Color(0xFF2563EB),
                  const Color(0xFFEFF6FF)),
              const SizedBox(width: 8),
              _kpi(
                  '${cls['permissions_pending'] ?? '-'}',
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
            const SizedBox(height: 10),
            // 7 aksi wali: ubin premium lembut berikon, label utuh
            // (dulu tombol outlined polos berulang yang kaku).
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: _actionTile(
                icon: Icons.event_busy_rounded,
                label: 'Izin Siswa',
                subtitle: 'Setujui izin kelas',
                color: const Color(0xFF0891B2),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const TeacherPermissionsScreen())),
              )),
              const SizedBox(width: 8),
              Expanded(
                  child: _actionTile(
                icon: Icons.bar_chart_rounded,
                label: 'Nilai & Kehadiran',
                subtitle: 'Laporan kelas',
                color: const Color(0xFF2563EB),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const TeacherClassReportScreen())),
              )),
            ]),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: _actionTile(
                icon: Icons.school_rounded,
                label: 'Nilai Kelas',
                subtitle: 'Nilai per mapel',
                color: AppColors.goldDark,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const HomeroomGradesScreen())),
              )),
              const SizedBox(width: 8),
              Expanded(
                  child: _actionTile(
                icon: Icons.campaign_rounded,
                label: 'Info Kelas',
                subtitle: 'Pengumuman kelas',
                color: AppColors.emeraldMain,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const CreateAnnouncementScreen(
                        admin: false, homeroom: true))),
              )),
            ]),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: _actionTile(
                icon: Icons.note_alt_rounded,
                label: 'Semua Catatan',
                subtitle: 'Catatan siswa',
                color: const Color(0xFF7C3AED),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const HomeroomAllNotesScreen())),
              )),
              const SizedBox(width: 8),
              Expanded(
                  child: _actionTile(
                icon: Icons.share_rounded,
                label: 'Bagikan Ringkasan',
                subtitle: 'Kirim ringkasan kelas',
                color: const Color(0xFF0F766E),
                onTap: students.isEmpty ? null : _shareSummary,
              )),
            ]),
            const SizedBox(height: 8),
            _actionTile(
              icon: Icons.copy_rounded,
              label: 'Salin Ringkasan',
              subtitle: 'Salin teks ringkasan kelas',
              color: AppColors.goldDark,
              onTap: students.isEmpty
                  ? null
                  : () => _copyText(_summaryText(), 'Ringkasan kelas disalin'),
            ),
            const SizedBox(height: 8),
            _actionTile(
              icon: Icons.family_restroom_rounded,
              label: 'Lengkapi Data Orang Tua',
              subtitle: '$contacts/${students.length} WA orang tua terisi',
              color: AppColors.emeraldMain,
              prominent: true,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const HomeroomParentContactsScreen())),
            ),
            _section('Daftar Perhatian', Icons.warning_amber_rounded),
            if (attention.isEmpty)
              PremiumEmptyState(
                icon: pctsKnown.isEmpty
                    ? Icons.hourglass_top_rounded
                    : Icons.verified_rounded,
                title: pctsKnown.isEmpty
                    ? 'Daftar perhatian belum bisa dipastikan'
                    : 'Tidak ada siswa di bawah 90%',
                message: pctsKnown.isEmpty
                    ? 'Persen kehadiran siswa belum ada dari server.'
                    : pctsKnown.length < students.length
                        ? 'Dari data yang termuat belum ada yang di bawah 90%; persen ${students.length - pctsKnown.length} siswa belum ada dari server.'
                        : 'Alhamdulillah, kehadiran semua siswa di atas 90% semester ini.',
                color: AppColors.emeraldMain,
              )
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
                              Text(_personName(x),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: AppSizes.fontBody,
                                      fontWeight: FontWeight.w900)),
                              Text(
                                  'Izin ${attById['${_studentIdOf(x)}']?['izin'] ?? attById['${_studentIdOf(x)}']?['permit'] ?? '-'} • Sakit ${attById['${_studentIdOf(x)}']?['sakit'] ?? attById['${_studentIdOf(x)}']?['sick'] ?? '-'} • Alpa ${attById['${_studentIdOf(x)}']?['alpa'] ?? attById['${_studentIdOf(x)}']?['absent'] ?? '-'} — ketuk untuk detail & tindak lanjut',
                                  maxLines: 2,
                                  style: TextStyle(
                                      fontSize: AppSizes.fontCaption,
                                      color: context.premium.muted)),
                            ])),
                        const SizedBox(width: 8),
                        Flexible(
                            child: _chip(_pctText(x), const Color(0xFFDC2626),
                                const Color(0xFFFEF2F2))),
                      ]),
                    ),
                  ),
                ],
              ])),
            _section('Grafik Kehadiran Kelas', Icons.bar_chart_rounded),
            if (totAtt == 0)
              const PremiumEmptyState(
                icon: Icons.bar_chart_rounded,
                title: 'Belum ada rekap kehadiran',
                message:
                    'Grafik hadir, izin, sakit, dan alpa tampil setelah presensi semester ini tercatat di server.',
                color: AppColors.goldDark,
              )
            else
              _card(Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(spacing: 14, runSpacing: 6, children: [
                      _legendItem('Hadir', AppColors.emeraldMain),
                      _legendItem('Izin', AppColors.goldDark),
                      _legendItem('Sakit', const Color(0xFF2563EB)),
                      _legendItem('Alpa', const Color(0xFFDC2626)),
                    ]),
                    const SizedBox(height: 10),
                    _barRow('Hadir', totHadir, totAtt, '$totHadir',
                        color: AppColors.emeraldMain),
                    _barRow('Izin', totIzin, totAtt, '$totIzin',
                        color: AppColors.goldDark),
                    _barRow('Sakit', totSakit, totAtt, '$totSakit',
                        color: const Color(0xFF2563EB)),
                    _barRow('Alpa', totAlpa, totAtt, '$totAlpa',
                        color: const Color(0xFFDC2626)),
                    const SizedBox(height: 2),
                    Text(
                        'Semester ini: izin $totIzin, sakit $totSakit, alpa $totAlpa dari $totAtt catatan. Izin menunggu persetujuan: ${cls['permissions_pending'] ?? '-'}.',
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            height: 1.35,
                            color: context.premium.muted)),
                  ])),
            if (contacts < students.length) ...[
              const SizedBox(height: 8),
              _card(Row(children: [
                const Icon(Icons.contact_phone_rounded,
                    size: 18, color: AppColors.goldDark),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Kontak orang tua baru terisi $contacts dari ${students.length} siswa. Anda sebagai wali kelas bisa mengisinya sendiri lewat menu Lengkapi Data Orang Tua.',
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption, color: context.premium.muted))),
              ])),
            ],
            if (cls['average_final_grade'] == null) ...[
              const SizedBox(height: 8),
              _card(Row(children: [
                const Icon(Icons.bar_chart_rounded,
                    size: 18, color: AppColors.emeraldMain),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Rata-rata nilai kelas belum ada dari server. Nilai per mata pelajaran bisa dilihat di Nilai Kelas.',
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption, color: context.premium.muted))),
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
              PremiumFilterChip(
                label: 'Semua (${students.length})',
                selected: !_onlyAttention,
                onTap: () => setState(() => _onlyAttention = false),
              ),
              PremiumFilterChip(
                label: 'Perlu Perhatian <90% ($lowCount)',
                icon: Icons.warning_amber_rounded,
                selected: _onlyAttention,
                onTap: () => setState(() => _onlyAttention = true),
              ),
            ]),
            const SizedBox(height: 7),
            Wrap(spacing: 7, runSpacing: 7, children: [
              PremiumFilterChip(
                label: 'Urut: Nama',
                selected: _sort == 'nama',
                onTap: () => setState(() => _sort = 'nama'),
              ),
              PremiumFilterChip(
                label: 'Hadir Terendah',
                selected: _sort == 'rendah',
                onTap: () => setState(() => _sort = 'rendah'),
              ),
              PremiumFilterChip(
                label: 'Hadir Tertinggi',
                selected: _sort == 'tinggi',
                onTap: () => setState(() => _sort = 'tinggi'),
              ),
            ]),
            const SizedBox(height: 8),
            if (shown.isEmpty)
              const PremiumEmptyState(
                icon: Icons.person_search_rounded,
                title: 'Tidak ada siswa yang cocok',
                message:
                    'Coba ubah kata pencarian atau saringan di atas.',
                color: AppColors.goldDark,
              )
            else
              for (final raw in shown) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        PersonAvatar(
                            name: _personName(raw),
                            photo: PersonAvatar.photoOf(raw),
                            size: 38),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_personName(raw),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: AppSizes.fontCardTitle,
                                        fontWeight: FontWeight.w900)),
                                Text(
                                    'NIS ${raw['nis'] ?? '-'} • hadir ${_pctText(raw)} • rata-rata ${raw['average_final_grade'] ?? '-'}',
                                    maxLines: 2,
                                    style: TextStyle(
                                        fontSize: AppSizes.fontCaption,
                                        color: context.premium.muted)),
                                if (_field(raw, ['parent_name']).isNotEmpty)
                                  Text(
                                      'Orang tua: ${_field(raw, [
                                            'parent_name'
                                          ])}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: AppSizes.fontCaption)),
                              ]),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      Wrap(spacing: 7, runSpacing: 7, children: [
                        _actionChip(
                          icon: Icons.chat_rounded,
                          label: 'WA Ortu',
                          color: AppColors.emeraldMain,
                          onTap: () => _waTemplateSheet(raw),
                        ),
                        _actionChip(
                          icon: Icons.call_rounded,
                          label: 'Telepon',
                          color: const Color(0xFF2563EB),
                          onTap: _parentPhoneOf(raw).isEmpty
                              ? null
                              : () => _open(
                                  Uri.parse('tel:+${_parentPhoneOf(raw)}')),
                        ),
                        _actionChip(
                          icon: Icons.badge_rounded,
                          label: 'Detail',
                          color: AppColors.goldDark,
                          onTap: () => _studentDetailSheet(raw),
                        ),
                      ]),
                    ])),
                const SizedBox(height: 8),
              ],
            _section('Kehadiran Semester Ini', Icons.calendar_month_rounded),
            if (attendance.isEmpty)
              const PremiumEmptyState(
                icon: Icons.calendar_month_rounded,
                title: 'Belum ada rekap kehadiran',
                message:
                    'Rekap per siswa tampil setelah presensi semester ini tercatat di server.',
                color: AppColors.goldDark,
              )
            else
              _card(Column(children: [
                    for (final a in attendance.map(_m))
                      _barRow(
                          _personName(a),
                          _n(a['hadir'] ?? a['present']),
                          _n(a['total']) > 0
                              ? _n(a['total'])
                              : _n(a['hadir'] ?? a['present']) +
                                  _n(a['izin'] ?? a['permit']) +
                                  _n(a['sakit'] ?? a['sick']) +
                                  _n(a['alpa'] ?? a['absent']),
                          _pctText(a)),
                  ])),
          ],
        )),
      ),
    );
  }
}

/// Tipe catatan wali: tak dikenal dipetakan 'lainnya' agar
/// dropdown tidak crash dan label tetap jujur.
String _noteTypeOf(dynamic t) {
  final v = '${t ?? ''}'.trim().toLowerCase();
  return const {'prestasi', 'pelanggaran', 'bimbingan', 'lainnya'}.contains(v)
      ? v
      : 'lainnya';
}

String _noteTypeLabel(dynamic t) => switch (_noteTypeOf(t)) {
      'prestasi' => 'Prestasi',
      'pelanggaran' => 'Pelanggaran',
      'bimbingan' => 'Bimbingan',
      _ => 'Lainnya',
    };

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
    if (widget.initialType != null) _type = _noteTypeOf(widget.initialType);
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
              PremiumDropdownField<String>(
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
              const PremiumEmptyState(
                icon: Icons.note_alt_rounded,
                title: 'Belum ada catatan',
                message: 'Catatan untuk siswa ini akan tampil di sini.',
                color: AppColors.goldDark,
              )
            else
              for (final raw in notes.map(_m)) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                            child: _chip(_noteTypeLabel(raw['type']),
                                AppColors.emeraldMain, AppColors.emeraldSoft)),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(
                                '${_field(raw, [
                                      'created_by',
                                      'created_by_name'
                                    ])} • ${fmtDateId(raw['created_at'])}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: AppSizes.fontSmall,
                                    color: context.premium.muted))),
                      ]),
                      const SizedBox(height: 6),
                      Text(stripHtml(raw['note'] ?? raw['catatan']),
                          style: const TextStyle(fontSize: AppSizes.fontBody)),
                      Row(children: [
                        TextButton.icon(
                            onPressed: () => setState(() {
                                  _editingId = raw['id'];
                                  _type = _noteTypeOf(raw['type']);
                                  _note.text =
                                      stripHtml(raw['note'] ?? raw['catatan']);
                                }),
                            icon: const Icon(Icons.edit_rounded, size: 15),
                            label: const Text('Ubah')),
                        TextButton.icon(
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => PremiumDialog(
                                        icon: Icons.delete_rounded,
                                        title: 'Hapus catatan?',
                                        subtitle:
                                            'Catatan ini akan dihapus dari server.',
                                        primaryLabel: 'Hapus',
                                        primaryIcon: Icons.delete_rounded,
                                        danger: true,
                                        onPrimary: () =>
                                            Navigator.of(ctx).pop(true),
                                        child: const SizedBox.shrink(),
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
// Wali kelas: nilai semua mapel, semua catatan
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
    // Terima bentuk {students:[...]} maupun daftar di kunci
    // data/items/grades.
    final rawList =
        data['students'] ?? data['data'] ?? data['items'] ?? data['grades'];
    final students =
        (rawList is List) ? rawList.map(_m).toList() : <Map<String, dynamic>>[];
    final classAvg = _numOrNull(data['class_average'] ??
            data['average'] ??
            data['rata_rata_kelas']) ??
        () {
          final vals = students
              .map((s) => _numOrNull(
                  s['average_grade'] ?? s['average'] ?? s['rata_rata']))
              .whereType<num>()
              .toList();
          return vals.isEmpty
              ? null
              : vals.reduce((a, b) => a + b) / vals.length;
        }();
    return Scaffold(
      appBar: _appBar(
          'Nilai Kelas ${_classNameOf(data).isEmpty ? '' : _classNameOf(data)}'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            Row(children: [
              _kpi(
                  classAvg == null ? '-' : classAvg.toStringAsFixed(1),
                  'Rata-rata Kelas',
                  Icons.bar_chart_rounded,
                  AppColors.goldDark,
                  const Color(0xFFFFFBEB)),
              const SizedBox(width: 8),
              _kpi(
                  data.isEmpty ? '-' : '${students.length}',
                  'Siswa',
                  Icons.groups_rounded,
                  AppColors.emeraldDeep,
                  AppColors.emeraldSoft),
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
              const PremiumEmptyState(
                icon: Icons.school_rounded,
                title: 'Belum ada data nilai kelas',
                message: 'Nilai tampil setelah tercatat di server.',
                color: AppColors.goldDark,
              )
            else
              for (final st in students) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        PersonAvatar(
                            name: _personName(st),
                            photo: PersonAvatar.photoOf(st),
                            size: 34),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(_personName(st),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: AppSizes.fontCardTitle,
                                    fontWeight: FontWeight.w900))),
                        const SizedBox(width: 6),
                        Flexible(
                            child: _chip(
                                'Rata-rata ${st['average_grade'] ?? st['average'] ?? st['rata_rata'] ?? '-'}',
                                AppColors.emeraldDeep,
                                AppColors.emeraldSoft)),
                      ]),
                      const SizedBox(height: 6),
                      if ((st['subjects'] ?? st['grades']) is List)
                        for (final sub
                            in ((st['subjects'] ?? st['grades']) as List)
                                .map(_m))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(children: [
                              Expanded(
                                  child: Text(
                                      _field(sub, ['subject_name']).isEmpty
                                          ? '-'
                                          : _field(sub, ['subject_name']),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: AppSizes.fontCaption))),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                    'Tugas ${sub['assignment_avg'] ?? sub['tugas'] ?? '-'} • UTS ${sub['midterm'] ?? sub['uts'] ?? '-'} • UAS ${sub['final'] ?? sub['uas'] ?? '-'} • ${gradeValueOf(sub) ?? '-'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                        fontSize: AppSizes.fontCaption,
                                        color: context.premium.muted)),
                              ),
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
              const PremiumEmptyState(
                icon: Icons.note_alt_rounded,
                title: 'Belum ada catatan siswa',
                message:
                    'Catatan dibuat dari Detail siswa di Kelas Saya.',
                color: AppColors.goldDark,
              )
            else
              for (final raw in notes.map(_m)) ...[
                _card(Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        PersonAvatar(
                            name: _personName(raw),
                            photo: PersonAvatar.photoOf(raw),
                            size: 34),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(_personName(raw),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: AppSizes.fontCardTitle,
                                    fontWeight: FontWeight.w900))),
                        const SizedBox(width: 6),
                        Flexible(
                            child: _chip(_noteTypeLabel(raw['type']),
                                AppColors.emeraldMain, AppColors.emeraldSoft)),
                      ]),
                      const SizedBox(height: 5),
                      Text(stripHtml(raw['note'] ?? raw['catatan']),
                          style: const TextStyle(fontSize: AppSizes.fontBody)),
                      const SizedBox(height: 4),
                      Text(
                          '${_field(raw, [
                                'created_by',
                                'created_by_name'
                              ])} • ${fmtDateId(raw['created_at'])}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: AppSizes.fontSmall, color: context.premium.muted)),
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
  String _query = '';
  static const _labels = {
    'nis': 'NIS',
    'nisn': 'NISN',
    'nuptk': 'NUPTK',
    'teacher_code': 'Kode Guru',
    'class_name': 'Kelas',
    'subject_name': 'Mapel',
    'role': 'Peran',
    'username': 'Username',
    'email': 'Email',
    'phone': 'No. HP',
    'parent_phone': 'HP Orang Tua',
    'guardian_phone': 'HP Wali',
    'status': 'Status',
    'date': 'Tanggal',
    'day': 'Hari',
    'start_time': 'Mulai',
    'end_time': 'Selesai',
    'created_at': 'Dibuat',
    'updated_at': 'Diubah',
    'is_active': 'Aktif',
    'gender': 'Jenis Kelamin',
    'birth_date': 'Tanggal Lahir',
    'address': 'Alamat',
    'father_name': 'Ayah',
    'mother_name': 'Ibu',
    'guardian_name': 'Wali',
    'action': 'Aksi',
    'description': 'Keterangan',
    'note': 'Catatan',
    'academic_year': 'Tahun Ajaran',
    'semester': 'Semester',
    'homeroom_teacher': 'Wali Kelas',
    'student_count': 'Jumlah Siswa',
    'student_name': 'Nama Siswa',
    'teacher_name': 'Nama Guru',
    'user_name': 'Nama Pengguna',
    'parent_name': 'Orang Tua',
    'school_role': 'Peran Sekolah',
    'is_homeroom': 'Wali Kelas',
  };
  String _label(String k) {
    if (k.trim().isEmpty) return '-'; // kunci kosong jangan crash
    final known = _labels[k];
    if (known != null) return known;
    final spaced = k.replaceAll('_', ' ').trim();
    if (spaced.isEmpty) return '-';
    return spaced[0].toUpperCase() + spaced.substring(1);
  }

  /// Ratakan field bersarang 1 level: class.name -> class_name,
  /// user.name/photo_url, student.name, parent.phone ->
  /// parent_phone, teacher.name, subject.name, dst. Field datar
  /// yang sudah ada tidak ditimpa.
  Map<String, dynamic> _flat(Map<String, dynamic> x) {
    final out = <String, dynamic>{};
    for (final e in x.entries) {
      if (e.value is! Map && e.value is! List) out[e.key] = e.value;
    }
    const aliases = {
      'class': 'class',
      'school_class': 'class',
      'kelas': 'class',
      'user': 'user',
      'student': 'student',
      'teacher': 'teacher',
      'parent': 'parent',
      'guardian': 'guardian',
      'subject': 'subject',
      'homeroom_teacher': 'homeroom_teacher',
    };
    for (final e in x.entries) {
      if (e.value is! Map) continue;
      final prefix = aliases[e.key] ?? e.key;
      for (final sub in _m(e.value).entries) {
        if (sub.value is Map || sub.value is List) continue;
        out.putIfAbsent('${prefix}_${sub.key}', () => sub.value);
        // Nama bersarang jadi nama utama bila datar kosong.
        if (sub.key == 'name' &&
            const {'user', 'student', 'teacher'}.contains(prefix)) {
          out.putIfAbsent('name', () => sub.value);
        }
      }
    }
    return out;
  }

  bool _isPerson(Map<String, dynamic> x) =>
      PersonAvatar.photoOf(x).trim().isNotEmpty ||
      _field(x, ['student_name', 'teacher_name']).isNotEmpty ||
      x['user'] is Map ||
      x['student'] is Map ||
      x['teacher'] is Map;

  @override
  Future<void> load() => run(() async {
        items = await ApiClient.instance.getAdminList(widget.path);
      });

  String _titleOf(Map<String, dynamic> x) {
    final f = _flat(x);
    return cleanField(
        f,
        [
          'name',
          'title',
          'student_name',
          'teacher_name',
          'user_name',
          'class_name',
          'subject_name',
          'action',
          'username'
        ],
        '-');
  }

  String _valueOf(MapEntry<String, dynamic> e) {
    if (e.key.endsWith('_at') || e.key.contains('date') || e.key == 'tanggal') {
      final f = formatDateId(e.value);
      if (f.isNotEmpty) return f;
    }
    return stripHtmlInline(e.value);
  }

  List<MapEntry<String, dynamic>> _fields(Map<String, dynamic> x) {
    const skip = {
      'password',
      'password_hash',
      'photo_url',
      'photo',
      'avatar',
      'foto',
      'user_photo_url',
      'student_photo_url',
      'teacher_photo_url',
      'token',
    };
    return _flat(x)
        .entries
        .where((e) =>
            e.key.trim().isNotEmpty &&
            !skip.contains(e.key) &&
            e.value != null &&
            '${e.value}'.trim().isNotEmpty &&
            '${e.value}' != 'null')
        .toList();
  }

  String _subOf(Map<String, dynamic> x) {
    // Utamakan kelas/HP orang tua/username agar baris berguna.
    final fields =
        _fields(x).where((e) => e.key != 'name' && e.key != 'title').toList();
    const priority = [
      'class_name',
      'nis',
      'teacher_code',
      'username',
      'parent_phone',
      'guardian_phone',
      'phone',
      'role',
      'status',
    ];
    fields.sort((a, b) {
      final ia = priority.indexOf(a.key);
      final ib = priority.indexOf(b.key);
      return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
    });
    return fields
        .take(4)
        .map((e) => '${_label(e.key)}: ${_valueOf(e)}')
        .join(' • ');
  }

  void _detail(Map<String, dynamic> x) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.82),
        decoration: ctx.premium.cardDecoration(radius: 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_isPerson(x)) ...[
            Row(children: [
              PersonAvatar(
                  name: _titleOf(x), photo: PersonAvatar.photoOf(x), size: 46),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_titleOf(x),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: AppSizes.fontTitle, fontWeight: FontWeight.w900)),
              ),
            ]),
            const SizedBox(height: 6),
          ],
          PremiumSheetHeader(
              icon: widget.icon,
              title: _isPerson(x) ? 'Detail ${widget.title}' : _titleOf(x),
              subtitle: _isPerson(x) ? null : 'Detail ${widget.title}'),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: Column(children: [
                for (var i = 0; i < _fields(x).length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: i.isEven
                          ? ctx.premium.softGreen
                              .withValues(alpha: ctx.premium.dark ? 0.55 : 0.65)
                          : ctx.premium.softGold.withValues(
                              alpha: ctx.premium.dark ? 0.55 : 0.65),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: ctx.premium.border.withValues(alpha: 0.7)),
                    ),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              flex: 2,
                              child: Text(_label(_fields(x)[i].key),
                                  style: TextStyle(
                                      fontSize: AppSizes.fontCaption,
                                      fontWeight: FontWeight.w800,
                                      color: ctx.premium.muted))),
                          const SizedBox(width: 10),
                          Expanded(
                              flex: 3,
                              child: Text(_valueOf(_fields(x)[i]),
                                  style: TextStyle(
                                      fontSize: AppSizes.fontBody,
                                      fontWeight: FontWeight.w700,
                                      color: ctx.premium.onSurface))),
                        ]),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: PremiumPrimaryButton(
                label: 'Tutup',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.pop(ctx)),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = items
        .map(_m)
        .where((x) =>
            _query.isEmpty ||
            x.toString().toLowerCase().contains(_query.toLowerCase()))
        .toList();
    const tones = [
      AppColors.emeraldMain,
      AppColors.goldDark,
      Color(0xFF0F766E),
      Color(0xFF2563EB),
      Color(0xFF7C3AED),
    ];
    return Scaffold(
      appBar: _appBar(widget.title),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            PremiumCard(
              padding: const EdgeInsets.all(11),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PremiumSectionTitle(
                        icon: widget.icon,
                        title: widget.title,
                        subtitle:
                            '${shown.length} dari ${items.length} data • ketuk untuk detail'),
                    const SizedBox(height: 10),
                    TextField(
                      onChanged: (v) => setState(() => _query = v.trim()),
                      decoration: premiumFieldDecoration(
                        label: 'Cari ${widget.title.toLowerCase()}',
                        hint: 'Ketik nama, kelas, kode, status\u2026',
                        icon: Icons.search_rounded,
                      ),
                    ),
                  ]),
            ),
            const SizedBox(height: 10),
            if (shown.isEmpty)
              PremiumEmptyState(
                icon: widget.icon,
                title: _query.isNotEmpty
                    ? 'Tidak ada hasil'
                    : error != null
                        ? 'Data gagal dimuat'
                        : 'Belum ada data',
                message: _query.isNotEmpty
                    ? 'Tidak ada hasil untuk "$_query".'
                    : error != null
                        ? 'Data ${widget.title} gagal dimuat. Tarik ke bawah untuk mencoba lagi.'
                        : 'Belum ada data ${widget.title} dari server.',
              )
            else
              for (var i = 0; i < shown.length; i++) ...[
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  radius: 20,
                  child: PremiumListRow(
                    leading: _isPerson(shown[i])
                        ? PersonAvatar(
                            name: _titleOf(shown[i]),
                            photo: PersonAvatar.photoOf(shown[i]),
                            size: 40)
                        : null,
                    icon: widget.icon,
                    iconColor: tones[i % tones.length],
                    title: _titleOf(shown[i]),
                    subtitle: _subOf(shown[i]),
                    onTap: () => _detail(shown[i]),
                  ),
                ),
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
    final pal = context.premium;
    String valueOf(MapEntry<String, dynamic> e) => e.value is Map
        ? _m(e.value)
            .entries
            .map((x) => '${x.key}: ${x.value ?? '-'}')
            .join(' • ')
        : e.value is bool
            ? (e.value == true ? 'Ya' : 'Tidak')
            : stripHtmlInline(e.value).isEmpty
                ? '-'
                : stripHtmlInline(e.value);
    return Scaffold(
      appBar: _appBar('Status Sistem'),
      body: ResponsiveContent(
        child: body(ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            const PremiumSectionTitle(
                icon: Icons.monitor_heart_rounded,
                title: 'Status Sistem',
                subtitle: 'Kondisi server sekolah dari data asli.'),
            const SizedBox(height: 10),
            if (data.isEmpty)
              const PremiumEmptyState(
                icon: Icons.monitor_heart_rounded,
                title: 'Status belum tersedia',
                message: 'Status sistem belum tersedia dari server.',
              )
            else
              PremiumCard(
                padding: const EdgeInsets.all(11),
                child: Column(children: [
                  for (var i = 0; i < data.entries.length; i++)
                    Container(
                      margin: EdgeInsets.only(
                          bottom: i == data.entries.length - 1 ? 0 : 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: (i.isEven ? pal.softGreen : pal.softGold)
                            .withValues(alpha: pal.dark ? 0.55 : 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: pal.border.withValues(alpha: 0.7)),
                      ),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                                flex: 2,
                                child: Text(data.entries.elementAt(i).key,
                                    style: TextStyle(
                                        fontSize: AppSizes.fontCaption,
                                        fontWeight: FontWeight.w800,
                                        color: pal.muted))),
                            const SizedBox(width: 10),
                            Expanded(
                                flex: 3,
                                child: Text(valueOf(data.entries.elementAt(i)),
                                    style: TextStyle(
                                        fontSize: AppSizes.fontBody,
                                        fontWeight: FontWeight.w800,
                                        color: pal.onSurface))),
                          ]),
                    ),
                ]),
              ),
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
  // Peran tambahan yang benar-benar ada di data (orang tua /
  // kepala sekolah / wali kelas) untuk saringan.
  final Set<String> _seenRoles = {};
  final Set<String> _acting = {}; // kunci ketuk ganda aksi pengguna

  static const _extraRoleLabels = {
    'orang_tua': 'Orang Tua',
    'wali_murid': 'Orang Tua',
    'parent': 'Orang Tua',
    'kepala_sekolah': 'Kepala Sekolah',
    'wali_kelas': 'Wali Kelas',
  };

  String _roleOf(Map<String, dynamic> u) =>
      _field(u, ['school_role', 'role']).toLowerCase();

  String _roleLabel(Map<String, dynamic> u) {
    final r = _roleOf(u);
    return _extraRoleLabels[r] ??
        switch (r) {
          'siswa' => 'Siswa',
          'guru' => 'Guru',
          'admin' => 'Admin',
          '' => '-',
          _ => r,
        };
  }

  /// Konfirmasi PremiumDialog sebelum reset/nonaktifkan, lalu
  /// kata sandi baru dari respons ditampilkan SEKALI + salin.
  Future<void> _userAction(Map<String, dynamic> u, String action) async {
    final key = '${u['id']}-$action';
    if (_acting.contains(key)) return;
    final name = _personName(u);
    if (action == 'reset-password' || action == 'deactivate') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => PremiumDialog(
          icon: action == 'reset-password'
              ? Icons.lock_reset_rounded
              : Icons.person_off_rounded,
          title: action == 'reset-password'
              ? 'Reset kata sandi?'
              : 'Nonaktifkan pengguna?',
          subtitle: action == 'reset-password'
              ? 'Kata sandi $name (@${u['username'] ?? '-'}) akan diganti kata sandi baru dari server. Kata sandi lama tidak bisa dipakai lagi.'
              : '$name (@${u['username'] ?? '-'}) tidak akan bisa masuk sampai diaktifkan lagi.',
          primaryLabel:
              action == 'reset-password' ? 'Ya, Reset' : 'Ya, Nonaktifkan',
          primaryIcon: Icons.check_rounded,
          danger: action == 'deactivate',
          onPrimary: () => Navigator.pop(ctx, true),
          child: const SizedBox.shrink(),
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _acting.add(key));
    try {
      final res = await ApiClient.instance.adminUserAction(u['id'], action);
      if (!mounted) return;
      if (action == 'reset-password') {
        await _showNewPassword(name, res);
      } else {
        snack(action == 'activate'
            ? 'Pengguna diaktifkan'
            : 'Pengguna dinonaktifkan');
      }
      await load();
    } catch (e) {
      snack('$e');
    } finally {
      if (mounted) setState(() => _acting.remove(key));
    }
  }

  Future<void> _showNewPassword(String name, Map<String, dynamic> res) async {
    String pick(Map<String, dynamic> m) {
      for (final k in const [
        'new_password',
        'temporary_password',
        'temp_password',
        'password',
      ]) {
        final v = '${m[k] ?? ''}';
        if (v.isNotEmpty && v != 'null') return v;
      }
      return '';
    }

    var pwd = pick(res);
    if (pwd.isEmpty && res['data'] is Map) pwd = pick(_m(res['data']));
    if (pwd.isEmpty && res['user'] is Map) pwd = pick(_m(res['user']));
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PremiumDialog(
        icon: Icons.lock_reset_rounded,
        title: 'Kata sandi baru $name',
        subtitle: pwd.isEmpty
            ? null
            : 'Catat/salin sekarang. Dialog ini hanya tampil sekali.',
        primaryLabel: 'Sudah Dicatat',
        primaryIcon: Icons.check_rounded,
        showCancel: false,
        onPrimary: () => Navigator.pop(ctx),
        child: pwd.isEmpty
            ? const Text(
                'Kata sandi berhasil direset, tetapi server tidak mengembalikan kata sandi barunya ke aplikasi. Minta kata sandi baru ke pengelola server, atau reset lagi bila server sudah diperbaiki.',
                style: TextStyle(fontSize: AppSizes.fontCardTitle, height: 1.45))
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: ctx.premium.softGreen,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: ctx.premium.border),
                    ),
                    child: SelectableText(pwd,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: AppSizes.fontTitle,
                            fontWeight: FontWeight.w900,
                            color: ctx.premium.onSurface)),
                  ),
                  const SizedBox(height: 10),
                  _actionChip(
                    icon: Icons.copy_rounded,
                    label: 'Salin Kata Sandi',
                    color: AppColors.goldDark,
                    onTap: () async {
                      try {
                        await Clipboard.setData(ClipboardData(text: pwd));
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                              content: Text('Kata sandi baru disalin.')));
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text('Gagal menyalin: $e')));
                        }
                      }
                    },
                  ),
                ],
              ),
      ),
    );
  }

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
        if (_role.isEmpty) {
          for (final u in users.map(_m)) {
            final r = _roleOf(u);
            if (_extraRoleLabels.containsKey(r)) _seenRoles.add(r);
          }
        }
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
      body: PremiumPageBackground(
        child: ResponsiveContent(
          child: Column(children: [
            Padding(
              padding: AppResponsive.pagePadding(context).copyWith(bottom: 0),
              child: PremiumCard(
                padding: const EdgeInsets.all(11),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PremiumSectionTitle(
                          icon: Icons.people_alt_rounded,
                          title: 'Pengguna',
                          subtitle:
                              'Cari akun, saring peran, ketuk titik tiga untuk aksi.'),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _search,
                        decoration: _dec('Cari nama / username').copyWith(
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: IconButton(
                                tooltip: 'Cari',
                                onPressed: load,
                                icon: const Icon(Icons.arrow_forward_rounded))),
                        onSubmitted: (_) => load(),
                      ),
                      const SizedBox(height: 10),
                      Wrap(spacing: 7, runSpacing: 7, children: [
                        for (final (v, label) in [
                          ('', 'Semua'),
                          ('siswa', 'Siswa'),
                          ('guru', 'Guru'),
                          ('admin', 'Admin'),
                          for (final r in _seenRoles.where((r) =>
                              _seenRoles
                                  .where((o) =>
                                      _extraRoleLabels[o] ==
                                      _extraRoleLabels[r])
                                  .first ==
                              r))
                            (r, _extraRoleLabels[r]!),
                        ])
                          PremiumFilterChip(
                            label: label,
                            selected: _role == v,
                            onTap: () {
                              setState(() => _role = v);
                              load();
                            },
                          ),
                      ]),
                    ]),
              ),
            ),
            Expanded(
              child: body(users.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: AppResponsive.pagePadding(context)
                          .copyWith(top: 40, bottom: 96),
                      children: [
                          PremiumEmptyState(
                            icon: Icons.people_outline_rounded,
                            title: error != null
                                ? 'Daftar pengguna gagal dimuat'
                                : 'Tidak ada pengguna yang cocok',
                            message: error != null
                                ? 'Tarik ke bawah untuk mencoba lagi.'
                                : 'Coba ubah kata pencarian atau saringan peran.',
                            actionLabel: error != null ? 'Muat Ulang' : null,
                            actionIcon: Icons.refresh_rounded,
                            onAction: error != null ? load : null,
                          ),
                        ])
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: AppResponsive.pagePadding(context)
                          .copyWith(bottom: 96),
                      itemCount: users.length,
                      itemBuilder: (_, i) {
                        final u = _m(users[i]);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: PremiumCard(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 3),
                            radius: 20,
                            child: PremiumListRow(
                              leading: PersonAvatar(
                                  name: _personName(u),
                                  photo: PersonAvatar.photoOf(u),
                                  size: 40),
                              title: _personName(u),
                              subtitle: [
                                '@${u['username'] ?? '-'} • ${_roleLabel(u)}${_classNameOf(u).isEmpty ? '' : ' • ${_classNameOf(u)}'}',
                                if ((u['last_login_at'] ?? '')
                                    .toString()
                                    .isNotEmpty)
                                  'Terakhir masuk ${fmtDateId(u['last_login_at'])}',
                              ].join('\n'),
                              badge: _isActiveUser(u) ? 'Aktif' : 'Nonaktif',
                              badgeColor: _isActiveUser(u)
                                  ? AppColors.emeraldMain
                                  : const Color(0xFFDC2626),
                              trailing: PopupMenuButton<String>(
                                tooltip: 'Aksi pengguna',
                                icon: const Icon(Icons.more_vert_rounded),
                                onSelected: (action) async {
                                  if (action == 'edit') {
                                    final ok = await Navigator.of(context)
                                        .push<bool>(MaterialPageRoute(
                                            builder: (_) => AdminUserFormScreen(
                                                existing: u)));
                                    if (ok == true) load();
                                    return;
                                  }
                                  await _userAction(u, action);
                                },
                                itemBuilder: (_) => [
                                  _menuAksi('edit', Icons.edit_rounded,
                                      'Edit Akun'),
                                  if (!_isActiveUser(u))
                                    _menuAksi('activate',
                                        Icons.check_circle_rounded,
                                        'Aktifkan'),
                                  if (_isActiveUser(u))
                                    _menuAksi('deactivate',
                                        Icons.pause_circle_rounded,
                                        'Nonaktifkan'),
                                  _menuAksi('reset-password',
                                      Icons.lock_reset_rounded,
                                      'Reset Kata Sandi'),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    )),
            ),
          ]),
        ),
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
      _name.text =
          '${u['name'] ?? (u['student'] is Map ? (u['student'] as Map)['name'] : null) ?? (u['teacher'] is Map ? (u['teacher'] as Map)['name'] : null) ?? ''}';
      _username.text = '${u['username'] ?? ''}';
      _email.text = '${u['email'] ?? ''}';
      _phone.text = '${u['phone'] ?? u['phone_number'] ?? ''}';
      // NIS/kelas bisa bersarang di student/class dari server.
      final student = u['student'] is Map ? u['student'] as Map : const {};
      final cls = u['class'] is Map ? u['class'] as Map : const {};
      _nis.text = '${u['nis'] ?? student['nis'] ?? u['nisn'] ?? ''}';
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
      final cid = u['class_id'] ??
          u['homeroom_class_id'] ??
          student['class_id'] ??
          cls['id'] ??
          cls['class_id'];
      if (cid != null && '$cid'.isNotEmpty && '$cid' != 'null') {
        _classId = '$cid';
        _classIdManual.text = '$cid';
      }
      _className = (u['class_name'] ??
              u['homeroom_class_name'] ??
              student['class_name'] ??
              cls['class_name'] ??
              cls['name'])
          ?.toString();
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
                const TextStyle(fontSize: AppSizes.fontBody, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        PremiumCard(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _students.length,
              itemBuilder: (_, i) {
                final st = _students[i];
                final id = '${st['id']}';
                final dipilih = _childIds.contains(id);
                return Builder(builder: (context) {
                  final pal = context.premium;
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 3),
                    child: Material(
                      color: dipilih ? pal.softGreen : pal.surfaceAlt,
                      borderRadius:
                          BorderRadius.circular(AppSizes.cardRadius - 6),
                      child: InkWell(
                        borderRadius:
                            BorderRadius.circular(AppSizes.cardRadius - 6),
                        onTap: () => setState(() {
                          if (dipilih) {
                            _childIds.remove(id);
                          } else {
                            _childIds.add(id);
                          }
                        }),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            child: Row(children: [
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: dipilih
                                      ? AppColors.emeraldMain
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: dipilih
                                          ? AppColors.goldMain
                                          : pal.border,
                                      width: 1.4),
                                ),
                                child: dipilih
                                    ? const Icon(Icons.check_rounded,
                                        size: 16, color: Colors.white)
                                    : null,
                              ),
                              const SizedBox(width: 10),
                              PersonAvatar(
                                  name: _personName(st, 'Siswa'),
                                  photo: PersonAvatar.photoOf(st),
                                  size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(_personName(st, 'Siswa'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: AppSizes.fontBody,
                                              fontWeight: FontWeight.w800,
                                              color: pal.onSurface)),
                                      Text(
                                          'NIS ${st['nis'] ?? '-'} • ${_classNameOf(st)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: AppSizes.fontCaption,
                                              color: pal.muted)),
                                    ]),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  );
                });
              },
            ),
          ),
        ),
      ]),
    );
  }

  Widget _bannerText(String text) => Builder(
        builder: (context) {
          final pal = context.premium;
          return Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.all(11),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  pal.softGold,
                  AppColors.goldMain.withValues(alpha: pal.dark ? 0.16 : 0.10),
                ]),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: AppColors.goldMain
                        .withValues(alpha: pal.dark ? 0.6 : 0.45))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const PremiumSoftIcon(
                  icon: Icons.info_outline_rounded,
                  color: AppColors.goldDark,
                  size: 34),
              const SizedBox(width: 9),
              Expanded(
                  child: Text(text,
                      style: TextStyle(
                          fontSize: AppSizes.fontBody, height: 1.35, color: pal.onSurface))),
            ]),
          );
        },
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
      builder: (ctx) => PremiumDialog(
        icon: Icons.person_add_alt_1_rounded,
        title: _editing ? 'Simpan Perubahan?' : 'Buat Akun Ini?',
        subtitle: 'Periksa lagi sebelum dikirim ke server.',
        primaryLabel: _editing ? 'Simpan' : 'Buat Akun',
        primaryIcon: Icons.check_rounded,
        onCancel: () => Navigator.of(ctx).pop(false),
        onPrimary: () => Navigator.of(ctx).pop(true),
        child: Text(
            '${_name.text.trim()} (@${_username.text.trim()}) sebagai $_roleLabel'
            '${_needsClass && (_className ?? '').isNotEmpty ? ' - $_className' : ''}'
            '${_isParent ? ' - ${_childIds.length} anak terhubung' : ''}.'
            '${_editing && _password.text.isEmpty ? '\nKata sandi tidak diubah.' : ''}'),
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
      child: PremiumDropdownField<String>(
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
      body: PremiumPageBackground(
        child: ResponsiveContent(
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
                                fontSize: AppSizes.fontTitle, fontWeight: FontWeight.w900)),
                        Text(
                            'Pilih peran, isi data, lalu konfirmasi sebelum dikirim ke server.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: AppSizes.fontCaption,
                                color: context.premium.muted,
                                height: 1.25)),
                      ])),
                ])),
                _section('Peran Akun', Icons.switch_account_rounded),
                Wrap(spacing: 7, runSpacing: 7, children: [
                  for (final r in _roles)
                    PremiumFilterChip(
                      label: r.$2,
                      icon: r.$3,
                      selected: _roleChoice == r.$1,
                      onTap: () => setState(() {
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
                                      fontSize: AppSizes.fontBody,
                                      height: 1.3,
                                      color: Color(0xFF991B1B)))),
                        ]),
                  ),
                ],
                const SizedBox(height: 14),
                PremiumPrimaryButton(
                  label: _saving
                      ? 'Mengirim…'
                      : _editing
                          ? 'Simpan Perubahan'
                          : 'Buat Akun $_roleLabel',
                  icon: _editing
                      ? Icons.save_rounded
                      : Icons.person_add_alt_1_rounded,
                  loading: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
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
  String _audience = 'semua';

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
    final d = await showPremiumDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 730)));
    if (d == null || !mounted) return null;
    final t = await showPremiumTimePicker(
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
          description: _desc.text,
          audience: _audience);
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

  Widget _timeRow(String label, DateTime value, VoidCallback onTap) =>
      PremiumCard(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        radius: 20,
        child: PremiumListRow(
          icon: Icons.schedule_rounded,
          iconColor:
              label == 'Mulai' ? AppColors.emeraldMain : AppColors.goldDark,
          title:
              '$label: ${fmtDateId(_fmtDate(value))} ${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')} WIB',
          subtitle: 'Ketuk untuk mengubah tanggal & jam',
          trailing: const Icon(Icons.edit_calendar_rounded, size: 19),
          onTap: onTap,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Buat Agenda'),
      body: PremiumPageBackground(
        child: ResponsiveContent(
          child: Form(
            key: _form,
            child: ListView(
              padding: AppResponsive.pagePadding(context),
              children: [
                const PremiumSectionTitle(
                    icon: Icons.event_rounded,
                    title: 'Agenda Baru',
                    subtitle: 'Judul, waktu, lokasi, dan sasarannya.'),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _title,
                    decoration: premiumFieldDecoration(
                        label: 'Judul agenda',
                        icon: Icons.event_rounded,
                        hint: 'Contoh: Rapat guru'),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Judul wajib diisi' : null),
                const SizedBox(height: 10),
                TextFormField(
                    controller: _location,
                    decoration: premiumFieldDecoration(
                        label: 'Lokasi',
                        icon: Icons.place_rounded,
                        hint: 'Contoh: Aula sekolah')),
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
                    decoration: premiumFieldDecoration(
                        label: 'Keterangan', icon: Icons.notes_rounded)),
                const SizedBox(height: 10),
                PremiumDropdownField<String>(
                  value: _audience,
                  isExpanded: true,
                  decoration: premiumFieldDecoration(
                      label: 'Sasaran agenda', icon: Icons.groups_rounded),
                  items: const [
                    DropdownMenuItem(value: 'semua', child: Text('Semua')),
                    DropdownMenuItem(value: 'guru', child: Text('Guru')),
                    DropdownMenuItem(value: 'siswa', child: Text('Siswa')),
                    DropdownMenuItem(
                        value: 'orang_tua', child: Text('Orang Tua')),
                  ],
                  onChanged: (v) => setState(() => _audience = v ?? 'semua'),
                ),
                const SizedBox(height: 16),
                PremiumPrimaryButton(
                    label: 'Simpan Agenda',
                    icon: Icons.event_rounded,
                    loading: _saving,
                    onPressed: _saving ? null : _save),
              ],
            ),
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

  String _typeLabel(dynamic t) {
    final raw = '${t ?? ''}'.trim();
    return switch (raw.toLowerCase()) {
      'report_card' || 'rapor' => 'Rapor',
      'certificate' || 'sertifikat' => 'Sertifikat',
      'letter' || 'surat' => 'Surat',
      'student_card' || 'kartu_pelajar' => 'Kartu Pelajar',
      'other' || 'lainnya' || '' => 'Lainnya',
      _ => raw,
    };
  }

  Future<void> _openDoc(Map<String, dynamic> d) async {
    final raw = _field(
        d, ['file_url', 'url', 'attachment_url', 'path', 'file', 'lampiran']);
    final url = ApiClient.resolveMediaUrl(raw);
    var ok = false;
    if (url.isNotEmpty) {
      try {
        ok = await launchUrl(Uri.parse(url),
            mode: LaunchMode.externalApplication);
      } catch (_) {
        ok = false;
      }
    }
    if (!ok) {
      snack(raw.isEmpty
          ? 'Server tidak mengirim tautan berkas dokumen ini.'
          : 'Dokumen tidak bisa dibuka di HP ini.');
    }
  }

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
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppResponsive.pagePadding(context)
                    .copyWith(top: 56, bottom: 96),
                children: [
                    PremiumEmptyState(
                      icon: Icons.folder_open_rounded,
                      title: error != null
                          ? 'Dokumen gagal dimuat'
                          : 'Belum ada dokumen',
                      message: error != null
                          ? 'Dokumen gagal dimuat. Tarik ke bawah untuk mencoba lagi.'
                          : 'Belum ada dokumen dari server. Ketuk Unggah Dokumen untuk menambah dokumen siswa.',
                      color: AppColors.goldDark,
                    ),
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
                    child: PremiumCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 3),
                      radius: 20,
                      child: PremiumListRow(
                        leading: PersonAvatar(
                            name: _personName(d, 'Siswa'),
                            photo: PersonAvatar.photoOf(d),
                            size: 40,
                            fallbackIcon: Icons.description_rounded),
                        title: _field(d, ['title', 'judul']).isEmpty
                            ? 'Dokumen'
                            : _field(d, ['title', 'judul']),
                        subtitle:
                            '${_personName(d, 'Siswa #${d['student_id'] ?? '-'}')}${_classNameOf(d).isEmpty ? '' : ' • ${_classNameOf(d)}'} • ${fmtDateId(d['issued_at'] ?? d['created_at'])} • ketuk untuk membuka',
                        badge: _typeLabel(d['type']),
                        badgeColor: AppColors.goldDark,
                        onTap: () => _openDoc(d),
                      ),
                    ),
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
  bool _searched = false;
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
      _searched = true;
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
      body: PremiumPageBackground(
        child: ResponsiveContent(
          child: ListView(
            padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
            children: [
              const PremiumSectionTitle(
                  icon: Icons.upload_file_rounded,
                  title: 'Dokumen Siswa',
                  subtitle: 'Pilih siswa, isi judul, lalu pilih fotonya.'),
              const SizedBox(height: 12),
              TextField(
                controller: _search,
                decoration: _dec('Cari siswa').copyWith(
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                        tooltip: 'Cari siswa',
                        onPressed: _busy ? null : _findStudents,
                        icon: const Icon(Icons.arrow_forward_rounded))),
                onSubmitted: (_) => _findStudents(),
              ),
              const SizedBox(height: 10),
              if (_student != null) ...[
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  radius: 20,
                  child: PremiumListRow(
                    leading: PersonAvatar(
                        name: _personName(_student!),
                        photo: PersonAvatar.photoOf(_student),
                        size: 40),
                    title: 'Siswa: ${_personName(_student!)}',
                    subtitle: _classNameOf(_student!).isEmpty
                        ? '-'
                        : _classNameOf(_student!),
                    badge: 'Terpilih',
                    trailing: const Icon(Icons.check_circle_rounded,
                        color: AppColors.emeraldMain),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (_searched && _students.isEmpty)
                const PremiumEmptyState(
                  icon: Icons.person_search_rounded,
                  title: 'Siswa tidak ditemukan',
                  message: 'Tidak ada siswa yang cocok dengan pencarian.',
                ),
              for (final raw in _students.map(_m).take(8)) ...[
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  radius: 20,
                  child: PremiumListRow(
                    leading: PersonAvatar(
                        name: _personName(raw),
                        photo: PersonAvatar.photoOf(raw),
                        size: 38),
                    title: _personName(raw),
                    subtitle:
                        '@${raw['username'] ?? '-'} • ${_classNameOf(raw).isEmpty ? '-' : _classNameOf(raw)}',
                    trailing: _student?['id'] == raw['id']
                        ? const Icon(Icons.check_circle_rounded,
                            color: AppColors.emeraldMain)
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () => setState(() => _student = raw),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 2),
              TextField(controller: _title, decoration: _dec('Judul dokumen')),
              const SizedBox(height: 10),
              PremiumDropdownField<String>(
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
              const SizedBox(height: 12),
              PremiumCard(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                radius: 20,
                child: PremiumListRow(
                  icon: Icons.photo_library_rounded,
                  iconColor: AppColors.goldDark,
                  title: _file == null
                      ? 'Pilih Foto Dokumen'
                      : 'Terpilih: ${_file!.name}',
                  subtitle: 'Dari aplikasi bisa unggah foto dokumen (jpg/png). '
                      'File PDF diunggah lewat portal admin sekolah.',
                  onTap: _busy ? null : _pickFile,
                ),
              ),
              const SizedBox(height: 16),
              PremiumPrimaryButton(
                label: 'Unggah Sekarang',
                icon: Icons.upload_file_rounded,
                loading: _busy,
                onPressed: _busy ? null : _save,
              ),
            ],
          ),
        ),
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
        _force = _truthy(d['force_update']);
      });

  bool _validVersion(String v) => RegExp(r'^\d+\.\d+\.\d+$').hasMatch(v);

  int _cmpVersion(String a, String b) {
    final pa = a.split('.').map(int.parse).toList();
    final pb = b.split('.').map(int.parse).toList();
    for (var i = 0; i < 3; i++) {
      if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
    }
    return 0;
  }

  Future<void> _save() async {
    final latest = _latest.text.trim();
    final min = _min.text.trim();
    if (!_validVersion(latest)) {
      snack('Versi terbaru harus format x.y.z, contoh 2.6.0');
      return;
    }
    if (min.isNotEmpty && !_validVersion(min)) {
      snack('Versi minimum harus format x.y.z, contoh 2.5.0');
      return;
    }
    if (min.isNotEmpty && _cmpVersion(min, latest) > 0) {
      snack('Versi minimum tidak boleh lebih baru dari versi terbaru');
      return;
    }
    if (_force) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => PremiumDialog(
          icon: Icons.system_update_rounded,
          title: 'Aktifkan wajib perbarui?',
          subtitle:
              'Pengguna dengan versi di bawah ${min.isEmpty ? latest : min} akan dipaksa memperbarui ke $latest dan tidak bisa memakai aplikasi sebelum memperbarui.',
          primaryLabel: 'Ya, Aktifkan',
          primaryIcon: Icons.check_rounded,
          danger: true,
          onPrimary: () => Navigator.pop(ctx, true),
          child: const SizedBox.shrink(),
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _saving = true);
    try {
      await ApiClient.instance.updateAdminAppVersion(
          latestVersion: latest,
          minVersion: min,
          updateMessage: _msg.text.trim(),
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
            const PremiumSectionTitle(
                icon: Icons.system_update_rounded,
                title: 'Versi Aplikasi',
                subtitle: 'Atur versi terbaru dan batas minimumnya.'),
            const SizedBox(height: 12),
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
            const SizedBox(height: 12),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: PremiumSwitchRow(
                icon: Icons.system_update_rounded,
                title: 'Wajib perbarui (force update)',
                subtitle: 'Pengguna versi lama dipaksa memperbarui aplikasi',
                value: _force,
                onChanged: (v) => setState(() => _force = v),
              ),
            ),
            const SizedBox(height: 16),
            PremiumPrimaryButton(
              label: 'Simpan Versi',
              icon: Icons.save_rounded,
              loading: _saving,
              onPressed: _saving ? null : _save,
            ),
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
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppResponsive.pagePadding(context)
                    .copyWith(top: 56, bottom: 32),
                children: [
                    PremiumEmptyState(
                      icon: error != null
                          ? Icons.cloud_off_rounded
                          : Icons.verified_rounded,
                      title: error != null
                          ? 'Log error gagal dimuat'
                          : 'Tidak ada log error',
                      message: error != null
                          ? 'Kesehatan aplikasi belum bisa dipastikan. Tarik ke bawah untuk mencoba lagi.'
                          : 'Tidak ada log error. Aplikasi sehat.',
                      color: error != null
                          ? AppColors.goldDark
                          : AppColors.emeraldMain,
                    ),
                  ])
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding:
                    AppResponsive.pagePadding(context).copyWith(bottom: 32),
                itemCount: reports.length,
                itemBuilder: (_, i) {
                  final r = _m(reports[i]);
                  final pal = context.premium;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: PremiumCard(
                      padding: const EdgeInsets.all(11),
                      radius: 20,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              const PremiumSoftIcon(
                                  icon: Icons.bug_report_rounded,
                                  color: Color(0xFFDC2626),
                                  size: 36),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          '${_personName(r)} • v${r['app_version'] ?? '-'}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: AppSizes.fontBody,
                                              fontWeight: FontWeight.w900,
                                              color: pal.onSurface)),
                                      Text(fmtDateId(r['created_at']),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: AppSizes.fontCaption,
                                              color: pal.muted)),
                                    ]),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                  child: _chip(
                                      '${r['error_type'] ?? 'Error'}',
                                      const Color(0xFFDC2626),
                                      const Color(0xFFFEF2F2))),
                            ]),
                            const SizedBox(height: 9),
                            Text(
                                stripHtml(r['message']).isEmpty
                                    ? '-'
                                    : stripHtml(r['message']),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: AppSizes.fontBody,
                                    height: 1.4,
                                    color: pal.onSurface)),
                            if ((r['page'] ?? '').toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Halaman: ${r['page']}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: AppSizes.fontCaption, color: pal.muted)),
                              ),
                            if (r['resolved_at'] == null &&
                                !_truthy(r['is_resolved']))
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                        minimumSize: const Size(48, 48)),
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
                                        size: 16),
                                    label: const Text('Tandai Ditangani')),
                              ),
                          ]),
                    ),
                  );
                },
              )),
      ),
    );
  }
}

/// Item menu titik tiga berikon premium (aturan baku 2026-12-25).
PopupMenuItem<String> _menuAksi(String value, IconData icon, String label) {
  return PopupMenuItem<String>(
    value: value,
    height: 48,
    child: Row(children: [
      PremiumSoftIcon(icon: icon, size: 30),
      const SizedBox(width: 10),
      Expanded(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: AppSizes.fontBody, fontWeight: FontWeight.w700))),
    ]),
  );
}
