import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_theme.dart';
import '../core/reminder_service.dart';

/// Satu kejadian di kalender gabungan (jadwal/ujian/tugas/agenda).
class CalendarEvent {
  const CalendarEvent({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.kind,
    this.onTap,
  });

  final DateTime date;
  final String title;
  final String subtitle;

  /// Jadwal | Ujian | Tugas | Agenda
  final String kind;
  final VoidCallback? onTap;

  IconData get icon => switch (kind) {
        'Ujian' => Icons.computer_rounded,
        'Tugas' => Icons.assignment_rounded,
        'Agenda' => Icons.event_note_rounded,
        _ => Icons.schedule_rounded,
      };

  Color get color => switch (kind) {
        'Ujian' => const Color(0xFF2563EB),
        'Tugas' => const Color(0xFFD97706),
        'Agenda' => const Color(0xFFBE185D),
        _ => AppColors.emeraldMain,
      };
}

/// Satu hasil pencarian cepat (mapel/guru/materi/menu).
class SearchEntry {
  const SearchEntry({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;

  /// Menu | Mapel | Guru | Materi | Ujian | Tugas
  final String category;
  final IconData icon;
  final VoidCallback onTap;
}

AppBar _toolsAppBar(String title) => AppBar(
      title: Text(title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.emeraldDark, AppColors.emeraldMain],
          ),
        ),
      ),
    );

Widget _toolsCard(Widget child) => Container(
      padding: const EdgeInsets.all(AppCompact.cardPadding),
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

// ============================ KALENDER GABUNGAN ============================

class CombinedCalendarScreen extends StatefulWidget {
  const CombinedCalendarScreen({super.key, required this.events});

  final List<CalendarEvent> events;

  @override
  State<CombinedCalendarScreen> createState() => _CombinedCalendarScreenState();
}

class _CombinedCalendarScreenState extends State<CombinedCalendarScreen> {
  late DateTime _month;
  late DateTime _selected;
  String _filter = 'Semua';

  static const _filters = ['Semua', 'Jadwal', 'Ujian', 'Tugas', 'Agenda'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
  }

  List<CalendarEvent> get _filtered => widget.events
      .where((e) => _filter == 'Semua' || e.kind == _filter)
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1; // Senin di kolom pertama
    final cells = lead + daysInMonth;
    final rows = (cells / 7).ceil();
    final today = DateTime.now();
    final dayEvents =
        _filtered.where((e) => _sameDay(e.date, _selected)).toList();
    final upcoming = _filtered
        .where((e) =>
            !e.date.isBefore(DateTime(today.year, today.month, today.day)))
        .take(8)
        .toList();

    return Scaffold(
      appBar: _toolsAppBar('Kalender Sekolah'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 32),
          children: [
            _toolsCard(Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Bulan sebelumnya',
                      onPressed: () => setState(() =>
                          _month = DateTime(_month.year, _month.month - 1)),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        DateFormat('MMMM yyyy', 'id_ID').format(_month),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Bulan berikutnya',
                      onPressed: () => setState(() =>
                          _month = DateTime(_month.year, _month.month + 1)),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (final d in [
                      'Sen',
                      'Sel',
                      'Rab',
                      'Kam',
                      'Jum',
                      'Sab',
                      'Min'
                    ])
                      Expanded(
                        child: Text(d,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textSecondary)),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                for (var r = 0; r < rows; r++)
                  Row(
                    children: [
                      for (var c = 0; c < 7; c++)
                        Expanded(child: _dayCell(r * 7 + c - lead + 1, today)),
                    ],
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final f in _filters)
                      ChoiceChip(
                        label: Text(f, style: const TextStyle(fontSize: 11)),
                        selected: _filter == f,
                        selectedColor: AppColors.emeraldSoft,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                  ],
                ),
              ],
            )),
            const SizedBox(height: AppCompact.sectionGap),
            Text(
              DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selected),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 7),
            if (dayEvents.isEmpty)
              _toolsCard(const Text(
                  'Tidak ada jadwal/ujian/tugas/agenda di hari ini.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final e in dayEvents) ...[
                _eventTile(e),
                const SizedBox(height: 7),
              ],
            const SizedBox(height: 6),
            const Text('Terdekat',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            if (upcoming.isEmpty)
              _toolsCard(const Text('Belum ada kegiatan mendatang dari server.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final e in upcoming) ...[
                _eventTile(e, showDate: true),
                const SizedBox(height: 7),
              ],
          ],
        ),
      ),
    );
  }

  Widget _dayCell(int day, DateTime today) {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 48);
    final date = DateTime(_month.year, _month.month, day);
    final has = _filtered.any((e) => _sameDay(e.date, date));
    final selected = _sameDay(date, _selected);
    final isToday = _sameDay(date, today);
    return InkWell(
      onTap: () => setState(() => _selected = date),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          color: selected ? AppColors.emeraldDeep : null,
          borderRadius: BorderRadius.circular(12),
          border: isToday && !selected
              ? Border.all(color: AppColors.goldMain, width: 1.4)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : AppColors.textPrimary)),
            Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: has
                    ? (selected ? AppColors.goldLight : AppColors.goldMain)
                    : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _eventTile(CalendarEvent e, {bool showDate = false}) {
    final time = DateFormat('HH:mm').format(e.date);
    final dateText = DateFormat('EEE, d MMM', 'id_ID').format(e.date);
    return _toolsCard(InkWell(
      onTap: e.onTap,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: e.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(e.icon, color: e.color, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(e.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800)),
                Text(
                  [e.kind, if (showDate) dateText, time, e.subtitle]
                      .where((s) => s.isNotEmpty)
                      .join(' • '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 10.6, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (e.onTap != null)
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textSecondary),
        ],
      ),
    ));
  }
}

