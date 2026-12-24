import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../widgets/offline_banner.dart';
import '../widgets/premium_motion.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, this.nowProvider, this.initialItems});

  /// Hanya untuk tes: jam palsu yang bisa digeser melewati tengah malam.
  final DateTime Function()? nowProvider;

  /// Hanya untuk tes/pratinjau: item seminggu tanpa memanggil server.
  final List<Map<String, dynamic>>? initialItems;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

enum _StatusFilter { semua, berlangsung, akanDatang, selesai }

class _ScheduleScreenState extends State<ScheduleScreen>
    with WidgetsBindingObserver {
  static const _days = [
    {'id': 1, 'label': 'Senin'},
    {'id': 2, 'label': 'Selasa'},
    {'id': 3, 'label': 'Rabu'},
    {'id': 4, 'label': 'Kamis'},
    {'id': 5, 'label': 'Jumat'},
    {'id': 6, 'label': 'Sabtu'},
    {'id': 7, 'label': 'Minggu'},
  ];

  late int _selectedDayId;
  late DateTime _knownDate;
  Timer? _clockTimer;

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();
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
    final now = _now();
    _selectedDayId = now.weekday;
    _knownDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addObserver(this);
    // Halaman ini tetap hidup di IndexedStack menu bawah. Tanpa ini,
    // aplikasi yang dibuka kemarin tetap menampilkan hari kemarin
    // (semua status Selesai) sesudah tengah malam / pagi berikutnya.
    _clockTimer = Timer.periodic(
        const Duration(seconds: 30), (_) => _syncToday());
    if (widget.initialItems != null) {
      _weekItems = widget.initialItems!;
      _loading = false;
    } else {
      _load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _syncToday(reload: true);
  }

  /// Pindah ke hari ini bila tanggal berubah; status jam ikut segar.
  void _syncToday({bool reload = false}) {
    if (!mounted) return;
    final now = _now();
    final today = DateTime(now.year, now.month, now.day);
    final dayChanged = today != _knownDate;
    setState(() {
      if (dayChanged) {
        _knownDate = today;
        _selectedDayId = now.weekday;
        _filter = _StatusFilter.semua;
      }
    });
    if ((dayChanged || reload) && widget.initialItems == null) _load();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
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
                _now().weekday,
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
      raw['is_break'] == true ||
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

  DateTime _dateForDay(int dayId) {
    final now = _now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));
    return monday.add(Duration(days: dayId - 1));
  }

  DateTime get _selectedDate => _dateForDay(_selectedDayId);

  /// Status item terhadap sekarang (hari lain: lewat = selesai,
  /// mendatang = akan datang).
  _StatusFilter _statusOf(Map raw) {
    final today = _now();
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
    final now = _now();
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

  int _countStatus(_StatusFilter f) =>
      _dayItems.where((i) => !_isBreak(i) && _statusOf(i) == f).length;

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    final lessonCount = _dayItems.where((i) => !_isBreak(i)).length;
    return Scaffold(
      body: Column(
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
                            padding: const EdgeInsets.all(24),
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 10),
                              Center(
                                child: ElevatedButton(
                                    onPressed: _load,
                                    child: const Text('Coba Lagi')),
                              ),
                            ],
                          )
                        : items.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.all(32),
                                children: [
                                  const SizedBox(height: 36),
                                  const Icon(Icons.event_available_rounded,
                                      size: 50, color: AppColors.textMuted),
                                  const SizedBox(height: 10),
                                  Text(
                                    _query.isNotEmpty ||
                                            _filter != _StatusFilter.semua
                                        ? 'Tidak ada jadwal yang cocok dengan pencarian/filter.'
                                        : _isTeacher
                                            ? 'Tidak ada jadwal mengajar pada hari ini.'
                                            : 'Tidak ada jadwal KBM pada hari ini.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12.5),
                                  ),
                                ],
                              )
                            : _groupedSchedule(items),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(int lessonCount) {
    final dateStr =
        DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate);
    final isToday = _selectedDayId == _now().weekday;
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
                      _summaryItem(
                          Icons.menu_book_rounded, '$lessonCount', 'Pelajaran'),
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
        : int.tryParse('${d['id'] ?? ''}') ?? _now().weekday;
    final active = id == _selectedDayId;
    return Semantics(
      button: true,
      selected: active,
      label: 'Hari ${d['label']}',
      child: InkWell(
        onTap: () => setState(() => _selectedDayId = id),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                d['label'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: active ? AppColors.emeraldDark : Colors.white,
                ),
              ),
              const SizedBox(height: 1),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_dateForDay(id).day}',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: active
                          ? AppColors.emeraldDark.withValues(alpha: 0.75)
                          : Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                  if (id == _now().weekday) ...[
                    const SizedBox(width: 3),
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.emeraldDeep
                            : AppColors.goldLight,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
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
              style: const TextStyle(fontSize: 12.5),
              decoration: InputDecoration(
                hintText: 'Cari mapel, guru, atau kelas...',
                hintStyle:
                    const TextStyle(fontSize: 12, color: AppColors.textMuted),
                prefixIcon: const Icon(Icons.search_rounded,
                    size: 20, color: AppColors.emeraldMain),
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
                filled: true,
                fillColor: Colors.white,
                isDense: true,
                contentPadding: AppSizes.inputPadding,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      const BorderSide(color: AppColors.goldMain, width: 1.4),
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
    final active = _filter == f;
    final count = f == _StatusFilter.semua
        ? _dayItems.where((i) => !_isBreak(i)).length
        : _countStatus(f);
    return InkWell(
      onTap: () => setState(() => _filter = f),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.emeraldDeep : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: active ? AppColors.goldMain : AppColors.borderLight,
          ),
        ),
        child: Text(
          '$label ($count)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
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
            padding: const EdgeInsets.only(bottom: 6),
            child: _breakCard(group.first),
          );
        }
        final first = group.first;
        final status = _statusOf(first);
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Container(
            padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: status == _StatusFilter.berlangsung
                    ? AppColors.goldMain
                    : AppColors.borderLight,
                width: status == _StatusFilter.berlangsung ? 1.4 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.emeraldDark.withValues(alpha: 0.05),
                  blurRadius: 9,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Jam ke-${(first['periods'] is List && (first['periods'] as List).isNotEmpty) ? ((first['periods'] as List).length > 1 ? '${(first['periods'] as List).first}-${(first['periods'] as List).last}' : '${(first['periods'] as List).first}') : (first['jam_ke'] ?? '-')}',
                        style: const TextStyle(
                          fontSize: 10.3,
                          fontWeight: FontWeight.w900,
                          color: AppColors.emeraldDeep,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      '${_startOf(first)} - ${_endOf(first)} WIB',
                      style: const TextStyle(
                        fontSize: 10.3,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldMain,
                      ),
                    ),
                    const Spacer(),
                    _statusPill(status),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var c = 0; c < group.length; c++) ...[
                      if (c > 0) const SizedBox(width: 7),
                      Expanded(child: _classMiniCard(group[c])),
                    ],
                  ],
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

  Widget _classMiniCard(Map<String, dynamic> item) {
    final mine = _isMine(item);
    final kelas = (item['nama_kelas'] ?? item['class_name'] ?? '').toString();
    final mapel = _shortMapel(
        (item['nama_mapel'] ?? item['subject_name'] ?? 'Mata Pelajaran')
            .toString());
    final guru = (item['nama_guru'] ?? item['teacher_name'] ?? '').toString();
    final kodeGuru =
        (item['kode_guru'] ?? item['teacher_code'] ?? '').toString().trim();
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
      decoration: BoxDecoration(
        gradient: mine
            ? const LinearGradient(
                colors: [Color(0xFFFFF3C4), AppColors.goldSoft])
            : null,
        color: mine ? null : AppColors.emeraldSoft.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: mine ? AppColors.goldMain : AppColors.borderLight,
          width: mine ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kelas.isEmpty ? '-' : kelas,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: mine ? AppColors.goldDark : AppColors.emeraldMain,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            mapel,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.8,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              height: 1.25,
            ),
          ),
          if (kodeGuru.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              'KG $kodeGuru',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.3,
                fontWeight: FontWeight.w900,
                color: mine ? AppColors.goldDark : AppColors.emeraldMain,
              ),
            ),
          ],
          if (mine) ...[
            const SizedBox(height: 2),
            const Text(
              'Jadwal Anda',
              style: TextStyle(
                fontSize: 9.3,
                fontWeight: FontWeight.w900,
                color: AppColors.goldDark,
              ),
            ),
          ] else if (guru.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              guru,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 9.3,
                color: AppColors.textSecondary,
                height: 1.25,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _timelineRow(Map<String, dynamic> item, bool isLast) {
    final status = _statusOf(item);
    final isBreak = _isBreak(item);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 46,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const SizedBox(height: 10),
                Text(
                  _startOf(item),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.emeraldDeep,
                    height: 1.1,
                  ),
                ),
                Text(
                  _endOf(item),
                  style: const TextStyle(
                    fontSize: 9.8,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: isBreak
                      ? AppColors.goldMain
                      : status == _StatusFilter.berlangsung
                          ? AppColors.emeraldLight
                          : status == _StatusFilter.selesai
                              ? AppColors.textMuted
                              : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isBreak ? AppColors.goldDark : AppColors.emeraldMain,
                    width: 2,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.goldMain.withValues(alpha: 0.65),
                          AppColors.emeraldLight.withValues(alpha: 0.35),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
              child: isBreak ? _breakCard(item) : _lessonCard(item, status),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill(_StatusFilter status) {
    final (label, bg, fg, icon) = switch (status) {
      _StatusFilter.berlangsung => (
          'Berlangsung',
          AppColors.emeraldSoft,
          AppColors.emeraldDeep,
          Icons.play_circle_fill_rounded
        ),
      _StatusFilter.akanDatang => (
          'Akan Datang',
          AppColors.goldSoft,
          AppColors.goldDark,
          Icons.schedule_rounded
        ),
      _StatusFilter.selesai => (
          'Selesai',
          const Color(0xFFF1F5F9),
          AppColors.textSecondary,
          Icons.check_circle_rounded
        ),
      _StatusFilter.semua => ('', Colors.white, Colors.white, Icons.circle),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status == _StatusFilter.berlangsung)
            const _LiveDot()
          else
            Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w900,
              color: fg,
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
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
      decoration: BoxDecoration(
        gradient: mine
            ? const LinearGradient(colors: [
                Color(0xFFFFF3C4),
                AppColors.goldSoft,
              ])
            : null,
        color: mine ? null : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: mine || active ? AppColors.goldMain : AppColors.borderLight,
          width: mine || active ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color:
                AppColors.emeraldDark.withValues(alpha: active ? 0.10 : 0.05),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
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
              color: active ? null : AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(13),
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
                    color:
                        active ? AppColors.emeraldDark : AppColors.emeraldMain,
                  ),
                ),
                Text(
                  jamKe,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color:
                        active ? AppColors.emeraldDark : AppColors.emeraldDeep,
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
                        style: const TextStyle(
                          fontSize: 12.3,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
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
                      const Icon(Icons.person_rounded,
                          size: 14, color: AppColors.emeraldMain),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          [
                            if (kelas.isNotEmpty) kelas,
                            if (guru.isNotEmpty) guru,
                          ].join('  •  '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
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
                    const Icon(Icons.access_time_rounded,
                        size: 14, color: AppColors.goldDark),
                    const SizedBox(width: 4),
                    Text(
                      '${_startOf(item)} - ${_endOf(item)} WIB',
                      style: const TextStyle(
                        fontSize: 10.3,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldMain,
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3C4), AppColors.goldSoft],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldMain),
        boxShadow: [
          BoxShadow(
            color: AppColors.goldMain.withValues(alpha: 0.22),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [AppColors.goldLight, AppColors.goldMain]),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.coffee_rounded,
                size: 21, color: AppColors.emeraldDark),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ISTIRAHAT',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                    color: AppColors.goldDark,
                  ),
                ),
                Text(
                  '${_startOf(item)} - ${_endOf(item)} WIB'
                  '${mins != null && mins > 0 ? '  •  $mins menit' : ''}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textSecondary,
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
