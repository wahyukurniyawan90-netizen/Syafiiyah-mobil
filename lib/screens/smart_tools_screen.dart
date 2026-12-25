import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/kalender_acara.dart';
import '../widgets/kalender_acara_form.dart';
import '../widgets/premium_form.dart';
import '../core/reminder_service.dart';

/// Satu kejadian di kalender gabungan (jadwal/ujian/tugas/agenda).
class CalendarEvent {
  const CalendarEvent({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.kind,
    this.onTap,
    this.endDate,
    this.eventCategory,
    this.agendaId,
    this.location = '',
    this.description = '',
  });

  final DateTime date;
  final DateTime? endDate;
  final String title;
  final String subtitle;

  /// Jadwal | Ujian | Tugas | Agenda
  final String kind;
  final VoidCallback? onTap;

  /// Kategori acara bertanda admin/kepsek (ujian/ulangan/rekreasi/
  /// religi/libur/kegiatan), hanya untuk kind Agenda.
  final String? eventCategory;
  final int? agendaId;
  final String location;
  final String description;

  KalenderKategori? get kategori =>
      eventCategory == null ? null : KalenderKategori.dari(eventCategory);

  bool coversDay(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    final start = DateTime(date.year, date.month, date.day);
    final end = endDate == null
        ? start
        : DateTime(endDate!.year, endDate!.month, endDate!.day);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  IconData get icon =>
      kategori?.icon ??
      switch (kind) {
        'Ujian' => Icons.computer_rounded,
        'Tugas' => Icons.assignment_rounded,
        'Agenda' => Icons.event_note_rounded,
        _ => Icons.schedule_rounded,
      };

  Color get color =>
      kategori?.color ??
      switch (kind) {
        'Ujian' => const Color(0xFF2563EB),
        'Tugas' => const Color(0xFFD97706),
        'Agenda' => const Color(0xFFBE185D),
        _ => AppColors.emeraldMain,
      };
}

/// Satu hasil pencarian cepat (mapel/guru/materi/menu).
/// Entri menu berasal dari registri satu sumber
/// (menu_registry.dart); entri data (mapel/guru/materi/
/// ujian/tugas) ditambahkan dashboard dari data asli.
class SearchEntry {
  const SearchEntry({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.onTap,
    this.group = '',
    this.keywords = '',
    this.featuredOrder = 0,
  });

  final String title;
  final String subtitle;

  /// Menu | Mapel | Guru | Materi | Ujian | Tugas
  final String category;
  final IconData icon;
  final VoidCallback onTap;

  /// Kelompok tampil entri menu (Menu Utama, Layanan Guru, ...).
  final String group;

  /// Kata kunci sinonim dari registri menu.
  final String keywords;

  /// Urutan menu penting per peran (1..6) yang tampil di awal
  /// pencarian sebelum mengetik; 0 = bukan menu penting.
  /// Dari MenuRegistry.featuredFor.
  final int featuredOrder;

  /// Semua kata pencarian harus cocok.
  bool matches(String query) {
    final haystack =
        '$title $subtitle $category $group $keywords'.toLowerCase();
    return query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .every(haystack.contains);
  }
}

PreferredSizeWidget _toolsAppBar(String title) => premiumAppBar(title: title);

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
  const CombinedCalendarScreen({
    super.key,
    required this.events,
    this.canManage = false,
  });

  final List<CalendarEvent> events;

  /// Admin/kepala sekolah: boleh tandai/ubah/hapus tanggal.
  final bool canManage;

  @override
  State<CombinedCalendarScreen> createState() => _CombinedCalendarScreenState();
}

class _CombinedCalendarScreenState extends State<CombinedCalendarScreen> {
  late DateTime _month;
  late DateTime _selected;
  String _filter = 'Semua';
  late List<CalendarEvent> _events = List.of(widget.events);

  static const _filters = ['Semua', 'Jadwal', 'Ujian', 'Tugas', 'Agenda'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _selected = DateTime(now.year, now.month, now.day);
  }