// ============================ PENCARIAN CEPAT ============================

class QuickSearchScreen extends StatefulWidget {
  const QuickSearchScreen({super.key, required this.entries});

  final List<SearchEntry> entries;

  @override
  State<QuickSearchScreen> createState() => _QuickSearchScreenState();
}

class _QuickSearchScreenState extends State<QuickSearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final results = q.isEmpty
        ? widget.entries.where((e) => e.category == 'Menu').toList()
        : widget.entries
            .where((e) =>
                e.title.toLowerCase().contains(q) ||
                e.subtitle.toLowerCase().contains(q) ||
                e.category.toLowerCase().contains(q))
            .take(40)
            .toList();
    return Scaffold(
      appBar: _toolsAppBar('Pencarian Cepat'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 32),
          children: [
            TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Cari mapel, guru, materi, menu...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: AppCompact.sectionGap),
            Text(q.isEmpty ? 'Menu utama' : '${results.length} hasil',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            if (results.isEmpty)
              _toolsCard(const Text('Tidak ditemukan. Coba kata lain.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final e in results) ...[
                _toolsCard(InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                    e.onTap();
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(e.icon,
                            color: AppColors.emeraldDeep, size: 19),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w800)),
                            Text('${e.category} • ${e.subtitle}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10.6,
                                    color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.textSecondary),
                    ],
                  ),
                )),
                const SizedBox(height: 7),
              ],
          ],
        ),
      ),
    );
  }
}

// ============================ PENGATURAN PENGINGAT ============================

class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({
    super.key,
    required this.items,
    required this.onReschedule,
  });

  /// Pengingat yang akan dipasang dari data asli saat ini.
  final List<ReminderItem> items;

  /// Pasang ulang pengingat (dipanggil setelah pengaturan berubah).
  final Future<int> Function() onReschedule;

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  bool _enabled = true;
  int _minutes = 15;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final enabled = await ReminderService.isEnabled();
    final minutes = await ReminderService.minutesBefore();
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _minutes = minutes;
      });
    }
  }

  Future<void> _apply() async {
    setState(() => _busy = true);
    var count = 0;
    if (_enabled) {
      await ReminderService.requestPermission();
      count = await widget.onReschedule();
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(_enabled
          ? 'Pengingat aktif. $count pengingat terpasang di HP.'
          : 'Pengingat dimatikan.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = [...widget.items]
      ..sort((a, b) => a.when.compareTo(b.when));
    return Scaffold(
      appBar: _toolsAppBar('Pengingat'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 32),
          children: [
            _toolsCard(Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pengingat di HP',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                  subtitle: const Text(
                      'Guru: 15 menit sebelum, tepat mulai, istirahat, masuk lagi & selesai. Siswa: sebelum (pilihan menit), tepat mulai & selesai. Juga ujian/tugas, walau internet mati.',
                      style: TextStyle(fontSize: 11)),
                  value: _enabled,
                  activeColor: AppColors.emeraldMain,
                  onChanged: (v) async {
                    setState(() => _enabled = v);
                    await ReminderService.setEnabled(v);
                    await _apply();
                  },
                ),
                const Divider(height: 18),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                      'Siswa/ujian/tugas: ingatkan berapa menit sebelumnya? (guru selalu 15 menit)',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final m in [5, 10, 15, 30])
                      ChoiceChip(
                        label: Text('$m menit',
                            style: const TextStyle(fontSize: 11)),
                        selected: _minutes == m,
                        selectedColor: AppColors.emeraldSoft,
                        onSelected: (_) async {
                          setState(() => _minutes = m);
                          await ReminderService.setMinutesBefore(m);
                          if (_enabled) await _apply();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _apply,
                    icon: const Icon(Icons.notifications_active_rounded,
                        size: 18),
                    label: Text(_busy ? 'Memasang...' : 'Pasang Pengingat'),
                  ),
                ),
              ],
            )),
            const SizedBox(height: AppCompact.sectionGap),
            const Text('Pengingat berikutnya',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            if (upcoming.isEmpty)
              _toolsCard(const Text(
                  'Belum ada jadwal mendatang untuk diingatkan.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final item in upcoming.take(12)) ...[
                _toolsCard(Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.alarm_rounded,
                          color: AppColors.goldDark, size: 19),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w800)),
                          Text(
                            '${DateFormat('EEE, d MMM HH:mm', 'id_ID').format(item.when)} • ${item.body}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 10.6, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                )),
                const SizedBox(height: 7),
              ],
          ],
        ),
      ),
    );
  }
}

