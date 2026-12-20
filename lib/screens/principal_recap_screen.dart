import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/smart_warnings.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Data pratinjau/golden Rekap Kepala Sekolah. Bila diisi, layar
/// tidak memanggil API sama sekali.
class PrincipalRecapPreviewData {
  const PrincipalRecapPreviewData({
    this.date,
    this.summary = const {},
    this.journals = const [],
    this.attendance,
    this.delegations,
    this.delegationsForbidden = false,
    this.failedSources = const [],
  });

  final DateTime? date;
  final Map<String, dynamic> summary;
  final List<dynamic> journals;
  final dynamic attendance;
  final dynamic delegations;

  /// true = server membalas 403 untuk Titip KBM akun kepsek.
  final bool delegationsForbidden;
  final List<String> failedSources;
}

/// Rekap Kepala Sekolah satu layar (bagian B, 2026-12-20):
/// ringkasan + jurnal guru terisi/belum + kehadiran per kelas +
/// Titip KBM hari ini, semua dari API yang sudah ada
/// (/principal/summary, /principal/journals?date=,
/// /principal/attendance?date=, /teacher/kbm-delegations).
/// Bagian yang gagal/403 tampil jujur, tidak dikarang kosong-aman.
class PrincipalRecapScreen extends StatefulWidget {
  const PrincipalRecapScreen({super.key, this.previewData});

  final PrincipalRecapPreviewData? previewData;

  @override
  State<PrincipalRecapScreen> createState() => _PrincipalRecapScreenState();
}

class _PrincipalRecapScreenState extends State<PrincipalRecapScreen> {
  bool _loading = true;
  Map<String, dynamic> _summary = {};
  List<dynamic> _journals = [];
  dynamic _attendance;
  dynamic _delegations;
  bool _delegationsForbidden = false;
  final Set<String> _failed = {};

