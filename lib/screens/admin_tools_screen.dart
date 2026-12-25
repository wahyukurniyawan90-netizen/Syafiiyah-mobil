import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/card_export.dart';
import '../core/text_clean.dart';
import '../widgets/digital_card_modal.dart';
import '../widgets/premium_form.dart';

/// Alat pengelolaan admin (ide Sandi 2026-12-18): cek data belum
/// lengkap, unduh laporan CSV, kartu pelajar massal per kelas,
/// kenaikan kelas, impor CSV. Data dari /admin/* asli. Kenaikan
/// kelas + impor + pengumuman per kelas butuh API server baru
/// (lihat API_REQUEST.md): UI + validasi + konfirmasi siap, kirim
/// ke server menampilkan balasan server apa adanya, tidak pura-pura
/// berhasil. Tidak ada SPP di mana pun.

Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

String _s(Map<String, dynamic> x, List<String> keys) {
  for (final k in keys) {
    final v = x[k];
    if (v != null && '$v'.trim().isNotEmpty && '$v' != 'null') {
      return '$v'.trim();
    }
  }
  return '';
}

bool _missing(Map<String, dynamic> x, List<String> keys) => _s(x, keys).isEmpty;

String _name(Map<String, dynamic> x) {
  final v = _s(x, ['name', 'student_name', 'teacher_name', 'full_name']);
  if (v.isNotEmpty) return dedupeRepeatedName(v);
  final nested = x['student'] ?? x['user'] ?? x['teacher'];
  if (nested is Map) {
    final n = _s(_m(nested), ['name', 'student_name', 'teacher_name']);
    if (n.isNotEmpty) return dedupeRepeatedName(n);
  }
  return _s(x, ['username']);
}

String _parentPhone(Map<String, dynamic> x) {
  final v = _s(x, ['parent_phone', 'guardian_phone', 'phone_parent']);
  if (v.isNotEmpty) return v;
  final p = x['parent'] ?? x['guardian'];
  if (p is Map) return _s(_m(p), ['phone', 'phone_number', 'wa']);
  return '';
}

String _classOf(Map<String, dynamic> x) {
  final c = x['class'] ?? x['school_class'] ?? x['kelas'];
  if (c is Map) return _s(_m(c), ['name', 'class_name']);
  final name = _s(x, ['class_name', 'kelas', 'class']);
  // Angka saja = id mentah, bukan nama kelas: jangan ditampilkan.
  return RegExp(r'^\d+$').hasMatch(name) ? '' : name;
}

dynamic _classIdOf(Map<String, dynamic> x) {
  final c = x['class'] ?? x['school_class'];
  if (c is Map) return _m(c)['id'];
  return x['class_id'] ?? x['school_class_id'];
}

bool _inClass(Map<String, dynamic> x, Map<String, dynamic> cls) {
  final cid = cls['id'];
  if (cid != null && '${_classIdOf(x)}' == '$cid') return true;
  final cname = _s(cls, ['name', 'class_name']);
  return cname.isNotEmpty && _classOf(x) == cname;
}

PreferredSizeWidget _bar(String title) => premiumAppBar(title: title);

InputDecoration _dec(String label,
        {String? hint, IconData icon = Icons.edit_note_rounded}) =>
    premiumFieldDecoration(label: label, hint: hint, icon: icon);

abstract class _Load<T extends StatefulWidget> extends State<T> {
  bool loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load();
  Future<void> run(Future<void> Function() fn) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await fn();
    } catch (e) {
      error = '$e';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget body(Widget child) {
    if (loading) {
      return PremiumPageBackground(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(top: 64),
          children: [
            PremiumCard(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const CircularProgressIndicator(
                    color: AppColors.emeraldMain),
                const SizedBox(height: 10),
                Text('Memuat data pengelolaan…',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: AppSizes.fontBody,
                        fontWeight: FontWeight.w800,
                        color: context.premium.onSurface)),
                const SizedBox(height: 3),
                Text('Data asli dari server sekolah.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption,
                        color: context.premium.muted)),
              ]),
            ),
          ],
        ),
      );
    }
    if (error != null) {
      return PremiumPageBackground(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppResponsive.pagePadding(context).copyWith(top: 64),
          children: [
            PremiumEmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Data belum bisa dimuat',
              message: error,
              color: AppColors.goldDark,
              actionLabel: 'Coba Lagi',
              actionIcon: Icons.refresh_rounded,
              onAction: load,
            ),
          ],
        ),
      );
    }
    return PremiumPageBackground(child: child);
  }
}

Future<bool> _confirm(BuildContext context, String title, String text,
    {String ok = 'Ya, Lanjutkan'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => PremiumDialog(
      icon: Icons.admin_panel_settings_rounded,
      title: title,
      primaryLabel: ok,
      primaryIcon: Icons.check_rounded,
      onPrimary: () => Navigator.pop(context, true),
      child: Text(text, style: const TextStyle(fontSize: AppSizes.fontCardTitle, height: 1.45)),
    ),
  );
  return r ?? false;
}

