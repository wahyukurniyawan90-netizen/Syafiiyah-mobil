import 'package:flutter/material.dart';
import '../core/json_value.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../widgets/offline_banner.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';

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

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

enum _StatusFilter { semua, berlangsung, akanDatang, selesai }

class _ScheduleScreenState extends State<ScheduleScreen> {
  static const _days = [
    {'id': 1, 'label': 'Senin'},
    {'id': 2, 'label': 'Selasa'},
    {'id': 3, 'label': 'Rabu'},
    {'id': 4, 'label': 'Kamis'},
    {'id': 5, 'label': 'Jumat'},
    {'id': 6, 'label': 'Sabtu'},
    {'id': 7, 'label': 'Minggu'},
  ];

  int _selectedDayId = DateTime.now().weekday;
  bool _loading = true;
  bool _offline = false;
  DateTime? _savedAt;
  String? _error;
  List<dynamic> _weekItems = [];
  String? _className;
  final _searchCtrl = TextEditingController();
  String _query = '';
  _StatusFilter _filter = _StatusFilter.semua;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiClient.instance.getSchoolSchedule();
      await OfflineCache.save('school_schedule', data);
      if (!mounted) return;
      _apply(data, offline: false, savedAt: null);
    } catch (e) {
      final cached = await OfflineCache.loadMap('school_schedule');
      if (!mounted) return;
      if (cached.isNotEmpty) {
        _apply(cached,
            offline: true,
            savedAt: await OfflineCache.savedAt('school_schedule'));
      } else {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  void _apply(Map<String, dynamic> data,
      {required bool offline, DateTime? savedAt}) {
    final studentClass = data['student_class'];
    final rawWeek = data['week_items'];
    final items = <dynamic>[];
    if (rawWeek is List) {
      items.addAll(rawWeek);
    } else if (rawWeek is Map && rawWeek['days'] is List) {
      for (final day in rawWeek['days'] as List) {
        if (day is Map && day['items'] is List) {
          final dayId =
              day['day_id'] ?? day['id'] ?? day['id_hari'] ?? day['day'];
          for (final item in day['items'] as List) {
            if (item is Map) {
              items.add({
                ...Map<String, dynamic>.from(item),
                'day_id': item['day_id'] ?? item['id_hari'] ?? dayId
              });
            }
          }
        }
      }
    } else if (rawWeek is Map) {
      rawWeek.forEach((k, v) {
        if (v is List) {
          for (final item in v) {
            if (item is Map) {
              items.add({
                ...Map<String, dynamic>.from(item),
                'day_id': item['day_id'] ??
                    item['id_hari'] ??
                    item['day'] ??
                    int.tryParse(k.toString()),
              });
            }
          }
        }
      });
    }
    if (items.isEmpty && data['items'] is List) {
      // items = jadwal hari ini dari server; beri day_id hari ini
      // agar tidak terbuang filter hari.
      for (final item in data['items'] as List) {
        if (item is Map) {
          items.add({
            ...Map<String, dynamic>.from(item),
            'day_id': item['day_id'] ??
                item['id_hari'] ??
                item['day'] ??
                DateTime.now().weekday,
          });
        }
      }
    }
    setState(() {
      _weekItems = items;
      _offline = offline;
      _savedAt = savedAt;
      _className = studentClass is Map &&
              (studentClass['nama_kelas'] ?? '').toString().isNotEmpty
          ? studentClass['nama_kelas'].toString()
          : (items.isNotEmpty && items.first is Map
              ? (items.first['class_name'] ?? items.first['nama_kelas'])
                  ?.toString()
              : null);
      _loading = false;
    });
  }

  bool get _isTeacher => ApiClient.instance.currentRole == 'guru';

  String _normName(String v) =>
      v.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9 ]'), '').trim();

  bool _isBreak(Map raw) =>
      jsonBool(raw['is_break']) ||
      raw['type'] == 'break' ||
      (raw['nama_mapel'] ?? raw['subject_name'] ?? '')
          .toString()
          .toUpperCase()
          .contains('ISTIRAHAT');

  String _startOf(Map raw) =>
      (raw['start_time'] ?? raw['jam_mulai'] ?? '').toString();
  String _endOf(Map raw) =>
      (raw['end_time'] ?? raw['jam_selesai'] ?? '').toString();

  /// Item hari terpilih: SEMUA kelas tampil (keputusan Sandi
  /// 2026-12-21), jadwal guru sendiri ditandai warna khusus.
  /// Istirahat yang sama dari 3 kelas ditampilkan sekali.
  List<Map<String, dynamic>> get _dayItems {
    final dayItems = _weekItems
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((raw) =>
            int.tryParse((raw['id_hari'] ?? raw['day_id'] ?? raw['day'] ?? '')
                .toString()) ==
            _selectedDayId)
        .toList();
    final seenBreaks = <String>{};
    final result = dayItems.where((raw) {
      if (!_isBreak(raw)) return true;
      return seenBreaks.add('${_startOf(raw)}-${_endOf(raw)}');
    }).toList();
    result.sort((a, b) {
      final byTime = _startOf(a).compareTo(_startOf(b));
      if (byTime != 0) return byTime;
      return (a['nama_kelas'] ?? a['class_name'] ?? '')
          .toString()
          .compareTo((b['nama_kelas'] ?? b['class_name'] ?? '').toString());
    });
    return result;
  }

  bool _isMine(Map raw) {
    if (!_isTeacher || _isBreak(raw)) return false;
    final myName =
        _normName((ApiClient.instance.currentUser?['name'] ?? '').toString());
    final guru =
        _normName((raw['nama_guru'] ?? raw['teacher_name'] ?? '').toString());
    return myName.isNotEmpty &&
        guru.isNotEmpty &&
        (guru == myName || guru.contains(myName) || myName.contains(guru));
  }

  DateTime get _selectedDate {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return monday.add(Duration(days: _selectedDayId - 1));
  }

  /// Status item terhadap sekarang (hari lain: lewat = selesai,
  /// mendatang = akan datang).
  _StatusFilter _statusOf(Map raw) {
    final today = DateTime.now();
    final sel = _selectedDate;
    final selDay = DateTime(sel.year, sel.month, sel.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    if (selDay.isBefore(todayDay)) return _StatusFilter.selesai;
    if (selDay.isAfter(todayDay)) return _StatusFilter.akanDatang;
    final start = _parseTime(_startOf(raw));
    final end = _parseTime(_endOf(raw));
    if (start == null) return _StatusFilter.akanDatang;
    if (today.isBefore(start)) return _StatusFilter.akanDatang;
    if (end != null && !today.isBefore(end)) return _StatusFilter.selesai;
    return _StatusFilter.berlangsung;
  }

  DateTime? _parseTime(String v) {
    final parts = v.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, h, m);
  }

  List<Map<String, dynamic>> get _visibleItems {
    final q = _query.trim().toLowerCase();
    return _dayItems.where((item) {
      if (_filter != _StatusFilter.semua && _statusOf(item) != _filter) {
        return false;
      }
      if (q.isEmpty) return true;
      final hay = [
        item['nama_mapel'],
        item['subject_name'],
        item['nama_guru'],
        item['teacher_name'],
        item['nama_kelas'],
        item['class_name'],
        if (_isBreak(item)) 'istirahat',
      ].where((e) => e != null).join(' ').toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  bool _isLesson(Map i) =>
      !_isBreak(i) &&
      (i['nama_mapel'] ?? i['subject_name'] ?? '').toString().trim().isNotEmpty;

  int _countStatus(_StatusFilter f) =>
      _dayItems.where((i) => _isLesson(i) && _statusOf(i) == f).length;

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    final lessonCount = _dayItems.where(_isLesson).length;
    return Scaffold(
      body: PremiumPageBackground(
          child: Column(
        children: [
          _header(lessonCount),
          _searchAndFilter(),
          if (_offline)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: OfflineBanner(savedAt: _savedAt, onRetry: _load),
            ),
          Expanded(
            child: ResponsiveContent(
              child: RefreshIndicator(
                onRefresh: _load,
                color: AppColors.emeraldDeep,
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.emeraldDeep))
                    : _error != null
                        ? ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              const SizedBox(height: 36),
                              PremiumEmptyState(
                                icon: Icons.cloud_off_rounded,
                                title: 'Jadwal belum bisa dimuat',
                                message: _error,
                                actionLabel: 'Coba Lagi',
                                actionIcon: Icons.refresh_rounded,
                                onAction: _load,
                              ),
                            ],
                          )
                        : items.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.all(16),
                                children: [
                                  const SizedBox(height: 36),
                                  PremiumEmptyState(
                                    icon: Icons.event_available_rounded,
                                    title: 'Tidak ada jadwal',
                                    message: _query.isNotEmpty ||
                                            _filter != _StatusFilter.semua
                                        ? 'Tidak ada jadwal yang cocok dengan pencarian/filter.'
                                        : _isTeacher
                                            ? 'Tidak ada jadwal mengajar pada hari ini.'
                                            : 'Tidak ada jadwal KBM pada hari ini.',
                                  ),
                                ],
                              )
                            : _groupedSchedule(items),
              ),
            ),
          ),
        ],
      )),
    );
  }

  Widget _header(int lessonCount) {
    final dateStr =
        DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate);
    final isToday = _selectedDayId == DateTime.now().weekday;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.emeraldDark,
            AppColors.emeraldDeep,
            AppColors.emeraldMain,
          ],
          stops: [0.0, 0.55, 1.0],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _ScheduleOrnamentPainter()),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppResponsive.horizontalPadding(context),
              MediaQuery.of(context).padding.top + 10,
              AppResponsive.horizontalPadding(context),
              12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isTeacher ? 'Jadwal Sekolah' : 'Jadwal KBM',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (_isTeacher)
                                'Semua kelas'
                              else if (_className != null &&
                                  _className!.isNotEmpty)
                                'Kelas $_className',
                              dateStr,
                            ].join('  •  '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color:
                                  AppColors.goldLight.withValues(alpha: 0.95),
                              fontSize: 10.6,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isToday)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [
                            AppColors.goldLight,
                            AppColors.goldMain,
                          ]),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          'Hari Ini',
                          style: TextStyle(
                            color: AppColors.emeraldDark,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: _load,
                      tooltip: 'Muat ulang',
                      icon: const Icon(Icons.refresh_rounded,
                          color: Colors.white, size: 21),
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Chip hari sejajar penuh, rapi di semua lebar.
                Row(
                  children: [
                    for (final d in _days) ...[
                      Expanded(child: _dayChip(d)),
                      if (d != _days.last) const SizedBox(width: 6),
                    ],
                  ],
                ),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: AppColors.goldLight.withValues(alpha: 0.30)),
                  ),
                  child: Row(
                    children: [
                      _summaryItem(Icons.menu_book_rounded, '$lessonCount',
                          'Semua kelas'),
                      _summaryDivider(),
                      _summaryItem(
                          Icons.play_circle_fill_rounded,
                          '${_countStatus(_StatusFilter.berlangsung)}',
                          'Berlangsung'),
                      _summaryDivider(),
                      _summaryItem(
                          Icons.schedule_rounded,
                          '${_countStatus(_StatusFilter.akanDatang)}',
                          'Akan Datang'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dayChip(Map<String, dynamic> d) {
    // id hari bisa datang sebagai teks angka; jangan cast paksa.
    final id = d['id'] is num
        ? (d['id'] as num).toInt()
        : int.tryParse('${d['id'] ?? ''}') ?? DateTime.now().weekday;
    final active = id == _selectedDayId;
    return Semantics(
      button: true,
      selected: active,
      label: 'Hari ${d['label']}',
      child: InkWell(
        onTap: () => setState(() => _selectedDayId = id),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          decoration: BoxDecoration(
            gradient: active
                ? const LinearGradient(
                    colors: [AppColors.goldLight, AppColors.goldMain])
                : null,
            color: active ? null : Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: active
                  ? AppColors.goldLight
                  : Colors.white.withValues(alpha: 0.32),
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: AppColors.goldMain.withValues(alpha: 0.35),
                      blurRadius: 7,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            (d['label'] as String).substring(0, 3),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: active ? AppColors.emeraldDark : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryItem(IconData icon, String value, String label) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: AppColors.goldLight),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '$value $label',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.3,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryDivider() => Container(
        width: 1,
        height: 18,
        color: Colors.white.withValues(alpha: 0.22),
      );

  Widget _searchAndFilter() {
    final filters = <(_StatusFilter, String)>[
      (_StatusFilter.semua, 'Semua'),
      (_StatusFilter.berlangsung, 'Berlangsung'),
      (_StatusFilter.akanDatang, 'Akan Datang'),
      (_StatusFilter.selesai, 'Selesai'),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppResponsive.horizontalPadding(context),
        10,
        AppResponsive.horizontalPadding(context),
        2,
      ),
      child: ResponsiveContent(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              style:
                  TextStyle(fontSize: 12.5, color: context.premium.onSurface),
              decoration: premiumFieldDecoration(
                label: 'Cari jadwal',
                hint: 'Cari mapel, guru, atau kelas...',
                icon: Icons.search_rounded,
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 19),
                        tooltip: 'Hapus pencarian',
                      ),
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (f, label) in filters) ...[
                    _filterChip(f, label),
                    const SizedBox(width: 7),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(_StatusFilter f, String label) {
    final count = f == _StatusFilter.semua
        ? _dayItems.where(_isLesson).length
        : _countStatus(f);
    return _chipSentuh(
      label: '$label ($count)',
      selected: _filter == f,
      onTap: () => setState(() => _filter = f),
    );
  }

  /// Jadwal per jam ke: 3 kelas menyamping dalam satu baris
  /// (keputusan Sandi 2026-12-21, daftar ke bawah terlalu panjang).
  Widget _groupedSchedule(List<Map<String, dynamic>> items) {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final item in items) {
      final key = _isBreak(item) ? 'break-${_startOf(item)}' : _startOf(item);
      groups.putIfAbsent(key, () => []).add(item);
    }
    final keys = groups.keys.toList();
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        AppResponsive.horizontalPadding(context),
        10,
        AppResponsive.horizontalPadding(context),
        96,
      ),
      itemCount: keys.length,
      itemBuilder: (_, i) {
        final group = groups[keys[i]]!;
        if (_isBreak(group.first)) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _breakCard(group.first),
          );
        }
        final first = group.first;
        final status = _statusOf(first);
        if (group.length == 1) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _lessonCard(first, status),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PremiumCard(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: context.premium.softGreen,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color: AppColors.goldMain.withValues(alpha: 0.45)),
                      ),
                      child: Text(
                        'Jam ke-${(first['periods'] is List && (first['periods'] as List).isNotEmpty) ? ((first['periods'] as List).length > 1 ? '${(first['periods'] as List).first}-${(first['periods'] as List).last}' : '${(first['periods'] as List).first}') : (first['jam_ke'] ?? '-')}',
                        style: TextStyle(
                          fontSize: 10.3,
                          fontWeight: FontWeight.w900,
                          color: context.premium.iconFg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        '${_startOf(first)} - ${_endOf(first)} WIB',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.3,
                          fontWeight: FontWeight.w800,
                          color: context.premium.muted,
                        ),
                      ),
                    ),
                    _statusPill(status),
                  ],
                ),
                const SizedBox(height: 8),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = 0; c < group.length; c++) ...[
                        if (c > 0) const SizedBox(width: 7),
                        Expanded(child: _classMiniCard(group[c], c)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Nama mapel panjang dipendekkan agar kartu ringkas
  /// (keputusan Sandi 2026-12-21).
  String _shortMapel(String v) {
    const map = {
      'Pendidikan Pancasila dan Kewarganegaraan (PKN)': 'PPKn',
      'Pendidikan Pancasila dan Kewarganegaraan': 'PPKn',
      'Produk Kreatif dan Kewirausahaan (PKK)': 'PKK',
      'Produk Kreatif dan Kewirausahaan': 'PKK',
      'Perencanaan dan Pengalamatan Jaringan (PPJ)': 'PPJ',
      'Teknologi Jaringan Kabel dan Nirkabel (TJKN)': 'TJKN',
      'Administrasi Infrastruktur Jaringan (AIJ)': 'AIJ',
      'Pendidikan Agama Islam dan Budi Pekerti': 'PAI',
      'Bahasa Indonesia': 'B. Indonesia',
      'Bahasa Inggris': 'B. Inggris',
      'Informatika': 'Informatika',
    };
    if (map.containsKey(v)) return map[v]!;
    final m = RegExp(r'\(([A-Z]{2,6})\)\s*$').firstMatch(v);
    if (m != null && v.length > 22) return m.group(1)!;
    return v;
  }

  Widget _classMiniCard(Map<String, dynamic> item, int index) {
    final mine = _isMine(item);
    final kelas = (item['nama_kelas'] ?? item['class_name'] ?? '').toString();
    final mapel = _shortMapel(
        (item['nama_mapel'] ?? item['subject_name'] ?? 'Mata Pelajaran')
            .toString());
    final guru = (item['nama_guru'] ?? item['teacher_name'] ?? '').toString();
    final kodeGuru =
        (item['kode_guru'] ?? item['teacher_code'] ?? '').toString().trim();
    final pal = context.premium;
    const accents = [
      AppColors.emeraldMain,
      AppColors.goldDark,
      Color(0xFF0284C7),
    ];
    final accent = mine ? AppColors.goldDark : accents[index % accents.length];
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: pal.dark ? 0.26 : 0.13),
            pal.surfaceAlt,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: mine
              ? AppColors.goldMain
              : accent.withValues(alpha: pal.dark ? 0.55 : 0.35),
          width: mine ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 3.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [accent, AppColors.goldMain.withValues(alpha: 0.7)]),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            kelas.isEmpty ? '-' : kelas,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w900,
              color: pal.dark ? Color.lerp(accent, Colors.white, 0.4) : accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            mapel,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.8,
              fontWeight: FontWeight.w900,
              color: pal.onSurface,
              height: 1.25,
            ),
          ),
          const Spacer(),
          if (kodeGuru.isNotEmpty)
            Text(
              'KG $kodeGuru',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.3,
                fontWeight: FontWeight.w900,
                color:
                    pal.dark ? Color.lerp(accent, Colors.white, 0.4) : accent,
              ),
            ),
          if (mine)
            Text(
              'Jadwal Anda',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.3,
                fontWeight: FontWeight.w900,
                color: pal.dark ? AppColors.goldLight : AppColors.goldDark,
              ),
            )
          else if (guru.isNotEmpty)
            Text(
              guru,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.3,
                color: pal.muted,
                height: 1.25,
              ),
            ),
        ],
      ),
    );
  }

  Widget _statusPill(_StatusFilter status) {
    final pal = context.premium;
    final (label, fg, icon) = switch (status) {
      _StatusFilter.berlangsung => (
          'Berlangsung',
          AppColors.emeraldMain,
          Icons.play_circle_fill_rounded
        ),
      _StatusFilter.akanDatang => (
          'Akan Datang',
          AppColors.goldDark,
          Icons.schedule_rounded
        ),
      _StatusFilter.selesai => (
          'Selesai',
          pal.muted,
          Icons.check_circle_rounded
        ),
      _StatusFilter.semua => ('', pal.muted, Icons.circle),
    };
    final bg = fg.withValues(alpha: pal.dark ? 0.24 : 0.12);
    final fgTeks = pal.dark ? Color.lerp(fg, Colors.white, 0.35) : fg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == _StatusFilter.berlangsung)
            const _LiveDot()
          else
            Icon(icon, size: 13, color: fgTeks),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w900,
              color: fgTeks,
            ),
          ),
        ],
      ),
    );
  }

  Widget _lessonCard(Map<String, dynamic> item, _StatusFilter status) {
    final periods = item['periods'];
    final jamKe = (item['jam_ke'] ??
            (periods is List && periods.isNotEmpty
                ? (periods.length > 1
                    ? '${periods.first}-${periods.last}'
                    : periods.first)
                : '-'))
        .toString();
    final mapel =
        (item['nama_mapel'] ?? item['subject_name'] ?? 'Mata Pelajaran')
            .toString();
    final guru = (item['nama_guru'] ?? item['teacher_name'] ?? '').toString();
    final kelas = (item['nama_kelas'] ?? item['class_name'] ?? '').toString();
    final active = status == _StatusFilter.berlangsung;
    final mine = _isMine(item);
    final pal = context.premium;
    return PremiumCard(
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              gradient: active
                  ? const LinearGradient(
                      colors: [AppColors.goldLight, AppColors.goldMain])
                  : null,
              color: active ? null : pal.softGreen,
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: AppColors.goldMain.withValues(alpha: 0.45)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'JAM KE',
                  style: TextStyle(
                    fontSize: 7.8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.4,
                    color: active ? AppColors.emeraldDark : pal.iconFg,
                  ),
                ),
                Text(
                  jamKe,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: active ? AppColors.emeraldDark : pal.onSurface,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        mapel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.3,
                          fontWeight: FontWeight.w900,
                          color: pal.onSurface,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    if (mine) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [
                            AppColors.goldLight,
                            AppColors.goldMain,
                          ]),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Jadwal Anda',
                          style: TextStyle(
                            fontSize: 9.8,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    _statusPill(status),
                  ],
                ),
                if (guru.isNotEmpty || kelas.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(Icons.person_rounded, size: 14, color: pal.iconFg),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          [
                            if (kelas.isNotEmpty) kelas,
                            if (guru.isNotEmpty) guru,
                          ].join('  •  '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: pal.muted,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(Icons.access_time_rounded,
                        size: 14,
                        color: pal.dark
                            ? AppColors.goldLight
                            : AppColors.goldDark),
                    const SizedBox(width: 4),
                    Text(
                      '${_startOf(item)} - ${_endOf(item)} WIB',
                      style: TextStyle(
                        fontSize: 10.3,
                        fontWeight: FontWeight.w800,
                        color: pal.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakCard(Map<String, dynamic> item) {
    final start = _parseTime(_startOf(item));
    final end = _parseTime(_endOf(item));
    final mins =
        (start != null && end != null) ? end.difference(start).inMinutes : null;
    final pal = context.premium;
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          AppColors.goldMain.withValues(alpha: pal.dark ? 0.28 : 0.20),
          pal.softGold,
        ]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.65)),
      ),
      child: Row(
        children: [
          const PremiumSoftIcon(
              icon: Icons.coffee_rounded, size: 40, color: AppColors.goldDark),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ISTIRAHAT',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                    color: pal.dark ? AppColors.goldLight : AppColors.goldDark,
                  ),
                ),
                Text(
                  '${_startOf(item)} - ${_endOf(item)} WIB'
                  '${mins != null && mins > 0 ? '  •  $mins menit' : ''}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: pal.muted,
                  ),
                ),
              ],
            ),
          ),
          _statusPill(_statusOf(item)),
        ],
      ),
    );
  }
}