  DateTime get _today => widget.previewData?.date ?? DateTime.now();
  String get _todayKey =>
      '${_today.year}-${_today.month.toString().padLeft(2, '0')}-'
      '${_today.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final preview = widget.previewData;
    if (preview != null) {
      setState(() {
        _summary = preview.summary;
        _journals = preview.journals;
        _attendance = preview.attendance;
        _delegations = preview.delegations;
        _delegationsForbidden = preview.delegationsForbidden;
        _failed
          ..clear()
          ..addAll(preview.failedSources);
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    final api = ApiClient.instance;
    final date = _todayKey;
    // Empat sumber dimuat bersama; satu gagal tidak membuang
    // yang berhasil, dan kegagalannya dicatat per bagian.
    Future<(dynamic, Object?)> grab(Future<dynamic> f) async {
      try {
        return (await f, null);
      } catch (e) {
        return (null, e);
      }
    }

    final r = await Future.wait([
      grab(api.getPrincipalSummary(date: date)),
      grab(api.getPrincipalJournals(date: date)),
      grab(api.getPrincipalAttendance(date: date)),
      grab(() async {
        try {
          return await api.getPrincipalKbmDelegations(date: date);
        } catch (_) {
          return api.getKbmDelegations();
        }
      }()),
    ]);
    if (!mounted) return;
    setState(() {
      _failed.clear();
      if (r[0].$2 == null && r[0].$1 is Map) {
        _summary = Map<String, dynamic>.from(r[0].$1 as Map);
      } else {
        _summary = {};
        _failed.add('ringkasan');
      }
      if (r[1].$2 == null && r[1].$1 is List) {
        _journals = r[1].$1 as List<dynamic>;
      } else {
        _journals = [];
        _failed.add('jurnal');
      }
      _attendance = r[2].$1;
      if (r[2].$2 != null) _failed.add('kehadiran kelas');
      _delegations = r[3].$1;
      final kbmError = r[3].$2;
      _delegationsForbidden = kbmError is ApiException &&
          (kbmError.statusCode == 403 || kbmError.statusCode == 404);
      if (kbmError != null && !_delegationsForbidden) {
        _failed.add('titip KBM');
      }
      _loading = false;
    });
  }

  // ---------- Pembantu bentuk data ----------
  Map<String, dynamic> _m(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : {};

  List<Map<String, dynamic>> _rows(dynamic v, List<String> keys) {
    dynamic list = v;
    if (v is Map) {
      list = null;
      for (final k in keys) {
        if (v[k] is List) {
          list = v[k];
          break;
        }
      }
    }
    if (list is! List) return [];
    return list.whereType<Map>().map(_m).toList();
  }

  String _s(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is Map) {
        final n = stripHtmlInline(v['name'] ?? v['nama']);
        if (n.isNotEmpty) return n;
        continue;
      }
      final s = stripHtmlInline(v);
      if (s.isNotEmpty) return s;
    }
    return '';
  }

  int? _n(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is num) return v.round();
      final p = int.tryParse('${v ?? ''}'.trim());
      if (p != null) return p;
    }
    return null;
  }

  String _kpiValue(String key) {
    final v = _summary[key];
    if (v == null || '$v'.trim().isEmpty) return '-';
    return '$v';
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: premiumAppBar(
        title: 'Rekap Kepala Sekolah',
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep))
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AppResponsive.pagePadding(context, bottom: 24),
                  children: [
                    _header(),
                    if (_failed.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _note(
                        'Sebagian data gagal dimuat: '
                        '${_failed.join(', ')}. Bagian itu belum '
                        'tentu kosong; tarik ke bawah untuk mencoba lagi.',
                      ),
                    ],
                    const SizedBox(height: 10),
                    _summaryCard(dark),
                    const SizedBox(height: 10),
                    _journalCard(dark),
                    const SizedBox(height: 10),
                    _attendanceCard(dark),
                    const SizedBox(height: 10),
                    _kbmCard(dark),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [
          AppColors.emeraldDark,
          AppColors.emeraldMain,
        ]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.goldMain, width: 0.8),
      ),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.goldLight, width: 0.7),
          ),
          child: const Icon(Icons.school_rounded,
              color: AppColors.goldLight, size: 23),
        ),
        const SizedBox(width: 11),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Rekap Hari Ini',
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5)),
            Text(formatDateId(_today, withTime: false),
                style: const TextStyle(
                    color: AppColors.goldLight,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5)),
            const Text(
                'Jurnal, kehadiran kelas, dan Titip KBM dalam satu layar.',
                style: TextStyle(color: Colors.white70, fontSize: 11)),
          ]),
        ),
      ]),
    );
  }

  Widget _note(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.goldSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.goldLight),
      ),
      child: Row(children: [
        const Icon(Icons.cloud_off_rounded,
            size: 16, color: AppColors.goldDark),
        const SizedBox(width: 7),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  fontSize: 10.8, color: AppColors.textSecondary)),
        ),
      ]),
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool dark,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [
                  AppColors.emeraldDeep,
                  AppColors.emeraldLight,
                ]),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 13.5)),
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 11,
                            color: dark
                                ? Colors.white70
                                : AppColors.textSecondary)),
                  ]),
            ),
          ]),
          if (children.isNotEmpty) const SizedBox(height: 9),
          ...children,
        ]),
      ),
    );
  }

  Widget _emptyText(String text, bool dark) => Text(text,
      style: TextStyle(
          fontSize: 11.5,
          color: dark ? Colors.white70 : AppColors.textSecondary));

  Widget _summaryCard(bool dark) {
    final attS = _m(_summary['attendance_students']);
    final attT = _m(_summary['attendance_teachers']);
    String attLine(String label, Map<String, dynamic> a) {
      if (a.isEmpty) return '$label: belum termuat dari server.';
      String v(List<String> keys) => '${_n(a, keys) ?? '-'}';
      return '$label: hadir ${v(['hadir', 'present'])} • '
          'izin ${v(['izin', 'permit'])} • sakit ${v(['sakit', 'sick'])} • '
          'alpa ${v(['alpa', 'absent'])} • belum ${v(['belum'])}';
    }

    return _card(
      icon: Icons.dashboard_rounded,
      title: 'Ringkasan Sekolah',
      subtitle: _failed.contains('ringkasan')
          ? 'Ringkasan gagal dimuat, angka bertanda - belum tentu kosong.'
          : 'Angka resmi dari server hari ini.',
      dark: dark,
      children: [
        Row(children: [
          _kpi(_kpiValue('students_total'), 'Siswa', Icons.groups_rounded),
          const SizedBox(width: 7),
          _kpi(_kpiValue('teachers_total'), 'Guru', Icons.badge_rounded),
          const SizedBox(width: 7),
          _kpi(_kpiValue('classes_total'), 'Kelas', Icons.meeting_room_rounded),
          const SizedBox(width: 7),
          _kpi(_kpiValue('permissions_pending'), 'Izin Menunggu',
              Icons.event_busy_rounded),
        ]),
        const SizedBox(height: 9),
        Text(attLine('Kehadiran siswa', attS),
            style:
                const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(attLine('Kehadiran guru', attT),
            style:
                const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(
          'Ujian hari ini ${_kpiValue('exams_today')} • '
          'pengumuman aktif ${_kpiValue('announcements_active')}',
          style: TextStyle(
              fontSize: 11,
              color: dark ? Colors.white70 : AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _kpi(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.emeraldSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.goldLight, width: 0.7),
        ),
        child: Column(children: [
          Icon(icon, size: 17, color: AppColors.emeraldDeep),
          const SizedBox(height: 3),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emeraldDeep)),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary)),
        ]),
      ),
    );
  }

  Widget _journalCard(bool dark) {
    final rows = _journals.whereType<Map>().map(_m).toList();
    var filled = 0;
    var missing = 0;
    var unknown = 0;
    final missingRows = <Map<String, dynamic>>[];
    for (final j in rows) {
      final state = SmartWarnings.journalFilledOf(j);
      if (state == true) {
        filled++;
      } else if (state == false) {
        missing++;
        missingRows.add(j);
      } else {
        unknown++;
      }
    }
    missingRows.sort((a, b) =>
        '${a['start_time'] ?? ''}'.compareTo('${b['start_time'] ?? ''}'));
    final failed = _failed.contains('jurnal');
    return _card(
      icon: Icons.menu_book_rounded,
      title: 'Jurnal Guru Hari Ini',
      subtitle: failed
          ? 'Data jurnal gagal dimuat, belum bisa dipastikan.'
          : rows.isEmpty
              ? 'Tidak ada sesi mengajar terbaca hari ini.'
              : 'Terisi $filled • belum $missing'
                  '${unknown > 0 ? ' • status tidak dikirim server $unknown' : ''}'
                  ' dari ${rows.length} sesi.',
      dark: dark,
      children: [
        if (!failed && rows.isNotEmpty) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: rows.isEmpty ? 0 : filled / rows.length,
              minHeight: 8,
              color: AppColors.goldMain,
              backgroundColor: AppColors.emeraldSoft,
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (failed)
          _emptyText('Tarik ke bawah untuk memuat ulang jurnal.', dark)
        else if (missingRows.isEmpty)
          _emptyText(
              rows.isEmpty
                  ? 'Belum ada data sesi untuk dinilai.'
                  : unknown == rows.length
                      ? 'Server belum mengirim status jurnal sesi hari ini.'
                      : 'Semua jurnal yang statusnya terbaca sudah terisi.',
              dark)
        else ...[
          for (final j in missingRows.take(10))
            _lineRow(
              dark,
              title: [
                _s(j, ['teacher_name', 'teacher', 'name']),
                _s(j, ['subject_name', 'mapel']),
              ].where((e) => e.isNotEmpty).join(' • '),
              subtitle: [
                _s(j, ['class_name', 'kelas']),
                [
                  '${j['start_time'] ?? ''}',
                  '${j['end_time'] ?? ''}',
                ].where((e) => e.isNotEmpty && e != 'null').join('–'),
              ].where((e) => e.isNotEmpty).join(' • '),
              chip: 'Belum diisi',
            ),
          if (missingRows.length > 10)
            _emptyText(
                'Menampilkan 10 pertama dari ${missingRows.length} sesi belum terisi.',
                dark),
        ],
      ],
    );
  }

  Widget _attendanceCard(bool dark) {
    final classes = _rows(_attendance, ['classes', 'items', 'data']);
    final failed = _failed.contains('kehadiran kelas');
    return _card(
      icon: Icons.fact_check_rounded,
      title: 'Kehadiran per Kelas',
      subtitle: failed
          ? 'Data kehadiran kelas gagal dimuat.'
          : classes.isEmpty
              ? 'Data kehadiran per kelas belum terbaca hari ini.'
              : '${classes.length} kelas terbaca dari server.',
      dark: dark,
      children: [
        if (classes.isEmpty)
          _emptyText(
              failed
                  ? 'Tarik ke bawah untuk memuat ulang kehadiran.'
                  : 'Belum ada catatan kehadiran kelas hari ini.',
              dark)
        else
          for (final c in classes) _classRow(c, dark),
      ],
    );
  }

  Widget _classRow(Map<String, dynamic> c, bool dark) {
    final present = _n(c, ['hadir', 'present']);
    final sick = _n(c, ['sakit', 'sick']);
    final permit = _n(c, ['izin', 'permit']);
    final absent = _n(c, ['alpa', 'absent']);
    var total = _n(c, ['total', 'students_total', 'total_roster']);
    if (total == null &&
        [present, sick, permit, absent].any((e) => e != null)) {
      total = (present ?? 0) + (sick ?? 0) + (permit ?? 0) + (absent ?? 0);
    }
    final name = _s(c, ['class_name', 'name', 'kelas']);
    final pct = (present != null && total != null && total > 0)
        ? present / total
        : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(name.isEmpty ? 'Kelas' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 8),
          Text(
            present == null
                ? 'hadir -'
                : 'hadir $present${total != null ? '/$total' : ''}'
                    '${pct != null ? ' (${(pct * 100).toStringAsFixed(0)}%)' : ''}',
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.emeraldMain),
          ),
        ]),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: pct ?? 0,
            minHeight: 7,
            color: AppColors.emeraldMain,
            backgroundColor: AppColors.emeraldSoft,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Sakit ${sick ?? '-'} • izin ${permit ?? '-'} • alpa ${absent ?? '-'}',
          style: TextStyle(
              fontSize: 10.5,
              color: dark ? Colors.white70 : AppColors.textSecondary),
        ),
      ]),
    );
  }

  Widget _kbmCard(bool dark) {
    if (_delegationsForbidden) {
      return _card(
        icon: Icons.forward_to_inbox_rounded,
        title: 'Titip KBM Hari Ini',
        subtitle: 'Menunggu API kepala sekolah dari server.',
        dark: dark,
        children: [
          _emptyText(
              'Server menolak akses Titip KBM untuk akun kepala '
              'sekolah (403), jadi daftarnya belum bisa ditampilkan '
              'di sini. Ini bukan berarti tidak ada Titip KBM hari ini.',
              dark),
        ],
      );
    }
    final rows = _rows(
        _delegations, ['requests', 'items', 'delegations', 'data', 'results']);
    final failed = _failed.contains('titip KBM');
    final todayRows = <Map<String, dynamic>>[];
    var undated = 0;
    for (final d in rows) {
      final date = DateTime.tryParse(
          '${d['date'] ?? d['tanggal'] ?? ''}'.replaceFirst(' ', 'T'));
      if (date == null) {
        undated++;
        todayRows.add(d);
      } else if (date.year == _today.year &&
          date.month == _today.month &&
          date.day == _today.day) {
        todayRows.add(d);
      }
    }
    return _card(
      icon: Icons.forward_to_inbox_rounded,
      title: 'Titip KBM Hari Ini',
      subtitle: failed
          ? 'Data Titip KBM gagal dimuat.'
          : todayRows.isEmpty
              ? 'Tidak ada Titip KBM bertanggal hari ini.'
              : '${todayRows.length} titip terbaca'
                  '${undated > 0 ? ' ($undated tanpa tanggal dari server)' : ''}.',
      dark: dark,
      children: [
        if (todayRows.isEmpty)
          _emptyText(
              failed
                  ? 'Tarik ke bawah untuk memuat ulang Titip KBM.'
                  : 'Belum ada guru menitipkan KBM hari ini.',
              dark)
        else ...[
          for (final d in todayRows.take(10))
            _lineRow(
              dark,
              title: [
                _s(d, ['subject_name', 'nama_mapel', 'subject', 'title']),
                _s(d, ['class_name', 'nama_kelas', 'class']),
              ].where((e) => e.isNotEmpty).join(' • '),
              subtitle: [
                if (_s(d, ['teacher_name', 'from_teacher_name']).isNotEmpty)
                  'dari ${_s(d, ['teacher_name', 'from_teacher_name'])}',
                if (_s(d, [
                  'substitute_teacher_name',
                  'substitute_name',
                  'substitute_teacher',
                ]).isNotEmpty)
                  'ke ${_s(d, [
                        'substitute_teacher_name',
                        'substitute_name',
                        'substitute_teacher',
                      ])}',
                [
                  '${d['start_time'] ?? ''}',
                  '${d['end_time'] ?? ''}',
                ].where((e) => e.isNotEmpty && e != 'null').join('–'),
              ].where((e) => e.isNotEmpty).join(' • '),
              chip: _statusLabel(d['status']),
            ),
          if (todayRows.length > 10)
            _emptyText(
                'Menampilkan 10 pertama dari ${todayRows.length} titip.', dark),
        ],
      ],
    );
  }

  String _statusLabel(dynamic status) {
    switch ('${status ?? ''}'.toLowerCase()) {
      case 'pending':
      case 'menunggu':
      case 'requested':
        return 'Menunggu';
      case 'approved':
      case 'disetujui':
      case 'accepted':
        return 'Disetujui';
      case 'rejected':
      case 'ditolak':
        return 'Ditolak';
      case 'completed':
      case 'done':
      case 'selesai':
        return 'Selesai';
      case 'cancelled':
      case 'canceled':
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        final s = '${status ?? ''}'.trim();
        return s.isEmpty || s == 'null' ? '-' : s;
    }
  }

  Widget _lineRow(
    bool dark, {
    required String title,
    required String subtitle,
    required String chip,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        const Icon(Icons.circle, size: 6, color: AppColors.goldMain),
        const SizedBox(width: 8),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title.isEmpty ? '-' : title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            if (subtitle.isNotEmpty)
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10.5,
                      color: dark ? Colors.white70 : AppColors.textSecondary)),
          ]),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.goldLight, width: 0.7),
            ),
            child: Text(chip,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: AppColors.goldDark)),
          ),
        ),
      ]),
    );
  }
}