void _snack(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

// ------------------------------------------------------------------
// 1. Cek Data Belum Lengkap
// ------------------------------------------------------------------

class AdminDataIncompleteScreen extends StatefulWidget {
  const AdminDataIncompleteScreen({super.key});
  @override
  State<AdminDataIncompleteScreen> createState() => _IncompleteState();
}

class _IncompleteState extends _Load<AdminDataIncompleteScreen> {
  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> teachers = [];

  @override
  Future<void> load() => run(() async {
        final r = await Future.wait([
          ApiClient.instance.getAdminList('/admin/students'),
          ApiClient.instance.getAdminList('/admin/teachers'),
        ]);
        students = r[0].map(_m).toList();
        teachers = r[1].map(_m).toList();
      });

  @override
  Widget build(BuildContext context) {
    final groups = <(String, IconData, List<Map<String, dynamic>>)>[
      (
        'Siswa tanpa HP orang tua/wali',
        Icons.phone_disabled_rounded,
        students.where((x) => _parentPhone(x).isEmpty).toList()
      ),
      (
        'Siswa tanpa foto',
        Icons.image_not_supported_rounded,
        students.where((x) => PersonAvatar.photoOf(x).trim().isEmpty).toList()
      ),
      (
        'Siswa tanpa NIS',
        Icons.badge_rounded,
        students.where((x) => _missing(x, ['nis', 'student_number'])).toList()
      ),
      (
        'Siswa tanpa nama orang tua',
        Icons.family_restroom_rounded,
        students
            .where((x) => _missing(x,
                ['parent_name', 'father_name', 'mother_name', 'guardian_name']))
            .toList()
      ),
      (
        'Guru tanpa NUPTK',
        Icons.badge_rounded,
        teachers.where((x) => _missing(x, ['nuptk', 'nip'])).toList()
      ),
      (
        'Guru tanpa kode guru',
        Icons.qr_code_rounded,
        teachers.where((x) => _missing(x, ['teacher_code', 'code'])).toList()
      ),
      (
        'Guru tanpa no. HP',
        Icons.phone_disabled_rounded,
        teachers.where((x) => _missing(x, ['phone', 'phone_number'])).toList()
      ),
    ];
    final total = groups.fold<int>(0, (a, g) => a + g.$3.length);
    final pal = context.premium;
    return Scaffold(
      appBar: _bar('Cek Data Belum Lengkap'),
      body: ResponsiveContent(
        child: body(RefreshIndicator(
          onRefresh: load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
            children: [
              const PremiumSectionTitle(
                  icon: Icons.fact_check_rounded,
                  title: 'Kelengkapan Data',
                  subtitle: 'Ketuk kelompok untuk melihat namanya.'),
              const SizedBox(height: 10),
              if (students.isEmpty && teachers.isEmpty)
                const PremiumEmptyState(
                  icon: Icons.fact_check_rounded,
                  title: 'Data belum ada dari server',
                  message:
                      'Data siswa & guru belum ada dari server, kelengkapan belum bisa dipastikan.',
                  color: AppColors.goldDark,
                )
              else ...[
                Row(children: [
                  Expanded(
                      child: PremiumKpiTile(
                          icon: Icons.warning_amber_rounded,
                          value: '$total',
                          label: 'Belum Lengkap',
                          color: total == 0
                              ? AppColors.emeraldMain
                              : const Color(0xFFD97706))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: PremiumKpiTile(
                          icon: Icons.groups_rounded,
                          value: '${students.length}',
                          label: 'Siswa',
                          color: AppColors.emeraldMain)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: PremiumKpiTile(
                          icon: Icons.badge_rounded,
                          value: '${teachers.length}',
                          label: 'Guru',
                          color: const Color(0xFF2563EB))),
                ]),
                const SizedBox(height: 8),
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  radius: 20,
                  child: PremiumListRow(
                    icon: total == 0
                        ? Icons.verified_rounded
                        : Icons.fact_check_rounded,
                    iconColor:
                        total == 0 ? AppColors.emeraldMain : AppColors.goldDark,
                    title: total == 0
                        ? 'Semua data utama sudah lengkap.'
                        : '$total data belum lengkap',
                    subtitle: total == 0
                        ? 'Tidak ada kelompok yang perlu dilengkapi.'
                        : 'Dari ${students.length} siswa + ${teachers.length} guru.',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              for (final g in groups) ...[
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 2),
                  radius: 20,
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 8),
                    shape: const Border(),
                    collapsedShape: const Border(),
                    iconColor: pal.muted,
                    collapsedIconColor: pal.muted,
                    leading: PremiumSoftIcon(
                        icon: g.$2,
                        color: g.$3.isEmpty
                            ? AppColors.emeraldMain
                            : const Color(0xFFD97706),
                        size: 38),
                    title: Text(g.$1,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.fontCardTitle,
                            fontWeight: FontWeight.w900,
                            color: pal.onSurface)),
                    trailing: Container(
                      constraints: const BoxConstraints(minWidth: 34),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: (g.$3.isEmpty
                                ? AppColors.emeraldMain
                                : const Color(0xFFD97706))
                            .withValues(alpha: pal.dark ? 0.28 : 0.13),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                            color: (g.$3.isEmpty
                                    ? AppColors.emeraldMain
                                    : const Color(0xFFD97706))
                                .withValues(alpha: 0.5)),
                      ),
                      child: Text('${g.$3.length}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: AppSizes.fontBody,
                              fontWeight: FontWeight.w900,
                              color: pal.dark
                                  ? Color.lerp(
                                      g.$3.isEmpty
                                          ? AppColors.emeraldMain
                                          : const Color(0xFFD97706),
                                      Colors.white,
                                      0.4)
                                  : (g.$3.isEmpty
                                      ? AppColors.emeraldMain
                                      : const Color(0xFFD97706)))),
                    ),
                    children: [
                      if (g.$3.isEmpty)
                        const PremiumListRow(
                          icon: Icons.verified_rounded,
                          title: 'Sudah lengkap semua.',
                        )
                      else
                        for (final x in g.$3.take(60))
                          PremiumListRow(
                            leading: PersonAvatar(
                                name: _name(x),
                                photo: PersonAvatar.photoOf(x),
                                size: 36),
                            title: _name(x),
                            subtitle: [
                              if (_classOf(x).isNotEmpty) _classOf(x),
                              if (_s(x, ['nis']).isNotEmpty)
                                'NIS ${_s(x, ['nis'])}',
                            ].join(' \u2022 '),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        )),
      ),
    );
  }
}

// ------------------------------------------------------------------
// 2. Unduh Laporan CSV (terbuka di Excel)
// ------------------------------------------------------------------

String _csvCell(dynamic v) {
  final s = '${v ?? ''}'.replaceAll('"', '""');
  return '"$s"';
}

String _toCsv(List<String> head, List<List<dynamic>> rows) =>
    [head, ...rows].map((r) => r.map(_csvCell).join(';')).join('\n');

class AdminReportScreen extends StatefulWidget {
  const AdminReportScreen({super.key});
  @override
  State<AdminReportScreen> createState() => _ReportState();
}

class _ReportState extends _Load<AdminReportScreen> {
  String type = 'siswa';
  final Map<String, List<Map<String, dynamic>>> data = {};

  @override
  Future<void> load() => run(() async {
        final r = await Future.wait([
          ApiClient.instance.getAdminList('/admin/students'),
          ApiClient.instance.getAdminList('/admin/teachers'),
          ApiClient.instance.getAdminList('/admin/attendance'),
          ApiClient.instance.getAdminUsers(),
        ]);
        data['siswa'] = r[0].map(_m).toList();
        data['guru'] = r[1].map(_m).toList();
        data['kehadiran'] = r[2].map(_m).toList();
        data['pengguna'] = r[3].map(_m).toList();
      });

  String _csv() {
    final rows = data[type] ?? [];
    switch (type) {
      case 'guru':
        return _toCsv([
          'Nama',
          'Kode Guru',
          'NUPTK',
          'No HP',
          'Email'
        ], [
          for (final x in rows)
            [
              _name(x),
              _s(x, ['teacher_code', 'code']),
              _s(x, ['nuptk']),
              _s(x, ['phone']),
              _s(x, ['email'])
            ]
        ]);
      case 'kehadiran':
        return _toCsv([
          'Nama',
          'Kelas',
          'Tanggal',
          'Status'
        ], [
          for (final x in rows)
            [
              _name(x),
              _classOf(x),
              formatDateId(x['date'] ?? x['attendance_date'] ?? x['created_at'],
                  withTime: false),
              statusLabelId(_s(x, ['status', 'attendance_status']))
            ]
        ]);
      case 'pengguna':
        return _toCsv([
          'Nama',
          'Username',
          'Peran',
          'Aktif'
        ], [
          for (final x in rows)
            [
              _name(x),
              _s(x, ['username']),
              roleLabelId(_s(x, ['school_role', 'role'])),
              fieldValueId('is_active', x['is_active'] ?? x['active'])
            ]
        ]);
      default:
        return _toCsv([
          'Nama',
          'NIS',
          'Kelas',
          'Orang Tua',
          'HP Orang Tua'
        ], [
          for (final x in rows)
            [
              _name(x),
              _s(x, ['nis']),
              _classOf(x),
              _s(x, ['parent_name', 'father_name', 'guardian_name']),
              _parentPhone(x)
            ]
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = (data[type] ?? []).length;
    return Scaffold(
      appBar: _bar('Unduh Laporan'),
      body: ResponsiveContent(
        child: body(ListView(
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            const PremiumSectionTitle(
                icon: Icons.table_chart_rounded,
                title: 'Laporan CSV',
                subtitle:
                    'Dari data asli server, bisa dibuka di Excel / Google Sheets.'),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in const [
                ('siswa', 'Daftar Siswa', Icons.groups_rounded),
                ('guru', 'Daftar Guru', Icons.badge_rounded),
                ('kehadiran', 'Kehadiran', Icons.fact_check_rounded),
                ('pengguna', 'Pengguna', Icons.people_alt_rounded),
              ])
                PremiumFilterChip(
                  label: t.$2,
                  icon: t.$3,
                  selected: type == t.$1,
                  onTap: () => setState(() => type = t.$1),
                ),
            ]),
            const SizedBox(height: 12),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              radius: 20,
              child: PremiumListRow(
                icon: Icons.table_chart_rounded,
                title: '$count baris siap diunduh.',
                subtitle: count == 0
                    ? 'Belum ada data untuk laporan ini dari server.'
                    : 'Ketuk tombol di bawah untuk membagikan file CSV.',
                badge: '$count',
                badgeColor: AppColors.goldDark,
              ),
            ),
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: 'Unduh / Bagikan CSV',
              icon: Icons.download_rounded,
              onPressed: count == 0
                  ? null
                  : () async {
                      try {
                        final bytes = utf8.encode('\uFEFF${_csv()}');
                        await Share.shareXFiles([
                          XFile.fromData(Uint8List.fromList(bytes),
                              name: 'laporan-$type.csv', mimeType: 'text/csv')
                        ], text: 'Laporan $type Syafiiyah Mobile');
                      } catch (e) {
                        if (context.mounted) {
                          _snack(context, 'Gagal membagikan CSV: $e');
                        }
                      }
                    },
            ),
            const SizedBox(height: 10),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              radius: 20,
              child: PremiumListRow(
                icon: Icons.copy_rounded,
                iconColor: AppColors.goldDark,
                title: 'Salin Isi CSV',
                subtitle: 'Tempel langsung ke Excel / Google Sheets.',
                onTap: count == 0
                    ? null
                    : () async {
                        try {
                          await Clipboard.setData(ClipboardData(text: _csv()));
                          if (context.mounted) _snack(context, 'CSV disalin.');
                        } catch (e) {
                          if (context.mounted) {
                            _snack(context, 'Gagal menyalin CSV: $e');
                          }
                        }
                      },
              ),
            ),
          ],
        )),
      ),
    );
  }
}

