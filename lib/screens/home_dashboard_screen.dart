import 'dart:math' as math;

import '../core/json_value.dart';
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../core/parent_contact_policy.dart';
import '../core/kalender_acara.dart';
import '../core/reminder_service.dart';
import '../core/semangat_motivasi.dart';
import '../core/text_clean.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/digital_card_modal.dart';
import '../widgets/genz_premium.dart';
import '../core/app_tour.dart';
import '../widgets/icons3d_assets.dart';
import '../widgets/menu_tour.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';
import '../widgets/role_menu_cards.dart';
import 'academic_module_screen.dart';
import 'admin_tools_screen.dart';
import 'api_features_screen.dart';
import 'documents_screen.dart';
import 'learning_report_screen.dart';
import 'menu_registry.dart';
import 'modul_ajar_screen.dart';
import 'osis_expansion_screen.dart';
import 'osis_screen.dart';
import 'principal_recap_screen.dart';
import 'teacher_work_screen.dart';
import 'teacher_attendance_screen.dart';
import 'teaching_progress_screen.dart';
import 'ppl_screen.dart';
import 'parent_dashboard_screen.dart';
import 'role_api_screen.dart';
import 'smart_tools_screen.dart';

part 'student_dashboard.dart';
part 'teacher_dashboard.dart';
part 'principal_dashboard.dart';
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
  List<dynamic> _todayBreaks = [];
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
  bool _liveFailed = false;
  bool _delegationsFailed = false;
  bool _tomorrowLoaded = false;
  int _weekJournalFilled = 0;
  int _weekJournalTotal = 0;
  bool _weekJournalLoaded = false;
  Timer? _liveTimer;

  /// Dashboard terlihat? (tab aktif + tidak tertutup halaman lain)
  /// Timer 30 detik tidak membangun ulang dashboard tersembunyi
  /// (audit kecepatan 2026-12-20).
  bool _visible = true;

  /// Beranda sedang tertutup halaman lain (push). Saat halaman itu
  /// ditutup, ringkasan wali dimuat ulang: data orang tua/jurnal
  /// yang baru disimpan tidak lagi basi di Beranda (tes Vivo
  /// 2026-12-25).
  bool _coveredByPage = false;
  DateTime? _lastWaliReload;

  /// Muat ulang ringkasan wali sesudah kembali dari halaman simpan.
  /// Digabung (coalesce) 2 detik agar jalur push eksplisit +
  /// didChangeDependencies tidak memuat dua kali.
  void _reloadWaliAfterReturn() {
    if (!mounted || !_isWaliKelas || !_homeroomLoaded) return;
    final now = DateTime.now();
    if (_lastWaliReload != null &&
        now.difference(_lastWaliReload!) < const Duration(seconds: 2)) {
      return;
    }
    _lastWaliReload = now;
    _loadAll();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasVisible = _visible;
    final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    _visible = TickerMode.of(context) && routeCurrent;
    if (_coveredByPage && routeCurrent) {
      // Baru kembali dari halaman lain (mis. simpan data orang
      // tua/jurnal): segarkan ringkasan wali.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _reloadWaliAfterReturn();
      });
    }
    _coveredByPage = !routeCurrent;
    if (_visible && !wasVisible) {
      // Baru terlihat lagi: segarkan jam Live Jadwal/semangat
      // sekali, jangan menunggu timer berikutnya.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _visible) setState(() {});
      });
    }
  }

  Map<String, dynamic> _teacherDuty = {};
  Map<String, dynamic> _delegations = {};
  // Kepala sekolah: ringkasan + jurnal semua guru + kehadiran semua
  // kelas dari /principal/* (terverifikasi hidup 2026-12-18).
  Map<String, dynamic> _principalSummary = {};
  List<Map<String, dynamic>> _principalAttendanceToday = [];
  List<Map<String, dynamic>> _principalWeekAttendance = [];
  bool _principalAttendanceLoaded = false;
  // Admin: ringkasan dari /admin/summary. Jumlah dokumen +
  // pengguna nonaktif tidak ada di summary (dicek nyata
  // 2026-12-18), dihitung dari daftar aslinya.
  Map<String, dynamic> _adminSummary = {};
  int? _adminDocumentsCount;
  int? _adminUsersInactive;
  // Wali kelas: kelas + siswa dari /homeroom/* (terverifikasi
  // jalur positif 2026-12-18, TKJ XI 16 siswa).
  Map<String, dynamic> _homeroomClass = {};
  List<dynamic> _homeroomStudents = [];
  bool _homeroomLoaded = false;
  bool _homeroomFailed = false;
  bool _homeroomClassFailed = false;
  bool _homeroomStudentsFailed = false;
  // Mode offline: true bila data yang tampil dari cache terakhir.
  bool _offline = false;
  DateTime? _cachedAt;

  String get _role => ApiClient.instance.currentRole;
  Map<String, dynamic> get _user => ApiClient.instance.currentUser ?? {};

  /// Guru termasuk alias server teacher/wali_kelas (normalisasi
  /// utama di ApiClient.currentRole oleh induk; ini jaring aman).
  bool get _isGuru =>
      _role == 'guru' || _role == 'teacher' || _role == 'wali_kelas';

  /// Jurnal sesi terisi dari semua bentuk server: journal_filled,
  /// journal berupa map berisi / teks, atau journal_note terisi.
  bool _journalFilled(Map<dynamic, dynamic> m) {
    final flag =
        m['journal_filled'] ?? m['has_journal'] ?? m['is_journal_filled'];
    if (flag == true ||
        (flag is num && flag != 0) ||
        const {'1', 'true', 'ya'}.contains('${flag ?? ''}'.toLowerCase())) {
      return true;
    }
    final j = m['journal'];
    if (j is Map &&
        j.values.any((v) => stripHtmlInline(v).isNotEmpty && v != false)) {
      return true;
    }
    if (j is String && stripHtmlInline(j).isNotEmpty) return true;
    for (final k in ['journal_note', 'journal_content', 'catatan_jurnal']) {
      if (stripHtmlInline(m[k]).isNotEmpty) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
    // Live jadwal guru: perbarui tampilan tiap 30 detik agar status
    // "sedang berlangsung / berikutnya / sisa waktu" selalu terkini.
    _liveTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      // Guru: status Live Jadwal. Semua peran: kata motivasi strip
      // Semangat berganti tiap 3 jam walau aplikasi tetap terbuka.
      // Tab tersembunyi/tertutup halaman lain: lewati, tampilan
      // menyusul segar saat kembali terlihat (build berikutnya).
      if (mounted && _visible) setState(() {});
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }

  /// Bagian sekunder (piket/titip/sesi besok/wali/pantau) gagal:
  /// JANGAN jadi banner merah permanen di Beranda (tes Vivo guru:
  /// banner titip + sesi besok tampil terus). Kartu bagiannya
  /// sendiri yang jujur kosong/belum termuat; tarik untuk ulang.
  void _noteFailed(String part) {}

  Future<T> _retryOnce<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return f();
    }
  }

  Future<void> _loadAll() async {
    if (_role == 'orang_tua') {
      // Dashboard orang tua memuat datanya sendiri dari /parent/*.
      if (mounted) setState(() => _loading = false);
      return;
    }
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

      final isStudent = _role == 'siswa';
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
            !jsonBool(raw['is_break']) &&
            raw['type'] != 'break' &&
            (raw['subject_name'] ?? raw['nama_mapel']) != null;
        bool isBreak(dynamic raw) =>
            raw is Map &&
            (jsonBool(raw['is_break']) ||
                raw['type'] == 'break' ||
                (raw['subject_name'] ?? raw['nama_mapel'] ?? '')
                    .toString()
                    .toUpperCase()
                    .contains('ISTIRAHAT'));
        // 'items' = jadwal hari ini menurut server.
        if (data['items'] is List) {
          _todayBreaks = (data['items'] as List).where(isBreak).toList();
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
        _todayBreaks = items.where(isBreak).toList();
        return items.where(isLesson).toList();
      }

      final results = await Future.wait<dynamic>([
        sectionDyn('Ringkasan', ApiClient.instance.getDashboard(), _dashboard),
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
        if (_isGuru)
          section('Sesi Mengajar', () async {
            final d = await ApiClient.instance.getTeacherSessions();
            // Respons bisa List langsung atau Map terbungkus
            // {sessions/items/data:[...]} — baca lewat academicItems.
            return academicItems(d);
          }(), _teacherSessions),
        if (_isGuru)
          section('Pengumuman', ApiClient.instance.getAnnouncements(),
              _announcements),
        if (_isGuru) section('Agenda', ApiClient.instance.getAgenda(), _agenda),
        if (_isGuru)
          section('Materi', ApiClient.instance.getMaterials(), _materials),
        if (_isGuru) section('Tugas', ApiClient.instance.getTasks(), _tasks),
        if (_isGuru)
          section('Bank Soal', ApiClient.instance.getExams(), _exams),
        if (_isGuru)
          sectionDyn('Live Jadwal', ApiClient.instance.getSchoolSchedule(),
              <String, dynamic>{'items': _liveTodayItems}),
        if (_isGuru)
          sectionDyn(
              'Live Jadwal Besok',
              ApiClient.instance.getSchoolSchedule(
                  date:
                      '${DateTime.now().add(const Duration(days: 1)).year}-${DateTime.now().add(const Duration(days: 1)).month.toString().padLeft(2, '0')}-${DateTime.now().add(const Duration(days: 1)).day.toString().padLeft(2, '0')}'),
              <String, dynamic>{'items': _liveTomorrowItems}),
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
        _dashboard = results[0] is Map
            ? Map<String, dynamic>.from(results[0] as Map)
            : _dashboard;
        if (isStudent && results.length == 9) {
          _exams = jsonList(results[1]);
          _tasks = jsonList(results[2]);
          _materials = jsonList(results[3]);
          _todaySchedule = jsonList(results[4]);
          _announcements = jsonList(results[5]);
          _agenda = jsonList(results[6]);
          _grades = jsonList(results[7]);
          _attendance = results[8];
        }
        if (_isGuru && results.length == 9) {
          _teacherSessions = jsonList(results[1]);
          _announcements = jsonList(results[2]);
          _agenda = jsonList(results[3]);
          _materials = jsonList(results[4]);
          _tasks = jsonList(results[5]);
          _exams = jsonList(results[6]);
          List<dynamic> itemsOf(dynamic d) =>
              d is Map && d['items'] is List ? d['items'] as List : [];
          _liveTodayItems = itemsOf(results[7]);
          _liveTomorrowItems = itemsOf(results[8]);
          _liveLoaded = true;
          _liveFailed = failed.any((f) => f.startsWith('Live Jadwal'));
        }
        _loading = false;
        _offline = false;
      });
      // Simpan data terakhir untuk mode offline + pasang pengingat lokal.
      unawaited(_saveOfflineCache());
      unawaited(_scheduleReminders());
      if (_isGuru) {
        // Pop-up persiapan/selesai mengajar (simulasi Sandi
        // 2026-12-23): tampil sekali per sesi per hari saat
        // Beranda guru dibuka / notifikasi diketuk.
        Future<void>.delayed(const Duration(milliseconds: 700), () {
          if (mounted && _visible) {
            maybeShowTeacherLessonPopup(
              context,
              rawSessions: _teacherSessions,
              onOpenWork: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const TeacherWorkScreen()),
                );
                // Jurnal baru disimpan: ringkasan wali dimuat ulang.
                _reloadWaliAfterReturn();
              },
            );
          }
        });
      }
      if (_isGuru) {
        try {
          final d = await _retryOnce(() => ApiClient.instance.getTeacherDuty());
          if (mounted && d is Map) {
            setState(() => _teacherDuty = Map<String, dynamic>.from(d));
          }
        } catch (_) {
          _noteFailed('piket');
        }
        try {
          final d = await _retryOnce(() => ApiClient.instance.getKbmDelegations());
          if (mounted) {
            setState(() {
              _delegationsFailed = false;
              if (d is Map) {
                _delegations = Map<String, dynamic>.from(d);
              } else if (d is List) {
                _delegations = {'items': d};
              }
            });
          }
        } catch (_) {
          if (mounted) setState(() => _delegationsFailed = true);
          _noteFailed('titip KBM');
        }
        if (_isWaliKelas) {
          // Request kelas & siswa DIPISAH: satu gagal tidak
          // membuang yang berhasil, dan flag gagal membuat kartu
          // wali tidak mengklaim aman/lengkap dari data kosong.
          var classFailed = false;
          var studentsFailed = false;
          Map<String, dynamic>? cls;
          List<dynamic>? studs;
          try {
            cls = await ApiClient.instance.getHomeroomClass();
          } catch (_) {
            classFailed = true;
          }
          try {
            studs = await ApiClient.instance.getHomeroomStudents();
          } catch (_) {
            studentsFailed = true;
          }
          if (mounted) {
            setState(() {
              if (cls != null) _homeroomClass = cls;
              if (studs != null) _homeroomStudents = studs;
              _homeroomClassFailed = classFailed;
              _homeroomStudentsFailed = studentsFailed;
              _homeroomFailed = classFailed || studentsFailed;
              _homeroomLoaded = true;
            });
          }
          if (classFailed || studentsFailed) _noteFailed('wali kelas');
        }
        if (_isPrincipal) {
          // Pantau sekolah dari /principal/*: ringkasan, kehadiran
          // semua kelas hari ini, dan rentang Senin s.d. hari ini
          // untuk grafik mingguan.
          try {
            String fmt(DateTime d) =>
                '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
            int numOf(dynamic v) =>
                v is num ? v.round() : int.tryParse('${v ?? ''}') ?? 0;
            final now = DateTime.now();
            final monday = now.subtract(Duration(days: now.weekday - 1));
            final results = await Future.wait<dynamic>([
              ApiClient.instance.getPrincipalSummary(),
              ApiClient.instance.getPrincipalAttendance(),
              ApiClient.instance.getPrincipalAttendance(
                  startDate: fmt(monday), endDate: fmt(now)),
            ]);
            List<Map<String, dynamic>> classesOf(dynamic d) {
              final list = d is Map && d['classes'] is List
                  ? d['classes'] as List
                  : d is List
                      ? d
                      : const [];
              return list
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
            }

            final todayRows = [
              for (final c in classesOf(results[1]))
                {
                  'class_name': c['class_name'] ?? 'Kelas',
                  'present': numOf(c['hadir']),
                  'sick': numOf(c['sakit']),
                  'permit': numOf(c['izin']),
                  'absent': numOf(c['alpa']),
                  'total': numOf(c['total']),
                }
            ];
            // Grafik mingguan: kelompokkan rentang per tanggal bila
            // server mengirim field date; bila tidak, grafik kosong
            // dan tidak ditampilkan (jujur, bukan karangan).
            final byDate = <String, Map<String, dynamic>>{};
            for (final c in classesOf(results[2])) {
              final date = (c['date'] ?? '').toString();
              final day = DateTime.tryParse(date);
              if (day == null) continue;
              final row = byDate.putIfAbsent(
                  fmt(day), () => {'date': day, 'present': 0, 'total': 0});
              row['present'] = numOf(row['present']) + numOf(c['hadir']);
              row['total'] = numOf(row['total']) + numOf(c['total']);
            }
            final weekRows = byDate.values.toList()
              ..sort((a, b) =>
                  (a['date'] as DateTime).compareTo(b['date'] as DateTime));
            if (mounted) {
              setState(() {
                _principalSummary = results[0] is Map
                    ? Map<String, dynamic>.from(results[0] as Map)
                    : {};
                _principalAttendanceToday = todayRows;
                _principalWeekAttendance = weekRows;
                _principalAttendanceLoaded = true;
              });
            }
          } catch (_) {
            if (mounted) {
              setState(() => _principalAttendanceLoaded = true);
            }
            _noteFailed('pantau sekolah');
          }
        }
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
              final rows = academicItems(r);
              total += rows.length;
              filled += rows.where((e) => e is Map && _journalFilled(e)).length;
            }
            setState(() {
              _teacherTomorrowSessions = academicItems(results.first);
              _tomorrowLoaded = true;
              _weekJournalFilled = filled;
              _weekJournalTotal = total;
              _weekJournalLoaded = true;
            });
            unawaited(_scheduleReminders());
          }
        } catch (_) {
          _noteFailed('sesi besok/jurnal mingguan');
        }
      }
      if (_role == 'admin') {
        try {
          final r = await Future.wait<dynamic>([
            ApiClient.instance.getAdminSummary(),
            ApiClient.instance.getAnnouncements(),
            ApiClient.instance.getAgenda(),
            ApiClient.instance.getAdminDocuments(),
            ApiClient.instance.getAdminUsers(),
          ]);
          if (mounted) {
            final users = jsonList(r[4]);
            setState(() {
              _adminSummary = jsonMap(r[0]);
              _announcements = jsonList(r[1]);
              _agenda = jsonList(r[2]);
              _adminDocumentsCount = jsonList(r[3]).length;
              _adminUsersInactive = users
                  .where((e) =>
                      e is Map &&
                      (!jsonBool(e['is_active']) && e['is_active'] != null))
                  .length;
            });
          }
        } catch (_) {
          _noteFailed('ringkasan admin');
        }
      }
    } catch (e) {
      // Internet/server gagal: tampilkan data terakhir dari cache offline.
      final loaded = await _loadOfflineCache();
      if (!mounted) return;
      setState(() {
        _offline = loaded;
        _error = loaded
            ? null
            : 'Tidak bisa memuat data. Periksa koneksi lalu tarik untuk mencoba lagi.';
        _loading = false;
      });
    }
  }

  String get _cacheKey => 'dashboard_$_role';

  Future<void> _saveOfflineCache() async {
    await OfflineCache.save(_cacheKey, {
      'dashboard': _dashboard,
      'exams': _exams,
      'tasks': _tasks,
      'materials': _materials,
      'today_schedule': _todaySchedule,
      'announcements': _announcements,
      'agenda': _agenda,
      'grades': _grades,
      'attendance': _attendance,
      'teacher_sessions': _teacherSessions,
      'teacher_tomorrow_sessions': _teacherTomorrowSessions,
      'live_today': _liveTodayItems,
      'live_tomorrow': _liveTomorrowItems,
    });
  }

  Future<bool> _loadOfflineCache() async {
    final data = await OfflineCache.loadMap(_cacheKey);
    if (data.isEmpty) return false;
    List<dynamic> listOf(String k) =>
        data[k] is List ? data[k] as List<dynamic> : <dynamic>[];
    _dashboard = data['dashboard'] is Map
        ? Map<String, dynamic>.from(data['dashboard'] as Map)
        : {};
    _exams = listOf('exams');
    _tasks = listOf('tasks');
    _materials = listOf('materials');
    _todaySchedule = listOf('today_schedule');
    _announcements = listOf('announcements');
    _agenda = listOf('agenda');
    _grades = listOf('grades');
    _attendance = data['attendance'];
    _teacherSessions = listOf('teacher_sessions');
    _teacherTomorrowSessions = listOf('teacher_tomorrow_sessions');
    _liveTodayItems = listOf('live_today');
    _liveTomorrowItems = listOf('live_tomorrow');
    _liveLoaded = _liveTodayItems.isNotEmpty;
    _tomorrowLoaded = _teacherTomorrowSessions.isNotEmpty;
    _cachedAt = await OfflineCache.savedAt(_cacheKey);
    return true;
  }

  // ---------- Data turunan: kalender, pencarian, pengingat ----------

  Map<String, dynamic> _mapOf(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  String _textOf(Map<String, dynamic> m, List<String> keys,
      [String fallback = '']) {
    for (final k in keys) {
      final v = stripHtmlInline(m[k]);
      if (v.isNotEmpty) return v;
    }
    return fallback;
  }

  DateTime? _dateOf(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v == null) continue;
      final d = DateTime.tryParse(v.toString().replaceFirst(' ', 'T'));
      if (d != null) return d;
    }
    return null;
  }

  DateTime? _todayAt(String? hhmm, [int addDays = 0]) {
    final parts = (hhmm ?? '').split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final min = int.tryParse(parts[1]);
    if (h == null || min == null) return null;
    final now = DateTime.now().add(Duration(days: addDays));
    return DateTime(now.year, now.month, now.day, h, min);
  }

  List<CalendarEvent> _calendarEvents() {
    final events = <CalendarEvent>[];
    void addSchedule(List<dynamic> items, int addDays) {
      for (final raw in items) {
        final m = _mapOf(raw);
        final start =
            _todayAt(_textOf(m, ['start_time', 'jam_mulai', 'mulai']), addDays);
        if (start == null) continue;
        events.add(CalendarEvent(
          date: start,
          title: _textOf(
              m, ['subject_name', 'nama_mapel', 'subject'], 'Pelajaran'),
          subtitle: [
            _textOf(m, ['class_name', 'kelas']),
            _textOf(m, ['teacher_name', 'guru']),
            '${_textOf(m, ['start_time'])}–${_textOf(m, ['end_time'])}',
          ].where((s) => s.trim().isNotEmpty && s != '–').join(' • '),
          kind: 'Jadwal',
          onTap: widget.onOpenScheduleTab,
        ));
      }
    }

    if (_isPrincipal) {
      // Kepala sekolah: kalender berisi KBM semua kelas hari ini + besok.
      addSchedule(
          _liveTodayItems
              .where((e) => e is Map && e['is_break'] != true)
              .toList(),
          0);
      addSchedule(
          _liveTomorrowItems
              .where((e) => e is Map && e['is_break'] != true)
              .toList(),
          1);
    } else if (_isGuru) {
      addSchedule(_teacherSessions, 0);
      addSchedule(_teacherTomorrowSessions, 1);
    } else {
      addSchedule(_todaySchedule, 0);
    }
    for (final raw in _exams) {
      final m = _mapOf(raw);
      final date = _dateOf(m,
          ['exam_date', 'tanggal', 'start_at', 'date', 'jadwal', 'start_date']);
      if (date == null) continue;
      events.add(CalendarEvent(
        date: date,
        title:
            _textOf(m, ['title', 'name', 'subject_name', 'nama'], 'Ujian CBT'),
        subtitle: _textOf(m, ['class_name', 'kelas', 'description']),
        kind: 'Ujian',
        onTap: () => _openModule(
            AcademicModuleType.exams, _isGuru ? 'Bank Soal CBT' : 'Ujian CBT'),
      ));
    }
    for (final raw in _tasks) {
      final m = _mapOf(raw);
      final date = _dateOf(
          m, ['deadline', 'due_date', 'tanggal_selesai', 'tanggal', 'date']);
      if (date == null) continue;
      events.add(CalendarEvent(
        date: date,
        title: _textOf(m, ['title', 'name', 'judul'], 'Tugas'),
        subtitle: _textOf(m, ['subject_name', 'nama_mapel', 'description']),
        kind: 'Tugas',
        onTap: () => _openModule(AcademicModuleType.tasks, 'Tugas & PR'),
      ));
    }
    for (final raw in _agenda) {
      final m = _mapOf(raw);
      final date = _dateOf(m, ['start_at', 'tanggal', 'date', 'event_date']);
      if (date == null) continue;
      events.add(CalendarEvent(
        date: date,
        endDate: _dateOf(m, ['end_at', 'tanggal_selesai', 'end_date']),
        title: _textOf(m, ['title', 'name', 'judul'], 'Agenda Sekolah'),
        subtitle: _textOf(m, ['location', 'tempat']),
        kind: 'Agenda',
        eventCategory: _textOf(m, ['event_category'], 'kegiatan'),
        agendaId: kalenderIdDari(m['id']),
        location: _textOf(m, ['location', 'tempat']),
        description: _textOf(m, ['description', 'isi']),
        onTap: () => _openModule(AcademicModuleType.agenda, 'Agenda Sekolah'),
      ));
    }
    return events;
  }

  List<SearchEntry> _searchEntries() {
    final entries = <SearchEntry>[];
    // SEMUA menu dari registri satu sumber (menu_registry.dart):
    // fitur baru cukup didaftarkan di sana, otomatis masuk sini
    // dan ke Cari Menu Cepat di Profil. Aksi khusus Beranda
    // (kalender gabungan, pengingat berdata, tab, bagikan)
    // diserahkan lewat MenuActions.
    final actions = MenuActions(
      openCalendar: _openCalendar,
      openReminders: () => _openReminders(),
      openScheduleTab: widget.onOpenScheduleTab,
      openNotificationsTab: widget.onOpenNotificationsTab,
      shareToday: _shareTodaySummary,
    );
    final access = MenuAccess.fromApi();
    final featuredList = MenuRegistry.featuredFor(access, actions: actions);
    final featuredOrder = {
      for (var i = 0; i < featuredList.length; i++) featuredList[i].id: i + 1
    };
    for (final f in MenuRegistry.entriesFor(access, actions: actions)) {
      entries.add(SearchEntry(
        title: f.title,
        subtitle: f.subtitle,
        category: 'Menu',
        icon: f.icon,
        group: f.group,
        keywords: f.keywords,
        featuredOrder: featuredOrder[f.id] ?? 0,
        onTap: () => f.open(context, actions),
      ));
    }

    // Mapel + guru dari jadwal asli.
    final seenSubjects = <String>{};
    final seenTeachers = <String>{};
    final scheduleItems = _isPrincipal
        ? _liveTodayItems
        : _isGuru
            ? [..._teacherSessions, ..._liveTodayItems]
            : _todaySchedule;
    for (final raw in scheduleItems) {
      final m = _mapOf(raw);
      final subject = _textOf(m, ['subject_name', 'nama_mapel', 'subject']);
      if (subject.isNotEmpty && seenSubjects.add(subject)) {
        entries.add(SearchEntry(
          title: subject,
          subtitle: '${_textOf(m, ['class_name', 'kelas'])} • ${_textOf(m, [
                'start_time'
              ])}–${_textOf(m, ['end_time'])}',
          category: 'Mapel',
          icon: Icons.book_rounded,
          onTap: widget.onOpenScheduleTab,
        ));
      }
      final teacher = _textOf(m, ['teacher_name', 'guru', 'nama_guru']);
      if (teacher.isNotEmpty && seenTeachers.add(teacher)) {
        entries.add(SearchEntry(
          title: teacher,
          subtitle: subject.isEmpty ? 'Guru pengampu' : 'Mengajar $subject',
          category: 'Guru',
          icon: Icons.person_rounded,
          onTap: widget.onOpenScheduleTab,
        ));
      }
    }
    for (final raw in _materials) {
      final m = _mapOf(raw);
      final title = _textOf(m, ['title', 'name', 'judul', 'subject_name']);
      if (title.isEmpty) continue;
      entries.add(SearchEntry(
        title: title,
        subtitle: _textOf(m, ['subject_name', 'description', 'class_name']),
        category: 'Materi',
        icon: Icons.menu_book_rounded,
        onTap: () => _openModule(AcademicModuleType.materials, 'Materi Ajar'),
      ));
    }
    for (final raw in _exams) {
      final m = _mapOf(raw);
      final title = _textOf(m, ['title', 'name', 'subject_name']);
      if (title.isEmpty) continue;
      entries.add(SearchEntry(
        title: title,
        subtitle: _textOf(m, ['class_name', 'description']),
        category: 'Ujian',
        icon: Icons.computer_rounded,
        onTap: () => _openModule(
            AcademicModuleType.exams, _isGuru ? 'Bank Soal CBT' : 'Ujian CBT'),
      ));
    }
    for (final raw in _tasks) {
      final m = _mapOf(raw);
      final title = _textOf(m, ['title', 'name', 'judul']);
      if (title.isEmpty) continue;
      entries.add(SearchEntry(
        title: title,
        subtitle: _textOf(m, ['subject_name', 'description']),
        category: 'Tugas',
        icon: Icons.assignment_rounded,
        onTap: () => _openModule(AcademicModuleType.tasks, 'Tugas & PR'),
      ));
    }
    return entries;
  }

  Future<List<ReminderItem>> _reminderItems() async {
    final minutes = await ReminderService.minutesBefore();
    final items = <ReminderItem>[];
    var id = 1000;
    void add(DateTime? start, String title, String body,
        [String kind = 'pelajaran']) {
      if (start == null) return;
      final when = start.subtract(Duration(minutes: minutes));
      if (!when.isAfter(DateTime.now())) return;
      items.add(ReminderItem(
          id: id++, title: title, body: body, when: when, kind: kind));
    }

    void addBreaks(List<dynamic> source, int addDays) {
      final seen = <String>{};
      for (final raw in source) {
        final m = _mapOf(raw);
        final isBreak = jsonBool(m['is_break']) ||
            m['type'] == 'break' ||
            _textOf(m, ['subject_name', 'nama_mapel'])
                .toUpperCase()
                .contains('ISTIRAHAT');
        if (!isBreak) continue;
        final key = '${_textOf(m, ['start_time', 'jam_mulai'])}-${_textOf(m, [
              'end_time',
              'jam_selesai'
            ])}-$addDays';
        if (!seen.add(key)) continue; // istirahat sama 3 kelas: sekali saja
        items.addAll(ReminderService.breakItems(
          idStart: id,
          start: _todayAt(_textOf(m, ['start_time', 'jam_mulai']), addDays),
          end: _todayAt(_textOf(m, ['end_time', 'jam_selesai']), addDays),
        ));
        id += 2;
      }
    }

    if (_isGuru) {
      addBreaks(_liveTodayItems, 0);
      addBreaks(_liveTomorrowItems, 1);
      // Ringkasan pagi jam 06.00: hari ini (bila belum lewat)
      // dan besok, hanya pada hari yang ada sesi mengajar.
      for (final entry in [
        (_teacherSessions, 0),
        (_teacherTomorrowSessions, 1),
      ]) {
        final morningSessions =
            <({DateTime start, String subject, String className})>[];
        for (final raw in entry.$1) {
          final m = _mapOf(raw);
          final start =
              _todayAt(_textOf(m, ['start_time', 'jam_mulai']), entry.$2);
          if (start == null) continue;
          morningSessions.add((
            start: start,
            subject: _textOf(m, ['subject_name', 'nama_mapel'], 'Mengajar'),
            className: _textOf(m, ['class_name', 'nama_kelas', 'kelas']),
          ));
        }
        final today = DateTime.now().add(Duration(days: entry.$2));
        final morning = ReminderService.morningTeachingItem(
          id: id,
          day: today,
          sessions: morningSessions,
        );
        if (morning != null) {
          items.add(morning);
          id++;
        }
      }
      for (final entry in [
        (_teacherSessions, 0),
        (_teacherTomorrowSessions, 1),
      ]) {
        for (final raw in entry.$1) {
          final m = _mapOf(raw);
          final subject =
              _textOf(m, ['subject_name', 'nama_mapel'], 'Mengajar');
          items.addAll(ReminderService.lessonItems(
            idStart: id,
            start: _todayAt(_textOf(m, ['start_time', 'jam_mulai']), entry.$2),
            end: _todayAt(_textOf(m, ['end_time', 'jam_selesai']), entry.$2),
            minutesBefore: 15, // guru selalu 15 menit sebelum (Sandi)
            subject: subject,
            className: _textOf(m, ['class_name', 'nama_kelas', 'kelas']),
            isTeacher: true,
            journalFilled: _journalFilled(m),
            attendanceFilled: () {
              final f = m['attendance_filled'] ??
                  m['presensi_filled'] ??
                  m['has_attendance'];
              return f == null
                  ? null
                  : f == true ||
                      (f is num && f != 0) ||
                      const {'1', 'true', 'ya'}
                          .contains('$f'.toLowerCase());
            }(),
            payloadBase:
                'lesson:${m['schedule_id'] ?? m['session_id'] ?? m['id'] ?? ''}',
          ));
          id += 3;
          if (entry.$2 == 0 && !_journalFilled(m)) {
            // Pengingat jurnal susulan: 10 menit setelah sesi selesai,
            // bila notifikasi tepat selesai tadi belum ditindaklanjuti.
            final end = _todayAt(_textOf(m, ['end_time', 'jam_selesai']));
            if (end != null) {
              final when = end.add(const Duration(minutes: 10));
              if (when.isAfter(DateTime.now())) {
                items.add(ReminderItem(
                  id: id++,
                  title: 'Jurnal belum diisi: $subject',
                  body: '${_textOf(m, [
                        'class_name'
                      ])} • buka Ruang Mengajar untuk mengisi jurnal',
                  when: when,
                  kind: 'jurnal',
                  payload:
                      'lesson:${m['schedule_id'] ?? m['session_id'] ?? m['id'] ?? ''}:done',
                ));
              }
            }
          }
        }
      }
    } else {
      addBreaks(_todayBreaks, 0);
      for (final raw in _todaySchedule) {
        final m = _mapOf(raw);
        final subject = _textOf(m, ['subject_name', 'nama_mapel'], 'Pelajaran');
        items.addAll(ReminderService.lessonItems(
          idStart: id,
          start: _todayAt(_textOf(m, ['start_time', 'jam_mulai'])),
          end: _todayAt(_textOf(m, ['end_time', 'jam_selesai'])),
          minutesBefore: minutes,
          subject: subject,
          className: _textOf(m, ['class_name', 'nama_kelas', 'kelas']),
          teacherName: _textOf(m, ['teacher_name', 'guru']),
          isTeacher: false,
        ));
        id += 3;
      }
      for (final raw in _exams) {
        final m = _mapOf(raw);
        final date =
            _dateOf(m, ['exam_date', 'tanggal', 'start_at', 'date', 'jadwal']);
        add(
          date,
          'Ujian sebentar lagi',
          _textOf(m, ['title', 'name', 'subject_name'], 'Ujian CBT'),
          'ujian',
        );
      }
      for (final raw in _tasks) {
        final m = _mapOf(raw);
        final date =
            _dateOf(m, ['deadline', 'due_date', 'tanggal_selesai', 'tanggal']);
        add(
          date,
          'Tenggat tugas sebentar lagi',
          _textOf(m, ['title', 'name', 'judul'], 'Tugas'),
          'tugas',
        );
      }
    }
    // Acara bertanda kalender (ujian/ulangan/rekreasi/religi/libur/
    // kegiatan): pengingat H-1 jam 19.00 dan hari H jam 06.00.
    for (final raw in _agenda) {
      final m = _mapOf(raw);
      final date = _dateOf(m, ['start_at', 'tanggal', 'date', 'event_date']);
      if (date == null) continue;
      final kategori =
          KalenderKategori.dari(_textOf(m, ['event_category'], 'kegiatan'));
      items.addAll(kalenderReminderItems(
        idStart: id,
        title: _textOf(m, ['title', 'name', 'judul'], 'Agenda Sekolah'),
        categoryLabel: kategori.label,
        start: date,
        location: _textOf(m, ['location', 'tempat']),
      ));
      id += 2;
    }
    items.sort((a, b) => a.when.compareTo(b.when));
    return items;
  }

  Future<int> _scheduleReminders() async {
    try {
      return await ReminderService.scheduleAll(await _reminderItems());
    } catch (_) {
      return 0;
    }
  }

  void _openCalendar() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CombinedCalendarScreen(
        events: _calendarEvents(),
        canManage: ApiClient.instance.isAdminOrPrincipal,
      ),
    ));
  }

  void _openSearch() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuickSearchScreen(entries: _searchEntries()),
    ));
  }

  Future<void> _openReminders() async {
    final items = await _reminderItems();
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ReminderSettingsScreen(
        items: items,
        onReschedule: _scheduleReminders,
      ),
    ));
  }

  /// Wali kelas terdeteksi dari data /auth/me bila server mengirimnya:
  /// teacher.school_role mengandung "wali", teacher.is_homeroom /
  /// is_wali_kelas bernilai benar, atau ada nama kelas wali
  /// (homeroom_class_name / wali_kelas). Bila belum ada datanya, guru
  /// tampil sebagai guru biasa. Field resminya diminta di API_REQUEST.md.
  bool get _isWaliKelas {
    if (ParentContactPolicy.isHomeroomTeacher(_user)) return true;
    bool truthy(dynamic v) =>
        v == true || v == 1 || v.toString() == '1' || v.toString() == 'true';
    bool named(dynamic v) {
      final t = (v ?? '').toString().trim();
      return t.isNotEmpty && t != 'null' && t != 'false';
    }

    for (final raw in [_user['teacher'], _user, _dashboard]) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      final schoolRole = (m['school_role'] ?? '').toString().toLowerCase();
      if (schoolRole.contains('wali')) return true;
      if (truthy(m['is_homeroom']) || truthy(m['is_wali_kelas'])) return true;
      if (named(m['homeroom_class_name']) ||
          named(m['homeroom_class']) ||
          named(m['wali_kelas'])) {
        return true;
      }
    }
    return false;
  }

  /// Peran untuk strip Semangat: beda kalimat per peran.
  String get _semangatRole {
    if (_isPrincipal) return SemangatMotivasi.kepalaSekolah;
    if (_role == 'admin') return SemangatMotivasi.admin;
    if (_role == 'orang_tua') return SemangatMotivasi.orangTua;
    if (_isGuru) {
      return _isWaliKelas ? SemangatMotivasi.waliKelas : SemangatMotivasi.guru;
    }
    return SemangatMotivasi.siswa;
  }

  /// Strip Semangat sesuai peran login (judul + kalimat khas peran,
  /// berganti tiap 3 jam dan tiap hari).
  Widget _semangatStripForRole() {
    final role = _semangatRole;
    // Benih per orang: id pengguna, bila tidak ada username/nama,
    // agar sesama siswa/guru kalimatnya beda pada jam yang sama.
    final seed =
        (_user['id'] ?? _user['username'] ?? _user['name'] ?? '').toString();
    return _semangatStrip(
      title: SemangatMotivasi.titleFor(role),
      quote: SemangatMotivasi.quoteFor(role, seed),
    );
  }

  /// Strip tipis premium pengisi gap di bawah header: judul semangat +
  /// kata motivasi khas peran. Menempel header, kompak.
  Widget _semangatStrip({required String title, required String quote}) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [AppColors.emeraldDeep, AppColors.emeraldMain],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: AppColors.emeraldDark.withValues(alpha: 0.18),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.goldLight, AppColors.goldMain],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                size: 17, color: AppColors.emeraldDark),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                    height: 1.15,
                  ),
                ),
                Text(
                  quote,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 10.3,
                    fontStyle: FontStyle.italic,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: AppColors.goldMain,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Baris alat pintar: Cari + Kalender + Pengingat (+ label offline).
  Widget _smartToolsRow() {
    Widget tile(IconData icon, String label, VoidCallback onTap) {
      return Expanded(
        child: _PressScale(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderLight),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x0D053D2E),
                    blurRadius: 8,
                    offset: Offset(0, 3)),
              ],
            ),
            // Label alat pintar selalu utuh (Pengingat tidak jadi
            // "Pengin..." di 412/360/320): ikon+label mengecil bersama.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: AppColors.emeraldMain),
                  const SizedBox(width: 6),
                  Text(label,
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_offline) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.goldMain),
            ),
            child: Row(
              children: [
                const Icon(Icons.cloud_off_rounded,
                    size: 16, color: AppColors.goldDark),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _cachedAt == null
                        ? 'Offline • menampilkan data terakhir'
                        : 'Offline • data terakhir ${DateFormat('d MMM HH:mm', 'id_ID').format(_cachedAt!)}',
                    style: const TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w800,
                        color: AppColors.goldDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            tile(Icons.search_rounded, 'Cari', _openSearch),
            const SizedBox(width: 8),
            tile(Icons.calendar_month_rounded, 'Kalender', _openCalendar),
            const SizedBox(width: 8),
            tile(Icons.alarm_rounded, 'Pengingat', () => _openReminders()),
            const SizedBox(width: 8),
            tile(Icons.share_rounded, 'Bagikan', _shareTodaySummary),
          ],
        ),
      ],
    );
  }

  /// Bagikan ringkasan hari ini (data asli yang sudah termuat)
  /// ke WhatsApp/catatan: berguna siswa, guru, wali, kepsek.
  void _shareTodaySummary() {
    final now = DateTime.now();
    final b = StringBuffer()
      ..writeln(
          'Ringkasan Hari Ini — ${DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now)}')
      ..writeln('Syafiiyah Mobile');
    if (_role == 'siswa') {
      b
        ..writeln('Pelajaran hari ini: ${_todaySchedule.length}')
        ..writeln('Tugas tercatat: ${_tasks.length}')
        ..writeln('Ujian tercatat: ${_exams.length}')
        ..writeln('Materi terbaru: ${_materials.length}');
    } else if (_isGuru) {
      final unfilled =
          _teacherSessions.where((e) => e is Map && !_journalFilled(e)).length;
      b
        ..writeln('Sesi mengajar hari ini: ${_teacherSessions.length}')
        ..writeln('Jurnal belum diisi: $unfilled')
        ..writeln(
            'Jurnal minggu ini: $_weekJournalFilled dari $_weekJournalTotal terisi');
      if (_isWaliKelas && _homeroomLoaded) {
        b.writeln('Siswa kelas wali: ${_homeroomStudents.length}');
      }
    }
    b.writeln(
        'Pengumuman: ${_announcements.length} • Agenda: ${_agenda.length}');
    Share.share(b.toString(), subject: 'Ringkasan Hari Ini');
  }

  Future<void> _openModule(AcademicModuleType type, String title) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        // Tour mini sekali tampil saat menu pertama dibuka
        // (permintaan Sandi 2026-12-22), penanda per akun.
        builder: (_) => MenuTourGate(
          menuId: type.name,
          title: title,
          account: AppTour.accountKey(_user),
          child: AcademicModuleScreen(type: type, title: title),
        ),
      ),
    );
    // Kembali dari halaman simpan: ringkasan wali jangan basi.
    _reloadWaliAfterReturn();
  }

  /// Buka layar menu langsung dengan tour mini sekali tampil.
  Future<void> _openMenuTour(
      String menuId, String title, Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MenuTourGate(
          menuId: menuId,
          title: title,
          account: AppTour.accountKey(_user),
          child: screen,
        ),
      ),
    );
    _reloadWaliAfterReturn();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      color: AppColors.emeraldDeep,
      child: _role == 'orang_tua'
          ? const ParentDashboardScreen()
          : _isPrincipal
              ? _buildPrincipalDashboard()
              : _isGuru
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
                    memCacheWidth: ((size - 5) * 3).round(),
                    memCacheHeight: ((size - 5) * 3).round(),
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
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
              offset: Offset(0, 10 * (1 - t)), child: child),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    bg,
                    Color.alphaBlend(fg.withValues(alpha: 0.14), bg)
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: fg.withValues(alpha: 0.28)),
                boxShadow: [
                  BoxShadow(
                      color: fg.withValues(alpha: 0.16),
                      blurRadius: 9,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            fg,
                            Color.alphaBlend(
                                Colors.black.withValues(alpha: 0.18), fg)
                          ]),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: fg.withValues(alpha: 0.35),
                            blurRadius: 7,
                            offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: 15),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: fg,
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 20),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 8.6,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Grid menu kompak: tinggi ubin mengikuti isi (bukan rasio tetap
  /// yang menyisakan ruang kosong besar di bawah grid, foto HP Sandi
  /// 2026-12-18). Label tetap diberi ruang aman 2 baris sesuai skala
  /// huruf, jadi anti-overflow tanpa pas-pasan.
  Widget _menuGrid(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth < 300
            ? 3
            : (constraints.maxWidth < 380 ? 4 : 5);
        final w = (constraints.maxWidth - 8 * (cols - 1)) / cols;
        return Wrap(
          spacing: 8,
          runSpacing: 10,
          children: [
            for (final c in children) SizedBox(width: w, child: c),
          ],
        );
      },
    );
  }

  Widget _quickMenuTile(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    String? badge,
  }) {
    // Ruang label selalu 2 baris pada skala huruf saat ini: baris
    // sejajar rapi dan tidak mungkin overflow di huruf besar.
    final labelHeight = MediaQuery.textScalerOf(context).scale(9.5) * 1.15 * 2;
    return PressableScale(
      pressedScale: 0.92,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    // 42 (bukan 46): ruang aman label 2 baris di grid.
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.lerp(color, Colors.white, 0.22)!,
                          color,
                          Color.lerp(color, Colors.black, 0.14)!,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.35)),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.32),
                          blurRadius: 9,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: 22),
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
              const SizedBox(height: 5),
              SizedBox(
                height: labelHeight,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorBanner(String msg) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Text(
          msg,
          style: const TextStyle(color: Color(0xFF991B1B), fontSize: 10.6),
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
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(18),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
