import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/premium_form.dart';
import 'api_features_screen.dart' show fmtDateId;

/// Pantauan Bolos Jam — presensi per jam dibandingkan.
/// Siswa hadir jam awal lalu alfa jam berikutnya = bolos jam,
/// peringatan ke wali kelas/BK/OSIS. Sesi yang gurunya belum
/// presensi ditandai "Belum dicek", BUKAN alfa siswa.
class BolosJamScreen extends StatefulWidget {
  final Map<String, dynamic>? previewData;
  const BolosJamScreen({super.key, this.previewData});

  @override
  State<BolosJamScreen> createState() => _BolosJamScreenState();
}

class _BolosJamScreenState extends State<BolosJamScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};
  String _filter = 'semua';
  DateTime _date = DateTime.now();

  bool get _preview => widget.previewData != null;
  List<Map<String, dynamic>> get _items => _list(_data['items']);
  List<Map<String, dynamic>> get _unchecked =>
      _list(_data['unchecked_sessions']);

  static List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  static int _int(dynamic v) =>
      v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  @override
  void initState() {
    super.initState();
    if (_preview) {
      _data = widget.previewData!;
      _loading = false;
    } else {
      _load();
    }
  }

  String get _iso =>
      '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getBolosJam(date: _iso);
      if (!mounted) return;
      setState(() {
        _data = res;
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

  Future<void> _pickDate() async {
    if (_preview) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(_date.year - 1),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() => _date = picked);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = fmtDateId(_preview ? _data['date'] : _iso);
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Pantauan Bolos Jam',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded),
            tooltip: 'Pilih tanggal',
            onPressed: _pickDate,
          ),
        ],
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
            _summary(dateLabel),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final (v, label) in const [
                  ('semua', 'Semua'),
                  ('bolos', 'Bolos Jam'),
                  ('belum', 'Belum Dicek'),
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
                  'Pantauan bolos jam belum bisa dimuat.\n$_error')
            else ...[
              if (_filter != 'belum') ...[
                if (_items.isEmpty)
                  _empty(Icons.verified_rounded,
                      'Tidak ada siswa bolos jam.\nHadir jam awal, tetap hadir jam berikutnya.')
                else
                  _card([for (final it in _items) _bolosRow(it)]),
                const SizedBox(height: 12),
              ],
              if (_filter != 'bolos') ...[
                const Text('Belum Dicek Guru',
                    style:
                        TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                const SizedBox(height: 2),
                const Text(
                    'Gurunya belum presensi, jadi siswa TIDAK dianggap alfa.',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                if (_unchecked.isEmpty)
                  _empty(Icons.fact_check_rounded,
                      'Semua sesi sudah dipresensi guru.')
                else
                  _card([for (final s in _unchecked) _uncheckedRow(s)]),
              ],
            ],
            const SizedBox(height: 10),
            const Text(
              'Bolos jam = hadir di jam awal, alfa di jam berikutnya '
              'pada hari yang sama, tanpa izin disetujui. Peringatan '
              'otomatis terkirim ke wali kelas, BK, dan OSIS saat '
              'presensi guru tersimpan.',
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

  Widget _summary(String dateLabel) {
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
          child: const Icon(Icons.schedule_rounded,
              color: AppColors.goldLight, size: 23),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _items.isEmpty
                    ? 'Tidak ada bolos jam'
                    : '${_items.length} siswa bolos jam',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 15),
              ),
              Text(
                '${dateLabel.isEmpty ? 'Hari ini' : dateLabel} • '
                '${_unchecked.length} sesi belum dicek guru',
                style: const TextStyle(
                    color: Color(0xFFD1FAE5), fontSize: 11.5),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _card(List<Widget> rows) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF1D48A)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14064E3B), blurRadius: 14, offset: Offset(0, 5))
          ],
        ),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(
                  height: 1, indent: 62, color: AppColors.borderLight),
            rows[i],
          ],
        ]),
      );

  Widget _empty(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(children: [
          Icon(icon, size: 44, color: AppColors.emeraldMain),
          const SizedBox(height: 10),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondary, height: 1.45)),
        ]),
      );

  static (String, Color, Color) _statusStyle(String st) => switch (st) {
        'H' => ('Hadir', AppColors.emeraldDeep, AppColors.emeraldSoft),
        'A' => ('Alfa', const Color(0xFFB91C1C), const Color(0xFFFEE2E2)),
        'I' => ('Izin', const Color(0xFF1D4ED8), const Color(0xFFDBEAFE)),
        'S' => ('Sakit', const Color(0xFF1D4ED8), const Color(0xFFDBEAFE)),
        _ => ('Belum dicek', AppColors.goldDark, AppColors.goldSoft),
      };

  Widget _timeline(Map<String, dynamic> it, {bool detail = false}) {
    final tl = _list(it['timeline']);
    return Wrap(spacing: 5, runSpacing: 5, children: [
      for (final e in tl)
        Builder(builder: (_) {
          final (label, fg, bg) = _statusStyle('${e['status'] ?? '?'}');
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration:
                BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
            child: Text(
              detail
                  ? 'Jam ${e['jam_ke']} $label'
                      '${'${e['subject_name'] ?? ''}'.isEmpty ? '' : ' • ${e['subject_name']}'}'
                  : 'J${e['jam_ke']} $label',
              style:
                  TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: fg),
            ),
          );
        }),
    ]);
  }

  Widget _bolosRow(Map<String, dynamic> it) {
    final name = '${it['student_name'] ?? 'Siswa'}';
    final pattern = _int(it['bolos_days_semester']);
    final back = it['kembali_jam'];
    return InkWell(
      onTap: () => _detail(it),
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PersonAvatar(name: name, photo: '${it['photo_url'] ?? ''}', size: 40),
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
                  '${it['class_name'] ?? '-'} • bolos mulai jam '
                  '${it['bolos_from_jam'] ?? '-'}'
                  '${back == null ? '' : ' • kembali jam $back'}'
                  '${pattern > 1 ? ' • $pattern hari semester ini' : ''}',
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 5),
                _timeline(it),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted, size: 20),
        ]),
      ),
    );
  }

  Widget _uncheckedRow(Map<String, dynamic> s) {
    final teacher = '${s['teacher_name'] ?? ''}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
              color: AppColors.goldSoft, shape: BoxShape.circle),
          child: const Icon(Icons.hourglass_top_rounded,
              color: AppColors.goldDark, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${s['class_name'] ?? '-'} • Jam ${s['jam_label'] ?? s['jam_ke'] ?? '-'}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 13.5)),
              Text(
                '${s['subject_name'] ?? '-'}'
                '${teacher.isEmpty ? '' : ' • $teacher'}'
                ' • belum dicek',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ]),
    );
  }

  Future<void> _detail(Map<String, dynamic> it) async {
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
                    Text(
                        '${it['class_name'] ?? '-'} • bolos mulai jam '
                        '${it['bolos_from_jam'] ?? '-'}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 12),
            const Text('Presensi per jam hari ini',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
            const SizedBox(height: 6),
            _timeline(it, detail: true),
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
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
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
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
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
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Contoh: laporan ke $label terkirim.')));
      return;
    }
    try {
      final res = await ApiClient.instance.reportBolosJam(it['student_id'],
          target: target, note: note, date: _iso);
      if (!mounted) return;
      Navigator.pop(sheetCtx);
      final names = (res['recipients'] is List)
          ? (res['recipients'] as List).join(', ')
          : '';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(names.isEmpty
              ? 'Laporan bolos jam terkirim ke $label.'
              : 'Laporan bolos jam terkirim ke $names.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}
