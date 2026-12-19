import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../core/text_clean.dart';
import '../widgets/offline_banner.dart';
import '../widgets/premium_form.dart';

enum _Kind { agenda, pengumuman, ujian }

class _Event {
  const _Event(this.kind, this.title, this.body, this.date, this.meta);
  final _Kind kind;
  final String title;
  final String body;
  final DateTime date;
  final String meta;
  String get kindLabel => switch (kind) {
        _Kind.agenda => 'Agenda',
        _Kind.pengumuman => 'Pengumuman',
        _Kind.ujian => 'Ujian',
      };
  IconData get icon => switch (kind) {
        _Kind.agenda => Icons.event_rounded,
        _Kind.pengumuman => Icons.campaign_rounded,
        _Kind.ujian => Icons.quiz_rounded,
      };
  Color get color => switch (kind) {
        _Kind.agenda => AppColors.emeraldMain,
        _Kind.pengumuman => AppColors.goldDark,
        _Kind.ujian => const Color(0xFF7C3AED),
      };
}

/// Kalender Sekolah: tampilan bulan + daftar dari agenda,
/// pengumuman, dan ujian yang sudah ada di API. Offline memakai
/// data terakhir tersimpan dengan banner jujur.
class SchoolCalendarScreen extends StatefulWidget {
  const SchoolCalendarScreen({super.key, this.seedEvents});

  /// Hanya untuk pratinjau/tes: bila diisi, tidak memanggil API.
  final List<Map<String, dynamic>>? seedEvents;

  @override
  State<SchoolCalendarScreen> createState() => _SchoolCalendarScreenState();
}