// ------------------------------------------------------------------
// 3. Kartu Pelajar Massal per Kelas
// ------------------------------------------------------------------

class AdminBulkCardsScreen extends StatefulWidget {
  const AdminBulkCardsScreen({super.key});
  @override
  State<AdminBulkCardsScreen> createState() => _BulkCardsState();
}

class _BulkCardsState extends _Load<AdminBulkCardsScreen> {
  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> classes = [];
  Map<String, dynamic>? cls;
  bool _exporting = false;
  String _progress = '';

  /// Data siswa admin -> kunci kartu v12 yang sama dengan kartu siswa.
  /// Field kosong tidak dikirim agar bawaan kartu (nama sekolah, NPSN,
  /// kepala sekolah) tetap tampil; foto kosong jujur jadi ikon orang.
  Map<String, dynamic> _cardData(Map<String, dynamic> x) {
    final birth = [
      _s(x, ['birth_place', 'tempat_lahir']),
      _s(x, ['birth_date', 'tanggal_lahir', 'date_of_birth']),
    ].where((e) => e.isNotEmpty).join(', ');
    final data = <String, dynamic>{
      'name': _name(x),
      'nis': _s(x, ['nis', 'student_number']),
      'nisn': _s(x, ['nisn']),
      'birth_info': _s(x, ['birth_info', 'ttl']).isNotEmpty
          ? _s(x, ['birth_info', 'ttl'])
          : birth,
      'address': _s(x, ['address', 'alamat']),
      'major_name':
          _s(x, ['major_name', 'major', 'keahlian', 'jurusan']).isNotEmpty
              ? _s(x, ['major_name', 'major', 'keahlian', 'jurusan'])
              : _classOf(x),
      'photo': _s(x, ['photo_url', 'photo', 'foto']),
      'verification_url':
          _s(x, ['verification_url', 'barcode_payload']).isNotEmpty
              ? _s(x, ['verification_url', 'barcode_payload'])
              : _s(x, ['nis', 'id', 'username']),
      'verification_code': _s(x, ['verification_code', 'kode_verifikasi']),
      'academic_year': _s(x, ['academic_year', 'tahun_ajaran']),
      'status': _s(x, ['status']),
    };
    data.removeWhere((_, v) => '$v'.trim().isEmpty);
    return data;
  }