  List<CalendarEvent> get _filtered =>
      _events.where((e) => _filter == 'Semua' || e.kind == _filter).toList()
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
    final dayEvents = _filtered.where((e) => e.coversDay(_selected)).toList();
    final upcoming = _filtered
        .where((e) => !(e.endDate ?? e.date)
            .isBefore(DateTime(today.year, today.month, today.day)))
        .take(8)
        .toList();
    final penting = _events
        .where((e) =>
            e.kategori?.penting == true &&
            !(e.endDate ?? e.date)
                .isBefore(DateTime(today.year, today.month, today.day)))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      appBar: _toolsAppBar('Kalender Sekolah'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 32),
          children: [
            if (penting.isNotEmpty) ...[
              _countdownCard(penting.first),
              const SizedBox(height: AppCompact.sectionGap),
            ],
            KalenderKacaCard(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      _navBulan(
                          Icons.chevron_left_rounded,
                          'Bulan sebelumnya',
                          () => setState(() => _month =
                              DateTime(_month.year, _month.month - 1))),
                      Expanded(
                        child: Column(children: [
                          Text(
                            DateFormat('MMMM yyyy', 'id_ID').format(_month),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AppColors.emeraldDark),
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
                      _navBulan(
                          Icons.chevron_right_rounded,
                          'Bulan berikutnya',
                          () => setState(() => _month =
                              DateTime(_month.year, _month.month + 1))),
                    ],
                  ),
                  const SizedBox(height: 8),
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
                              style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: d == 'Min'
                                      ? AppColors.goldDark
                                      : AppColors.emeraldMain)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  for (var r = 0; r < rows; r++)
                    Row(
                      children: [
                        for (var c = 0; c < 7; c++)
                          Expanded(
                              child: _dayCell(r * 7 + c - lead + 1, today)),
                      ],
                    ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in _filters)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: KalenderChipPremium(
                              label: f,
                              selected: _filter == f,
                              onTap: () => setState(() => _filter = f),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const KalenderLegenda(),
                  if (widget.canManage) ...[
                    const SizedBox(height: 10),
                    PremiumPrimaryButton(
                      label: 'Tandai Tanggal',
                      icon: Icons.bookmark_added_rounded,
                      onPressed: () => _tandai(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppCompact.sectionGap),
            KalenderJudulBagian(
              title: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selected),
              icon: Icons.today_rounded,
            ),
            const SizedBox(height: 5),
            if (dayEvents.isEmpty)
              _kosongKalender(
                  'Tidak ada jadwal/ujian/tugas/agenda di hari ini.')
            else
              for (final e in dayEvents) ...[
                _eventTile(e),
                const SizedBox(height: 5),
              ],
            const SizedBox(height: 6),
            const KalenderJudulBagian(
                title: 'Terdekat', icon: Icons.upcoming_rounded),
            const SizedBox(height: 5),
            if (upcoming.isEmpty)
              _kosongKalender('Belum ada kegiatan mendatang dari server.')
            else
              for (final e in upcoming) ...[
                _eventTile(e, showDate: true),
                const SizedBox(height: 5),
              ],
          ],
        ),
      ),
    );
  }

  Widget _countdownCard(CalendarEvent e) {
    return KalenderHitungMundurCard(
      kategori: e.kategori!,
      title: e.title,
      date: e.date,
      dateLabel: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(e.date),
    );
  }

  Widget _navBulan(IconData icon, String tooltip, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Colors.white, AppColors.emeraldSoft]),
              shape: BoxShape.circle,
              border: Border.all(color: KalenderWarna.tepiEmas),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x14053D2E),
                    blurRadius: 6,
                    offset: Offset(0, 2)),
              ],
            ),
            child: Icon(icon, color: AppColors.emeraldDeep, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _kosongKalender(String teks) => KalenderKacaCard(
        child: Row(children: [
          const KalenderIkonGradasi(
              icon: Icons.event_busy_rounded,
              color: AppColors.emeraldMain,
              size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Text(teks,
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textSecondary)),
          ),
        ]),
      );

  Future<void> _tandai([CalendarEvent? e]) async {
    final changed = await showKalenderAcaraForm(
      context,
      id: e?.agendaId,
      title: e?.title ?? '',
      eventCategory: e?.eventCategory ?? 'kegiatan',
      start: e?.date ?? _selected,
      end: e?.endDate ?? e?.date ?? _selected,
      location: e?.location ?? '',
      description: e?.description ?? '',
    );
    if (!changed || !mounted) return;
    await _reloadAgenda();
  }

  Future<void> _reloadAgenda() async {
    try {
      final rows = await ApiClient.instance.getAgenda();
      final agenda = <CalendarEvent>[];
      for (final raw in rows.whereType<Map>()) {
        final start = DateTime.tryParse('${raw['start_at'] ?? ''}');
        if (start == null) continue;
        agenda.add(CalendarEvent(
          date: start,
          endDate: DateTime.tryParse('${raw['end_at'] ?? ''}'),
          title: '${raw['title'] ?? 'Agenda Sekolah'}',
          subtitle: '${raw['location'] ?? ''}',
          kind: 'Agenda',
          eventCategory: '${raw['event_category'] ?? 'kegiatan'}',
          agendaId: kalenderIdDari(raw['id']),
          location: '${raw['location'] ?? ''}',
          description: '${raw['description'] ?? ''}',
        ));
      }
      if (!mounted) return;
      setState(() {
        _events = [
          ..._events.where((e) => e.kind != 'Agenda'),
          ...agenda,
        ];
      });
    } catch (_) {
      // Gagal muat ulang: tanda lama tetap tampil, jujur tidak dikarang.
    }
  }

  Widget _dayCell(int day, DateTime today) {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 44);
    final date = DateTime(_month.year, _month.month, day);
    final dayEvents = _filtered.where((e) => e.coversDay(date)).toList();
    // Warna titik unik per kategori/jenis, maks 3, tetap berwarna
    // walau tanggal terpilih.
    final dotColors = <Color>[];
    for (final e in dayEvents) {
      if (!dotColors.contains(e.color)) dotColors.add(e.color);
      if (dotColors.length == 3) break;
    }
    final libur = dayEvents.any((e) => e.eventCategory == 'libur');
    final selected = _sameDay(date, _selected);
    final isToday = _sameDay(date, today);
    final minggu = date.weekday == DateTime.sunday;
    return InkWell(
      onTap: () => setState(() => _selected = date),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        constraints: const BoxConstraints(minHeight: 44),
        margin: const EdgeInsets.all(1.5),
        decoration: kalenderSelDecoration(
            selected: selected, isToday: isToday, libur: libur),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day',
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: selected
                        ? Colors.white
                        : (libur || minggu)
                            ? const Color(0xFFDC2626)
                            : AppColors.textPrimary)),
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
          ],
        ),
      ),
    );
  }

  Widget _eventTile(CalendarEvent e, {bool showDate = false}) {
    final time = DateFormat('HH:mm').format(e.date);
    final dateText = DateFormat('EEE, d MMM', 'id_ID').format(e.date);
    final bisaEdit =
        widget.canManage && e.kind == 'Agenda' && e.agendaId != null;
    return KalenderKacaCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: bisaEdit ? () => _tandai(e) : e.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 32,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [e.color, AppColors.goldMain],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(width: 7),
              KalenderIkonGradasi(icon: e.icon, color: e.color, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      KalenderPilKategori(
                          label: e.kategori?.label ?? e.kind, color: e.color),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          [
                            if (showDate) dateText,
                            time,
                            if (e.endDate != null &&
                                !_sameDay(e.date, e.endDate!))
                              's.d. ${DateFormat('d MMM', 'id_ID').format(e.endDate!)}',
                          ].join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 9.3,
                              fontWeight: FontWeight.w800,
                              color: AppColors.goldDark),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 2),
                    Text(e.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDark)),
                    if (e.subtitle.isNotEmpty)
                      Text(e.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 9.6,
                              height: 1.15,
                              color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Colors.white, AppColors.emeraldSoft]),
                  shape: BoxShape.circle,
                  border: Border.all(color: KalenderWarna.tepiEmas),
                ),
                child: Icon(
                  bisaEdit
                      ? Icons.edit_calendar_rounded
                      : Icons.chevron_right_rounded,
                  color: AppColors.emeraldDeep,
                  size: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================ PENCARIAN CEPAT ============================

/// Pencarian Cepat: semua menu dari registri satu sumber
/// (menu_registry.dart) + data asli (mapel/guru/materi/ujian/
/// tugas). Di awal hanya tampil beberapa menu penting per peran
/// (keputusan Sandi 2026-12-22: daftar penuh seakan penuh,
/// kosong sama sekali juga tidak enak) — menu lain baru muncul
/// saat mengetik. Semua menu tetap bisa dipanggil, termasuk
/// kata kunci sinonim (mis. "wa", "rpp", "jurnal"), dan menu
/// yang bukan hak peran itu tidak tampil.
class QuickSearchScreen extends StatefulWidget {
  const QuickSearchScreen({super.key, required this.entries});

  final List<SearchEntry> entries;

  @override
  State<QuickSearchScreen> createState() => _QuickSearchScreenState();
}

class _QuickSearchScreenState extends State<QuickSearchScreen> {
  final _controller = TextEditingController();
  String _query = '';
  String _filter = 'Semua';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setQuery(String v) {
    _controller.value = TextEditingValue(
      text: v,
      selection: TextSelection.collapsed(offset: v.length),
    );
    setState(() => _query = v);
  }

  static const _filters = [
    'Semua',
    'Menu',
    'Mapel',
    'Guru',
    'Materi',
    'Ujian',
    'Tugas'
  ];

  @override
  Widget build(BuildContext context) {
    final q = _query.trim();
    final menuCount = widget.entries.where((e) => e.category == 'Menu').length;
    var results = q.isEmpty
        ? <SearchEntry>[]
        : widget.entries.where((e) => e.matches(q)).take(60).toList();
    if (_filter != 'Semua') {
      results = results.where((e) => e.category == _filter).toList();
    }
    // Kelompokkan: menu per kelompok registri, data per kategori.
    final groups = <String, List<SearchEntry>>{};
    for (final e in results) {
      final key = e.category == 'Menu'
          ? (e.group.isEmpty ? 'Menu' : e.group)
          : e.category;
      groups.putIfAbsent(key, () => []).add(e);
    }
    return Scaffold(
      appBar: _toolsAppBar('Pencarian Cepat'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 32),
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (v) => setState(() => _query = v),
              decoration: premiumFieldDecoration(
                label: 'Cari',
                hint: 'Ketik menu, fitur, mapel, guru, materi...',
                icon: Icons.search_rounded,
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        color: AppColors.emeraldDeep,
                        onPressed: () => _setQuery(''),
                      ),
              ),
            ),
            if (q.isEmpty) ...[
              const SizedBox(height: 14),
              _featuredSection(menuCount),
            ] else ...[
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final f in _filters) ...[
                    _filterChip(f),
                    const SizedBox(width: 6),
                  ],
                ]),
              ),
              const SizedBox(height: 10),
              Text('${results.length} hasil untuk "$q"',
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emeraldDeep)),
              const SizedBox(height: 7),
            ],
            if (q.isNotEmpty && results.isEmpty)
              _toolsCard(const Text(
                  'Tidak ditemukan. Coba kata lain, mis. jurnal, WA, RPP, izin.',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.textSecondary)))
            else
              for (final group in groups.entries) ...[
                _groupHeader(group.key, group.value.length),
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFF0F9F4),
                        Color(0xFFFFF8E1)
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: AppColors.goldMain.withValues(alpha: 0.45)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x14053D2E),
                          blurRadius: 10,
                          offset: Offset(0, 3)),
                    ],
                  ),
                  child: Column(children: [
                    for (var i = 0; i < group.value.length; i++) ...[
                      if (i > 0)
                        const Divider(
                            height: 1,
                            indent: 52,
                            color: AppColors.borderLight),
                      _resultRow(group.value[i]),
                    ],
                  ]),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  /// Awal pencarian: beberapa menu penting per peran saja
  /// (maksimal 6 kartu ringkas), sisanya ketik baru muncul.
  Widget _featuredSection(int menuCount) {
    final featured = widget.entries.where((e) => e.featuredOrder > 0).toList()
      ..sort((a, b) => a.featuredOrder.compareTo(b.featuredOrder));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
              borderRadius: BorderRadius.circular(7),
              border:
                  Border.all(color: AppColors.goldMain.withValues(alpha: 0.6)),
            ),
            child: const Icon(Icons.star_rounded,
                color: Color(0xFFFFD54F), size: 14),
          ),
          const SizedBox(width: 7),
          const Expanded(
            child: Text('Menu Penting',
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.emeraldDeep)),
          ),
          Text('$menuCount menu',
              style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldDark)),
        ]),
        const SizedBox(height: 4),
        const Text('Yang paling penting & sering dipakai untuk peranmu.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: featured.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            mainAxisExtent: 66,
          ),
          itemBuilder: (_, i) => _featuredCard(featured[i]),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
              'Menu lain? Ketik namanya di atas — semua $menuCount menu '
              'peranmu bisa dipanggil dari sini.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 11, height: 1.4, color: AppColors.textSecondary)),
        ),
      ],
    );
  }

  Widget _featuredCard(SearchEntry e) => InkWell(
        onTap: () {
          Navigator.of(context).pop();
          e.onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFFFF), Color(0xFFF0F9F4), Color(0xFFFFF8E1)],
            ),
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: AppColors.goldMain.withValues(alpha: 0.5)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x12053D2E),
                  blurRadius: 8,
                  offset: Offset(0, 3)),
            ],
          ),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                    color: AppColors.goldMain.withValues(alpha: 0.55)),
              ),
              child: Icon(e.icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emeraldDeep)),
                  const SizedBox(height: 2),
                  Text(e.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 9.6, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ]),
        ),
      );

  Widget _filterChip(String label) {
    final selected = _filter == label;
    return InkWell(
      onTap: () => setState(() => _filter = label),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight])
              : null,
          color: selected ? null : AppColors.emeraldSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: selected
                  ? AppColors.goldMain
                  : AppColors.goldMain.withValues(alpha: 0.35)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 10.8,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.emeraldDeep)),
      ),
    );
  }

  Widget _groupHeader(String title, int count) => Padding(
        padding: const EdgeInsets.only(bottom: 5, top: 2),
        child: Row(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
              borderRadius: BorderRadius.circular(7),
              border:
                  Border.all(color: AppColors.goldMain.withValues(alpha: 0.6)),
            ),
            child:
                const Icon(Icons.apps_rounded, color: Colors.white, size: 13),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.emeraldDeep)),
          ),
          Text('$count',
              style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldDark)),
        ]),
      );

  Widget _resultRow(SearchEntry e) => InkWell(
        onTap: () {
          Navigator.of(context).pop();
          e.onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                    color: AppColors.goldMain.withValues(alpha: 0.55)),
              ),
              child: Icon(e.icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                  Text(
                      e.category == 'Menu'
                          ? e.subtitle
                          : '${e.category} • ${e.subtitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10.4, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppColors.textSecondary),
          ]),
        ),
      );
}