class _SchoolCalendarScreenState extends State<SchoolCalendarScreen> {
  bool _loading = true;
  bool _offline = false;
  DateTime? _savedAt;
  String _filter = 'Semua';
  late DateTime _month;
  late DateTime _selected;
  List<_Event> _events = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
    if (widget.seedEvents != null) {
      _events = widget.seedEvents!.map(_fromSeed).whereType<_Event>().toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      if (_events.isNotEmpty) {
        _selected = DateTime(
            _events.first.date.year, _events.first.date.month,
            _events.first.date.day);
        _month = DateTime(_selected.year, _selected.month);
      }
      _loading = false;
    } else {
      _load();
    }
  }

  _Event? _fromSeed(Map<String, dynamic> m) {
    final kind = switch ((m['kind'] ?? 'agenda').toString()) {
      'pengumuman' => _Kind.pengumuman,
      'ujian' => _Kind.ujian,
      _ => _Kind.agenda,
    };
    return _parse(kind, m);
  }

  DateTime? _dateOf(Map m, List<String> keys) {
    for (final k in keys) {
      final raw = (m[k] ?? '').toString().trim();
      if (raw.isEmpty) continue;
      final d = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
      if (d != null) return d.toLocal();
    }
    return null;
  }

  String _s(Map m, List<String> keys) {
    for (final k in keys) {
      final v = (m[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return '';
  }

  _Event? _parse(_Kind kind, Map raw) {
    final date = _dateOf(raw, [
      'start_at', 'date', 'start_date', 'exam_date', 'scheduled_at',
      'published_at', 'created_at', 'deadline',
    ]);
    if (date == null) return null;
    final title = cleanField(raw, ['title', 'name', 'subject_name', 'nama_mapel']);
    return _Event(
      kind,
      title.isEmpty ? 'Tanpa judul' : title,
      stripHtml(_s(raw, ['body', 'isi', 'description', 'excerpt', 'note'])),
      date,
      [
        cleanField(raw, ['location', 'room', 'class_name', 'nama_kelas']),
        _s(raw, ['category']),
      ].where((e) => e.isNotEmpty).join(' • '),
    );
  }

  Future<List<dynamic>> _fetch(String cacheKey, Future<List<dynamic>> f,
      void Function() onFail) async {
    try {
      final data = await f;
      await OfflineCache.save(cacheKey, data);
      return data;
    } catch (_) {
      onFail();
      return OfflineCache.loadList(cacheKey);
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    var failed = false;
    final api = ApiClient.instance;
    final results = await Future.wait([
      _fetch('agenda', api.getAgenda(), () => failed = true),
      _fetch('announcements', api.getAnnouncements(), () => failed = true),
      _fetch('exams', api.getExams(), () => failed = true),
    ]);
    final kinds = [_Kind.agenda, _Kind.pengumuman, _Kind.ujian];
    final events = <_Event>[];
    for (var i = 0; i < 3; i++) {
      for (final raw in results[i].whereType<Map>()) {
        final e = _parse(kinds[i], raw);
        if (e != null) events.add(e);
      }
    }
    events.sort((a, b) => a.date.compareTo(b.date));
    DateTime? saved;
    if (failed) {
      for (final k in ['agenda', 'announcements', 'exams']) {
        final t = await OfflineCache.savedAt(k);
        if (t != null && (saved == null || t.isBefore(saved))) saved = t;
      }
    }
    if (!mounted) return;
    setState(() {
      _events = events;
      _offline = failed;
      _savedAt = saved;
      _loading = false;
    });
  }

  bool _match(_Event e) =>
      _filter == 'Semua' || e.kindLabel == _filter;

  List<_Event> get _monthEvents => _events
      .where((e) =>
          _match(e) && e.date.year == _month.year && e.date.month == _month.month)
      .toList();

  List<_Event> get _dayEvents => _events
      .where((e) =>
          _match(e) &&
          e.date.year == _selected.year &&
          e.date.month == _selected.month &&
          e.date.day == _selected.day)
      .toList();

  void _shiftMonth(int delta) => setState(() {
        _month = DateTime(_month.year, _month.month + delta);
        _selected = DateTime(_month.year, _month.month, 1);
      });

  void _detail(_Event e) {
    final when = DateFormat('EEEE, d MMMM yyyy • HH.mm', 'id_ID').format(e.date);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.goldLight),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          PremiumSheetHeader(
            icon: e.icon,
            title: e.title,
            subtitle: [e.kindLabel, when, if (e.meta.isNotEmpty) e.meta]
                .join(' • '),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    e.body.isEmpty ? 'Tidak ada isi tambahan.' : e.body,
                    style: const TextStyle(fontSize: 12.5, height: 1.5)),
              ),
            ),
          ),
          const SizedBox(height: 14),
          PremiumPrimaryButton(
            label: 'Tutup',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.pop(ctx),
          ),
        ]),
      ),
    );
  }

  Widget _chips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final o in ['Semua', 'Agenda', 'Pengumuman', 'Ujian']) ...[
          ChoiceChip(
            label: Text(o, style: const TextStyle(fontSize: 11)),
            selected: _filter == o,
            onSelected: (_) => setState(() => _filter = o),
            selectedColor: AppColors.emeraldDeep,
            labelStyle: TextStyle(
                color: _filter == o ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w800),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 6),
        ],
      ]),
    );
  }

  Widget _grid() {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1; // Senin = 0
    final cells = lead + daysInMonth;
    final rows = (cells / 7).ceil();
    final now = DateTime.now();
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        child: Column(children: [
          Row(children: [
            IconButton(
              onPressed: () => _shiftMonth(-1),
              icon: const Icon(Icons.chevron_left_rounded),
              tooltip: 'Bulan sebelumnya',
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy', 'id_ID').format(_month),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w900),
              ),
            ),
            IconButton(
              onPressed: () => _shiftMonth(1),
              icon: const Icon(Icons.chevron_right_rounded),
              tooltip: 'Bulan berikutnya',
            ),
          ]),
          Row(children: [
            for (final d in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
              Expanded(
                child: Text(d,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary)),
              ),
          ]),
          const SizedBox(height: 4),
          for (var r = 0; r < rows; r++)
            Row(children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _cell(r * 7 + c - lead + 1, daysInMonth, now)),
            ]),
        ]),
      ),
    );
  }

  Widget _cell(int day, int daysInMonth, DateTime now) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 44);
    final date = DateTime(_month.year, _month.month, day);
    final dayEvents = _events
        .where((e) =>
            _match(e) &&
            e.date.year == date.year &&
            e.date.month == date.month &&
            e.date.day == day)
        .toList();
    final selected = date == _selected;
    final today = date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _selected = date),
      child: Container(
        height: 44,
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight])
              : null,
          color: selected ? null : (today ? AppColors.goldSoft : null),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: today && !selected
                  ? AppColors.goldMain
                  : Colors.transparent),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$day',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.textPrimary)),
          SizedBox(
            height: 6,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final e in dayEvents.take(3))
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.goldLight : e.color,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _eventCard(_Event e) {
    return Card(
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AppColors.goldLight),
          ),
          child: Icon(e.icon, color: Colors.white, size: 19),
        ),
        title: Text(e.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
        subtitle: Text(
          [
            e.kindLabel,
            DateFormat('EEE, d MMM • HH.mm', 'id_ID').format(e.date),
            if (e.meta.isNotEmpty) e.meta,
          ].join(' • '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10.5),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, size: 18),
        onTap: () => _detail(e),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final day = _dayEvents;
    final month = _monthEvents;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kalender Sekolah',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            onPressed: widget.seedEvents == null ? _load : null,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: ResponsiveContent(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.emeraldDeep))
            : RefreshIndicator(
                onRefresh: _load,
                color: AppColors.emeraldDeep,
                child: ListView(
                  padding: AppResponsive.pagePadding(context, bottom: 24),
                  children: [
                    if (_offline)
                      OfflineBanner(savedAt: _savedAt, onRetry: _load),
                    _chips(),
                    const SizedBox(height: 8),
                    _grid(),
                    const SizedBox(height: 10),
                    Text(
                      DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                          .format(_selected),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    if (day.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Text('Tidak ada kegiatan pada tanggal ini.',
                            style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary)),
                      )
                    else
                      for (final e in day) ...[
                        _eventCard(e),
                        const SizedBox(height: 6),
                      ],
                    const SizedBox(height: 6),
                    Text(
                      'Semua kegiatan bulan ini (${month.length})',
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    if (month.isEmpty)
                      const Text(
                          'Belum ada agenda, pengumuman, atau ujian bulan ini.',
                          style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary))
                    else
                      for (final e in month) ...[
                        _eventCard(e),
                        const SizedBox(height: 6),
                      ],
                  ],
                ),
              ),
      ),
    );
  }
}