  bool _hasPhoto(Map<String, dynamic> x) =>
      _s(x, ['photo_url', 'photo', 'foto']).isNotEmpty;

  String _fileBase(Map<String, dynamic> x) {
    final nis = _s(x, ['nis', 'id']).replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    final name = _name(x)
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return [if (nis.isNotEmpty) nis, if (name.isNotEmpty) name].join('-');
  }

  /// Render satu wajah kartu v12 di luar layar lalu tangkap tepat
  /// 1011x638 piksel (CR80 300dpi, ukuran KTP). Mengembalikan PNG
  /// untuk gambar dan piksel RGB untuk halaman PDF.
  Future<({Uint8List png, CardPdfPage page})> _capture(
      Map<String, dynamic> data, bool back) async {
    final overlay = Overlay.of(context);
    final ctx = context;
    final photo = ApiClient.resolveMediaUrl('${data['photo'] ?? ''}');
    if (photo.isNotEmpty) {
      try {
        await precacheImage(NetworkImage(photo), ctx)
            .timeout(const Duration(seconds: 8));
      } catch (_) {
        // Foto gagal dimuat: kartu tampil ikon orang, jujur apa adanya.
      }
    }
    for (final asset in const [
      'assets/images/logo-pondok-al-fadly.png',
      'assets/images/logo-smk-salafiyah.png',
    ]) {
      try {
        await precacheImage(AssetImage(asset), ctx);
      } catch (_) {}
    }
    if (!mounted) throw StateError('Halaman ditutup.');
    final key = GlobalKey();
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -1400,
        top: 0,
        child: Material(
          color: Colors.white,
          child: RepaintBoundary(
            key: key,
            // 380 x 239,80 dp ditangkap pada rasio 1011/380 menjadi
            // tepat 1011 x 638 piksel.
            child: SizedBox(
              width: 380,
              height: 638 * 380 / 1011,
              child: StudentCardFace(data: data, back: back),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('Kartu belum siap dirender.');
      final image = await boundary.toImage(pixelRatio: 1011 / 380);
      final pngData = await image.toByteData(format: ui.ImageByteFormat.png);
      final rawData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (pngData == null || rawData == null) {
        throw StateError('Gagal membuat gambar kartu.');
      }
      final rgba = rawData.buffer.asUint8List();
      final rgb = Uint8List(image.width * image.height * 3);
      for (var i = 0, j = 0; i < rgba.length; i += 4, j += 3) {
        rgb[j] = rgba[i];
        rgb[j + 1] = rgba[i + 1];
        rgb[j + 2] = rgba[i + 2];
      }
      return (
        png: pngData.buffer.asUint8List(),
        page: CardPdfPage(rgb, image.width, image.height),
      );
    } finally {
      entry.remove();
    }
  }

  Future<void> _exportPdf(List<Map<String, dynamic>> list) async {
    if (_exporting || list.isEmpty) return;
    setState(() {
      _exporting = true;
      _progress = 'Menyiapkan PDF kartu…';
    });
    try {
      final pages = <CardPdfPage>[];
      for (var i = 0; i < list.length; i++) {
        if (mounted) {
          setState(() =>
              _progress = 'Membuat PDF: siswa ${i + 1} dari ${list.length}…');
        }
        final data = _cardData(list[i]);
        pages.add((await _capture(data, false)).page);
        pages.add((await _capture(data, true)).page);
      }
      final kelas = _s(cls ?? {}, ['name', 'class_name'])
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
      await Share.shareXFiles([
        XFile.fromData(buildCardsPdf(pages),
            name: 'kartu-pelajar-$kelas.pdf', mimeType: 'application/pdf')
      ], text: 'Kartu Pelajar siap cetak (PDF ukuran KTP)');
    } catch (e) {
      if (mounted) _snack(context, 'Gagal membuat PDF kartu: $e');
    } finally {
      if (mounted) {
        setState(() {
          _exporting = false;
          _progress = '';
        });
      }
    }
  }

  Future<void> _exportZip(List<Map<String, dynamic>> list) async {
    if (_exporting || list.isEmpty) return;
    setState(() {
      _exporting = true;
      _progress = 'Menyiapkan gambar kartu…';
    });
    try {
      final files = <String, Uint8List>{};
      for (var i = 0; i < list.length; i++) {
        if (mounted) {
          setState(() => _progress =
              'Membuat gambar: siswa ${i + 1} dari ${list.length}…');
        }
        final data = _cardData(list[i]);
        final base = _fileBase(list[i]);
        files['$base-depan.png'] = (await _capture(data, false)).png;
        files['$base-belakang.png'] = (await _capture(data, true)).png;
      }
      final kelas = _s(cls ?? {}, ['name', 'class_name'])
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
      await Share.shareXFiles([
        XFile.fromData(buildZip(files),
            name: 'kartu-pelajar-$kelas.zip', mimeType: 'application/zip')
      ], text: 'Gambar Kartu Pelajar PNG ukuran KTP (1011x638)');
    } catch (e) {
      if (mounted) _snack(context, 'Gagal membuat gambar kartu: $e');
    } finally {
      if (mounted) {
        setState(() {
          _exporting = false;
          _progress = '';
        });
      }
    }
  }

  Future<void> _exportOne(Map<String, dynamic> x) async {
    if (_exporting) return;
    setState(() {
      _exporting = true;
      _progress = 'Menyiapkan gambar ${_name(x)}…';
    });
    try {
      final data = _cardData(x);
      final base = _fileBase(x);
      final front = await _capture(data, false);
      final back = await _capture(data, true);
      await Share.shareXFiles([
        XFile.fromData(front.png,
            name: '$base-depan.png', mimeType: 'image/png'),
        XFile.fromData(back.png,
            name: '$base-belakang.png', mimeType: 'image/png'),
      ], text: 'Kartu Pelajar ${_name(x)} (PNG ukuran KTP)');
    } catch (e) {
      if (mounted) _snack(context, 'Gagal membuat gambar kartu: $e');
    } finally {
      if (mounted) {
        setState(() {
          _exporting = false;
          _progress = '';
        });
      }
    }
  }

  @override
  Future<void> load() => run(() async {
        final r = await Future.wait([
          ApiClient.instance.getAdminList('/admin/students'),
          ApiClient.instance.getAdminList('/admin/classes'),
        ]);
        students = r[0].map(_m).toList();
        classes = r[1].map(_m).toList();
        cls = classes.isNotEmpty ? classes.first : null;
      });

  @override
  Widget build(BuildContext context) {
    final list = cls == null
        ? students
        : students.where((x) => _inClass(x, cls!)).toList();
    final className = _s(cls ?? {}, ['name', 'class_name']);
    final noPhoto = list.where((x) => !_hasPhoto(x)).length;
    return Scaffold(
      appBar: _bar('Kartu Pelajar Massal'),
      body: ResponsiveContent(
        child: body(ListView(
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            const PremiumSectionTitle(
                icon: Icons.badge_rounded,
                title: 'Kartu per Kelas',
                subtitle:
                    'PDF siap cetak atau PNG ukuran KTP, depan + belakang.'),
            const SizedBox(height: 12),
            PremiumDropdownField<Map<String, dynamic>>(
              isExpanded: true,
              value: cls,
              decoration: _dec('Pilih Kelas', icon: Icons.meeting_room_rounded),
              items: [
                for (final c in classes)
                  DropdownMenuItem(
                      value: c,
                      child: Text(_s(c, ['name', 'class_name']),
                          maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => cls = v),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: PremiumKpiTile(
                      icon: Icons.badge_rounded,
                      value: '${list.length}',
                      label: 'Kartu $className',
                      color: AppColors.emeraldMain)),
              const SizedBox(width: 8),
              Expanded(
                  child: PremiumKpiTile(
                      icon: Icons.image_not_supported_rounded,
                      value: '$noPhoto',
                      label: 'Foto Belum Ada',
                      color: AppColors.goldDark)),
            ]),
            const SizedBox(height: 10),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              radius: 20,
              child: PremiumListRow(
                icon: Icons.print_rounded,
                iconColor: AppColors.goldDark,
                title:
                    '${list.length} kartu siswa kelas $className siap dicetak.',
                subtitle:
                    'Untuk percetakan pilih PDF siap cetak atau gambar PNG ukuran KTP (1011x638), depan + belakang tiap siswa. $noPhoto siswa fotonya belum tersedia dari server, tampil ikon orang.',
              ),
            ),
            const SizedBox(height: 12),
            PremiumPrimaryButton(
              label: 'Unduh PDF Siap Cetak (Semua Siswa)',
              icon: Icons.picture_as_pdf_rounded,
              loading: _exporting,
              onPressed:
                  list.isEmpty || _exporting ? null : () => _exportPdf(list),
            ),
            const SizedBox(height: 10),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              radius: 20,
              child: PremiumListRow(
                icon: Icons.folder_zip_rounded,
                iconColor: const Color(0xFF2563EB),
                title: 'Unduh Gambar PNG Semua (ZIP)',
                subtitle: 'Satu berkas ZIP berisi PNG tiap siswa.',
                onTap:
                    list.isEmpty || _exporting ? null : () => _exportZip(list),
              ),
            ),
            const SizedBox(height: 8),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              radius: 20,
              child: PremiumListRow(
                icon: Icons.share_rounded,
                iconColor: const Color(0xFF0F766E),
                title: 'Bagikan Daftar Cetak',
                subtitle: 'Daftar nama + NIS kelas ini.',
                onTap: list.isEmpty || _exporting
                    ? null
                    : () async {
                        try {
                          await Share.share(
                              'Kartu Pelajar $className\n'
                              '${list.map((x) => '${_name(x)} \u2022 NIS ${_s(x, [
                                        'nis'
                                      ])}').join('\n')}',
                              subject: 'Kartu Pelajar Massal');
                        } catch (e) {
                          if (context.mounted) {
                            _snack(context, 'Gagal membagikan daftar: $e');
                          }
                        }
                      },
              ),
            ),
            if (_progress.isNotEmpty) ...[
              const SizedBox(height: 10),
              PremiumCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                radius: 20,
                child: Row(children: [
                  const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(_progress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: AppSizes.chipFont,
                              fontWeight: FontWeight.w800,
                              color: context.premium.onSurface))),
                ]),
              ),
            ],
            const SizedBox(height: 12),
            if (list.isEmpty)
              const PremiumEmptyState(
                icon: Icons.badge_rounded,
                title: 'Belum ada siswa',
                message: 'Belum ada siswa di kelas ini dari server.',
                color: AppColors.goldDark,
              )
            else
              for (final x in list) ...[
                PremiumCard(
                  padding: const EdgeInsets.all(11),
                  radius: 20,
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.goldMain)),
                      child: QrImageView(
                        data: _s(x, ['nis', 'id', 'username']),
                        size: 52,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(_name(x),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppSizes.buttonFont,
                                  fontWeight: FontWeight.w900,
                                  color: context.premium.onSurface)),
                          Text(
                              'NIS ${_s(x, [
                                    'nis'
                                  ])} \u2022 ${_classOf(x).isEmpty ? className : _classOf(x)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppSizes.fontCaption, color: context.premium.muted)),
                          Text("SMK Salafiyah Syafi'iyah",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppSizes.fontSmall,
                                  fontWeight: FontWeight.w800,
                                  color: context.premium.dark
                                      ? AppColors.goldLight
                                      : AppColors.emeraldMain)),
                        ])),
                    IconButton(
                      tooltip:
                          'Unduh gambar kartu siswa ini (PNG depan+belakang)',
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      onPressed: _exporting ? null : () => _exportOne(x),
                      icon: const Icon(Icons.download_rounded,
                          color: AppColors.emeraldMain),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
              ],
          ],
        )),
      ),
    );
  }
}

