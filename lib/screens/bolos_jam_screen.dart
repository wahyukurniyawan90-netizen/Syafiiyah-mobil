import 'package:flutter/material.dart';
import '../core/json_value.dart';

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
  List<Map<String, dynamic>> get _mySessions => _list(_data['my_sessions']);
  bool get _simple =>
      (_data['viewer'] is Map &&
          jsonBool((_data['viewer'] as Map)['simple_teacher'])) ||
      jsonBool(_data['simple_teacher']);

  static List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  static int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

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
            if (_simple) ...[
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(
                      child: CircularProgressIndicator(
                          color: AppColors.emeraldDeep)),
                )
              else if (_error != null)
                _empty(Icons.cloud_off_rounded,
                    'Jam mengajar belum bisa dimuat.\n$_error')
              else if (_mySessions.isEmpty)
                _empty(Icons.event_busy_rounded,
                    'Tidak ada jam mengajar Anda pada tanggal ini.')
              else
                Column(children: [
                  for (var i = 0; i < _mySessions.length; i++) ...[
                    if (i > 0) const SizedBox(height: 7),
                    _mySessionRow(_mySessions[i]),
                  ],
                ]),
            ] else ...[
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
            ],
            const SizedBox(height: 9),
            Text(
              _simple
                  ? 'Hanya jam mengajar Anda. Siswa tidak masuk dan '
                      'materi jam itu tampil di tiap kartu.'
                  : 'Bolos jam = hadir di jam awal, alfa di jam berikutnya '
                      'pada hari yang sama, tanpa izin disetujui. Peringatan '
                      'otomatis terkirim ke wali kelas, BK, dan OSIS saat '
                      'presensi guru tersimpan.',
              style: const TextStyle(
                  fontSize: 11.5, height: 1.4, color: AppColors.textMuted),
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
    final absentTotal =
        _mySessions.fold<int>(0, (sum, s) => sum + _list(s['absent']).length);
    final uncheckedMine = _mySessions.where((s) => s['checked'] != true).length;
    return Container(
      clipBehavior: Clip.antiAlias,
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
        border: Border.all(color: AppColors.goldMain, width: 1.2),
        boxShadow: const [
          BoxShadow(
              color: Color(0x2A064E3B), blurRadius: 16, offset: Offset(0, 6))
        ],
      ),
      child: Stack(children: [
        const Positioned(
          right: -28,
          top: -38,
          child: _GoldRing(size: 112),
        ),
        const Positioned(
          right: 42,
          bottom: -46,
          child: _GoldRing(size: 82),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
          child: Column(children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    Color(0xFFFDE68A),
                    AppColors.goldMain,
                  ]),
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: const Color(0xFFFFF3C4), width: 1.4),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x55F59E0B),
                        blurRadius: 10,
                        offset: Offset(0, 3))
                  ],
                ),
                child: const Icon(Icons.schedule_rounded,
                    color: AppColors.emeraldDark, size: 24),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _simple
                          ? 'Jam Mengajar Saya'
                          : _items.isEmpty
                              ? 'Tidak ada bolos jam'
                              : '${_items.length} siswa bolos jam',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 16),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _simple
                          ? '${dateLabel.isEmpty ? 'Hari ini' : dateLabel} • tidak masuk + materi'
                          : '${dateLabel.isEmpty ? 'Hari ini' : dateLabel} • '
                              '${_unchecked.length} sesi belum dicek guru',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Color(0xFFD1FAE5), fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ]),
            if (_simple) ...[
              const SizedBox(height: 10),
              Row(children: [
                _miniStat(Icons.event_available_rounded,
                    '${_mySessions.length} sesi'),
                const SizedBox(width: 6),
                _miniStat(Icons.person_off_rounded, '$absentTotal absen'),
                const SizedBox(width: 6),
                _miniStat(
                    Icons.hourglass_top_rounded, '$uncheckedMine belum cek'),
              ]),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _miniStat(IconData icon, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.13),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: Colors.white.withOpacity(.22)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 14, color: AppColors.goldLight),
            const SizedBox(width: 4),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900)),
            ),
          ]),
        ),
      );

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
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(99)),
            child: Text(
              detail
                  ? 'Jam ${e['jam_ke']} $label'
                      '${'${e['subject_name'] ?? ''}'.isEmpty ? '' : ' • ${e['subject_name']}'}'
                  : 'J${e['jam_ke']} $label',
              style: TextStyle(
                  fontSize: 10.5, fontWeight: FontWeight.w900, color: fg),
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

  /// Kartu simple guru: jamnya sendiri, materi jam itu, dan
  /// siswa yang tidak masuk di jam itu. Tanpa filter/laporan.
  Widget _mySessionRow(Map<String, dynamic> s) {
    final absent = _list(s['absent']);
    final materi = '${s['materi'] ?? ''}'.trim();
    final checked = jsonBool(s['checked']);
    final code = '${s['subject_code'] ?? s['subject_name'] ?? '-'}';
    final subject = '${s['subject_name'] ?? ''}'.trim();
    final (pillLabel, pillFg, pillBg, pillIcon) = !checked
        ? (
            'Belum presensi',
            AppColors.goldDark,
            AppColors.goldSoft,
            Icons.hourglass_top_rounded
          )
        : absent.isEmpty
            ? (
                'Lengkap',
                AppColors.emeraldDeep,
                AppColors.emeraldSoft,
                Icons.verified_rounded
              )
            : (
                '${absent.length} tidak masuk',
                const Color(0xFFB91C1C),
                const Color(0xFFFEE2E2),
                Icons.person_off_rounded
              );
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF3FBF7), Color(0xFFFFFBEB)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1D48A)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x12064E3B), blurRadius: 12, offset: Offset(0, 4))
        ],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.emeraldMain, AppColors.emeraldDark],
              ),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.goldMain, width: 1.6),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x33064E3B),
                    blurRadius: 8,
                    offset: Offset(0, 3))
              ],
            ),
            alignment: Alignment.center,
            child: Text('J${s['jam_ke'] ?? '-'}',
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: Colors.white)),
          ),
          const SizedBox(height: 4),
          Container(
            width: 3,
            height: 18,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.goldMain, Colors.transparent]),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ]),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    '$code • ${s['class_name'] ?? '-'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 6),
                _pill(pillLabel, pillFg, pillBg, pillIcon),
              ]),
              if (subject.isNotEmpty && subject != code)
                Text(subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft.withOpacity(.72),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0xFFCDEBDD)),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.menu_book_rounded,
                          size: 15, color: AppColors.emeraldDeep),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Materi: ${materi.isEmpty ? 'belum diisi di jurnal/modul ajar' : materi}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: AppColors.emeraldDark),
                        ),
                      ),
                    ]),
              ),
              const SizedBox(height: 6),
              if (!checked)
                _statusStrip(
                  Icons.hourglass_top_rounded,
                  'Belum presensi — siswa belum dicek.',
                  AppColors.goldDark,
                  AppColors.goldSoft,
                )
              else if (absent.isEmpty)
                _statusStrip(
                  Icons.check_circle_rounded,
                  'Semua siswa masuk.',
                  AppColors.emeraldDeep,
                  AppColors.emeraldSoft,
                )
              else ...[
                const Text('Tidak masuk',
                    style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .4,
                        color: Color(0xFFB91C1C))),
                const SizedBox(height: 4),
                Wrap(spacing: 5, runSpacing: 5, children: [
                  for (final a in absent) _absentChip(a),
                ]),
              ],
            ],
          ),
        ),
      ]),
    );
  }

  Widget _pill(String label, Color fg, Color bg, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w900, color: fg)),
        ]),
      );

  Widget _statusStrip(IconData icon, String text, Color fg, Color bg) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11)),
        child: Row(children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    fontSize: 11.5, fontWeight: FontWeight.w900, color: fg)),
          ),
        ]),
      );

  Widget _absentChip(Map<String, dynamic> a) {
    final status = '${a['status'] ?? 'Alfa'}';
    final isAlfa = status.toLowerCase().contains('alfa') || status == 'A';
    final fg = isAlfa ? const Color(0xFFB91C1C) : const Color(0xFF1D4ED8);
    final bg = isAlfa ? const Color(0xFFFEE2E2) : const Color(0xFFDBEAFE);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.person_rounded, size: 13, color: fg),
        const SizedBox(width: 3),
        Text('${a['student_name']} • $status',
            style: TextStyle(
                fontSize: 10.5, fontWeight: FontWeight.w900, color: fg)),
      ]),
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

class _GoldRing extends StatelessWidget {
  final double size;
  const _GoldRing({required this.size});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border:
              Border.all(color: AppColors.goldMain.withOpacity(.28), width: 10),
        ),
      );
}