/// Ornamen header jadwal: garis lengkung emas + titik emas halus.
class _ScheduleOrnamentPainter extends CustomPainter {
  const _ScheduleOrnamentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.goldLight.withValues(alpha: 0.35);
    for (var i = 0; i < 3; i++) {
      final path = Path()
        ..moveTo(size.width * 0.45, -10 + i * 14.0)
        ..quadraticBezierTo(
            size.width * 0.78, 18 + i * 14.0, size.width + 10, -6 + i * 14.0);
      canvas.drawPath(path, line);
    }
    final dot = Paint()..color = AppColors.goldLight.withValues(alpha: 0.5);
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 5; c++) {
        canvas.drawCircle(
            Offset(size.width - 26 - c * 16.0, 16 + r * 16.0), 1.6, dot);
      }
    }
    final diamond = Paint()..color = AppColors.goldMain.withValues(alpha: 0.55);
    canvas.save();
    canvas.translate(20, size.height - 18);
    canvas.rotate(0.785398);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(-4, -4, 8, 8), const Radius.circular(1.5)),
      diamond,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Titik LIVE berdenyut untuk pelajaran yang sedang berlangsung.
/// Tenang, bukan gerak ramai; berhenti bila kurangi-animasi HP aktif.
class _LiveDot extends StatefulWidget {
  const _LiveDot();

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Container(
          width: 13,
          height: 13,
          alignment: Alignment.center,
          child: Container(
            width: 7 + t * 3,
            height: 7 + t * 3,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.emeraldMain.withValues(alpha: 0.55 + t * 0.45),
              boxShadow: [
                BoxShadow(
                  color:
                      AppColors.emeraldLight.withValues(alpha: 0.35 + t * 0.4),
                  blurRadius: 4 + t * 6,
                  spreadRadius: t * 2,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
