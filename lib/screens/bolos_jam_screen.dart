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

/// Chip status tint lembut terbaca terang+gelap.
Widget _statusChip(String label, Color fg, {IconData? icon}) => Builder(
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
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: tone),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(label,
                  maxLines: 2,
                  style: TextStyle(
                      fontSize: AppSizes.fontSmall,
                      height: 1.2,
                      fontWeight: FontWeight.w900,
                      color: tone)),
            ),
          ]),
        );
      },
    );

/// Ubin aksi laporan premium, label utuh, sentuh >=48dp.
Widget _reportTile({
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
    final picked = await showPremiumDatePicker(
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
    final pal = context.premium;
    return Scaffold(
      appBar: premiumAppBar(
        title: 'Pantauan Bolos Jam',
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded),
            tooltip: 'Pilih tanggal',
            onPressed: _pickDate,
          ),
        ],
      ),
      body: PremiumPageBackground(
          child: RefreshIndicator(
        onRefresh: _preview ? () async {} : _load,
        color: AppColors.emeraldDeep,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            _summary(dateLabel),
            const SizedBox(height: 10),
            if (_simple) ...[
              if (_loading)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: _loadingCard('Memuat jam mengajar…'),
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
              Wrap(spacing: 7, runSpacing: 7, children: [
                for (final (v, label) in const [
                  ('semua', 'Semua'),
                  ('bolos', 'Bolos Jam'),
                  ('belum', 'Belum Dicek'),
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
                  child: _loadingCard('Memuat jam mengajar…'),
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
                  PremiumSectionTitle(
                    icon: Icons.hourglass_top_rounded,
                    title: 'Belum Dicek Guru',
                    subtitle:
                        'Gurunya belum presensi, jadi siswa TIDAK dianggap alfa.',
                  ),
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
              style: TextStyle(
                  fontSize: AppSizes.fontBody, height: 1.4, color: pal.muted),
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
                          fontSize: AppSizes.fontTitle),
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
                          color: Color(0xFFD1FAE5), fontSize: AppSizes.fontBody),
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
            color: Colors.white.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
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
                      fontSize: AppSizes.fontCaption,
                      fontWeight: FontWeight.w900)),
            ),
          ]),
        ),
      );

  Widget _card(List<Widget> rows) => Container(
        decoration: context.premium.cardDecoration(radius: 22),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(height: 1, indent: 62, color: context.premium.border),
            rows[i],
          ],
        ]),
      );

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
          final (label, fg, _) = _statusStyle('${e['status'] ?? '?'}');
          return _statusChip(
            detail
                ? 'Jam ${e['jam_ke']} $label'
                    '${'${e['subject_name'] ?? ''}'.isEmpty ? '' : ' • ${e['subject_name']}'}'
                : 'J${e['jam_ke']} $label',
            fg,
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: AppSizes.fontCardTitle,
                        color: context.premium.onSurface)),
                Text(
                  '${it['class_name'] ?? '-'} • bolos mulai jam '
                  '${it['bolos_from_jam'] ?? '-'}'
                  '${back == null ? '' : ' • kembali jam $back'}'
                  '${pattern > 1 ? ' • $pattern hari semester ini' : ''}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontCaption,
                      color: context.premium.muted),
                ),
                const SizedBox(height: 5),
                _timeline(it),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              color: context.premium.muted, size: 20),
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
    final pal = context.premium;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      decoration: pal.cardDecoration(radius: 20),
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
                    fontSize: AppSizes.fontCardTitle,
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
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: AppSizes.fontCardTitle,
                        color: pal.onSurface),
                  ),
                ),
                const SizedBox(width: 6),
                _pill(pillLabel, pillFg, pillBg, pillIcon),
              ]),
              if (subject.isNotEmpty && subject != code)
                Text(subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption, color: pal.muted)),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: pal.softGreen,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.menu_book_rounded,
                          size: 15, color: pal.iconFg),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Materi: ${materi.isEmpty ? 'belum diisi di jurnal/modul ajar' : materi}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: AppSizes.fontBody,
                              height: 1.3,
                              fontWeight: FontWeight.w700,
                              color: pal.onSurface),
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
                        fontSize: AppSizes.fontCaption,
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

  Widget _pill(String label, Color fg, Color bg, IconData icon) =>
      _statusChip(label, fg, icon: icon);

  Widget _statusStrip(IconData icon, String text, Color fg, Color bg) =>
      Builder(builder: (context) {
        final pal = context.premium;
        final tone = pal.dark ? Color.lerp(fg, Colors.white, 0.42)! : fg;
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              fg.withValues(alpha: pal.dark ? 0.30 : 0.13),
              bg.withValues(alpha: pal.dark ? 0.18 : 0.55),
            ]),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: fg.withValues(alpha: 0.4)),
          ),
          child: Row(children: [
            Icon(icon, size: 16, color: tone),
            const SizedBox(width: 6),
            Expanded(
              child: Text(text,
                  style: TextStyle(
                      fontSize: AppSizes.fontBody,
                      fontWeight: FontWeight.w900,
                      color: tone)),
            ),
          ]),
        );
      });

  Widget _absentChip(Map<String, dynamic> a) {
    final status = '${a['status'] ?? 'Alfa'}';
    final isAlfa = status.toLowerCase().contains('alfa') || status == 'A';
    final fg = isAlfa ? const Color(0xFFB91C1C) : const Color(0xFF1D4ED8);
    return _statusChip('${a['student_name']} • $status', fg,
        icon: Icons.person_rounded);
  }

  Widget _uncheckedRow(Map<String, dynamic> s) {
    final teacher = '${s['teacher_name'] ?? ''}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(children: [
        const PremiumSoftIcon(
            icon: Icons.hourglass_top_rounded,
            color: AppColors.goldDark,
            size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${s['class_name'] ?? '-'} • Jam ${s['jam_label'] ?? s['jam_ke'] ?? '-'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: AppSizes.fontCardTitle,
                      color: context.premium.onSurface)),
              Text(
                '${s['subject_name'] ?? '-'}'
                '${teacher.isEmpty ? '' : ' • $teacher'}'
                ' • belum dicek',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    color: context.premium.muted),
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
                        '${it['class_name'] ?? '-'} • bolos mulai jam '
                        '${it['bolos_from_jam'] ?? '-'}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            color: ctx.premium.muted)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Text('Presensi per jam hari ini',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: AppSizes.fontCardTitle,
                    color: ctx.premium.onSurface)),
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
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: _reportTile(
                  icon: Icons.flag_rounded,
                  label: 'Lapor Pembina OSIS',
                  color: AppColors.goldDark,
                  onTap: () =>
                      _report(ctx, it, 'pembina', noteCtrl.text.trim()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _reportTile(
                  icon: Icons.school_rounded,
                  label: 'Lapor Kesiswaan',
                  color: const Color(0xFF2563EB),
                  onTap: () =>
                      _report(ctx, it, 'kesiswaan', noteCtrl.text.trim()),
                ),
              ),
            ]),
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
              Border.all(color: AppColors.goldMain.withValues(alpha: 0.28), width: 10),
        ),
      );
}
