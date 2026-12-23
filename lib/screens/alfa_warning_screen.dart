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

  static int _count(Map<String, dynamic> it) =>
      it['alfa_days'] is num
          ? (it['alfa_days'] as num).toInt()
          : int.tryParse('${it['alfa_days']}') ?? 0;

  static (String, Color, Color) _level(int n) {
    if (n >= 7) {
      return ('Perlu BK', const Color(0xFFB91C1C), const Color(0xFFFEE2E2));
    }
    if (n >= 5) {
      return (
        'Peringatan 2',
        const Color(0xFFC2410C),
        const Color(0xFFFFEDD5)
      );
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

  bool get _isOsisViewer =>
      _preview
          ? _roleLabel.toLowerCase().contains('osis')
          : ApiClient.instance.canAccessOsis &&
              !ApiClient.instance.canAccessBk;

  @override
  Widget build(BuildContext context) {
    final perluBk = _items.where((e) => _count(e) >= 7).length;
    final peringatan =
        _items.where((e) => _count(e) >= 3 && _count(e) < 7).length;
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Peringatan Alfa',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Container(height: 3, color: AppColors.goldMain),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _preview ? () async {} : _load,
        color: AppColors.emeraldDeep,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            _summary(perluBk, peringatan),
            const SizedBox(height: 10),
            InkWell(
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const BolosJamScreen())),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF1D48A)),
                ),
                child: const Row(children: [
                  Icon(Icons.schedule_rounded,
                      color: AppColors.emeraldDeep, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Pantauan Bolos Jam',
                            style: TextStyle(
                                fontWeight: FontWeight.w900, fontSize: 13.5)),
                        Text(
                            'Hadir jam awal, alfa jam berikutnya. '
                            'Belum dicek guru bukan alfa.',
                            style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: AppColors.textMuted),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final (v, label) in const [
                  ('semua', 'Semua'),
                  ('bk', 'Perlu BK'),
                  ('p2', 'Peringatan 2'),
                  ('p1', 'Peringatan 1'),
                  ('pantau', 'Pantau'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _filter == v,
                      onSelected: (_) => setState(() => _filter = v),
                      selectedColor: AppColors.emeraldDeep,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.borderLight),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _filter == v
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.emeraldDeep)),
              )
            else if (_error != null)
              _empty(Icons.cloud_off_rounded,
                  'Peringatan alfa belum bisa dimuat.\n$_error')
            else if (_shown.isEmpty)
              _empty(Icons.verified_rounded,
                  'Tidak ada siswa alfa 2 hari atau lebih.\nAlhamdulillah, kehadiran aman.')
            else
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFF1D48A)),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x14064E3B),
                        blurRadius: 14,
                        offset: Offset(0, 5))
                  ],
                ),
                child: Column(children: [
                  for (var i = 0; i < _shown.length; i++) ...[
                    if (i > 0)
                      const Divider(
                          height: 1,
                          indent: 62,
                          color: AppColors.borderLight),
                    _row(_shown[i]),
                  ],
                ]),
              ),
            const SizedBox(height: 10),
            const Text(
              'Alfa dihitung per hari dalam satu semester dari presensi guru. '
              'Tanggal yang ada izin/sakit disetujui tidak dihitung. '
              'Notifikasi otomatis terkirim ke wali kelas, BK, dan OSIS '
              'saat alfa mencapai 3, 5, dan 7 hari.',
              style: TextStyle(
                  fontSize: 11.5, height: 1.45, color: AppColors.textMuted),
            ),
            if (_preview)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Render data contoh — di HP data asli server.',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDark)),
              ),
          ],
        ),
      ),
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
            color: AppColors.goldMain.withOpacity(.22),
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
                    fontSize: 15),
              ),
              Text(
                'Perlu BK $perluBk • Peringatan $peringatan • '
                'ambang 3 hari alfa/semester',
                style: const TextStyle(
                    color: Color(0xFFD1FAE5), fontSize: 11.5),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _empty(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 56),
        child: Column(children: [
          Icon(icon, size: 52, color: AppColors.emeraldMain),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondary, height: 1.45)),
        ]),
      );

  Widget _row(Map<String, dynamic> it) {
    final n = _count(it);
    final (label, fg, bg) = _level(n);
    final name = '${it['student_name'] ?? 'Siswa'}';
    final last = fmtDateId(it['last_alfa_date']);
    return InkWell(
      onTap: () => _detail(it),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(children: [
          PersonAvatar(
              name: name, photo: '${it['photo_url'] ?? ''}', size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 14)),
                Text(
                  '${it['class_name'] ?? '-'}'
                  '${last.isEmpty ? '' : ' • terakhir alfa $last'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: bg, borderRadius: BorderRadius.circular(99)),
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: fg)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: fg, width: 1.6),
              ),
              alignment: Alignment.center,
              child: Text('$n',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900, color: fg)),
            ),
            const Text('hari alfa',
                style:
                    TextStyle(fontSize: 9.5, color: AppColors.textMuted)),
          ]),
        ]),
      ),
    );
  }

  Future<void> _detail(Map<String, dynamic> it) async {
    final n = _count(it);
    final (label, fg, bg) = _level(n);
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
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.goldMain, width: 1.2),
        ),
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
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 16)),
                    Text('${it['class_name'] ?? '-'} • $n hari alfa semester ini',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                    color: bg, borderRadius: BorderRadius.circular(99)),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w900, color: fg)),
              ),
            ]),
            if (dates.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Tanggal alfa',
                  style:
                      TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final d in dates)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(99)),
                    child: Text(d,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emeraldDeep)),
                  ),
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
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _report(ctx, it, 'pembina', noteCtrl.text.trim()),
                  icon: const Icon(Icons.flag_rounded, size: 17),
                  label: const Text('Lapor Pembina OSIS',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w900)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.emeraldDeep,
                    side: const BorderSide(color: AppColors.goldMain),
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _report(ctx, it, 'kesiswaan', noteCtrl.text.trim()),
                  icon: const Icon(Icons.school_rounded, size: 17),
                  label: const Text('Lapor Kesiswaan',
                      style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w900)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.emeraldDeep,
                    side: const BorderSide(color: AppColors.goldMain),
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ]),
            if (!_isOsisViewer) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BkRecordsScreen()));
                  },
                  icon: const Icon(Icons.favorite_rounded, size: 17),
                  label: const Text('Catat di BK',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emeraldDeep,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _report(BuildContext sheetCtx, Map<String, dynamic> it,
      String target, String note) async {
    final label = target == 'pembina' ? 'pembina OSIS' : 'guru kesiswaan';
    if (_preview) {
      Navigator.pop(sheetCtx);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Contoh: laporan ke $label terkirim.')));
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
