import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/premium_form.dart';
import 'api_features_screen.dart' show fmtDateId;
import 'bk_records_screen.dart';
import 'bolos_jam_screen.dart';

/// Peringatan Alfa — untuk wali kelas, guru BK, kepala
/// sekolah, admin, dan pengurus OSIS (ketua/wakil/sekretaris/
/// kedisiplinan/keamanan). Alfa dihitung per HARI dalam satu
/// semester dari presensi guru (status A), tanggal yang ada
/// izin/sakit disetujui tidak dihitung. Ambang: 2 hari pantau,
/// 3–4 Peringatan 1, 5–6 Peringatan 2, 7+ Perlu BK.
/// OSIS bisa melaporkan ke pembina OSIS / guru kesiswaan dari
/// detail siswa. Server menegakkan hak yang sama (403).
class AlfaWarningScreen extends StatefulWidget {
  final List<Map<String, dynamic>>? previewItems;
  final String previewRoleLabel;
  const AlfaWarningScreen(
      {super.key, this.previewItems, this.previewRoleLabel = ''});

  @override
  State<AlfaWarningScreen> createState() => _AlfaWarningScreenState();
}

/// Loading berlabel dalam kartu premium (bukan spinner telanjang).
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

/// Chip status tint lembut terbaca terang+gelap (pengganti chip
/// latar pastel terkunci terang).
Widget _statusChip(String label, Color fg) => Builder(
      builder: (context) {
        final pal = context.premium;
        final tone = pal.dark ? Color.lerp(fg, Colors.white, 0.42)! : fg;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              fg.withValues(alpha: pal.dark ? 0.32 : 0.14),
              AppColors.goldMain.withValues(alpha: pal.dark ? 0.12 : 0.08),
            ]),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: fg.withValues(alpha: 0.5)),
          ),
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: AppSizes.fontSmall,
                  fontWeight: FontWeight.w900,
                  color: tone)),
        );
      },
    );

/// Chip aksi laporan premium, label utuh, sentuh >=48dp.
Widget _reportChip({
  required IconData icon,
  required String label,
  required Color color,
  required VoidCallback onTap,
}) =>
    Builder(builder: (context) {
      final pal = context.premium;
      return Semantics(
        button: true,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  color.withValues(alpha: pal.dark ? 0.30 : 0.13),
                  AppColors.goldMain
                      .withValues(alpha: pal.dark ? 0.12 : 0.07),
                ]),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: color.withValues(alpha: pal.dark ? 0.55 : 0.4)),
              ),
              child: Row(children: [
                PremiumSoftIcon(icon: icon, color: color, size: 36),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(label,
                      maxLines: 3,
                      style: TextStyle(
                          fontSize: AppSizes.fontCardTitle,
                          height: 1.25,
                          fontWeight: FontWeight.w900,
                          color: pal.onSurface)),
                ),
              ]),
            ),
          ),
        ),
      );
    });