// ============================ PENGATURAN PENGINGAT ============================

/// Meta tampilan per jenis pengingat: label, ikon, warna.
(String, IconData, Color) _reminderMeta(String kind) => switch (kind) {
      'jadwal_pagi' => (
          'Jadwal Pagi',
          Icons.wb_sunny_rounded,
          AppColors.goldDark
        ),
      'siap_mengajar' => (
          'Siap Mengajar',
          Icons.hourglass_top_rounded,
          AppColors.emeraldMain
        ),
      'saatnya_mengajar' || 'mengajar' => (
          'Saatnya Mengajar',
          Icons.school_rounded,
          AppColors.emeraldDeep
        ),
      'selesai_mengajar' => (
          'Selesai',
          Icons.check_circle_rounded,
          const Color(0xFF0F766E)
        ),
      'jurnal' => ('Jurnal', Icons.edit_note_rounded, const Color(0xFFD97706)),
      'ujian' => (
          'Kalender/Ujian',
          Icons.event_rounded,
          const Color(0xFF7C3AED)
        ),
      'tugas' => ('Tugas', Icons.assignment_rounded, const Color(0xFFEA580C)),
      'istirahat' => (
          'Istirahat',
          Icons.free_breakfast_rounded,
          const Color(0xFFB45309)
        ),
      'masuk_lagi' => (
          'Masuk Lagi',
          Icons.login_rounded,
          const Color(0xFF0284C7)
        ),
      'wali' => ('Wali Kelas', Icons.groups_rounded, const Color(0xFFBE185D)),
      _ => ('Pelajaran', Icons.menu_book_rounded, AppColors.emeraldMain),
    };

