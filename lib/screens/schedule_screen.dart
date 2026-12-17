import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  static const _days = [
    {'id': 1, 'label': 'Senin'},
    {'id': 2, 'label': 'Selasa'},
    {'id': 3, 'label': 'Rabu'},
    {'id': 4, 'label': 'Kamis'},
    {'id': 5, 'label': 'Jumat'},
    {'id': 6, 'label': 'Sabtu'},
  ];

  int _selectedDayId = DateTime.now().weekday.clamp(1, 6);
  bool _loading = true;
  String? _error;
  List<dynamic> _weekItems = [];
  String? _className;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiClient.instance.getSchoolSchedule();
      final studentClass = data['student_class'];
      final rawWeek = data['week_items'];
      final items = <dynamic>[];
      if (rawWeek is List) {
        items.addAll(rawWeek);
      } else if (rawWeek is Map && rawWeek['days'] is List) {
        for (final day in rawWeek['days'] as List) {
          if (day is Map && day['items'] is List) {
            for (final item in day['items'] as List) {
              if (item is Map) {
                items.add({
                  ...Map<String, dynamic>.from(item),
                  'day_id': day['day_id']
                });
              }
            }
          }
        }
      } else if (rawWeek is Map) {
        rawWeek.forEach((_, v) {
          if (v is List) items.addAll(v);
        });
      }
      if (items.isEmpty && data['items'] is List) {
        items.addAll(data['items'] as List);
      }
      if (!mounted) return;
      setState(() {
        _weekItems = items;
        _className = studentClass is Map &&
                (studentClass['nama_kelas'] ?? '').toString().isNotEmpty
            ? studentClass['nama_kelas'].toString()
            : (items.isNotEmpty && items.first is Map
                ? (items.first['class_name'] ?? items.first['nama_kelas'])
                    ?.toString()
                : null);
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

  bool get _isTeacher => ApiClient.instance.currentRole == 'guru';

  String _normName(String v) =>
      v.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9 ]'), '').trim();

  List<dynamic> get _filteredItems {
    final dayItems = _weekItems.where((raw) {
      if (raw is! Map) return false;
      if (raw['is_break'] == true || raw['type'] == 'break') return false;
      final idHari =
          int.tryParse((raw['id_hari'] ?? raw['day_id'] ?? '').toString());
      return idHari == _selectedDayId;
    }).toList();
    if (!_isTeacher) return dayItems;
    // Guru: tampilkan jadwal mengajarnya sendiri, bukan semua kelas.
    final myName =
        _normName((ApiClient.instance.currentUser?['name'] ?? '').toString());
    if (myName.isEmpty) return dayItems;
    final mine = dayItems.where((raw) {
      final guru = _normName(
          ((raw as Map)['nama_guru'] ?? raw['teacher_name'] ?? '').toString());
      return guru.isNotEmpty &&
          (guru == myName || guru.contains(myName) || myName.contains(guru));
    }).toList();
    // Bila nama tidak cocok dengan data mana pun, tampilkan semua
    // daripada halaman kosong membingungkan.
    final anyMineInWeek = _weekItems.any((raw) =>
        raw is Map &&
        _normName((raw['nama_guru'] ?? raw['teacher_name'] ?? '').toString()) ==
            myName);
    return anyMineInWeek ? mine : dayItems;
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredItems;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                _isTeacher ? 'Jadwal Mengajar 1 Minggu' : 'Jadwal KBM 1 Minggu',
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            if (_isTeacher)
              const Text(
                'Jadwal pribadi Anda',
                style: TextStyle(fontSize: 11.3, color: AppColors.goldLight),
              )
            else if (_className != null && _className!.isNotEmpty)
              Text(
                'Kelas $_className',
                style:
                    const TextStyle(fontSize: 11.3, color: AppColors.goldLight),
              ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.emeraldDeep,
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              AppResponsive.horizontalPadding(context),
              4,
              AppResponsive.horizontalPadding(context),
              14,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _days.map((d) {
                  final id = d['id'] as int;
                  final active = id == _selectedDayId;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => setState(() => _selectedDayId = id),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.goldLight
                              : Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: active
                                ? AppColors.goldMain
                                : Colors.white.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (active) ...[
                              const Icon(
                                Icons.check_rounded,
                                size: 16,
                                color: AppColors.emeraldDark,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              d['label'] as String,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: active
                                    ? AppColors.emeraldDark
                                    : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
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
                              const SizedBox(height: 12),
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
                                  SizedBox(height: 48),
                                  Icon(Icons.event_available_rounded,
                                      size: 54, color: AppColors.textMuted),
                                  SizedBox(height: 12),
                                  Text(
                                    _isTeacher
                                        ? 'Tidak ada jadwal mengajar pada hari ini.'
                                        : 'Tidak ada jadwal KBM pada hari ini.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 14),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding: AppResponsive.pagePadding(context),
                                itemCount: items.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  final item = Map<String, dynamic>.from(
                                      items[i] as Map);
                                  final periods = item['periods'];
                                  final jamKe = (item['jam_ke'] ??
                                          (periods is List && periods.isNotEmpty
                                              ? periods.first
                                              : '-'))
                                      .toString();
                                  final mapel = (item['nama_mapel'] ??
                                          item['subject_name'] ??
                                          'Mata Pelajaran')
                                      .toString();
                                  final guru = (item['nama_guru'] ??
                                          item['teacher_name'] ??
                                          '')
                                      .toString();
                                  final kelas = (item['nama_kelas'] ??
                                          item['class_name'] ??
                                          '')
                                      .toString();
                                  final mulai =
                                      item['start_time'] ?? item['jam_mulai'];
                                  final selesai =
                                      item['end_time'] ?? item['jam_selesai'];
                                  final waktu =
                                      (mulai != null && selesai != null)
                                          ? '$mulai - $selesai'
                                          : '';

                                  return Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                          color: AppColors.borderLight),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: AppColors.emeraldSoft,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              const Text(
                                                'JAM',
                                                style: TextStyle(
                                                  fontSize: 8.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.emeraldMain,
                                                ),
                                              ),
                                              Text(
                                                jamKe,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.emeraldDeep,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                mapel,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.textPrimary,
                                                ),
                                              ),
                                              if (guru.isNotEmpty ||
                                                  kelas.isNotEmpty) ...[
                                                const SizedBox(height: 3),
                                                Text(
                                                  [
                                                    if (kelas.isNotEmpty) kelas,
                                                    if (guru.isNotEmpty) guru
                                                  ].join(' • '),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 11.3,
                                                    color:
                                                        AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                              if (waktu.isNotEmpty) ...[
                                                const SizedBox(height: 3),
                                                Text(
                                                  waktu,
                                                  style: const TextStyle(
                                                    fontSize: 10.8,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        AppColors.emeraldMain,
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
