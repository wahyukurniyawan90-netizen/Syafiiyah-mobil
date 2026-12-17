import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/digital_card_modal.dart';
import 'academic_module_screen.dart';
import 'documents_screen.dart';
import 'learning_report_screen.dart';

part 'student_dashboard.dart';
part 'teacher_dashboard.dart';
part 'admin_dashboard.dart';

class HomeDashboardScreen extends StatefulWidget {
  final VoidCallback onOpenScheduleTab;
  final VoidCallback onOpenNotificationsTab;

  const HomeDashboardScreen({
    super.key,
    required this.onOpenScheduleTab,
    required this.onOpenNotificationsTab,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _dashboard = {};
  List<dynamic> _exams = [];
  List<dynamic> _tasks = [];
  List<dynamic> _materials = [];
  List<dynamic> _todaySchedule = [];
  List<dynamic> _announcements = [];
  List<dynamic> _agenda = [];
  List<dynamic> _grades = [];
  dynamic _attendance;
  List<dynamic> _teacherSessions = [];
  List<dynamic> _teacherTomorrowSessions = [];
  // Live Jadwal 3 kelas: jadwal semua kelas hari ini + besok dari
  // /school-schedule (items berisi TKJ X/XI/XII + istirahat).
  List<dynamic> _liveTodayItems = [];
  List<dynamic> _liveTomorrowItems = [];
  bool _liveLoaded = false;
  bool _tomorrowLoaded = false;
  int _weekJournalFilled = 0;
  int _weekJournalTotal = 0;
  bool _weekJournalLoaded = false;
  Timer? _liveTimer;
  Map<String, dynamic> _teacherDuty = {};
  Map<String, dynamic> _delegations = {};

  String get _role => ApiClient.instance.currentRole;
  Map<String, dynamic> get _user => ApiClient.instance.currentUser ?? {};

  @override
  void initState() {
    super.initState();
    _loadAll();
    // Live jadwal guru: perbarui tampilan tiap 30 detik agar status
    // "sedang berlangsung / berikutnya / sisa waktu" selalu terkini.
    _liveTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _role == 'guru') setState(() {});
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final failed = <String>[];
      Future<List<dynamic>> section(
        String name,
        Future<List<dynamic>> request,
        List<dynamic> previous,
      ) async {
        try {
          return await request;
        } catch (_) {
          failed.add(name);
          return previous;
        }
      }

      final isStudent = _role != 'guru' && _role != 'admin';
      Future<dynamic> sectionDyn(
        String name,
        Future<dynamic> request,
        dynamic previous,
      ) async {
        try {
          return await request;
        } catch (_) {
          failed.add(name);
          return previous;
        }
      }

      Future<List<dynamic>> todaySchedule() async {
        final data = await ApiClient.instance.getSchoolSchedule();
        bool isLesson(dynamic raw) =>
            raw is Map &&
            raw['is_break'] != true &&
            raw['type'] != 'break' &&
            (raw['subject_name'] ?? raw['nama_mapel']) != null;
        // 'items' = jadwal hari ini menurut server.
        if (data['items'] is List) {
          return (data['items'] as List).where(isLesson).toList();
        }
        final todayId = DateTime.now().weekday; // Senin=1 .. Minggu=7
        final rawWeek = data['week_items'];
        final items = <dynamic>[];
        if (rawWeek is Map && rawWeek['days'] is List) {
          for (final day in rawWeek['days'] as List) {
            if (day is Map &&
                int.tryParse((day['day_id'] ?? '').toString()) == todayId &&
                day['items'] is List) {
              items.addAll(day['items'] as List);
            }
          }
        } else if (rawWeek is List) {
          items.addAll(rawWeek.where((raw) =>
              raw is Map &&
              int.tryParse(
                      (raw['id_hari'] ?? raw['day_id'] ?? '').toString()) ==
                  todayId));
        }
        return items.where(isLesson).toList();
      }

      final results = await Future.wait<dynamic>([
        ApiClient.instance.getDashboard(),
        if (isStudent) section('Ujian', ApiClient.instance.getExams(), _exams),
        if (isStudent) section('Tugas', ApiClient.instance.getTasks(), _tasks),
        if (isStudent)
          section('Materi', ApiClient.instance.getMaterials(), _materials),
        if (isStudent) section('Jadwal', todaySchedule(), _todaySchedule),
        if (isStudent)
          section(
            'Pengumuman',
            ApiClient.instance.getAnnouncements(),
            _announcements,
          ),
        if (isStudent)
          section('Agenda', ApiClient.instance.getAgenda(), _agenda),
        if (isStudent)
          section('Nilai', ApiClient.instance.getGrades(), _grades),
        if (_role == 'guru')
          section('Sesi Mengajar', () async {
            final d = await ApiClient.instance.getTeacherSessions();
            return d is List ? d : <dynamic>[];
          }(), _teacherSessions),
        if (_role == 'guru')
          section('Pengumuman', ApiClient.instance.getAnnouncements(),
              _announcements),
        if (_role == 'guru')
          section('Agenda', ApiClient.instance.getAgenda(), _agenda),
        if (_role == 'guru')
          section('Materi', ApiClient.instance.getMaterials(), _materials),
        if (_role == 'guru')
          section('Tugas', ApiClient.instance.getTasks(), _tasks),
        if (_role == 'guru')
          section('Bank Soal', ApiClient.instance.getExams(), _exams),
        if (_role == 'guru')
          sectionDyn('Live Jadwal', ApiClient.instance.getSchoolSchedule(),
              <String, dynamic>{}),
        if (_role == 'guru')
          sectionDyn(
              'Live Jadwal Besok',
              ApiClient.instance.getSchoolSchedule(
                  date:
                      '${DateTime.now().add(const Duration(days: 1)).year}-${DateTime.now().add(const Duration(days: 1)).month.toString().padLeft(2, '0')}-${DateTime.now().add(const Duration(days: 1)).day.toString().padLeft(2, '0')}'),
              <String, dynamic>{}),
        if (isStudent)
          sectionDyn(
            'Kehadiran',
            ApiClient.instance.getAttendance(),
            _attendance,
          ),
      ]);
      if (!mounted) return;
      setState(() {
        if (failed.isNotEmpty)
          _error =
              'Gagal memperbarui ${failed.join(", ")}. Data mungkin belum terkini. Tarik untuk mencoba lagi.';
        _dashboard = Map<String, dynamic>.from(results[0] as Map);
        if (isStudent && results.length == 9) {
          _exams = results[1] as List<dynamic>;
          _tasks = results[2] as List<dynamic>;
          _materials = results[3] as List<dynamic>;
          _todaySchedule = results[4] as List<dynamic>;
          _announcements = results[5] as List<dynamic>;
          _agenda = results[6] as List<dynamic>;
          _grades = results[7] as List<dynamic>;
          _attendance = results[8];
        }
        if (_role == 'guru' && results.length == 9) {
          _teacherSessions = results[1] as List<dynamic>;
          _announcements = results[2] as List<dynamic>;
          _agenda = results[3] as List<dynamic>;
          _materials = results[4] as List<dynamic>;
          _tasks = results[5] as List<dynamic>;
          _exams = results[6] as List<dynamic>;
          List<dynamic> itemsOf(dynamic d) =>
              d is Map && d['items'] is List ? d['items'] as List : [];
          _liveTodayItems = itemsOf(results[7]);
          _liveTomorrowItems = itemsOf(results[8]);
          _liveLoaded = true;
        }
        _loading = false;
      });
      if (_role == 'guru') {
        try {
          final d = await ApiClient.instance.getTeacherDuty();
          if (mounted && d is Map) {
            setState(() => _teacherDuty = Map<String, dynamic>.from(d));
          }
        } catch (_) {}
        try {
          final d = await ApiClient.instance.getKbmDelegations();
          if (mounted && d is Map) {
            setState(() => _delegations = Map<String, dynamic>.from(d));
          }
        } catch (_) {}
        // Sesi besok + ringkasan jurnal minggu ini (Senin s.d. hari ini)
        // dari endpoint sesi yang sama dengan parameter tanggal.
        try {
          String fmt(DateTime d) =>
              '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
          final now = DateTime.now();
          final tomorrow = now.add(const Duration(days: 1));
          final monday = now.subtract(Duration(days: now.weekday - 1));
          final days = [
            for (var i = 0; i < now.weekday; i++) monday.add(Duration(days: i))
          ];
          final results = await Future.wait<dynamic>([
            ApiClient.instance.getTeacherSessions(date: fmt(tomorrow)),
            for (final d in days)
              ApiClient.instance.getTeacherSessions(date: fmt(d)),
          ]);
          if (mounted) {
            var filled = 0;
            var total = 0;
            for (final r in results.skip(1)) {
              if (r is List) {
                total += r.length;
                filled +=
                    r.where((e) => e is Map && e['journal'] != null).length;
              }
            }
            setState(() {
              _teacherTomorrowSessions =
                  results.first is List ? results.first as List : [];
              _tomorrowLoaded = true;
              _weekJournalFilled = filled;
              _weekJournalTotal = total;
              _weekJournalLoaded = true;
            });
          }
        } catch (_) {}
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _openModule(AcademicModuleType type, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AcademicModuleScreen(type: type, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      color: AppColors.emeraldDeep,
      child: _role == 'guru'
          ? _buildTeacherDashboard()
          : _role == 'admin'
              ? _buildAdminDashboard()
              : _buildStudentDashboard(),
    );
  }

  // ==================== SANTRI / SISWA DASHBOARD ====================
  /// Inisial nama untuk fallback foto profil (mis. "AMELIA" -> "AM",
  /// "Budi Santoso" -> "BS").
  String _initials(String name) {
    final words =
        name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '';
    if (words.length == 1) {
      final w = words.first;
      return (w.length >= 2 ? w.substring(0, 2) : w).toUpperCase();
    }
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  Widget _initialsAvatar(String name, double size) {
    final initials = _initials(name);
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldMain, AppColors.emeraldMain],
        ),
      ),
      alignment: Alignment.center,
      child: initials.isEmpty
          ? Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: size * 0.55,
            )
          : Text(
              initials,
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.36,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                shadows: const [
                  Shadow(color: Color(0x55053D2E), blurRadius: 3),
                ],
              ),
            ),
    );
  }

  Widget _avatarWidget(String photoUrl, {String name = '', double size = 58}) {
    final resolved = ApiClient.resolveMediaUrl(photoUrl);
    return Stack(
      children: [
        Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(2.5),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [AppColors.goldLight, AppColors.goldMain],
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x66F59E0B),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: ClipOval(
            child: resolved.isEmpty
                ? _initialsAvatar(name, size - 5)
                : CachedNetworkImage(
                    imageUrl: resolved,
                    width: size - 5,
                    height: size - 5,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => _initialsAvatar(name, size - 5),
                    errorWidget: (_, __, ___) =>
                        _initialsAvatar(name, size - 5),
                  ),
          ),
        ),
        Positioned(
          right: 1,
          bottom: 1,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.emeraldLight,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _glassIconButton(IconData icon, Color iconColor, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
    );
  }

  Widget _kpiBox({
    required IconData icon,
    required String value,
    required String label,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: fg.withValues(alpha: 0.18)),
          ),
          child: Column(
            children: [
              Icon(icon, color: fg, size: 20),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: fg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kbmActionBtn(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _quickMenuTile(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    String? badge,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              if (badge != null)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.goldLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.emeraldDark,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String msg) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Text(
          msg,
          style: const TextStyle(color: Color(0xFF991B1B), fontSize: 11.3),
        ),
      ),
    );
  }
}

/// Pembungkus menu: animasi mengecil saat ditekan + ripple Material.
class _PressScale extends StatefulWidget {
  const _PressScale({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(20),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
