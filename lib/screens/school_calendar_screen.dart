import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/kalender_acara.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../core/text_clean.dart';
import '../widgets/kalender_acara_form.dart';
import '../widgets/offline_banner.dart';
import '../widgets/premium_form.dart';

/// Chip premium dengan area sentuh 48dp.
Widget _chipSentuh({
  required String label,
  required bool selected,
  required VoidCallback onTap,
}) =>
    GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: IgnorePointer(
            child: PremiumFilterChip(
                label: label, selected: selected, onTap: onTap),
          ),
        ),
      ),
    );

enum _Kind { agenda, pengumuman, ujian }

class _Event {
  const _Event(this.kind, this.title, this.body, this.date, this.meta,
      {this.endDate, this.eventCategory, this.agendaId, this.location = ''});
  final _Kind kind;
  final String title;
  final String body;
  final DateTime date;
  final DateTime? endDate;
  final String meta;
  final String? eventCategory;
  final int? agendaId;
  final String location;

  KalenderKategori? get kategori =>
      eventCategory == null ? null : KalenderKategori.dari(eventCategory);

  bool get multiDay =>
      endDate != null &&
      DateTime(endDate!.year, endDate!.month, endDate!.day)
          .isAfter(DateTime(date.year, date.month, date.day));

  bool coversDay(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    final start = DateTime(date.year, date.month, date.day);
    final end = endDate == null
        ? start
        : DateTime(endDate!.year, endDate!.month, endDate!.day);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  String get dateLabel {
    final start = DateFormat('EEE, d MMM', 'id_ID').format(date);
    if (!multiDay) {
      return '$start • ${DateFormat('HH.mm', 'id_ID').format(date)}';
    }
    return '$start – ${DateFormat('EEE, d MMM yyyy', 'id_ID').format(endDate!)}';
  }

  String get kindLabel =>
      kategori?.label ??
      switch (kind) {
        _Kind.agenda => 'Agenda',
        _Kind.pengumuman => 'Pengumuman',
        _Kind.ujian => 'Ujian',
      };
  IconData get icon =>
      kategori?.icon ??
      switch (kind) {
        _Kind.agenda => Icons.event_rounded,
        _Kind.pengumuman => Icons.campaign_rounded,
        _Kind.ujian => Icons.quiz_rounded,
      };
  Color get color =>
      kategori?.color ??
      switch (kind) {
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
  String? _partialFail;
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
        _selected = DateTime(_events.first.date.year, _events.first.date.month,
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

  DateTime? _dateOf(Map m, List<String> keys) => dateOfFields(m, keys);

  String _s(Map m, List<String> keys) {
    for (final k in keys) {
      final v = (m[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return '';
  }

  _Event? _parse(_Kind kind, Map raw) {
    final date = _dateOf(raw, [
      ...agendaDateKeys,
      'exam_date',
      'published_at',
      'created_at',
      'deadline',
    ]);
    if (date == null) return null;
    final title = cleanField(raw,
        ['title', 'judul', 'name', 'subject', 'subject_name', 'nama_mapel']);
    var body = '';
    for (final k in ['body', 'isi', 'description', 'excerpt', 'note']) {
      body = stripHtml(raw[k]);
      if (body.isNotEmpty) break;
    }
    return _Event(
      kind,
      title.isEmpty ? 'Tanpa judul' : title,
      body,
      date,
      [
        cleanField(raw, ['location', 'room', 'class_name', 'nama_kelas']),
        _s(raw, ['category']),
      ].where((e) => e.isNotEmpty).join(' • '),
      endDate: _dateOf(raw, agendaEndKeys),
      eventCategory: kind == _Kind.agenda
          ? _s(raw, ['event_category']).isEmpty
              ? 'kegiatan'
              : _s(raw, ['event_category'])
          : null,
      agendaId: kalenderIdDari(raw['id']),
      location: cleanField(raw, ['location', 'room']),
    );
  }

  Future<List<dynamic>> _fetch(
      String cacheKey, Future<List<dynamic>> f, void Function() onFail) async {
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
    if (widget.seedEvents != null) return;
    setState(() => _loading = true);
    final api = ApiClient.instance;
    final failedSources = <String>[];
    // Ujian hanya untuk peran yang memang punya ujian; peran lain
    // tidak memanggilnya (403 bukan berarti offline).
    final role = api.currentRole;
    final canExams =
        role == 'siswa' || role == 'guru' || role == 'kepala_sekolah';
    final results = await Future.wait([
      _fetch('agenda', api.getAgenda(), () => failedSources.add('agenda')),
      _fetch('announcements', api.getAnnouncements(),
          () => failedSources.add('pengumuman')),
      if (canExams)
        _fetch('exams', api.getExams(), () => failedSources.add('ujian'))
      else
        Future.value(<dynamic>[]),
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
    // Gagal SEMUA sumber = offline penuh. Gagal sebagian (mis.
    // ujian 403) = banner sebagian, bukan klaim offline.
    final allFailed = failedSources.length >= (canExams ? 3 : 2);
    DateTime? saved;
    if (allFailed) {
      for (final k in ['agenda', 'announcements', 'exams']) {
        final t = await OfflineCache.savedAt(k);
        if (t != null && (saved == null || t.isBefore(saved))) saved = t;
      }
    }
    if (!mounted) return;
    setState(() {
      _events = events;
      _offline = allFailed;
      _partialFail = !allFailed && failedSources.isNotEmpty
          ? 'Sebagian data gagal dimuat: ${failedSources.join(', ')}. '
              'Yang tampil dari sumber lain tetap data asli.'
          : null;
      _savedAt = saved;
      _loading = false;
    });
  }

  /// Admin/kepala sekolah boleh menambah/mengubah agenda lewat
  /// jalur kalender acara yang sudah ada.
  bool get _canManageAgenda =>
      ApiClient.instance.isAdminOrPrincipal ||
      ApiClient.instance.currentRole == 'kepala_sekolah';

  Future<void> _addAgenda() async {
    final changed =
        await showKalenderAcaraForm(context, start: _selected, end: _selected);
    if (changed && mounted) _load();
  }

  bool _match(_Event e) =>
      _filter == 'Semua' ||
      e.kindLabel == _filter ||
      (_filter == 'Agenda' && e.kind == _Kind.agenda);

  List<_Event> get _monthEvents {
    final first = DateTime(_month.year, _month.month, 1);
    final last = DateTime(_month.year, _month.month + 1, 0);
    return _events
        .where((e) =>
            _match(e) &&
            !DateTime(e.date.year, e.date.month, e.date.day).isAfter(last) &&
            e.coversDay(e.date.isBefore(first) ? first : e.date))
        .toList();
  }

  List<_Event> get _dayEvents =>
      _events.where((e) => _match(e) && e.coversDay(_selected)).toList();

  void _shiftMonth(int delta) => setState(() {
        _month = DateTime(_month.year, _month.month + delta);
        _selected = DateTime(_month.year, _month.month, 1);
      });

  void _detail(_Event e) {
    final when = e.multiDay
        ? '${DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(e.date)} – '
            '${DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(e.endDate!)}'
        : DateFormat('EEEE, d MMMM yyyy • HH.mm', 'id_ID').format(e.date);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PremiumCard(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        radius: 28,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          PremiumSheetHeader(
            icon: e.icon,
            title: e.title,
            subtitle:
                [e.kindLabel, when, if (e.meta.isNotEmpty) e.meta].join(' • '),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(e.body.isEmpty ? 'Tidak ada isi tambahan.' : e.body,
                    style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: context.premium.onSurface)),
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
          _chipSentuh(
            label: o,
            selected: _filter == o,
            onTap: () => setState(() => _filter = o),
          ),
          const SizedBox(width: 6),
        ],
      ]),
    );
  }

  Widget _navBulan(IconData icon, String tooltip, VoidCallback onTap) {
    final pal = context.premium;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: pal.surfaceAlt,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.goldMain.withValues(alpha: 0.55)),
                ),
                child: Icon(icon, color: pal.iconFg, size: 20),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _kosongKalender(String teks) => PremiumEmptyState(
        icon: Icons.event_busy_rounded,
        title: 'Tidak ada acara',
        message: teks,
      );

  Widget _grid() {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1; // Senin = 0
    final cells = lead + daysInMonth;
    final rows = (cells / 7).ceil();
    final now = DateTime.now();
    return PremiumCard(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      child: Column(children: [
        Row(children: [
          _navBulan(Icons.chevron_left_rounded, 'Bulan sebelumnya',
              () => _shiftMonth(-1)),
          Expanded(
            child: Column(children: [
              Text(
                DateFormat('MMMM yyyy', 'id_ID').format(_month),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface),
              ),
              const SizedBox(height: 3),
              Container(
                width: 44,
                height: 3,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    AppColors.goldMain,
                    AppColors.emeraldLight,
                  ]),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ]),
          ),
          _navBulan(Icons.chevron_right_rounded, 'Bulan berikutnya',
              () => _shiftMonth(1)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          for (final d in ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
            Expanded(
              child: Text(d,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: d == 'Min'
                          ? (context.isDark
                              ? AppColors.goldLight
                              : AppColors.goldDark)
                          : context.premium.iconFg)),
            ),
        ]),
        const SizedBox(height: 4),
        for (var r = 0; r < rows; r++)
          Row(children: [
            for (var c = 0; c < 7; c++)
              Expanded(child: _cell(r * 7 + c - lead + 1, daysInMonth, now)),
          ]),
        const SizedBox(height: 9),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          alignment: WrapAlignment.center,
          children: [
            for (final k in KalenderKategori.semua)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color:
                      k.color.withValues(alpha: context.isDark ? 0.24 : 0.10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: k.color.withValues(alpha: 0.40)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: k.color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.1),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(k.label,
                      style: TextStyle(
                          fontSize: 8.8,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          color: context.premium.onSurface)),
                ]),
              ),
          ],
        ),
      ]),
    );
  }

  Widget _cell(int day, int daysInMonth, DateTime now) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 48);
    final date = DateTime(_month.year, _month.month, day);
    final dayEvents =
        _events.where((e) => _match(e) && e.coversDay(date)).toList();
    final dotColors = <Color>[];
    for (final e in dayEvents) {
      if (!dotColors.contains(e.color)) dotColors.add(e.color);
      if (dotColors.length == 3) break;
    }
    final libur = dayEvents.any((e) => e.eventCategory == 'libur');
    final selected = date == _selected;
    final today =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final minggu = date.weekday == DateTime.sunday;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _selected = date),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        height: 48,
        margin: const EdgeInsets.all(1.5),
        decoration: kalenderSelDecoration(
            selected: selected, isToday: today, libur: libur),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$day',
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: selected
                      ? Colors.white
                      : (libur || minggu)
                          ? const Color(0xFFDC2626)
                          : context.premium.onSurface)),
          const SizedBox(height: 2),
          SizedBox(
            height: 8,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final c in dotColors)
                  kalenderTitikKategori(c, selected: selected),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _eventCard(_Event e) {
    Future<void> onTap() async {
      if (_canManageAgenda && e.kind == _Kind.agenda && e.agendaId != null) {
        final changed = await showKalenderAcaraForm(
          context,
          id: e.agendaId,
          title: e.title,
          eventCategory: e.eventCategory ?? 'kegiatan',
          start: e.date,
          end: e.endDate ?? e.date,
          location: e.location,
          description: e.body,
        );
        if (changed && mounted) _load();
      } else {
        _detail(e);
      }
    }

    return PremiumCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: PremiumListRow(
        icon: e.icon,
        iconColor: e.color,
        title: e.title,
        subtitle: [e.dateLabel, if (e.meta.isNotEmpty) e.meta].join(' • '),
        badge: e.kindLabel,
        badgeColor: e.color,
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final day = _dayEvents;
    final month = _monthEvents;
    final now = DateTime.now();
    final penting = _events
        .where((e) =>
            e.kategori?.penting == true &&
            !(e.endDate ?? e.date)
                .isBefore(DateTime(now.year, now.month, now.day)))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return Scaffold(
      floatingActionButton: _canManageAgenda
          ? FloatingActionButton.extended(
              onPressed: _addAgenda,
              backgroundColor: AppColors.emeraldDeep,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah Agenda',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            )
          : null,
      appBar: premiumAppBar(
        title: 'Kalender Sekolah',
        actions: [
          if (_canManageAgenda)
            IconButton(
              onPressed: _addAgenda,
              icon: const Icon(Icons.add_circle_rounded),
              tooltip: 'Tambah Agenda',
            ),
          IconButton(
            onPressed: widget.seedEvents == null ? _load : null,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.emeraldDeep))
            : RefreshIndicator(
                onRefresh: _load,
                color: AppColors.emeraldDeep,
                child: ListView(
                  padding: AppResponsive.pagePadding(context,
                      bottom: _canManageAgenda ? 96 : 24),
                  children: [
                    if (_offline)
                      OfflineBanner(savedAt: _savedAt, onRetry: _load),
                    if (_partialFail != null)
                      OfflineBanner(label: _partialFail, onRetry: _load),
                    if (penting.isNotEmpty) ...[
                      KalenderHitungMundurCard(
                        kategori: penting.first.kategori!,
                        title: penting.first.title,
                        date: penting.first.date,
                        dateLabel: DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                            .format(penting.first.date),
                        onTap: () => _detail(penting.first),
                      ),
                      const SizedBox(height: 9),
                    ],
                    _chips(),
                    const SizedBox(height: 4),
                    Builder(builder: (context) {
                      final first = DateTime(_month.year, _month.month, 1);
                      final last = DateTime(_month.year, _month.month + 1, 0);
                      int hitung(_Kind k) => _events
                          .where((e) =>
                              e.kind == k &&
                              !(e.endDate ?? e.date).isBefore(first) &&
                              !e.date.isAfter(last))
                          .length;
                      return Row(children: [
                        Expanded(
                            child: PremiumKpiTile(
                                icon: Icons.event_rounded,
                                value: '${hitung(_Kind.agenda)}',
                                label: 'Agenda bulan ini')),
                        const SizedBox(width: 7),
                        Expanded(
                            child: PremiumKpiTile(
                                icon: Icons.campaign_rounded,
                                value: '${hitung(_Kind.pengumuman)}',
                                label: 'Pengumuman',
                                color: AppColors.goldDark)),
                        const SizedBox(width: 7),
                        Expanded(
                            child: PremiumKpiTile(
                                icon: Icons.quiz_rounded,
                                value: '${hitung(_Kind.ujian)}',
                                label: 'Ujian',
                                color: const Color(0xFF7C3AED))),
                      ]);
                    }),
                    const SizedBox(height: 8),
                    _grid(),
                    const SizedBox(height: 10),
                    PremiumSectionTitle(
                      title: DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                          .format(_selected),
                      icon: Icons.today_rounded,
                      subtitle: 'Agenda, pengumuman & ujian hari ini',
                    ),
                    const SizedBox(height: 7),
                    if (day.isEmpty)
                      _kosongKalender('Tidak ada kegiatan pada tanggal ini.')
                    else
                      for (final e in day) ...[
                        _eventCard(e),
                        const SizedBox(height: 6),
                      ],
                    const SizedBox(height: 6),
                    PremiumSectionTitle(
                      title: 'Semua kegiatan bulan ini (${month.length})',
                      icon: Icons.calendar_month_rounded,
                      subtitle: 'Ketuk kartu untuk melihat isi',
                    ),
                    const SizedBox(height: 7),
                    if (month.isEmpty)
                      _kosongKalender(
                          'Belum ada agenda, pengumuman, atau ujian bulan ini.')
                    else
                      for (final e in month) ...[
                        _eventCard(e),
                        const SizedBox(height: 6),
                      ],
                  ],
                ),
              ),
      )),
    );
  }
}
