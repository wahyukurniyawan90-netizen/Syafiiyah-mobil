import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Laporan Pembelajaran siswa dari data asli API:
/// kehadiran (/attendance), nilai (/grades), tugas, materi, ujian.
/// Data kosong ditampilkan jujur, tidak ada data palsu.
class LearningReportScreen extends StatefulWidget {
  const LearningReportScreen({super.key});

  @override
  State<LearningReportScreen> createState() => _LearningReportScreenState();
}

class _LearningReportScreenState extends State<LearningReportScreen> {
  bool _loading = true;
  String? _error;
  List<String> _failedParts = [];
  dynamic _attendance;
  List<dynamic> _grades = [];
  List<dynamic> _tasks = [];
  List<dynamic> _materials = [];
  List<dynamic> _exams = [];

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
    final failed = <String>[];
    Future<T> safe<T>(String name, Future<T> f, T fb) async {
      try {
        return await f;
      } catch (_) {
        failed.add(name);
        return fb;
      }
    }

    try {
      final results = await Future.wait<dynamic>([
        safe('kehadiran', ApiClient.instance.getAttendance(), _attendance),
        safe('nilai', ApiClient.instance.getGrades(), _grades),
        safe('tugas', ApiClient.instance.getTasks(), _tasks),
        safe('materi', ApiClient.instance.getMaterials(), _materials),
        safe('ujian', ApiClient.instance.getExams(), _exams),
      ]);
      if (!mounted) return;
      setState(() {
        _attendance = results[0];
        _grades = results[1] as List<dynamic>;
        _tasks = results[2] as List<dynamic>;
        _materials = results[3] as List<dynamic>;
        _exams = results[4] as List<dynamic>;
        _failedParts = failed;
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

  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

  List<dynamic> _attendanceItems() {
    final data = _attendance;
    if (data is List) return data;
    if (data is Map) {
      for (final key in ['items', 'records', 'logs', 'data']) {
        if (data[key] is List) return data[key] as List<dynamic>;
      }
    }
    return [];
  }

  String _statusOf(Map<String, dynamic> item) =>
      (item['status'] ?? item['keterangan'] ?? item['status_kehadiran'] ?? '')
          .toString()
          .toLowerCase();

  Map<String, int> _attendanceCounts() {
    final counts = {'Hadir': 0, 'Izin': 0, 'Sakit': 0, 'Alpa': 0};
    for (final raw in _attendanceItems()) {
      final s = _statusOf(_asMap(raw));
      if (s.contains('hadir') || s == 'h' || s.contains('present')) {
        counts['Hadir'] = counts['Hadir']! + 1;
      } else if (s.contains('izin') || s == 'i') {
        counts['Izin'] = counts['Izin']! + 1;
      } else if (s.contains('sakit') || s == 's') {
        counts['Sakit'] = counts['Sakit']! + 1;
      } else if (s.contains('alpa') || s.contains('alpha') || s == 'a') {
        counts['Alpa'] = counts['Alpa']! + 1;
      }
    }
    // Bentuk ringkasan {hadir:.., izin:..} bila bukan daftar catatan.
    if (counts.values.every((v) => v == 0) && _attendance is Map) {
      final m = _asMap(_attendance);
      final src = m['summary'] is Map ? _asMap(m['summary']) : m;
      int read(List<String> keys) {
        for (final k in keys) {
          final v = src[k];
          if (v is num) return v.toInt();
          final parsed = int.tryParse((v ?? '').toString());
          if (parsed != null) return parsed;
        }
        return 0;
      }

      counts['Hadir'] = read(['hadir', 'present', 'jumlah_hadir']);
      counts['Izin'] = read(['izin', 'permit', 'jumlah_izin']);
      counts['Sakit'] = read(['sakit', 'sick', 'jumlah_sakit']);
      counts['Alpa'] = read(['alpa', 'alpha', 'absent', 'jumlah_alpa']);
    }
    return counts;
  }

  /// Kehadiran hadir per bulan dari tanggal catatan (bila tanggal ada).
  Map<String, int> _presentPerMonth() {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final perMonth = <String, int>{};
    final order = <int>[];
    for (final raw in _attendanceItems()) {
      final item = _asMap(raw);
      final s = _statusOf(item);
      if (!(s.contains('hadir') || s == 'h' || s.contains('present'))) {
        continue;
      }
      DateTime? date;
      for (final k in ['tanggal', 'date', 'created_at', 'waktu', 'tgl']) {
        date = DateTime.tryParse(
            (item[k] ?? '').toString().replaceFirst(' ', 'T'));
        if (date != null) break;
      }
      if (date == null) continue;
      final key = '${months[date.month - 1]} ${date.year % 100}';
      final sortKey = date.year * 12 + date.month;
      if (!perMonth.containsKey(key)) order.add(sortKey);
      perMonth[key] = (perMonth[key] ?? 0) + 1;
    }
    order.sort();
    final sorted = <String, int>{};
    for (final sortKey in order) {
      final month = (sortKey - 1) % 12;
      final year = (sortKey - month - 1) ~/ 12;
      final key = '${months[month]} ${year % 100}';
      if (perMonth.containsKey(key)) sorted[key] = perMonth[key]!;
    }
    return sorted;
  }

  List<(String, double)> _gradeBars() {
    final bars = <(String, double)>[];
    for (final raw in _grades) {
      final item = _asMap(raw);
      final v = gradeValueOf(item);
      final parsed =
          v is num ? v.toDouble() : double.tryParse((v ?? '').toString());
      if (parsed == null || parsed < 0 || parsed > 100) continue;
      final label = cleanField(item,
          ['nama_mapel', 'mapel', 'subject_name', 'mata_pelajaran'], 'Mapel');
      bars.add((label, parsed));
    }
    return bars;
  }

  @override
  Widget build(BuildContext context) {
    final counts = _attendanceCounts();
    final total = counts.values.fold<int>(0, (a, b) => a + b);
    final pct = total == 0 ? 0 : (counts['Hadir']! * 100 / total).round();
    final perMonth = _presentPerMonth();
    final gradeBars = _gradeBars();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var upcomingExams = 0;
    for (final raw in _exams) {
      final item = _asMap(raw);
      for (final k in ['tanggal', 'start_at', 'tgl_mulai', 'jadwal']) {
        final d = DateTime.tryParse(
            (item[k] ?? '').toString().replaceFirst(' ', 'T'));
        if (d != null) {
          if (!DateTime(d.year, d.month, d.day).isBefore(today)) {
            upcomingExams++;
          }
          break;
        }
      }
    }

    return Scaffold(
      appBar: premiumAppBar(title: 'Laporan Pembelajaran'),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context, bottom: 24),
            children: [
              if (_loading)
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(
                        color: AppColors.emeraldMain),
                    const SizedBox(height: 10),
                    Text('Memuat laporan pembelajaran…',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            fontWeight: FontWeight.w800,
                            color: context.premium.onSurface)),
                    const SizedBox(height: 3),
                    Text('Kehadiran, nilai, tugas, materi, dan ujian.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            color: context.premium.muted)),
                  ]),
                )
              else if (_error != null)
                PremiumEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Gagal memuat laporan',
                  message: '$_error',
                  color: const Color(0xFFDC2626),
                  actionLabel: 'Muat Ulang',
                  actionIcon: Icons.refresh_rounded,
                  onAction: _load,
                )
              else ...[
                if (_failedParts.isNotEmpty) ...[
                  _card(
                    child: Text(
                      'Bagian ${_failedParts.join(', ')} gagal dimuat, kosong di bagian itu belum tentu data asli. Tarik ke bawah untuk coba lagi.',
                      style: TextStyle(
                          fontSize: AppSizes.fontCaption,
                          color: context.isDark
                              ? AppColors.goldLight
                              : const Color(0xFF9A3412)),
                    ),
                  ),
                  const SizedBox(height: 9),
                ],
                // Ringkasan cepat
                Row(
                  children: [
                    _summaryChip('Tugas', '${_tasks.length}'),
                    const SizedBox(width: 8),
                    _summaryChip('Materi', '${_materials.length}'),
                    const SizedBox(width: 8),
                    _summaryChip('Ujian mendatang', '$upcomingExams'),
                  ],
                ),
                const SizedBox(height: 9),
                // Grafik kehadiran per status
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _title(Icons.fact_check_rounded, 'Kehadiran',
                          total == 0 ? '' : '$pct% hadir dari $total catatan'),
                      const SizedBox(height: 8),
                      if (total == 0)
                        _emptyText('Belum ada catatan kehadiran dari server.')
                      else ...[
                        _bar(
                            'Hadir',
                            counts['Hadir']!.toDouble(),
                            total.toDouble(),
                            AppColors.emeraldMain,
                            '${counts['Hadir']}'),
                        _bar(
                            'Izin',
                            counts['Izin']!.toDouble(),
                            total.toDouble(),
                            AppColors.goldMain,
                            '${counts['Izin']}'),
                        _bar(
                            'Sakit',
                            counts['Sakit']!.toDouble(),
                            total.toDouble(),
                            const Color(0xFF2563EB),
                            '${counts['Sakit']}'),
                        _bar(
                            'Alpa',
                            counts['Alpa']!.toDouble(),
                            total.toDouble(),
                            const Color(0xFFDC2626),
                            '${counts['Alpa']}'),
                      ],
                      if (perMonth.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          'Hadir per bulan',
                          style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            fontWeight: FontWeight.w900,
                            color: context.premium.iconFg,
                          ),
                        ),
                        const SizedBox(height: 7),
                        for (final e in perMonth.entries)
                          _bar(
                            e.key,
                            e.value.toDouble(),
                            perMonth.values
                                .reduce((a, b) => a > b ? a : b)
                                .toDouble(),
                            AppColors.emeraldLight,
                            '${e.value}',
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 9),
                // Grafik nilai per mata pelajaran
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _title(
                          Icons.stars_rounded,
                          'Nilai per Mata Pelajaran',
                          gradeBars.isEmpty
                              ? ''
                              : 'rata-rata ${(gradeBars.map((b) => b.$2).reduce((a, b) => a + b) / gradeBars.length).toStringAsFixed(1).replaceAll('.', ',')}'),
                      const SizedBox(height: 8),
                      if (gradeBars.isEmpty)
                        _emptyText(
                            'Belum ada nilai. Grafik muncul setelah nilai masuk dari guru.')
                      else
                        for (final b in gradeBars)
                          _bar(b.$1, b.$2, 100, AppColors.goldMain,
                              b.$2.toStringAsFixed(b.$2 % 1 == 0 ? 0 : 1)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      )),
    );
  }

  Widget _summaryChip(String label, String value) {
    return Expanded(
      child: PremiumKpiTile(
        icon: label == 'Tugas'
            ? Icons.assignment_rounded
            : label == 'Materi'
                ? Icons.menu_book_rounded
                : Icons.event_rounded,
        value: value,
        label: label,
        color:
            label == 'Materi' ? AppColors.goldDark : AppColors.emeraldMain,
      ),
    );
  }

  Widget _card({required Widget child}) =>
      PremiumCard(padding: const EdgeInsets.all(13), child: child);

  Widget _title(IconData icon, String text, String sub) {
    return Row(
      children: [
        PremiumSoftIcon(icon: icon, size: 32),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: AppSizes.fontBody,
              fontWeight: FontWeight.w900,
              color: context.premium.onSurface,
            ),
          ),
        ),
        if (sub.isNotEmpty)
          Text(
            sub,
            style: TextStyle(
              fontSize: AppSizes.fontSmall,
              fontWeight: FontWeight.w800,
              color: context.isDark
                  ? AppColors.goldLight
                  : AppColors.goldDark,
            ),
          ),
      ],
    );
  }

  Widget _emptyText(String text) => PremiumEmptyState(
        icon: Icons.hourglass_empty_rounded,
        title: text,
        color: AppColors.goldDark,
      );

  /// Batang grafik sederhana: label | batang | angka.
  Widget _bar(
      String label, double value, double max, Color color, String valueLabel) {
    final fraction = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: AppSizes.fontCaption,
                fontWeight: FontWeight.w700,
                color: context.premium.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 14,
              decoration: BoxDecoration(
                color: context.premium.softGreen,
                borderRadius: BorderRadius.circular(8),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: fraction == 0 ? 0.02 : fraction,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withValues(alpha: 0.75), color],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 34,
            child: Text(
              valueLabel,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: AppSizes.fontCaption,
                fontWeight: FontWeight.w900,
                color: context.premium.iconFg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