// ------------------------------------------------------------------
// 4. Kenaikan Kelas (butuh API server, lihat API_REQUEST.md)
// ------------------------------------------------------------------

class AdminPromotionScreen extends StatefulWidget {
  const AdminPromotionScreen({super.key});
  @override
  State<AdminPromotionScreen> createState() => _PromotionState();
}

class _PromotionState extends _Load<AdminPromotionScreen> {
  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> classes = [];
  Map<String, dynamic>? from;
  Map<String, dynamic>? to;
  final _year = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _year.dispose();
    super.dispose();
  }

  @override
  Future<void> load() => run(() async {
        final r = await Future.wait([
          ApiClient.instance.getAdminList('/admin/students'),
          ApiClient.instance.getAdminList('/admin/classes'),
        ]);
        students = r[0].map(_m).toList();
        classes = r[1].map(_m).toList();
        // Pilihan awal KOSONG: admin wajib memilih sendiri agar
        // tidak salah kelas karena bawaan.
        from = null;
        to = null;
        if (_year.text.trim().isEmpty) {
          final now = DateTime.now();
          _year.text = '${now.year}/${now.year + 1}';
        }
      });

  @override
  Widget build(BuildContext context) {
    final affected = from == null
        ? <Map<String, dynamic>>[]
        : students.where((x) => _inClass(x, from!)).toList();
    final count = affected.length;
    Widget drop(String label, Map<String, dynamic>? value,
            ValueChanged<Map<String, dynamic>?> onChanged) =>
        PremiumDropdownField<Map<String, dynamic>>(
          isExpanded: true,
          value: value,
          decoration: _dec(label, icon: Icons.meeting_room_rounded),
          items: [
            for (final c in classes)
              DropdownMenuItem(
                  value: c,
                  child: Text(_s(c, ['name', 'class_name']),
                      maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: onChanged,
        );
    return Scaffold(
      appBar: _bar('Kenaikan Kelas'),
      body: ResponsiveContent(
        child: body(ListView(
          padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
          children: [
            const PremiumSectionTitle(
                icon: Icons.trending_up_rounded,
                title: 'Naikkan Satu Kelas',
                subtitle: 'Periksa jumlah siswanya, lalu konfirmasi.'),
            const SizedBox(height: 12),
            const PremiumCard(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              radius: 20,
              child: PremiumListRow(
                icon: Icons.school_rounded,
                title: 'Satu kelas sekaligus ke kelas berikutnya.',
                subtitle:
                    'Proses akhir dijalankan server sekolah sesudah konfirmasi.',
              ),
            ),
            const SizedBox(height: 12),
            drop('Dari Kelas (wajib pilih)', from,
                (v) => setState(() => from = v)),
            const SizedBox(height: 10),
            drop('Naik Ke Kelas (wajib pilih)', to,
                (v) => setState(() => to = v)),
            const SizedBox(height: 10),
            TextFormField(
              controller: _year,
              decoration: _dec('Tahun Ajaran Baru', hint: '2027/2028'),
            ),
            const SizedBox(height: 12),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              radius: 20,
              child: Column(children: [
                PremiumListRow(
                  icon: Icons.groups_rounded,
                  iconColor: AppColors.goldDark,
                  title: from == null
                      ? 'Pilih kelas asal dulu'
                      : '$count siswa akan dinaikkan.',
                  subtitle: from == null
                      ? 'Untuk melihat siswa yang terdampak.'
                      : affected
                          .map(_name)
                          .where((n) => n.isNotEmpty)
                          .join(', '),
                  badge: from == null ? null : '$count',
                  badgeColor: AppColors.goldDark,
                ),
              ]),
            ),
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: 'Proses Kenaikan Kelas',
              icon: Icons.trending_up_rounded,
              loading: _sending,
              onPressed: _sending || from == null || to == null || count == 0
                  ? null
                  : () async {
                      if (from!['id'] == to!['id']) {
                        _snack(
                            context, 'Kelas asal dan tujuan tidak boleh sama.');
                        return;
                      }
                      if (!RegExp(r'^\d{4}/\d{4}$')
                          .hasMatch(_year.text.trim())) {
                        _snack(
                            context, 'Tahun ajaran harus seperti 2027/2028.');
                        return;
                      }
                      final ok = await _confirm(
                          context,
                          'Naikkan $count siswa?',
                          'Dari ${_s(from!, ['name', 'class_name'])} ke '
                              '${_s(to!, [
                                'name',
                                'class_name'
                              ])}, tahun ajaran ${_year.text.trim()}. '
                              'Siswa terdampak: ${affected.map(_name).where((n) => n.isNotEmpty).join(', ')}. '
                              'Tindakan ini mengubah data kelas siswa di server.',
                          ok: 'Ya, Naikkan');
                      if (!ok || !context.mounted) return;
                      setState(() => _sending = true);
                      try {
                        await ApiClient.instance.promoteAdminClass(
                            fromClassId: from!['id'],
                            toClassId: to!['id'],
                            academicYear: _year.text.trim());
                        if (context.mounted) {
                          _snack(context, 'Kenaikan kelas berhasil.');
                          await load();
                        }
                      } catch (e) {
                        if (context.mounted) {
                          _snack(context,
                              'Server belum menjalankan kenaikan kelas: $e');
                        }
                      } finally {
                        if (mounted) setState(() => _sending = false);
                      }
                    },
            ),
          ],
        )),
      ),
    );
  }
}