class _AlfaWarningScreenState extends State<AlfaWarningScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  String _filter = 'semua';
  String _roleLabel = '';

  bool get _preview => widget.previewItems != null;

  @override
  void initState() {
    super.initState();
    if (_preview) {
      _items = widget.previewItems!;
      _roleLabel = widget.previewRoleLabel;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getAlfaWarnings();
      if (!mounted) return;
      setState(() {
        _items = res;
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

  static int _count(Map<String, dynamic> it) => it['alfa_days'] is num
      ? (it['alfa_days'] as num).toInt()
      : int.tryParse('${it['alfa_days']}') ?? 0;

  static (String, Color, Color) _level(int n) {
    if (n >= 7) {
      return ('Perlu BK', const Color(0xFFB91C1C), const Color(0xFFFEE2E2));
    }
    if (n >= 5) {
      return ('Peringatan 2', const Color(0xFFC2410C), const Color(0xFFFFEDD5));
    }
    if (n >= 3) {
      return ('Peringatan 1', AppColors.goldDark, AppColors.goldSoft);
    }
    return ('Pantau', AppColors.emeraldMain, AppColors.emeraldSoft);
  }

  List<Map<String, dynamic>> get _shown => _items.where((it) {
        final n = _count(it);
        return switch (_filter) {
          'bk' => n >= 7,
          'p2' => n >= 5 && n < 7,
          'p1' => n >= 3 && n < 5,
          'pantau' => n < 3,
          _ => true,
        };
      }).toList();

  bool get _isOsisViewer => _preview
      ? _roleLabel.toLowerCase().contains('osis')
      : ApiClient.instance.canAccessOsis && !ApiClient.instance.canAccessBk;

  @override
  Widget build(BuildContext context) {
    final perluBk = _items.where((e) => _count(e) >= 7).length;
    final peringatan =
        _items.where((e) => _count(e) >= 3 && _count(e) < 7).length;
    final pal = context.premium;
    return Scaffold(
      appBar: premiumAppBar(title: 'Peringatan Alfa'),
      body: PremiumPageBackground(
          child: RefreshIndicator(
        onRefresh: _preview ? () async {} : _load,
        color: AppColors.emeraldDeep,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            _summary(perluBk, peringatan),
            const SizedBox(height: 10),
            PremiumCard(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BolosJamScreen())),
              child: PremiumListRow(
                icon: Icons.schedule_rounded,
                iconColor: AppColors.goldDark,
                title: 'Pantauan Bolos Jam',
                subtitle:
                    'Hadir jam awal, alfa jam berikutnya. Belum dicek guru bukan alfa.',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 7, runSpacing: 7, children: [
              for (final (v, label) in const [
                ('semua', 'Semua'),
                ('bk', 'Perlu BK'),
                ('p2', 'Peringatan 2'),
                ('p1', 'Peringatan 1'),
                ('pantau', 'Pantau'),
              ])
                PremiumFilterChip(
                  label: label,
                  selected: _filter == v,
                  onTap: () => setState(() => _filter = v),
                ),
            ]),
            const SizedBox(height: 10),
            if (_loading)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: _loadingCard('Memuat peringatan alfa…'),
              )
            else if (_error != null)
              _empty(Icons.cloud_off_rounded,
                  'Peringatan alfa belum bisa dimuat.\n$_error')
            else if (_shown.isEmpty)
              _empty(Icons.verified_rounded,
                  'Tidak ada siswa alfa 2 hari atau lebih.\nAlhamdulillah, kehadiran aman.')
            else
              Container(
                decoration: context.premium.cardDecoration(radius: 22),
                child: Column(children: [
                  for (var i = 0; i < _shown.length; i++) ...[
                    if (i > 0)
                      Divider(height: 1, indent: 62, color: pal.border),
                    _row(_shown[i]),
                  ],
                ]),
              ),
            const SizedBox(height: 10),
            Text(
              'Alfa dihitung per hari dalam satu semester dari presensi guru. '
              'Tanggal yang ada izin/sakit disetujui tidak dihitung. '
              'Notifikasi otomatis terkirim ke wali kelas, BK, dan OSIS '
              'saat alfa mencapai 3, 5, dan 7 hari.',
              style: TextStyle(
                  fontSize: AppSizes.fontBody, height: 1.45, color: pal.muted),
            ),
            if (_preview)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Render data contoh — di HP data asli server.',
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDark)),
              ),
          ],
        ),
          )),
    );
  }

  Widget _summary(int perluBk, int peringatan) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [
          AppColors.emeraldDark,
          AppColors.emeraldDeep,
          AppColors.emeraldMain,
        ]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldMain, width: 1.2),
      ),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.goldMain.withValues(alpha: 0.22),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.goldLight),
          ),
          child: const Icon(Icons.warning_amber_rounded,
              color: AppColors.goldLight, size: 23),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _items.isEmpty
                    ? 'Tidak ada peringatan alfa'
                    : '${_items.length} siswa perlu perhatian',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: AppSizes.fontTitle),
              ),
              Text(
                'Perlu BK $perluBk • Peringatan $peringatan • '
                'ambang 3 hari alfa/semester',
                style:
                    const TextStyle(color: Color(0xFFD1FAE5), fontSize: AppSizes.fontBody),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _empty(IconData icon, String text) {
    final parts = text.split('\n');
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: PremiumEmptyState(
        icon: icon,
        title: parts.first,
        message: parts.length > 1 ? parts.sublist(1).join(' ') : null,
      ),
    );
  }

  Widget _row(Map<String, dynamic> it) {
    final pal = context.premium;
    final n = _count(it);
    final (label, fg, bg) = _level(n);
    final tone = pal.dark ? Color.lerp(fg, Colors.white, 0.42)! : fg;
    final name = '${it['student_name'] ?? 'Siswa'}';
    final last = fmtDateId(it['last_alfa_date']);
    return InkWell(
      onTap: () => _detail(it),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          PersonAvatar(name: name, photo: '${it['photo_url'] ?? ''}', size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: AppSizes.fontCardTitle,
                        color: pal.onSurface)),
                Text(
                  '${it['class_name'] ?? '-'}'
                  '${last.isEmpty ? '' : ' • terakhir alfa $last'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontCaption, color: pal.muted),
                ),
                const SizedBox(height: 5),
                _statusChip(label, fg),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  fg.withValues(alpha: pal.dark ? 0.34 : 0.16),
                  bg.withValues(alpha: pal.dark ? 0.22 : 0.7),
                ]),
                shape: BoxShape.circle,
                border: Border.all(color: tone, width: 1.6),
              ),
              alignment: Alignment.center,
              child: Text('$n',
                  style: TextStyle(
                      fontSize: AppSizes.fontTitle,
                      fontWeight: FontWeight.w900,
                      color: tone)),
            ),
            const SizedBox(height: 2),
            Text('hari alfa',
                style: TextStyle(
                    fontSize: AppSizes.fontBadge, color: pal.muted)),
          ]),
        ]),
      ),
    );
  }

  Future<void> _detail(Map<String, dynamic> it) async {
    final n = _count(it);
    final (label, fg, _) = _level(n);
    final dates = (it['alfa_dates'] is List)
        ? (it['alfa_dates'] as List).map((e) => fmtDateId(e)).toList()
        : <String>[];
    final noteCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(12),
        padding: EdgeInsets.fromLTRB(
            16, 14, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        decoration: ctx.premium.cardDecoration(radius: 26),
        child: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              PersonAvatar(
                  name: '${it['student_name'] ?? 'Siswa'}',
                  photo: '${it['photo_url'] ?? ''}',
                  size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${it['student_name'] ?? 'Siswa'}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: AppSizes.fontTitle,
                            color: ctx.premium.onSurface)),
                    Text(
                        '${it['class_name'] ?? '-'} • $n hari alfa semester ini',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            color: ctx.premium.muted)),
                  ],
                ),
              ),
              Flexible(child: _statusChip(label, fg)),
            ]),
            if (dates.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Tanggal alfa',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: AppSizes.fontCardTitle,
                      color: ctx.premium.onSurface)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final d in dates)
                  _statusChip(d, AppColors.emeraldMain),
              ]),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: premiumFieldDecoration(
                label: 'Catatan laporan (boleh kosong)',
                icon: Icons.edit_note_rounded,
              ),
            ),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: _reportChip(
                  icon: Icons.flag_rounded,
                  label: 'Lapor Pembina OSIS',
                  color: AppColors.goldDark,
                  onTap: () =>
                      _report(ctx, it, 'pembina', noteCtrl.text.trim()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _reportChip(
                  icon: Icons.school_rounded,
                  label: 'Lapor Kesiswaan',
                  color: const Color(0xFF2563EB),
                  onTap: () =>
                      _report(ctx, it, 'kesiswaan', noteCtrl.text.trim()),
                ),
              ),
            ]),
            if (!_isOsisViewer) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: PremiumPrimaryButton(
                  label: 'Catat di BK',
                  icon: Icons.favorite_rounded,
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BkRecordsScreen()));
                  },
                ),
              ),
            ],
          ],
        )),
      ),
    );
  }

  Future<void> _report(BuildContext sheetCtx, Map<String, dynamic> it,
      String target, String note) async {
    final label = target == 'pembina' ? 'pembina OSIS' : 'guru kesiswaan';
    if (_preview) {
      Navigator.pop(sheetCtx);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Contoh: laporan ke $label terkirim.')));
      return;
    }
    try {
      final res = await ApiClient.instance
          .reportAlfaWarning(it['student_id'], target: target, note: note);
      if (!mounted) return;
      Navigator.pop(sheetCtx);
      final names = (res['recipients'] is List)
          ? (res['recipients'] as List).join(', ')
          : '';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(names.isEmpty
              ? 'Laporan alfa terkirim ke $label.'
              : 'Laporan alfa terkirim ke $names.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}