// ============================ TIMER MENGAJAR GURU ============================

/// Kartu timer KBM: sesi berlangsung -> sisa waktu hitung mundur tiap detik;
/// belum mulai -> hitung mundur ke sesi berikutnya; selesai -> ringkasan.
class TeachingTimerCard extends StatefulWidget {
  const TeachingTimerCard({super.key, required this.sessions, this.onTap});

  /// Sesi hari ini: map dengan start_time/end_time 'HH:mm', subject_name,
  /// class_name, periods, journal.
  final List<Map<String, dynamic>> sessions;
  final VoidCallback? onTap;

  @override
  State<TeachingTimerCard> createState() => _TeachingTimerCardState();
}

class _TeachingTimerCardState extends State<TeachingTimerCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  DateTime? _at(String? hhmm, DateTime day) {
    final parts = (hhmm ?? '').split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return DateTime(day.year, day.month, day.day, h, m);
  }

  String _countdown(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    // Jadwal server adalah jam dinding WIB; hitung dari WIB agar tetap
    // benar walau zona waktu HP berbeda.
    final now = DateTime.now().toUtc().add(const Duration(hours: 7));
    Map<String, dynamic>? current;
    Map<String, dynamic>? next;
    DateTime? currentEnd;
    DateTime? nextStart;
    for (final s in widget.sessions) {
      final start = _at(s['start_time']?.toString(), now);
      final end = _at(s['end_time']?.toString(), now);
      if (start == null || end == null) continue;
      if (!now.isBefore(start) && now.isBefore(end)) {
        current = s;
        currentEnd = end;
      } else if (start.isAfter(now) &&
          (nextStart == null || start.isBefore(nextStart))) {
        next = s;
        nextStart = start;
      }
    }

    final String label;
    final String title;
    final String sub;
    final String big;
    double? progress;
    if (current != null) {
      final start = _at(current['start_time']?.toString(), now)!;
      final total = currentEnd!.difference(start).inSeconds;
      final done = now.difference(start).inSeconds;
      progress = total > 0 ? (done / total).clamp(0.0, 1.0) : null;
      label = 'SEDANG MENGAJAR • SISA WAKTU';
      title =
          '${current['subject_name'] ?? '-'} • ${current['class_name'] ?? ''}';
      sub =
          '${current['start_time']}–${current['end_time']} • Jam ke-${(current['periods'] as List?)?.join('-') ?? ''} • ${current['journal'] == null ? 'Jurnal belum diisi' : 'Jurnal sudah diisi'}';
      big = _countdown(currentEnd.difference(now));
    } else if (next != null) {
      label = 'SESI BERIKUTNYA • MULAI DALAM';
      title = '${next['subject_name'] ?? '-'} • ${next['class_name'] ?? ''}';
      sub =
          '${next['start_time']}–${next['end_time']} • Jam ke-${(next['periods'] as List?)?.join('-') ?? ''}';
      big = _countdown(nextStart!.difference(now));
    } else {
      label = 'TIMER MENGAJAR';
      title = widget.sessions.isEmpty
          ? 'Tidak ada jadwal mengajar hari ini'
          : 'Semua sesi hari ini selesai';
      sub = widget.sessions.isEmpty
          ? 'Timer muncul saat ada sesi mengajar.'
          : 'Terima kasih, Bapak/Ibu. Jurnal jangan lupa dilengkapi.';
      big = '--:--';
    }

    return InkWell(
      onTap: widget.onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(AppCompact.cardPadding),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.emeraldDark, AppColors.emeraldMain],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.55)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33053D2E), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: AppColors.goldLight)),
                  const SizedBox(height: 3),
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10.6, color: Color(0xFFD1FAE5))),
                  if (progress != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: Colors.white.withValues(alpha: 0.22),
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.goldMain),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              children: [
                const Icon(Icons.timer_rounded,
                    color: AppColors.goldLight, size: 20),
                const SizedBox(height: 3),
                Text(big,
                    style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        fontFeatures: [FontFeature.tabularFigures()])),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