// ------------------------------------------------------------------
// 5. Impor Siswa/Guru dari CSV (Excel disimpan sebagai CSV)
// ------------------------------------------------------------------

class AdminImportScreen extends StatefulWidget {
  const AdminImportScreen({super.key});
  @override
  State<AdminImportScreen> createState() => _ImportState();
}

class _ImportState extends State<AdminImportScreen> {
  final _text = TextEditingController();
  String role = 'siswa';
  List<Map<String, String>> rows = [];
  List<String> errors = [];
  bool _sending = false;

  static const templateSiswa =
      'nama;username;nis;kelas\nContoh Siswa;contoh.siswa;1001;TKJ X';
  static const templateGuru =
      'nama;username;kode_guru;nuptk\nContoh Guru;contoh.guru;G1;1234567890';

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Parser CSV sederhana yang menghormati sel berkuotasi
  /// ("nama; dengan titik koma", kutip dobel "" = satu kutip).
  List<List<String>> _parseCsv(String text, String sep) {
    final out = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (quoted) {
        if (ch == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          cell.write(ch);
        }
      } else if (ch == '"' && cell.toString().trim().isEmpty) {
        quoted = true;
        cell.clear();
      } else if (ch == sep) {
        row.add(cell.toString().trim());
        cell.clear();
      } else if (ch == '\n' || ch == '\r') {
        if (ch == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        row.add(cell.toString().trim());
        cell.clear();
        if (row.any((c) => c.isNotEmpty)) out.add(row);
        row = <String>[];
      } else {
        cell.write(ch);
      }
    }
    row.add(cell.toString().trim());
    if (row.any((c) => c.isNotEmpty)) out.add(row);
    return out;
  }

