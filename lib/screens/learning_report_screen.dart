import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';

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
        safe('kehadiran', ApiClient.instance.getAttendance(), null),
        safe('nilai', ApiClient.instance.getGrades(), <dynamic>[]),
        safe('tugas', ApiClient.instance.getTasks(), <dynamic>[]),
        safe('materi', ApiClient.instance.getMaterials(), <dynamic>[]),
        safe('ujian', ApiClient.instance.getExams(), <dynamic>[]),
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
      final v = item['akhir'] ?? item['nilai'] ?? item['score'];
      final parsed =
          v is num ? v.toDouble() : double.tryParse((v ?? '').toString());
      if (parsed == null || parsed < 0 || parsed > 100) continue;
      final label = (item['nama_mapel'] ??
              item['mapel'] ??
              item['subject_name'] ??
              item['mata_pelajaran'] ??
              'Mapel')
          .toString();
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
      appBar: AppBar(
        title: const Text(
          'Laporan Pembelajaran',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
      ),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context, bottom: 24),
            children: [
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child:
                        CircularProgressIndicator(color: AppColors.emeraldMain),
                  ),
                )
              else if (_error != null)
                _card(
                  child: Text(
                    'Gagal memuat laporan: $_error',
                    style: const TextStyle(
                        fontSize: 10.8, color: AppColors.textSecondary),
                  ),
                )
              else ...[
                if (_failedParts.isNotEmpty) ...[
                  _card(
                    child: Text(
                      'Bagian ${_failedParts.join(', ')} gagal dimuat, kosong di bagian itu belum tentu data asli. Tarik ke bawah untuk coba lagi.',
                      style: const TextStyle(
                          fontSize: 11, color: Color(0xFF9A3412)),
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
                        const Text(
                          'Hadir per bulan',
                          style: TextStyle(
                            fontSize: 10.8,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDark,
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
      ),
    );
  }

  Widget _summaryChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDeep,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: child,
    );
  }

  Widget _title(IconData icon, String text, String sub) {
    return Row(
      children: [
        Icon(icon, size: 19, color: AppColors.emeraldMain),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: AppColors.emeraldDark,
            ),
          ),
        ),
        if (sub.isNotEmpty)
          Text(
            sub,
            style: const TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w800,
              color: AppColors.goldDark,
            ),
          ),
      ],
    );
  }

  Widget _emptyText(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10.8,
        height: 1.45,
        color: AppColors.textSecondary,
      ),
    );
  }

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
              style: const TextStyle(
                fontSize: 10.3,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 14,
              decoration: BoxDecoration(
                color: AppColors.emeraldSoft,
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
              style: const TextStyle(
                fontSize: 10.3,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
