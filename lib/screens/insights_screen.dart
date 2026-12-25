import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/phone_number.dart';
import '../core/role_markers.dart';
import '../core/smart_warnings.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';
import 'academic_module_screen.dart';
import 'homeroom_parent_contacts_screen.dart';
import 'principal_recap_screen.dart';
import 'role_api_screen.dart' show HomeroomScreen;

/// Pusat Wawasan per peran (ide Sandi 2026-12-19), dihitung dari
/// data/API yang sudah ada — bukan data palsu:
/// siswa: tugas belum kumpul, target belajar, lencana rajin.
/// guru: siswa belum lengkap/belum kumpul + ingatkan.
/// wali kelas: terlambat/alfa + rekap WA orang tua.
/// orang tua: ringkasan anak 7 hari terakhir.
/// kepsek: guru belum jurnal + kelas paling rajin.
/// admin: data belum lengkap, akun belum aktif, foto/WA kosong.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key, this.previewWarnings});

  /// Pratinjau/golden: tampilkan kartu Peringatan Pintar dari
  /// hasil ini tanpa memanggil API.
  final SmartWarningsResult? previewWarnings;
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  bool _loading = true;
  final List<String> _failed = [];
  final List<_Section> _sections = [];
  int _targetMinutes = 30;
  int _doneMinutes = 0;
  SmartWarningsResult? _warnings;

  String get _todayKey {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  /// Gabung hasil peringatan dari beberapa bagian peran
  /// (mis. guru + wali kelas + kepala sekolah) lalu urutkan lagi.
  void _addWarnings(SmartWarningsResult r) {
    final all = [...?_warnings?.warnings, ...r.warnings]..sort((a, b) {
        final p = b.priority.compareTo(a.priority);
        return p != 0 ? p : b.count.compareTo(a.count);
      });
    _warnings = SmartWarningsResult(
      warnings: all,
      unavailableSources: <String>{
        ...?_warnings?.unavailableSources,
        ...r.unavailableSources,
      }.toList(),
    );
  }

  String get _role => ApiClient.instance.currentRole;
  bool get _isHomeroom =>
      RoleMarkers.isHomeroom(ApiClient.instance.currentUser);
  bool get _isPrincipal =>
      RoleMarkers.isPrincipal(ApiClient.instance.currentUser);

  bool _failedHas(List<String> names) => names.any((n) => _failed.contains(n));

  /// Hadir hanya bila benar hadir: "tidak hadir"/alfa/sakit/izin
  /// BUKAN hadir walau mengandung kata "hadir".
  bool _isPresent(Map<String, dynamic> a) {
    final s = _s(a, ['status', 'keterangan']).toLowerCase();
    if (s.contains('tidak') ||
        s.contains('alfa') ||
        s.contains('alpha') ||
        s.contains('alpa') ||
        s.contains('absent') ||
        s.contains('sakit') ||
        s.contains('izin') ||
        s.contains('terlambat') ||
        s.contains('late')) {
      return false;
    }
    return s.contains('hadir') || s.contains('present') || s == 'h';
  }

  bool _taskDone(Map<String, dynamic> t) {
    for (final k in [
      'is_submitted',
      'submitted',
      'is_done',
      'done',
      'completed',
      'is_completed',
      'terkumpul',
    ]) {
      final v = t[k];
      if (v == true || v == 1 || '$v'.toLowerCase() == 'true' || '$v' == '1') {
        return true;
      }
    }
    final s = _s(t, ['status', 'submission_status']).toLowerCase();
    return s.contains('submitted') ||
        s.contains('graded') ||
        s.contains('terkumpul') ||
        s.contains('dikumpul') ||
        s.contains('selesai') ||
        s == 'done';
  }

  String get _userKey {
    final u = ApiClient.instance.currentUser ?? {};
    final raw = (u['username'] ?? u['id'] ?? u['nis'] ?? 'pengguna').toString();
    return raw.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Map<String, dynamic> _m(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : {};
  List<dynamic> _l(dynamic v) {
    if (v is List) return v;
    if (v is Map) {
      for (final k in [
        'items',
        'records',
        'logs',
        'data',
        'students',
        'users',
        'sessions',
        'requests',
        'delegations',
        'journals',
        'tasks'
      ]) {
        if (v[k] is List) return v[k] as List;
      }
    }
    return [];
  }

  String _s(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = stripHtmlInline(m[k]);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  Future<T> _safe<T>(String name, Future<T> f, T fb) async {
    try {
      return await f;
    } catch (_) {
      _failed.add(name);
      return fb;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed.clear();
      _sections.clear();
      _warnings = null;
    });
    if (widget.previewWarnings != null) {
      setState(() {
        _warnings = widget.previewWarnings;
        _loading = false;
      });
      return;
    }
    final api = ApiClient.instance;
    try {
      if (_role == 'siswa') {
        await _student(api);
      } else if (_role == 'admin') {
        await _admin(api);
      } else if (api.isParent) {
        await _parent(api);
      } else if (_role == 'guru' || _isPrincipal) {
        if (_isPrincipal) await _principal(api);
        if (_role == 'guru') {
          if (_isHomeroom) await _homeroom(api);
          await _teacher(api);
        }
      } else {
        // Peran tak dikenal/PPL: jujur, jangan disamakan siswa.
        _sections.add(_Section(
          icon: Icons.insights_rounded,
          title: 'Wawasan Peran Ini',
          subtitle: 'Pusat Wawasan khusus peran "$_role" belum tersedia. '
              'Menu lain tetap bisa dipakai seperti biasa.',
          rows: const [],
        ));
      }
    } catch (_) {
      _failed.add('wawasan');
    }
    if (mounted) setState(() => _loading = false);
  }

  // ---------- SISWA ----------
  Future<void> _student(ApiClient api) async {
    final prefs = await SharedPreferences.getInstance();
    // Kunci target per username: akun lain di HP sama tidak
    // mewarisi target/progres akun sebelumnya.
    _targetMinutes = prefs.getInt('smk_study_target_$_userKey') ?? 30;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _doneMinutes = prefs.getInt('smk_study_done_${_userKey}_$today') ?? 0;
    // Bersama, bukan berurutan (audit kecepatan 2026-12-20).
    final r = await Future.wait<dynamic>([
      _safe('tugas', api.getTasks(), <dynamic>[]),
      _safe('kehadiran', api.getAttendance(), null),
      _safe('nilai', api.getGrades(), <dynamic>[]),
    ]);
    final tasks = r[0] as List<dynamic>;
    final att = r[1];
    final grades = r[2] as List<dynamic>;
    final pending = tasks.map(_m).where((t) => !_taskDone(t)).toList()
      ..sort((a, b) {
        final da =
            dateOfFields(a, ['deadline', 'due_date', 'tenggat', 'due_at']);
        final db =
            dateOfFields(b, ['deadline', 'due_date', 'tenggat', 'due_at']);
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });
    final submitted = tasks.length - pending.length;
    _addWarnings(SmartWarnings.fromData(
      tasks: _failedHas(['tugas']) ? null : tasks,
      unavailableSources: _failedHas(['tugas']) ? ['tugas'] : const [],
    ));
    final items = _l(att).map(_m).toList();
    final present = items.where(_isPresent).length;
    final attPct = items.isEmpty ? 0 : (present * 100 ~/ items.length);
    final scores = grades.map(_m).map(gradeValueOf).whereType<num>().toList();
    final tasksFailed = _failedHas(['tugas']);
    final avg =
        scores.isEmpty ? 0 : scores.reduce((a, b) => a + b) / scores.length;
    _sections.add(_Section(
      icon: Icons.assignment_late_rounded,
      title: 'Tugas Belum Dikumpul',
      subtitle: tasksFailed
          ? 'Data tugas gagal dimuat, belum bisa dipastikan.'
          : pending.isEmpty
              ? 'Semua tugas sudah dikumpul. Hebat!'
              : '${pending.length} tugas menunggu, kerjakan yang paling dekat tenggatnya.'
                  '${pending.length > 8 ? ' Menampilkan 8 terdekat.' : ''}',
      rows: [
        for (final t in pending.take(8))
          _Row(
              _s(t, ['title', 'judul', 'name']).isEmpty
                  ? 'Tugas'
                  : _s(t, ['title', 'judul', 'name']),
              [
                _s(t, ['subject_name', 'mapel', 'subject']),
                if (dateOfFields(
                        t, ['deadline', 'due_date', 'tenggat', 'due_at']) !=
                    null)
                  'tenggat ${formatDateId(dateOfFields(t, [
                        'deadline',
                        'due_date',
                        'tenggat',
                        'due_at'
                      ]))}',
              ].where((e) => e.isNotEmpty).join(' • ')),
      ],
    ));
    _sections.add(_Section(
      icon: Icons.emoji_events_rounded,
      title: 'Lencana Rajin',
      subtitle: _failedHas(['kehadiran', 'tugas', 'nilai'])
          ? 'Sebagian data gagal dimuat, lencana belum lengkap.'
          : 'Dari kehadiran, tugas, dan nilai aslimu.',
      rows: [
        _Row(attPct >= 90 ? '🏆 Rajin Hadir' : 'Rajin Hadir',
            'kehadiran $attPct%${attPct >= 90 ? ' — lencana diraih' : ' — capai 90%'}'),
        _Row(
            tasks.isNotEmpty && pending.isEmpty
                ? '🏆 Tugas Tuntas'
                : 'Tugas Tuntas',
            '$submitted/${tasks.length} tugas terkumpul'),
        _Row(
            avg >= 85 ? '🏆 Bintang Nilai' : 'Bintang Nilai',
            scores.isEmpty
                ? 'belum ada nilai'
                : 'rata-rata ${avg.toStringAsFixed(1)}'),
      ],
    ));
  }

  Future<void> _saveTarget() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('smk_study_target_$_userKey', _targetMinutes);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setInt('smk_study_done_${_userKey}_$today', _doneMinutes);
  }

  // ---------- GURU ----------
  Future<void> _teacher(ApiClient api) async {
    final head = await Future.wait<dynamic>([
      _safe('kelas', api.getTeacherClasses(), <dynamic>[]),
      _safe('sesi hari ini', api.getTeacherSessions(date: _todayKey), null),
      _safe('tugas guru', api.getTasks(), <dynamic>[]),
    ]);
    final classes = head[0] as List<dynamic>;
    _addWarnings(SmartWarnings.fromData(
      teacherSessions: _failedHas(['sesi hari ini']) ? null : _l(head[1]),
      tasks: _failedHas(['tugas guru']) ? null : head[2] as List<dynamic>,
      // Tugas guru hanya dinilai dari field hitungan belum-kumpul
      // server; status tugasnya bukan status kumpul siswa.
      tasksAreOwnSubmissions: false,
      unavailableSources: [
        if (_failedHas(['sesi hari ini'])) 'sesi mengajar hari ini',
        if (_failedHas(['tugas guru'])) 'tugas',
      ],
    ));
    final rows = <_Row>[];
    var missing = 0;
    // Nilai 6 kelas dimuat bersama, bukan satu-satu berurutan.
    final gradeRows = await Future.wait<Map<String, dynamic>>([
      for (final raw in classes.take(6))
        _safe(
            'nilai kelas',
            api.getTeacherClassGrades(_m(raw)['id'], _m(raw)['subject_id']),
            <String, dynamic>{}),
    ]);
    var gradeIndex = 0;
    for (final raw in classes.take(6)) {
      final c = _m(raw);
      final g = gradeRows[gradeIndex++];
      for (final sRaw in _l(g['students'])) {
        final s = _m(sRaw);
        final fin = _m(s['scores'])['final_grade'];
        if (fin == null) {
          missing++;
          if (rows.length < 10) {
            rows.add(_Row(
                _s(s, ['name', 'nama']),
                '${_s(c, ['class_name'])} • ${_s(c, [
                      'subject_name'
                    ])} • nilai/tugas belum lengkap'));
          }
        }
      }
    }
    _sections.add(_Section(
      icon: Icons.assignment_ind_rounded,
      title: 'Siswa Belum Lengkap',
      subtitle: _failedHas(['kelas', 'nilai kelas'])
          ? 'Sebagian data kelas/nilai gagal dimuat, belum bisa '
              'dipastikan lengkap.'
          : missing == 0
              ? 'Semua siswa kelasmu sudah lengkap.'
                  '${classes.length > 6 ? ' (6 kelas pertama)' : ''}'
              : '$missing siswa nilai/tugasnya belum lengkap.'
                  '${classes.length > 6 ? ' Dari 6 kelas pertama.' : ''}'
                  '${rows.length >= 10 && missing > 10 ? ' Menampilkan 10 pertama.' : ''}',
      rows: rows,
      actionLabel: missing == 0 ? null : 'Ingatkan Siswa',
      onAction: missing == 0
          ? null
          : () => _remind(
              'Assalamualaikum, mohon segera lengkapi tugas/nilai yang belum selesai ya. Terima kasih.'),
    ));
  }

  Future<void> _remind(String message) async {
    try {
      await ApiClient.instance.remindStudents(message);
      if (mounted) _snack('Pengingat terkirim ke siswa.');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: message));
      if (mounted) {
        _snack(
            'Server pengingat belum siap — pesan disalin, tempel ke WA/grup kelas.');
      }
    }
  }

  // ---------- WALI KELAS ----------
  Future<void> _homeroom(ApiClient api) async {
    final now = DateTime.now();
    String fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    final r = await Future.wait<List<dynamic>>([
      _safe('kehadiran kelas', api.getHomeroomAttendance(), <dynamic>[]),
      _safe('kontak orang tua', api.getHomeroomParentContacts(), <dynamic>[]),
      _safe('siswa kelas', api.getHomeroomStudents(), <dynamic>[]),
      // Rentang semester berjalan agar "sering alfa" bermakna,
      // sama seperti layar Wali Kelas.
      _safe(
          'riwayat kehadiran',
          api.getHomeroomAttendance(
              startDate: fmt(DateTime(now.year, now.month - 5, 1)),
              endDate: fmt(now)),
          <dynamic>[]),
    ]);
    final att = r[0];
    final contacts = r[1];
    final students = r[2];
    _addWarnings(SmartWarnings.fromData(
      homeroomAttendance: _failedHas(['riwayat kehadiran']) ? null : r[3],
      parentContacts: _failedHas(['kontak orang tua']) ? null : contacts,
      homeroomStudents: _failedHas(['siswa kelas']) ? null : students,
      unavailableSources: [
        if (_failedHas(['riwayat kehadiran'])) 'riwayat kehadiran kelas',
        if (_failedHas(['kontak orang tua', 'siswa kelas'])) 'kontak orang tua',
      ],
    ));
    final late = <_Row>[];
    for (final raw in _l(att)) {
      final a = _m(raw);
      final s = _s(a, ['status', 'keterangan']).toLowerCase();
      if (s.contains('late') ||
          s.contains('terlambat') ||
          s.contains('alfa') ||
          s.contains('alpa') ||
          s.contains('absent') ||
          s.contains('alpha') ||
          s.contains('tidak hadir')) {
        late.add(_Row(
            _s(a, ['student_name', 'name', 'nama']),
            s.contains('late') || s.contains('terlambat')
                ? 'Terlambat'
                : 'Alfa'));
      }
    }
    // Gabung kontak + daftar siswa: yang BELUM punya WA juga
    // tampil (justru itu yang perlu dilengkapi wali kelas).
    final entries = <({String name, String phone})>[];
    final seenNames = <String>{};
    for (final c in contacts.map(_m)) {
      final name = _s(c, ['student_name', 'name', 'nama']);
      if (name.isEmpty) continue;
      seenNames.add(name.toLowerCase());
      entries.add((
        name: name,
        phone: _s(c, ['parent_phone', 'phone', 'whatsapp', 'wa'])
      ));
    }
    for (final st in students.map(_m)) {
      final name = _s(st, ['student_name', 'name', 'nama']);
      if (name.isEmpty || seenNames.contains(name.toLowerCase())) continue;
      seenNames.add(name.toLowerCase());
      entries.add((
        name: name,
        phone: _s(st, ['parent_phone', 'phone', 'whatsapp', 'wa'])
      ));
    }
    final withWa = entries.where((e) => e.phone.isNotEmpty).length;
    final total = entries.length;
    _sections.add(_Section(
      icon: Icons.warning_amber_rounded,
      title: 'Terlambat & Alfa',
      subtitle: _failedHas(['kehadiran kelas'])
          ? 'Data kehadiran kelas gagal dimuat.'
          : late.isEmpty
              ? 'Tidak ada catatan terlambat/alfa pada data terakhir.'
              : '${late.length} catatan perlu ditindaklanjuti.'
                  '${late.length > 10 ? ' Menampilkan 10 pertama.' : ''}',
      rows: late.take(10).toList(),
    ));
    _sections.add(_Section(
      icon: Icons.chat_rounded,
      title: 'Rekap WA Orang Tua',
      subtitle: _failedHas(['kontak orang tua', 'siswa kelas'])
          ? 'Sebagian data kontak gagal dimuat. WA terbaca $withWa dari $total siswa.'
          : total == 0
              ? 'Data kontak belum terbaca dari server.'
              : 'WA terisi $withWa dari $total siswa.'
                  '${total > 8 ? ' Menampilkan 8 pertama (belum WA didahulukan).' : ''}',
      rows: [
        for (final e in ([...entries]..sort((a, b) =>
                (a.phone.isEmpty ? 0 : 1).compareTo(b.phone.isEmpty ? 0 : 1)))
            .take(8))
          _Row(
              e.name,
              e.phone.isEmpty
                  ? 'BELUM punya WA orang tua'
                  : 'Chat WA orang tua',
              onTap: e.phone.isEmpty ? null : () => _chatWa(e.phone)),
      ],
    ));
  }

  Future<void> _chatWa(String phone) async {
    final normalized = PhoneNumber.normalize(phone);
    if (normalized == null) return _snack('Nomor WA tidak valid.');
    final uri = Uri.parse('https://wa.me/$normalized');
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && mounted) _snack('WhatsApp tidak bisa dibuka.');
  }

  // ---------- ORANG TUA ----------
  Future<void> _parent(ApiClient api) async {
    final allChildTasks = <dynamic>[];
    final kids =
        await _safe('anak', api.getParentChildren(), <Map<String, dynamic>>[]);
    for (final kid in kids) {
      final id = kid['id'] ?? kid['student_id'];
      final r = await Future.wait<List<dynamic>>([
        _safe('kehadiran anak', api.getParentChildAttendance(id), <dynamic>[]),
        _safe('tugas anak', api.getParentChildTasks(id), <dynamic>[]),
        _safe('nilai anak', api.getParentChildGrades(id), <dynamic>[]),
      ]);
      final att = r[0];
      final tasks = r[1];
      allChildTasks.addAll(tasks);
      final grades = r[2];
      final since = DateTime.now().subtract(const Duration(days: 7));
      bool recent(Map<String, dynamic> m) {
        final d = DateTime.tryParse(_s(m, ['date', 'tanggal', 'created_at']));
        return d == null || d.isAfter(since);
      }

      final attWeek = _l(att).map(_m).where(recent).toList();
      final present = attWeek.where(_isPresent).length;
      final pending = tasks.map(_m).where((t) => !_taskDone(t)).length;
      final scores = grades.map(_m).map(gradeValueOf).whereType<num>().toList();
      _sections.add(_Section(
        icon: Icons.family_restroom_rounded,
        title: 'Ringkasan ${_s(kid, ['name', 'nama'])} Minggu Ini',
        subtitle: _failedHas(['kehadiran anak', 'tugas anak', 'nilai anak'])
            ? 'Sebagian data anak gagal dimuat.'
            : '7 hari terakhir dari data sekolah.',
        rows: [
          _Row(
              'Kehadiran',
              attWeek.isEmpty
                  ? 'belum ada catatan'
                  : 'hadir $present dari ${attWeek.length} catatan'),
          _Row('Tugas belum dikumpul', '$pending tugas'),
          _Row(
              'Rata-rata nilai',
              scores.isEmpty
                  ? 'belum ada nilai'
                  : (scores.reduce((a, b) => a + b) / scores.length)
                      .toStringAsFixed(1)),
        ],
      ));
    }
    _addWarnings(SmartWarnings.fromData(
      tasks: _failedHas(['tugas anak']) ? null : allChildTasks,
      unavailableSources:
          _failedHas(['tugas anak']) ? ['tugas anak'] : const [],
    ));
    if (kids.isEmpty) {
      _sections.add(_Section(
        icon: Icons.family_restroom_rounded,
        title: 'Ringkasan Anak Minggu Ini',
        subtitle: _failedHas(['anak'])
            ? 'Data anak gagal dimuat dari server.'
            : 'Data anak belum terbaca dari server.',
        rows: const [],
      ));
    }
  }

  // ---------- KEPALA SEKOLAH ----------
  Future<void> _principal(ApiClient api) async {
    final r = await Future.wait<dynamic>([
      _safe('jurnal', api.getPrincipalJournals(date: _todayKey), <dynamic>[]),
      _safe('kehadiran', api.getPrincipalAttendance(date: _todayKey), null),
    ]);
    final journals = r[0] as List<dynamic>;
    _addWarnings(SmartWarnings.fromData(
      principalJournals: _failedHas(['jurnal']) ? null : journals,
      unavailableSources: _failedHas(['jurnal']) ? ['jurnal guru'] : const [],
    ));
    final att = r[1];
    final noJournal = <_Row>[];
    for (final raw in _l(journals)) {
      final j = _m(raw);
      // Sama persis dengan Peringatan Pintar/Rekap: status yang
      // tidak dikirim server tidak dituduh belum diisi.
      final filled = SmartWarnings.journalFilledOf(j);
      if (filled == false) {
        noJournal.add(_Row(
            _s(j, ['teacher_name', 'teacher', 'name']),
            '${_s(j, ['class_name'])} • ${_s(j, [
                  'subject_name'
                ])} • jurnal belum diisi'));
      }
    }
    final classRows = <({String name, double pct})>[];
    void scan(dynamic v) {
      if (v is Map) {
        final m = _m(v);
        final name = _s(m, ['class_name', 'name']);
        final present = num.tryParse(_s(m, ['present', 'hadir'])) ?? 0;
        final total =
            num.tryParse(_s(m, ['total', 'students_total', 'total_roster'])) ??
                0;
        if (name.isNotEmpty && total > 0) {
          classRows.add((name: name, pct: present * 100 / total));
        }
        for (final x in m.values) {
          scan(x);
        }
      } else if (v is List) {
        for (final x in v) {
          scan(x);
        }
      }
    }

    scan(att);
    classRows.sort((a, b) => b.pct.compareTo(a.pct));
    _sections.add(_Section(
      icon: Icons.menu_book_rounded,
      title: 'Guru Belum Isi Jurnal',
      subtitle: _failedHas(['jurnal'])
          ? 'Data jurnal gagal dimuat, belum bisa dipastikan.'
          : noJournal.isEmpty
              ? 'Semua jurnal terbaca sudah terisi.'
              : '${noJournal.length} sesi jurnalnya belum terisi.'
                  '${noJournal.length > 10 ? ' Menampilkan 10 pertama.' : ''}',
      rows: noJournal.take(10).toList(),
    ));
    _sections.add(_Section(
      icon: Icons.emoji_events_rounded,
      title: 'Kelas Paling Rajin',
      subtitle: _failedHas(['kehadiran'])
          ? 'Data kehadiran gagal dimuat.'
          : classRows.isEmpty
              ? 'Data kehadiran per kelas belum terbaca.'
              : 'Urutan kehadiran tertinggi.',
      rows: [
        for (final c in classRows.take(5))
          _Row(c.name, 'kehadiran ${c.pct.toStringAsFixed(0)}%'),
      ],
    ));
  }

  // ---------- ADMIN ----------
  Future<void> _admin(ApiClient api) async {
    final r = await Future.wait<List<dynamic>>([
      _safe('pengguna', api.getAdminUsers(perPage: 200), <dynamic>[]),
      _safe('siswa', api.getAdminList('/admin/students'), <dynamic>[]),
    ]);
    final users = r[0];
    final students = r[1];
    _addWarnings(SmartWarnings.fromData(
      homeroomStudents: _failedHas(['siswa']) ? null : students,
      unavailableSources: _failedHas(['siswa']) ? ['data siswa'] : const [],
    ));
    bool empty(Map<String, dynamic> m, List<String> keys) =>
        _s(m, keys).isEmpty;
    final inactive = users.map(_m).where((u) {
      final v = u['is_active'] ?? u['active'];
      return v == false || v == 0 || '$v' == '0';
    }).toList();
    final noPhoto = students
        .map(_m)
        .where((s) => empty(s, ['photo_url', 'photo', 'foto']))
        .toList();
    final noWa = students
        .map(_m)
        .where((s) =>
            empty(s, ['parent_phone', 'phone', 'whatsapp', 'wa', 'no_hp']))
        .toList();
    _sections.add(_Section(
      icon: Icons.admin_panel_settings_rounded,
      title: 'Data Belum Lengkap',
      subtitle: _failedHas(['pengguna', 'siswa'])
          ? 'Sebagian data gagal dimuat: ${students.length} siswa, '
              '${users.length} akun terbaca.'
          : 'Dari ${students.length} siswa dan ${users.length} akun '
              'terbaca (maks 200 akun pertama).',
      rows: [
        _Row('Akun belum aktif', '${inactive.length} akun'),
        _Row('Foto siswa kosong', '${noPhoto.length} siswa'),
        _Row('WA/HP kosong', '${noWa.length} siswa'),
        for (final s in noPhoto.take(5))
          _Row(_s(s, ['name', 'nama']), 'foto belum ada'),
        for (final u in inactive.take(5))
          _Row(_s(u, ['name', 'nama', 'username']), 'akun belum aktif'),
      ],
    ));
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: premiumAppBar(title: 'Pusat Wawasan'),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: AppResponsive.pagePadding(context, bottom: 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [
                          AppColors.emeraldDeep,
                          AppColors.emeraldMain,
                        ]),
                        borderRadius: BorderRadius.circular(20),
                        border:
                            Border.all(color: AppColors.goldMain, width: 0.8),
                      ),
                      child: const Row(children: [
                        Icon(Icons.insights_rounded,
                            color: AppColors.goldLight, size: 30),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Wawasan dari data asli sekolah, khusus peranmu.',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13),
                          ),
                        ),
                      ]),
                    ),
                    if (_failed.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                          'Sebagian data gagal dimuat: ${_failed.toSet().join(', ')}.',
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.goldDark)),
                    ],
                    if (_warnings != null) ...[
                      const SizedBox(height: 10),
                      _warningsCard(dark),
                    ],
                    if (_role == 'siswa') ...[
                      const SizedBox(height: 10),
                      _targetCard(dark),
                    ],
                    for (final s in _sections) ...[
                      const SizedBox(height: 10),
                      _sectionCard(s, dark),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  IconData _warningIcon(SmartWarningKind kind) => switch (kind) {
        SmartWarningKind.journalMissing => Icons.menu_book_rounded,
        SmartWarningKind.frequentAbsent => Icons.person_off_rounded,
        SmartWarningKind.parentWaMissing => Icons.chat_rounded,
        SmartWarningKind.taskPending => Icons.assignment_late_rounded,
      };

  /// Ketuk peringatan membuka layar terkait yang sudah ada.
  void _openWarning(SmartWarning w) {
    final Widget? target = switch (w.routeKey) {
      'jurnal' => _isPrincipal
          ? const PrincipalRecapScreen()
          : const AcademicModuleScreen(
              type: AcademicModuleType.teacherSessions, title: 'Sesi Mengajar'),
      'kehadiran' => const HomeroomScreen(),
      'wa-ortu' => HomeroomParentContactsScreen(adminMode: _role == 'admin'),
      'tugas' => const AcademicModuleScreen(
          type: AcademicModuleType.tasks, title: 'Tugas & PR'),
      _ => null,
    };
    if (target == null) return;
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => target))
        .then((_) {
      if (mounted && widget.previewWarnings == null) _load();
    });
  }

  Widget _warningsCard(bool dark) {
    final result = _warnings!;
    return PremiumCard(
      padding: const EdgeInsets.all(12),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [
                  AppColors.goldDark,
                  AppColors.goldMain,
                ]),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.notifications_active_rounded,
                  color: Colors.white, size: 19),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Peringatan Pintar',
                        style: TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 13.5)),
                    Text(
                      result.isEmpty
                          ? 'Tidak ada peringatan dari data yang terbaca.'
                          : '${result.warnings.length} jenis peringatan, '
                              '${result.totalCount} perlu ditindaklanjuti. '
                              'Ketuk untuk membuka layarnya.',
                      style: TextStyle(
                          fontSize: 11,
                          color:
                              dark ? Colors.white70 : AppColors.textSecondary),
                    ),
                  ]),
            ),
            if (!result.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: AppColors.goldLight, width: 0.7),
                ),
                child: Text('${result.totalCount}',
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: AppColors.goldDark)),
              ),
          ]),
          for (final w in result.warnings) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _openWarning(w),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: dark
                      ? Colors.white.withValues(alpha: 0.05)
                      : AppColors.goldSoft.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.goldLight, width: 0.7),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(_warningIcon(w.kind),
                          size: 20, color: AppColors.goldDark),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${w.title} (${w.count})',
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900)),
                              Text(w.detail,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: dark
                                          ? Colors.white70
                                          : AppColors.textSecondary)),
                              for (final name in w.names.take(3))
                                Text('• $name',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700)),
                              if (w.names.length > 3)
                                Text('+${w.names.length - 3} lainnya',
                                    style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppColors.goldDark,
                                        fontWeight: FontWeight.w800)),
                            ]),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 18),
                    ]),
              ),
            ),
          ],
          if (result.unavailableSources.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 15, color: AppColors.goldDark),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Data belum tersedia: '
                  '${result.unavailableSources.join(', ')}. '
                  'Bagian itu belum dinilai, bukan berarti aman.',
                  style: const TextStyle(
                      fontSize: 10.8, color: AppColors.goldDark),
                ),
              ),
            ]),
          ],
        ]),
      ),
    );
  }

  Widget _targetCard(bool dark) {
    final pct = _targetMinutes == 0
        ? 0.0
        : (_doneMinutes / _targetMinutes).clamp(0.0, 1.0);
    return PremiumCard(
      padding: const EdgeInsets.all(12),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.track_changes_rounded, color: AppColors.emeraldMain),
            SizedBox(width: 8),
            Expanded(
                child: Text('Target Belajar Hari Ini',
                    style: TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 13.5))),
          ]),
          const SizedBox(height: 6),
          Text('Sudah $_doneMinutes dari $_targetMinutes menit.',
              style: const TextStyle(fontSize: 11.5)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
              value: pct,
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
              color: AppColors.goldMain,
              backgroundColor: AppColors.emeraldSoft),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in [15, 30, 45, 60])
              ChoiceChip(
                label: Text('$m mnt'),
                selected: _targetMinutes == m,
                onSelected: (_) async {
                  setState(() => _targetMinutes = m);
                  await _saveTarget();
                },
              ),
            FilledButton.icon(
              onPressed: () async {
                setState(() => _doneMinutes += 15);
                await _saveTarget();
                if (mounted) _snack('Bagus! +15 menit belajar tercatat.');
              },
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('+15 menit'),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _sectionCard(_Section s, bool dark) {
    return PremiumCard(
      padding: const EdgeInsets.all(12),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(s.icon, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w900, fontSize: 13.5)),
                    Text(s.subtitle,
                        style: TextStyle(
                            fontSize: 11,
                            color: dark
                                ? Colors.white70
                                : AppColors.textSecondary)),
                  ]),
            ),
          ]),
          if (s.rows.isNotEmpty) const SizedBox(height: 8),
          for (final r in s.rows)
            InkWell(
              onTap: r.onTap,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                child: Row(children: [
                  const Icon(Icons.circle, size: 6, color: AppColors.goldMain),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(r.title.isEmpty ? '-' : r.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700))),
                  const SizedBox(width: 8),
                  Flexible(
                      child: Text(r.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                              fontSize: 11,
                              color: dark
                                  ? Colors.white70
                                  : AppColors.textSecondary))),
                  if (r.onTap != null)
                    const Icon(Icons.chevron_right_rounded, size: 17),
                ]),
              ),
            ),
          if (s.actionLabel != null) ...[
            const SizedBox(height: 10),
            PremiumPrimaryButton(
              label: s.actionLabel!,
              icon: Icons.notifications_active_rounded,
              onPressed: s.onAction,
            ),
          ],
        ]),
      ),
    );
  }
}

class _Section {
  const _Section({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.rows,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final List<_Row> rows;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class _Row {
  const _Row(this.title, this.subtitle, {this.onTap});
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
}