  void _resetParsed() {
    if (rows.isEmpty && errors.isEmpty) return;
    setState(() {
      rows = [];
      errors = [];
    });
  }

  void _parse() {
    // Buang BOM (sering ikut dari Excel) agar kolom pertama terbaca.
    final text = _text.text.replaceAll('\uFEFF', '');
    final firstLine = text
        .split('\n')
        .firstWhere((e) => e.trim().isNotEmpty, orElse: () => '');
    final sep = firstLine.contains(';') ? ';' : ',';
    final lines = _parseCsv(text, sep);
    rows = [];
    errors = [];
    if (lines.length < 2) {
      errors = ['Tempel data CSV: baris pertama judul kolom, lalu datanya.'];
      setState(() {});
      return;
    }
    final head = lines.first.map((e) => e.trim().toLowerCase()).toList();
    final seen = <String>{};
    for (var i = 1; i < lines.length; i++) {
      final cells = lines[i];
      final row = <String, String>{
        for (var j = 0; j < head.length && j < cells.length; j++)
          head[j]: cells[j]
      };
      final name = row['nama'] ?? row['name'] ?? '';
      final username = row['username'] ?? '';
      if (name.isEmpty) errors.add('Baris ${i + 1}: nama kosong.');
      if (username.length < 3 || username.contains(' ')) {
        errors.add('Baris ${i + 1}: username minimal 3 huruf tanpa spasi.');
      }
      if (!seen.add(username)) {
        errors.add('Baris ${i + 1}: username dobel ($username).');
      }
      if (role == 'siswa' && (row['nis'] ?? '').isEmpty) {
        errors.add('Baris ${i + 1}: NIS kosong.');
      }
      rows.add(row);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    return Scaffold(
      appBar: _bar('Impor dari Excel / CSV'),
      body: PremiumPageBackground(
        child: ResponsiveContent(
          child: ListView(
            padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
            children: [
              const PremiumSectionTitle(
                  icon: Icons.upload_file_rounded,
                  title: 'Impor Akun dari CSV',
                  subtitle: 'Periksa datanya dulu, baru kirim ke server.'),
              const SizedBox(height: 12),
              const PremiumCard(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                radius: 20,
                child: PremiumListRow(
                  icon: Icons.table_chart_rounded,
                  iconColor: AppColors.goldDark,
                  title: 'Dari Excel: File \u2192 Save As \u2192 CSV.',
                  subtitle:
                      'Buka file CSV, salin isinya, tempel di bawah. Kata sandi awal dibuat server dan wajib diganti pengguna saat pertama masuk.',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                PremiumFilterChip(
                  label: 'Siswa',
                  icon: Icons.groups_rounded,
                  selected: role == 'siswa',
                  onTap: () {
                    setState(() => role = 'siswa');
                    _resetParsed();
                  },
                ),
                PremiumFilterChip(
                  label: 'Guru',
                  icon: Icons.badge_rounded,
                  selected: role == 'guru',
                  onTap: () {
                    setState(() => role = 'guru');
                    _resetParsed();
                  },
                ),
                PremiumFilterChip(
                  label: 'Salin Contoh Format',
                  icon: Icons.copy_rounded,
                  selected: false,
                  onTap: () async {
                    try {
                      await Clipboard.setData(ClipboardData(
                          text:
                              role == 'siswa' ? templateSiswa : templateGuru));
                      if (context.mounted) {
                        _snack(context, 'Contoh format disalin.');
                      }
                    } catch (e) {
                      if (context.mounted) {
                        _snack(context, 'Gagal menyalin contoh: $e');
                      }
                    }
                  },
                ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: _text,
                maxLines: 8,
                onChanged: (_) => _resetParsed(),
                decoration: _dec('Tempel data CSV di sini',
                    hint: role == 'siswa' ? templateSiswa : templateGuru,
                    icon: Icons.content_paste_rounded),
              ),
              const SizedBox(height: 12),
              PremiumPrimaryButton(
                label: 'Periksa Data Dulu',
                icon: Icons.fact_check_rounded,
                onPressed: _parse,
              ),
              if (errors.isNotEmpty) ...[
                const SizedBox(height: 12),
                PremiumCard(
                  padding: const EdgeInsets.all(11),
                  radius: 20,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const PremiumSoftIcon(
                              icon: Icons.error_outline_rounded,
                              color: Color(0xFFDC2626),
                              size: 36),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text('Ada yang harus diperbaiki:',
                                style: TextStyle(
                                    fontSize: AppSizes.fontCardTitle,
                                    fontWeight: FontWeight.w900,
                                    color: pal.dark
                                        ? const Color(0xFFFCA5A5)
                                        : const Color(0xFFDC2626))),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        for (final e in errors.take(20))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('\u2022 $e',
                                style: TextStyle(
                                    fontSize: AppSizes.chipFont,
                                    height: 1.35,
                                    color: pal.onSurface)),
                          ),
                      ]),
                ),
              ],
              if (rows.isNotEmpty && errors.isEmpty) ...[
                const SizedBox(height: 12),
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                  radius: 20,
                  child: Column(children: [
                    PremiumListRow(
                      icon: Icons.verified_rounded,
                      title: '${rows.length} baris siap diimpor sebagai $role:',
                      badge: '${rows.length}',
                    ),
                    for (final r in rows.take(20))
                      PremiumListRow(
                        leading: PersonAvatar(
                            name: r['nama'] ?? r['name'] ?? '', size: 34),
                        title: r['nama'] ?? r['name'] ?? '',
                        subtitle: '@${r['username'] ?? ''}',
                      ),
                    if (rows.length > 20)
                      PremiumListRow(
                        icon: Icons.more_horiz_rounded,
                        iconColor: AppColors.goldDark,
                        title: '\u2026dan ${rows.length - 20} lainnya.',
                      ),
                  ]),
                ),
                const SizedBox(height: 12),
                PremiumPrimaryButton(
                  label: 'Impor ke Server',
                  icon: Icons.upload_file_rounded,
                  loading: _sending,
                  onPressed: _sending
                      ? null
                      : () async {
                          final ok = await _confirm(
                              context,
                              'Impor ${rows.length} $role?',
                              'Akun baru akan dibuat di server dari data '
                                  'yang sudah diperiksa. Pastikan tidak ada '
                                  'nama/username yang salah.',
                              ok: 'Ya, Impor');
                          if (!ok || !context.mounted) return;
                          setState(() => _sending = true);
                          try {
                            await ApiClient.instance
                                .importAdminUsers(role: role, rows: rows);
                            if (context.mounted) {
                              _snack(context, 'Impor berhasil.');
                            }
                          } catch (e) {
                            if (context.mounted) {
                              _snack(context,
                                  'Server belum menjalankan impor: $e');
                            }
                          } finally {
                            if (mounted) setState(() => _sending = false);
                          }
                        },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