bool _isKalenderItem(ReminderItem i) =>
    i.title.startsWith('Besok:') || i.title.startsWith('Hari ini:');

String _relativeLabel(DateTime when, DateTime now) {
  final d = when.difference(now);
  if (d.isNegative) return 'sudah lewat';
  if (d.inMinutes < 1) return 'sebentar lagi';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lagi';
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(when.year, when.month, when.day);
  final jam = DateFormat('HH:mm').format(when);
  if (day == today) return '${d.inHours} jam ${d.inMinutes % 60} mnt lagi';
  if (day == today.add(const Duration(days: 1))) return 'Besok $jam';
  return DateFormat('EEE d MMM HH:mm', 'id_ID').format(when);
}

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
  bool _sound = true;
  int _minutes = 15;
  bool _busy = false;
  String _filter = 'Semua';
  Timer? _tick;

  /// Teks pengingat menyesuaikan peran: orang tua/siswa/PPL tidak
  /// disebut guru/mengajar (tes Vivo 2026-12-25).
  String get _role => ApiClient.instance.currentRole;
  bool get _isTeacher => _role == 'guru';
  String get _activityWord => switch (_role) {
        'orang_tua' => 'jadwal anak',
        'ppl' => 'kegiatan PPL',
        'siswa' => 'pelajaran',
        _ => 'kegiatan',
      };

  String _cleanText(String text) {
    if (_isTeacher) return text;
    return text
        .replaceAll('Siap-siap mengajar', 'Siap-siap $_activityWord')
        .replaceAll('siap-siap mengajar', 'siap-siap $_activityWord')
        .replaceAll('Saatnya mengajar', 'Saatnya $_activityWord')
        .replaceAll('saatnya mengajar', 'saatnya $_activityWord')
        .replaceAll('Pelajaran selesai', '$_activityWord selesai')
        .replaceAll('Jurnal belum diisi', 'Catatan belum diisi')
        .replaceAll('jurnal belum diisi', 'catatan belum diisi')
        .replaceAll('Mengajar', 'Kegiatan')
        .replaceAll('mengajar', _activityWord)
        .replaceAll('Guru', 'Sekolah')
        .replaceAll('guru', 'sekolah');
  }

  (String, IconData, Color) _metaFor(String kind) {
    final meta = _reminderMeta(kind);
    if (_isTeacher) return meta;
    final label = switch (kind) {
      'siap_mengajar' => 'Siap-siap',
      'saatnya_mengajar' || 'mengajar' || 'pelajaran' => 'Jadwal',
      'selesai_mengajar' => 'Selesai',
      'jurnal' => 'Catatan',
      'wali' => 'Kelas',
      _ => meta.$1,
    };
    return (label, meta.$2, meta.$3);
  }

  @override
  void initState() {
    super.initState();
    _load();
    // Hitung mundur pengingat terdekat bergerak hidup.
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final enabled = await ReminderService.isEnabled();
    final minutes = await ReminderService.minutesBefore();
    final sound = await ReminderService.soundEnabled();
    if (mounted) {
      setState(() {
        _enabled = enabled;
        _minutes = minutes;
        _sound = sound;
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

  Future<void> _testSound(String kind, String label) async {
    final ok = await ReminderService.showTestKind(kind, label);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Memutar bunyi $label… dengarkan ya.'
          : 'Tes bunyi hanya bisa di HP, bukan di pratinjau ini.'),
    ));
  }

  Widget _switchRow(
          String title, String sub, bool value, ValueChanged<bool> onChanged) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 10.4, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: AppColors.emeraldMain,
            onChanged: onChanged,
          ),
        ],
      );

  Widget _sectionTitle(IconData icon, String title, [String? badge]) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 7),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.emeraldMain, AppColors.emeraldLight]),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                    color: AppColors.goldMain.withOpacity(0.6), width: 0.8),
              ),
              child: Icon(icon, size: 13, color: Colors.white),
            ),
            const SizedBox(width: 7),
            Text(title,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w900)),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(999),
                  border:
                      Border.all(color: AppColors.goldMain.withOpacity(0.55)),
                ),
                child: Text(badge,
                    style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: AppColors.goldDark)),
              ),
            ],
          ],
        ),
      );

  Widget _itemRow(ReminderItem item, DateTime now) {
    final (label, icon, color) = _metaFor(item.kind);
    final kalender = _isKalenderItem(item);
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0xFFF2FAF5), Color(0xFFFFFBEB)],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.goldMain.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                color.withOpacity(0.85),
                color,
              ]),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                  color: AppColors.goldMain.withOpacity(0.5), width: 0.8),
            ),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_cleanText(item.title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w800)),
                Text(
                  '${DateFormat('EEE d MMM HH:mm', 'id_ID').format(item.when)} • ${_cleanText(item.body)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 9.6, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  kalender
                      ? (item.title.startsWith('Besok:')
                          ? 'H-1 19.00'
                          : 'Hari H 06.00')
                      : label,
                  style: TextStyle(
                      fontSize: 8.4, fontWeight: FontWeight.w900, color: color),
                ),
              ),
              const SizedBox(height: 2),
              Text(_relativeLabel(item.when, now),
                  style: const TextStyle(
                      fontSize: 8.8,
                      fontWeight: FontWeight.w800,
                      color: AppColors.goldDark)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming = widget.items.where((i) => i.when.isAfter(now)).toList()
      ..sort((a, b) => a.when.compareTo(b.when));
    final next = upcoming.isEmpty ? null : upcoming.first;
    final jurnal = upcoming.where((i) => i.kind == 'jurnal').toList();
    final kalender = upcoming.where(_isKalenderItem).toList();
    final pagi = upcoming.where((i) => i.kind == 'jadwal_pagi').toList();
    final counts = <String, int>{};
    for (final i in upcoming) {
      final label = _isKalenderItem(i) ? 'Kalender' : _metaFor(i.kind).$1;
      counts[label] = (counts[label] ?? 0) + 1;
    }
    final effectiveFilter =
        (!_isTeacher && (_filter == 'Mengajar' || _filter == 'Jurnal'))
            ? 'Semua'
            : _filter;
    bool matches(ReminderItem i) {
      if (effectiveFilter == 'Semua') return true;
      if (effectiveFilter == 'Kalender') return _isKalenderItem(i);
      if (effectiveFilter == 'Mengajar') {
        return i.kind.contains('mengajar') ||
            i.kind == 'jadwal_pagi' ||
            i.kind == 'pelajaran';
      }
      if (effectiveFilter == 'Jurnal') return i.kind == 'jurnal';
      if (effectiveFilter == 'Istirahat') {
        return i.kind == 'istirahat' || i.kind == 'masuk_lagi';
      }
      return true;
    }

    final shown = upcoming.where(matches).take(15).toList();

    return Scaffold(
      appBar: _toolsAppBar('Pengingat'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 32),
          children: [
            // ---- Ringkasan aktif + hitung mundur terdekat ----
            Container(
              padding: const EdgeInsets.fromLTRB(13, 11, 13, 11),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.emeraldDark,
                    AppColors.emeraldDeep,
                    AppColors.emeraldMain
                  ],
                ),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                    color: AppColors.goldMain.withOpacity(0.65), width: 1),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x33053D2E),
                      blurRadius: 12,
                      offset: Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: _enabled
                                    ? const Color(0xFF4ADE80)
                                    : const Color(0xFFF87171),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 1.2),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _enabled
                                  ? 'PENGINGAT AKTIF • ${upcoming.length} TERPASANG'
                                  : 'PENGINGAT MATI',
                              style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.7,
                                  color: AppColors.goldLight),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          next == null
                              ? 'Belum ada pengingat mendatang'
                              : _cleanText(next.title),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Colors.white),
                        ),
                        if (next != null)
                          Text(
                            '${DateFormat('EEEE d MMM HH:mm', 'id_ID').format(next.when)} • ${_cleanText(next.body)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 9.8, color: Color(0xFFD1FAE5)),
                          ),
                        if (counts.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              for (final e in counts.entries)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                        color: AppColors.goldMain
                                            .withOpacity(0.45)),
                                  ),
                                  child: Text('${e.key} ${e.value}',
                                      style: const TextStyle(
                                          fontSize: 8.6,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white)),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (next != null) ...[
                    const SizedBox(width: 10),
                    Column(
                      children: [
                        const Icon(Icons.timer_rounded,
                            color: AppColors.goldLight, size: 18),
                        const SizedBox(height: 2),
                        Text(_relativeLabel(next.when, now),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
                        const Text('lagi berbunyi',
                            style: TextStyle(
                                fontSize: 8.4, color: Color(0xFFD1FAE5))),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // ---- Ringkasan pagi jadwal mengajar guru ----
            if (pagi.isNotEmpty) ...[
              _sectionTitle(
                  Icons.wb_sunny_rounded,
                  _isTeacher
                      ? 'Notifikasi Pagi Mengajar'
                      : 'Notifikasi Jadwal Pagi',
                  'jam 06.00'),
              for (final item in pagi.take(2))
                Container(
                  margin: const EdgeInsets.only(bottom: 5),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFBEB),
                        Color(0xFFFEF3C7),
                        Color(0xFFECFDF5)
                      ],
                    ),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                        color: AppColors.goldMain.withOpacity(0.65)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [
                            AppColors.goldMain,
                            AppColors.emeraldMain
                          ]),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white, width: 1),
                        ),
                        child: const Icon(Icons.wb_sunny_rounded,
                            color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_cleanText(item.title),
                                style: const TextStyle(
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.emeraldDeep)),
                            const SizedBox(height: 2),
                            Text(_cleanText(item.body),
                                style: const TextStyle(
                                    fontSize: 10.2,
                                    height: 1.25,
                                    color: Color(0xFF475569))),
                            const SizedBox(height: 3),
                            Text(
                              '${DateFormat('EEEE d MMM', 'id_ID').format(item.when)} • berbunyi ${DateFormat('HH:mm').format(item.when)} • ketuk membuka Beranda',
                              style: const TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.goldDark),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],

            // ---- Perlu tindakan: jurnal belum diisi ----
            if (_isTeacher && jurnal.isNotEmpty) ...[
              _sectionTitle(Icons.edit_note_rounded, 'Perlu Tindakan',
                  '${jurnal.length} jurnal'),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    Color(0xFFFFFBEB),
                    Color(0xFFFEF3C7),
                  ]),
                  borderRadius: BorderRadius.circular(13),
                  border:
                      Border.all(color: AppColors.goldMain.withOpacity(0.6)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppColors.goldDark, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${jurnal.length} jurnal belum diisi. Pengingat berbunyi 10 menit sesudah sesi selesai: ${jurnal.first.title.replaceFirst('Jurnal belum diisi: ', '')}.',
                        style: const TextStyle(
                            fontSize: 10.4,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF92400E)),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ---- Acara kalender H-1 / hari H ----
            if (kalender.isNotEmpty) ...[
              _sectionTitle(
                  Icons.event_rounded, 'Acara Kalender', 'H-1 & hari H'),
              for (final item in kalender.take(4)) _itemRow(item, now),
            ],

            // ---- Daftar berikutnya + saringan ----
            _sectionTitle(Icons.alarm_rounded, 'Pengingat Berikutnya',
                '${upcoming.length} aktif'),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final f in [
                    'Semua',
                    if (_isTeacher) 'Mengajar',
                    if (_isTeacher) 'Jurnal',
                    'Kalender',
                    'Istirahat'
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: ChoiceChip(
                        label: Text(f, style: const TextStyle(fontSize: 10)),
                        selected: effectiveFilter == f,
                        selectedColor: AppColors.emeraldMain,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                            color: AppColors.goldMain.withOpacity(0.45)),
                        labelStyle: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: effectiveFilter == f
                                ? Colors.white
                                : AppColors.emeraldDeep),
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            if (shown.isEmpty)
              _toolsCard(Text(
                  _isTeacher
                      ? 'Belum ada pengingat jenis ini. Jadwal, ujian, tugas, dan acara kalender mendatang akan muncul di sini.'
                      : 'Belum ada pengingat jenis ini. Jadwal dan acara kalender mendatang akan muncul di sini.',
                  style:
                      TextStyle(fontSize: 11, color: AppColors.textSecondary)))
            else
              for (final item in shown) _itemRow(item, now),

            // ---- Pengaturan + bunyi ----
            _sectionTitle(Icons.tune_rounded, 'Pengaturan & Bunyi'),
            _toolsCard(Column(
              children: [
                _switchRow(
                  'Pengingat di HP',
                  _isTeacher
                      ? 'Ringkasan pagi jam 06.00 bila ada jadwal mengajar, 15 menit sebelum, tepat mulai, istirahat, masuk lagi & selesai. Juga ujian/tugas & acara kalender, walau internet mati.'
                      : 'Pengingat $_activityWord sebelum mulai (pilihan menit di bawah), tepat mulai, istirahat, masuk lagi & selesai. Juga acara kalender, walau internet mati.',
                  _enabled,
                  (v) async {
                    setState(() => _enabled = v);
                    await ReminderService.setEnabled(v);
                    await _apply();
                  },
                ),
                const Divider(height: 14),
                _switchRow(
                  'Bunyi jingle vokal',
                  'Tiap jenis beda nada dan suara. Matikan bila hanya ingin getar.',
                  _sound,
                  (v) async {
                    setState(() => _sound = v);
                    await ReminderService.setSoundEnabled(v);
                    if (_enabled) await _apply();
                  },
                ),
                const SizedBox(height: 4),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Tes bunyi tiap jenis (ketuk untuk dengar):',
                      style:
                          TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (final (kind, label) in [
                        ('jadwal_pagi', 'Jadwal Pagi'),
                        if (_isTeacher) ('siap_mengajar', 'Siap Mengajar'),
                        if (_isTeacher)
                          ('saatnya_mengajar', 'Saatnya Mengajar'),
                        ('selesai_mengajar', 'Selesai'),
                        if (_isTeacher) ('jurnal', 'Jurnal'),
                        ('ujian', 'Kalender/Ujian'),
                        ('istirahat', 'Istirahat'),
                        ('masuk_lagi', 'Masuk Lagi'),
                        ('tugas', 'Tugas'),
                      ])
                        ActionChip(
                          avatar: const Icon(Icons.play_arrow_rounded,
                              size: 14, color: AppColors.emeraldMain),
                          label: Text(label,
                              style: const TextStyle(fontSize: 9.8)),
                          backgroundColor: AppColors.emeraldSoft,
                          side: BorderSide(
                              color: AppColors.goldMain.withOpacity(0.45)),
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _testSound(kind, label),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                      _isTeacher
                          ? 'Ujian/tugas: ingatkan berapa menit sebelumnya? (mengajar selalu 15 menit)'
                          : 'Ingatkan berapa menit sebelum $_activityWord?',
                      style: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final m in [5, 10, 15, 30])
                      ChoiceChip(
                        label: Text('$m menit',
                            style: const TextStyle(fontSize: 10.5)),
                        selected: _minutes == m,
                        selectedColor: AppColors.emeraldMain,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                            color: AppColors.goldMain.withOpacity(0.45)),
                        labelStyle: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _minutes == m
                                ? Colors.white
                                : AppColors.emeraldDeep),
                        showCheckmark: false,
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
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emeraldDeep,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                          side: BorderSide(
                              color: AppColors.goldMain.withOpacity(0.6))),
                    ),
                    icon: const Icon(Icons.notifications_active_rounded,
                        size: 17),
                    label:
                        Text(_busy ? 'Memasang...' : 'Pasang Ulang Pengingat'),
                  ),
                ),
              ],
            )),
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
      big = '';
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
            // Tanpa sesi: cukup ikon, jangan "--:--" besar kosong.
            if (big.isEmpty)
              const Icon(Icons.timer_off_rounded,
                  color: AppColors.goldLight, size: 22)
            else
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
