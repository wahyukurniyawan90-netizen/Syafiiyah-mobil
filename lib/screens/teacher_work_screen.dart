import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_queue.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Ruang kerja guru: isi jurnal langsung, presensi kelas, dan
/// antrean offline — premium hijau-emas, kompak, responsif.
///
/// Kejujuran status (aturan Sandi): kiriman masuk [OfflineQueue]
/// per akun lalu langsung dicoba kirim. Online + endpoint ada =
/// terkirim. Offline = antre "Menunggu terkirim". Endpoint simpan
/// belum ada di server (404/405/501) = antre "Menunggu server",
/// TIDAK diklaim terkirim, tidak hilang, bisa dikirim lagi manual
/// dari tab Antrean Offline sesudah server siap.
///
/// Konstruktor pratinjau ([previewSessions] dkk) hanya untuk
/// screenshot/golden: berlabel "PRATINJAU DATA CONTOH", tidak
/// memanggil API, tidak mengirim apa pun. Bawaan = API asli.
class TeacherWorkScreen extends StatefulWidget {
  final List<Map<String, dynamic>>? previewSessions;
  final List<Map<String, dynamic>>? previewClasses;
  final List<Map<String, dynamic>>? previewStudents;
  final List<OfflineQueueItem>? previewQueueItems;
  final int initialTab;

  /// Antrean suntikan untuk tes; bawaan antrean akun login.
  final OfflineQueue? queueOverride;

  const TeacherWorkScreen({
    super.key,
    this.previewSessions,
    this.previewClasses,
    this.previewStudents,
    this.previewQueueItems,
    this.initialTab = 0,
    this.queueOverride,
  });

  bool get isPreview =>
      previewSessions != null ||
      previewClasses != null ||
      previewStudents != null ||
      previewQueueItems != null;

  @override
  State<TeacherWorkScreen> createState() => _TeacherWorkScreenState();
}

// ---------- Helper fleksibel field server (dipakai juga tes) ----------

Map<String, dynamic> _mapOf(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

String _nestedName(dynamic v) =>
    v is Map ? cleanField(_mapOf(v), ['name', 'nama', 'title']) : '';

/// Daftar dari respons apa pun: list langsung atau map terbungkus
/// sessions/items/data/students/records/classes/... Map ringkasan
/// tanpa daftar = kosong jujur, bukan 1 kartu palsu.
List<Map<String, dynamic>> teacherWorkItems(dynamic res) {
  if (res is List) {
    return res.whereType<Map>().map(_mapOf).toList();
  }
  if (res is Map) {
    for (final k in [
      'sessions',
      'items',
      'data',
      'students',
      'records',
      'classes',
      'results',
      'attendance',
      'journals',
    ]) {
      if (res[k] is List) {
        return (res[k] as List).whereType<Map>().map(_mapOf).toList();
      }
    }
  }
  return [];
}

String teacherSessionSubject(Map<String, dynamic> s) {
  final v = cleanField(s, ['subject_name', 'nama_mapel', 'mapel']);
  return v.isNotEmpty
      ? v
      : (_nestedName(s['subject']).isNotEmpty
          ? _nestedName(s['subject'])
          : 'Pelajaran');
}

String teacherSessionClass(Map<String, dynamic> s) {
  final v = cleanField(s, ['class_name', 'nama_kelas', 'kelas']);
  if (v.isNotEmpty) return v;
  final nested = _nestedName(s['class']);
  return nested.isNotEmpty ? nested : _nestedName(s['school_class']);
}

String teacherSessionTime(Map<String, dynamic> s) {
  String hm(dynamic v) {
    final t = (v ?? '').toString().trim();
    return t.length >= 5 ? t.substring(0, 5) : t;
  }

  final start = hm(s['start_time'] ?? s['jam_mulai'] ?? s['start']);
  final end = hm(s['end_time'] ?? s['jam_selesai'] ?? s['end']);
  if (start.isEmpty) return end;
  return end.isEmpty ? start : '$start–$end';
}

bool teacherJournalFilled(Map<String, dynamic> s) {
  final flag =
      s['journal_filled'] ?? s['has_journal'] ?? s['is_journal_filled'];
  if (flag == true ||
      (flag is num && flag != 0) ||
      const {'1', 'true', 'ya'}.contains('${flag ?? ''}'.toLowerCase())) {
    return true;
  }
  final j = s['journal'];
  if (j is Map &&
      j.values.any((v) => stripHtmlInline(v).isNotEmpty && v != false)) {
    return true;
  }
  if (j is String && stripHtmlInline(j).isNotEmpty) return true;
  for (final k in ['journal_note', 'journal_content', 'catatan_jurnal']) {
    if (stripHtmlInline(s[k]).isNotEmpty) return true;
  }
  return false;
}

String teacherSessionLabel(Map<String, dynamic> s) {
  final cls = teacherSessionClass(s);
  final time = teacherSessionTime(s);
  return [
    if (time.isNotEmpty) time,
    cls.isEmpty
        ? teacherSessionSubject(s)
        : '${teacherSessionSubject(s)} • $cls',
    teacherJournalFilled(s) ? 'jurnal terisi' : 'jurnal belum diisi',
  ].join(' • ');
}

String teacherSessionShort(Map<String, dynamic> s) {
  final subject = teacherSessionSubject(s);
  final m = RegExp(r'\(([A-Za-z0-9/\-]+)\)').firstMatch(subject);
  if (m != null) return m.group(1)!;
  final words = subject.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  return words.length <= 2 ? subject : words.take(2).join(' ');
}

dynamic teacherClassId(Map<String, dynamic> c) =>
    c['id'] ?? c['class_id'] ?? _mapOf(c['class'])['id'];

String teacherClassLabel(Map<String, dynamic> c) {
  final name = cleanField(c, ['class_name', 'name', 'nama_kelas', 'kelas']);
  final subject = cleanField(c, ['subject_name', 'nama_mapel']);
  final base = name.isNotEmpty
      ? name
      : (_nestedName(c['class']).isNotEmpty
          ? _nestedName(c['class'])
          : 'Kelas');
  return subject.isEmpty ? base : '$base • $subject';
}

dynamic teacherStudentId(Map<String, dynamic> s) =>
    s['student_id'] ?? s['id'] ?? _mapOf(s['student'])['id'];

String teacherStudentName(Map<String, dynamic> s) {
  final v = cleanField(s, ['name', 'nama', 'student_name', 'full_name']);
  if (v.isNotEmpty) return v;
  final nested = _nestedName(s['student']);
  return nested.isNotEmpty ? nested : 'Siswa';
}

/// Status presensi baku yang dikirim ke server.
const teacherAttendanceStatuses = <(String, String)>[
  ('present', 'Hadir'),
  ('permit', 'Izin'),
  ('sick', 'Sakit'),
  ('absent', 'Alfa'),
  ('late', 'Terlambat'),
];

/// Status server apa pun (Inggris/Indonesia) -> nilai baku.
/// Kosong/tidak dikenal = hadir (bawaan tandai kelas).
String teacherAttendanceValue(dynamic raw) {
  switch ((raw ?? '').toString().trim().toLowerCase()) {
    case 'permit':
    case 'izin':
    case 'permission':
      return 'permit';
    case 'sick':
    case 'sakit':
      return 'sick';
    case 'absent':
    case 'alpa':
    case 'alfa':
    case 'alpha':
      return 'absent';
    case 'late':
    case 'terlambat':
      return 'late';
    default:
      return 'present';
  }
}

String _isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _monthNames = [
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

String teacherWorkDateLabel(DateTime d) =>
    '${d.day} ${_monthNames[d.month - 1]} ${d.year}';

int? _sessionMinutes(dynamic v) {
  final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch('${v ?? ''}');
  return m == null ? null : int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
}

/// Sesi ini benar-benar sesi HARI INI (tanggal HP)? Field
/// tanggal/hari dari server bila ada harus cocok; tanpa field
/// itu sesi dianggap dari permintaan tanggal hari ini.
bool teacherSessionIsToday(Map<String, dynamic> s, DateTime now) {
  final rawDate =
      '${s['date'] ?? s['tanggal'] ?? s['session_date'] ?? ''}'.trim();
  if (rawDate.isNotEmpty) {
    final d = DateTime.tryParse(rawDate.replaceFirst(' ', 'T'));
    if (d != null) {
      return d.year == now.year && d.month == now.month && d.day == now.day;
    }
    if (rawDate.length >= 10) return rawDate.substring(0, 10) == _isoDate(now);
  }
  final dayRaw = s['day_id'] ?? s['id_hari'] ?? s['hari_id'] ?? s['weekday'];
  final dayId = dayRaw is num
      ? dayRaw.toInt()
      : int.tryParse('${dayRaw ?? ''}'.trim());
  if (dayId != null && dayId >= 1 && dayId <= 7) {
    return dayId == now.weekday;
  }
  const dayNames = [
    'senin',
    'selasa',
    'rabu',
    'kamis',
    'jumat',
    'sabtu',
    'minggu'
  ];
  final dayName =
      '${s['day'] ?? s['hari'] ?? s['day_name'] ?? ''}'.trim().toLowerCase();
  if (dayNames.contains(dayName)) {
    return dayName == dayNames[now.weekday - 1];
  }
  return true;
}

/// Indeks sesi bawaan: sesi hari ini yang sedang berlangsung,
/// kalau tidak ada yang berikutnya hari ini, kalau semua sudah
/// lewat sesi terakhir hari ini. Bukan asal sesi pertama
/// daftar (tes Vivo 2026-12-25).
int? teacherTodaySessionIndex(
    List<Map<String, dynamic>> sessions, DateTime now) {
  final today = <int>[
    for (var i = 0; i < sessions.length; i++)
      if (teacherSessionIsToday(sessions[i], now)) i,
  ];
  if (today.isEmpty) return null;
  final nowMin = now.hour * 60 + now.minute;
  int? startOf(int i) => _sessionMinutes(
      sessions[i]['start_time'] ?? sessions[i]['jam_mulai'] ?? sessions[i]['start']);
  int? endOf(int i) => _sessionMinutes(
      sessions[i]['end_time'] ?? sessions[i]['jam_selesai'] ?? sessions[i]['end']);
  for (final i in today) {
    final a = startOf(i);
    final b = endOf(i);
    if (a != null && b != null && nowMin >= a && nowMin < b) return i;
  }
  final upcoming = today.where((i) {
    final a = startOf(i);
    return a != null && a > nowMin;
  }).toList()
    ..sort((x, y) => startOf(x)!.compareTo(startOf(y)!));
  if (upcoming.isNotEmpty) return upcoming.first;
  final past = today.where((i) => startOf(i) != null).toList()
    ..sort((x, y) => startOf(y)!.compareTo(startOf(x)!));
  return past.isNotEmpty ? past.first : today.first;
}

/// Indeks kelas presensi yang cocok dengan sesi terpilih
/// (id kelas dulu, nama kelas cadangan).
int? teacherClassIndexForSession(List<Map<String, dynamic>> classes,
    Map<String, dynamic>? session) {
  if (session == null || classes.isEmpty) return null;
  final sessionClassId =
      '${session['class_id'] ?? _mapOf(session['class'])['id'] ?? ''}';
  if (sessionClassId.isNotEmpty && sessionClassId != 'null') {
    for (var i = 0; i < classes.length; i++) {
      if ('${teacherClassId(classes[i])}' == sessionClassId) return i;
    }
  }
  final sessionClass = teacherSessionClass(session).trim().toLowerCase();
  if (sessionClass.isEmpty) return null;
  for (var i = 0; i < classes.length; i++) {
    final name = cleanField(classes[i], ['class_name', 'name', 'nama_kelas', 'kelas'])
        .trim()
        .toLowerCase();
    if (name.isNotEmpty && name == sessionClass) return i;
  }
  return null;
}

class _TeacherWorkScreenState extends State<TeacherWorkScreen> {
  late int _tab;
  late final OfflineQueue _queue;
  final _journalFormKey = GlobalKey<FormState>();
  final _materialCtrl = TextEditingController();
  final _activitiesCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  bool _loading = true;
  String? _sessionsError;
  String? _classesError;
  List<Map<String, dynamic>> _sessions = [];
  List<Map<String, dynamic>> _classes = [];
  int? _sessionIndex;
  String _journalStatus = 'completed';
  bool _journalSending = false;

  int? _classIndex;

  /// Pilihan guru sendiri tidak ditimpa pilihan bawaan sesi
  /// hari ini saat data dimuat ulang.
  bool _sessionChosenByUser = false;
  bool _classChosenByUser = false;
  bool _attendanceDateChosenByUser = false;

  /// Isi jurnal yang barusan disimpan + statusnya, tetap
  /// tampil sesudah simpan (bukan form kosong membingungkan).
  String? _journalSavedStatus;
  bool _journalSavedOk = false;

  DateTime _attendanceDate = DateTime.now();
  bool _studentsLoading = false;
  String? _studentsError;
  List<Map<String, dynamic>> _students = [];
  final Map<String, String> _marks = {};
  bool _attendanceSending = false;
  bool _queueSending = false;

  bool get _preview => widget.isPreview;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 2);
    _queue = widget.queueOverride ?? ApiClient.instance.offlineQueue();
    _queue.addListener(_onQueueChanged);
    if (_preview) {
      _sessions = widget.previewSessions ?? const [];
      _classes = widget.previewClasses ?? const [];
      _students = widget.previewStudents ?? const [];
      _applyTodayDefaults();
      _resetMarks();
      _loading = false;
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _queue.removeListener(_onQueueChanged);
    _materialCtrl.dispose();
    _activitiesCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _onQueueChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    await _queue.load();
    // Sesi + kelas dimuat terpisah: satu gagal tidak menjatuhkan
    // yang lain, errornya tampil jujur per bagian.
    Future<void> sessions() async {
      try {
        final res = await ApiClient.instance
            .getTeacherSessions(date: _isoDate(DateTime.now()));
        if (!mounted) return;
        setState(() {
          _sessions = teacherWorkItems(res)
              .where((s) => s['is_break'] != true && s['type'] != 'break')
              .toList();
          _sessionsError = null;
        });
      } catch (e) {
        if (mounted) setState(() => _sessionsError = e.toString());
      }
    }

    Future<void> classes() async {
      try {
        final res = await ApiClient.instance.getTeacherClasses();
        if (!mounted) return;
        setState(() {
          _classes = teacherWorkItems(res);
          _classesError = null;
        });
      } catch (e) {
        if (mounted) setState(() => _classesError = e.toString());
      }
    }

    await Future.wait([sessions(), classes()]);
    if (!mounted) return;
    final prevClassIndex = _classIndex;
    setState(() {
      _loading = false;
      _applyTodayDefaults();
      if (_classIndex != prevClassIndex && prevClassIndex != null) {
        _students = [];
        _marks.clear();
      }
    });
    if (_classIndex != null && _students.isEmpty) _loadStudents();
    // Kesempatan kirim antrean lama saat layar dibuka (online lagi).
    _queue.flush();
  }

  /// Bawaan jurnal + presensi = sesi hari ini (tanggal HP):
  /// sesi yang sedang/berikutnya berlangsung, dan kelas
  /// presensi mengikuti kelas sesi itu. Pilihan guru sendiri
  /// tidak ditimpa.
  void _applyTodayDefaults() {
    final now = DateTime.now();
    if (!_sessionChosenByUser) {
      _sessionIndex = teacherTodaySessionIndex(_sessions, now) ??
          (_sessions.isEmpty ? null : 0);
      if (_sessionIndex != null) {
        _prefillJournalFromSession(_sessions[_sessionIndex!]);
      }
    }
    if (!_classChosenByUser) {
      final session = _sessionIndex != null &&
              _sessionIndex! < _sessions.length
          ? _sessions[_sessionIndex!]
          : null;
      _classIndex = teacherClassIndexForSession(_classes, session) ??
          (_classes.isEmpty ? null : _classIndex ?? 0);
    }
    if (_classIndex != null && _classIndex! >= _classes.length) {
      _classIndex = _classes.isEmpty ? null : 0;
    }
    if (!_attendanceDateChosenByUser) {
      _attendanceDate = DateTime(now.year, now.month, now.day);
    }
  }

  /// Jurnal sesi yang sudah terisi di server ditampilkan lagi
  /// di form (tidak kosong), selama guru belum mengetik apa pun
  /// atau memang pindah sesi.
  void _prefillJournalFromSession(Map<String, dynamic> session,
      {bool force = false}) {
    final j = _mapOf(session['journal']);
    String pick(List<String> keys) {
      for (final k in keys) {
        final v = stripHtmlInline(j[k] ?? session[k]);
        if (v.isNotEmpty) return v;
      }
      return '';
    }

    final material = pick(['material', 'materi', 'journal_material']);
    final activities =
        pick(['activities', 'kegiatan', 'activity', 'journal_activities']);
    final note = pick(['note', 'catatan', 'journal_note']);
    if (!force &&
        (_materialCtrl.text.trim().isNotEmpty ||
            _activitiesCtrl.text.trim().isNotEmpty ||
            _noteCtrl.text.trim().isNotEmpty)) {
      return;
    }
    if (material.isNotEmpty || force) _materialCtrl.text = material;
    if (activities.isNotEmpty || force) _activitiesCtrl.text = activities;
    if (note.isNotEmpty || force) _noteCtrl.text = note;
  }

  void _resetMarks() {
    _marks.clear();
    for (final s in _students) {
      final id = teacherStudentId(s);
      if (id == null) continue;
      _marks['$id'] = teacherAttendanceValue(
          s['status'] ?? s['attendance_status'] ?? s['kehadiran']);
    }
  }

  Future<void> _loadStudents() async {
    if (_preview || _classIndex == null) return;
    final cls = _classes[_classIndex!];
    final classId = teacherClassId(cls);
    if (classId == null) {
      setState(() => _studentsError =
          'Kelas ini tidak punya id dari server, presensi belum bisa dimuat.');
      return;
    }
    setState(() {
      _studentsLoading = true;
      _studentsError = null;
    });
    try {
      // Utama: GET attendance (terbukti hidup, siswa + status hari itu).
      final res = await ApiClient.instance
          .getTeacherClassAttendance(classId, _isoDate(_attendanceDate));
      var students = teacherWorkItems(res);
      if (students.isEmpty) {
        // Cadangan fleksibel: daftar siswa kelas.
        try {
          students = teacherWorkItems(
              await ApiClient.instance.getTeacherClassStudents(classId));
        } catch (_) {
          // Tetap kosong jujur dari attendance.
        }
      }
      if (!mounted) return;
      setState(() {
        _students = students;
        _resetMarks();
        _studentsLoading = false;
      });
    } catch (e) {
      // Attendance gagal: coba daftar siswa sebelum menyerah.
      try {
        final students = teacherWorkItems(
            await ApiClient.instance.getTeacherClassStudents(classId));
        if (!mounted) return;
        setState(() {
          _students = students;
          _resetMarks();
          _studentsLoading = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _studentsError = e.toString();
          _studentsLoading = false;
        });
      }
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// Pesan jujur sesudah enqueue + coba kirim langsung.
  void _reportResult(OfflineQueueEnqueueResult result, String what) {
    if (result.sent) {
      _snack('$what terkirim ke server.');
    } else if (result.waitingServer) {
      _snack('$what tersimpan di antrean: server belum menyediakan '
          'endpoint simpan. Belum terkirim — kirim lagi dari tab '
          'Antrean Offline sesudah server siap.');
    } else if (result.failed) {
      _snack('$what ditolak server: ${result.item.lastError}. '
          'Kiriman tetap ada di tab Antrean Offline.');
    } else {
      _snack('$what tersimpan di antrean offline dan akan dikirim '
          'saat jaringan kembali. Lihat tab Antrean Offline.');
    }
  }

  Future<void> _submitJournal() async {
    if (_preview) {
      _snack('Pratinjau data contoh: jurnal tidak dikirim.');
      return;
    }
    if (!_journalFormKey.currentState!.validate()) return;
    if (_sessionIndex == null) {
      _snack('Pilih sesi mengajar hari ini dulu.');
      return;
    }
    final s = _sessions[_sessionIndex!];
    final date = (s['date'] ?? s['tanggal'] ?? _isoDate(DateTime.now()))
        .toString()
        .split(' ')
        .first;
    final body = <String, dynamic>{
      'session_id': s['session_id'] ?? s['id'],
      'schedule_id': s['schedule_id'] ?? s['id'],
      'date': date,
      'class_id': s['class_id'] ?? _mapOf(s['class'])['id'],
      'class_name': teacherSessionClass(s),
      'subject_id': s['subject_id'] ?? _mapOf(s['subject'])['id'],
      'subject_name': teacherSessionSubject(s),
      'material': _materialCtrl.text.trim(),
      'activities': _activitiesCtrl.text.trim(),
      'note': _noteCtrl.text.trim(),
      'status': _journalStatus,
    }..removeWhere((_, v) => v == null || (v is String && v.isEmpty));
    final key = OfflineQueue.stableKey(OfflineQueueKind.jurnal, [
      ApiClient.instance.offlineAccountKey,
      date,
      body['session_id'],
      body['schedule_id'],
      body['material'],
      body['activities'],
      body['note'],
      body['status'],
    ]);
    setState(() => _journalSending = true);
    try {
      final result = await _queue.enqueue(
        kind: OfflineQueueKind.jurnal,
        title: 'Jurnal ${teacherSessionSubject(s)}'
            '${teacherSessionClass(s).isEmpty ? '' : ' • ${teacherSessionClass(s)}'}',
        endpoint: '/teacher/journals',
        body: body,
        idempotencyKey: key,
      );
      if (!mounted) return;
      _reportResult(result, 'Jurnal');
      // Isi yang barusan disimpan tetap tampil di form +
      // banner status jelas; jangan dikosongkan (guru bingung
      // mengira belum tersimpan). Sesi ditandai terisi lokal.
      final jam =
          '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}';
      setState(() {
        _journalSavedOk = result.sent;
        _journalSavedStatus = result.sent
            ? 'Jurnal tersimpan di server pukul $jam untuk '
                '${teacherSessionSubject(s)}'
                '${teacherSessionClass(s).isEmpty ? '' : ' • ${teacherSessionClass(s)}'}. '
                'Isi di bawah adalah yang barusan disimpan; ubah '
                'lalu simpan lagi bila perlu.'
            : result.waitingServer
                ? 'Jurnal tersimpan di antrean HP pukul $jam, belum '
                    'terkirim ke server. Isi di bawah tetap tampil; '
                    'kirim lagi dari tab Antrean Offline sesudah '
                    'server siap.'
                : result.failed
                    ? 'Jurnal ditolak server dan tetap ada di tab '
                        'Antrean Offline. Isi di bawah tidak hilang.'
                    : 'Jurnal tersimpan di antrean offline pukul $jam '
                        'dan akan dikirim saat jaringan kembali. Isi '
                        'di bawah tetap tampil.';
        if (result.sent && _sessionIndex != null) {
          _sessions[_sessionIndex!] = {
            ..._sessions[_sessionIndex!],
            'journal_filled': true,
            'journal': {
              'material': _materialCtrl.text.trim(),
              'activities': _activitiesCtrl.text.trim(),
              'note': _noteCtrl.text.trim(),
            },
          };
        }
      });
    } on OfflineQueueRejected catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _journalSending = false);
    }
  }

  Future<void> _submitAttendance() async {
    if (_preview) {
      _snack('Pratinjau data contoh: presensi tidak dikirim.');
      return;
    }
    if (_classIndex == null || _students.isEmpty) {
      _snack('Pilih kelas dan muat daftar siswa dulu.');
      return;
    }
    final cls = _classes[_classIndex!];
    final classId = teacherClassId(cls);
    final records = <Map<String, dynamic>>[
      for (final s in _students)
        if (teacherStudentId(s) != null)
          {
            'student_id': teacherStudentId(s),
            'status': _marks['${teacherStudentId(s)}'] ?? 'present',
          },
    ];
    if (classId == null || records.isEmpty) {
      _snack('Data kelas/siswa dari server belum lengkap.');
      return;
    }
    final date = _isoDate(_attendanceDate);
    // Ikat presensi ke sesi jam hari ini (pantauan bolos jam):
    // sesi kelas ini yang sedang berlangsung, atau yang
    // terakhir lewat, atau sesi pertama kelas ini.
    Map<String, dynamic>? session;
    if (date == _isoDate(DateTime.now())) {
      final mine = _sessions.where((x) =>
          '${x['class_id'] ?? _mapOf(x['class'])['id']}' == '$classId');
      final nowMin = DateTime.now().hour * 60 + DateTime.now().minute;
      int? mins(dynamic v) {
        final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch('${v ?? ''}');
        return m == null
            ? null
            : int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
      }

      for (final x in mine) {
        final a = mins(x['start_time'] ?? x['jam_mulai'] ?? x['start']);
        final b = mins(x['end_time'] ?? x['jam_selesai'] ?? x['end']);
        if (a != null && b != null && nowMin >= a && nowMin <= b) {
          session = x;
          break;
        }
        if (a != null && a <= nowMin) session = x;
      }
      session ??= mine.isEmpty ? null : mine.first;
    }
    final scheduleId = session?['schedule_id'] ?? session?['id'];
    final subjectId =
        session?['subject_id'] ?? _mapOf(session?['subject'])['id'];
    final key = OfflineQueue.stableKey(OfflineQueueKind.presensi, [
      ApiClient.instance.offlineAccountKey,
      classId,
      date,
      scheduleId,
      records.map((r) => '${r['student_id']}:${r['status']}').join(','),
    ]);
    setState(() => _attendanceSending = true);
    try {
      final result = await _queue.enqueue(
        kind: OfflineQueueKind.presensi,
        title: 'Presensi ${teacherClassLabel(cls)} • '
            '${teacherWorkDateLabel(_attendanceDate)}',
        endpoint: '/teacher/classes/$classId/attendance',
        body: {
          'date': date,
          'records': records,
          if (scheduleId != null) 'schedule_id': scheduleId,
          if (subjectId != null) 'subject_id': subjectId,
        },
        idempotencyKey: key,
      );
      if (!mounted) return;
      _reportResult(result, 'Presensi');
    } on OfflineQueueRejected catch (e) {
      _snack(e.message);
    } finally {
      if (mounted) setState(() => _attendanceSending = false);
    }
  }

  Future<void> _flushQueue() async {
    if (_preview) {
      _snack('Pratinjau data contoh: tidak ada kiriman asli.');
      return;
    }
    setState(() => _queueSending = true);
    final sent = await _queue.flush(forceWaitingServer: true);
    if (!mounted) return;
    setState(() => _queueSending = false);
    if (_queue.isEmpty) {
      _snack(
          sent > 0 ? 'Semua antrean terkirim ke server.' : 'Antrean kosong.');
    } else if (_queue.waitingServerCount == _queue.length) {
      _snack('Server belum menyediakan endpoint simpan. '
          '${_queue.length} kiriman tetap aman di antrean, '
          'belum terkirim.');
    } else {
      _snack('$sent kiriman terkirim, ${_queue.length} masih antre. '
          'Periksa jaringan lalu coba lagi.');
    }
  }

  Future<void> _confirmRemove(OfflineQueueItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => PremiumDialog(
        icon: Icons.delete_outline_rounded,
        title: 'Hapus Antrean?',
        subtitle: item.title,
        primaryLabel: 'Hapus',
        primaryIcon: Icons.delete_rounded,
        danger: true,
        onPrimary: () => Navigator.pop(context, true),
        child: const Text(
          'Kiriman ini belum terkirim ke server. Dihapus berarti '
          'isinya hilang dari HP.',
          style: TextStyle(fontSize: 12.5, height: 1.45),
        ),
      ),
    );
    if (ok == true) await _queue.remove(item.idempotencyKey);
  }

  @override
  Widget build(BuildContext context) {
    final queueCount =
        _preview ? (widget.previewQueueItems?.length ?? 0) : _queue.length;
    return Scaffold(
      appBar: premiumAppBar(title: 'Jurnal & Presensi Guru'),
      body: ResponsiveContent(
        child: Column(
          children: [
            Padding(
              padding: AppResponsive.pagePadding(context, top: 10, bottom: 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_preview) ...[
                    _banner(
                      Icons.visibility_rounded,
                      'PRATINJAU DATA CONTOH — bukan data asli, '
                      'tidak ada yang dikirim.',
                      gold: true,
                    ),
                    const SizedBox(height: 8),
                  ],
                  _tabBar(queueCount),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.emeraldDeep))
                  : RefreshIndicator(
                      onRefresh: _preview ? () async {} : _load,
                      color: AppColors.emeraldDeep,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: AppResponsive.pagePadding(context,
                            top: 10, bottom: 32),
                        children: [
                          if (_tab == 0) ..._journalTab(),
                          if (_tab == 1) ..._attendanceTab(),
                          if (_tab == 2) ..._queueTab(),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBar(int queueCount) {
    final tabs = <(IconData, String)>[
      (Icons.menu_book_rounded, 'Jurnal'),
      (Icons.fact_check_rounded, 'Presensi'),
      (
        Icons.cloud_upload_rounded,
        queueCount > 0 ? 'Antrean ($queueCount)' : 'Antrean Offline'
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldLight),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _tab = i),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 42),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: _tab == i
                          ? const LinearGradient(colors: [
                              AppColors.emeraldDeep,
                              AppColors.emeraldLight
                            ])
                          : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(tabs[i].$1,
                            size: 16,
                            color: _tab == i
                                ? Colors.white
                                : AppColors.emeraldMain),
                        const SizedBox(width: 4),
                        Flexible(
                            child: Text(tabs[i].$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: _tab == i
                                        ? Colors.white
                                        : AppColors.textSecondary))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFFFFBEB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.goldLight),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0D053D2E), blurRadius: 10, offset: Offset(0, 3))
          ],
        ),
        child: child,
      );

  Widget _banner(IconData icon, String text, {bool gold = false}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: gold ? AppColors.goldSoft : AppColors.emeraldSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: gold ? AppColors.goldLight : AppColors.emeraldLight),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon,
              size: 19,
              color: gold ? AppColors.goldDark : AppColors.emeraldMain),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 11.5, height: 1.45)),
          ),
        ]),
      );

  Widget _emptyState(IconData icon, String text) => _card(Column(
        children: [
          const SizedBox(height: 10),
          Icon(icon, size: 46, color: AppColors.textMuted),
          const SizedBox(height: 8),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12, height: 1.5, color: AppColors.textSecondary)),
          const SizedBox(height: 10),
        ],
      ));

  Widget _compactHeader(IconData icon, String title, String subtitle) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.goldLight),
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
                        fontSize: 14, fontWeight: FontWeight.w900)),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 10.5,
                        height: 1.3,
                        color: AppColors.textSecondary)),
              ])),
        ],
      );

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Text(text,
            style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDeep)),
      );

  Widget _journalField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    required int maxLength,
    int maxLines = 2,
    bool required = false,
  }) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _fieldLabel(required ? '$label *' : label),
        TextFormField(
          controller: controller,
          minLines: 1,
          maxLines: maxLines,
          maxLength: maxLength,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            hintStyle:
                const TextStyle(fontSize: 12, color: AppColors.textMuted),
            prefixIcon: Icon(icon, size: 18, color: AppColors.emeraldMain),
            isDense: true,
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.borderLight)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: AppColors.borderLight)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide:
                    const BorderSide(color: AppColors.emeraldDeep, width: 1.5)),
            errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: Color(0xFFDC2626))),
            focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide:
                    const BorderSide(color: Color(0xFFDC2626), width: 1.5)),
          ),
          validator: required
              ? (v) => (v ?? '').trim().isEmpty
                  ? 'Isi ${label.toLowerCase()} dulu'
                  : null
              : null,
        ),
      ]);

  // ---------------- Tab Jurnal ----------------

  List<Widget> _journalTab() {
    final selected = _sessionIndex != null && _sessionIndex! < _sessions.length
        ? _sessions[_sessionIndex!]
        : null;
    return [
      _card(Form(
        key: _journalFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _compactHeader(Icons.menu_book_rounded, 'Isi Jurnal Mengajar',
                'Isi materi & kegiatan, lalu simpan. Offline tersimpan di HP.'),
            const SizedBox(height: 11),
            if (_journalSavedStatus != null) ...[
              _banner(
                  _journalSavedOk
                      ? Icons.check_circle_rounded
                      : Icons.schedule_rounded,
                  _journalSavedStatus!),
              const SizedBox(height: 9),
            ],
            if (_sessionsError != null) ...[
              _banner(Icons.cloud_off_rounded,
                  'Sesi hari ini gagal dimuat: $_sessionsError'),
              const SizedBox(height: 9),
            ],
            _fieldLabel('Sesi mengajar hari ini *'),
            if (_sessions.isEmpty)
              _banner(Icons.schedule_rounded,
                  'Tidak ada sesi mengajar hari ini dari server. Jurnal diisi per sesi, jadi belum ada yang bisa dipilih.')
            else ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var i = 0; i < _sessions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 7),
                    _sessionChip(i),
                  ],
                ]),
              ),
              if (selected != null) ...[
                const SizedBox(height: 7),
                Row(children: [
                  Icon(
                      teacherJournalFilled(selected)
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      size: 15,
                      color: teacherJournalFilled(selected)
                          ? AppColors.emeraldMain
                          : AppColors.goldDark),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      '${teacherSessionSubject(selected)}'
                      '${teacherSessionClass(selected).isEmpty ? '' : ' • ${teacherSessionClass(selected)}'}'
                      ' • ${teacherJournalFilled(selected) ? 'jurnal sudah terisi' : 'jurnal belum diisi'}',
                      style: const TextStyle(
                          fontSize: 11,
                          height: 1.35,
                          color: AppColors.textSecondary),
                    ),
                  ),
                ]),
              ],
            ],
            const SizedBox(height: 11),
            _journalField(
              controller: _materialCtrl,
              label: 'Materi yang diajarkan',
              icon: Icons.book_rounded,
              hint: 'Contoh: Bab 3 — Jaringan dasar',
              maxLength: 500,
              required: true,
            ),
            const SizedBox(height: 10),
            _journalField(
              controller: _activitiesCtrl,
              label: 'Kegiatan pembelajaran',
              icon: Icons.groups_rounded,
              hint: 'Contoh: penjelasan, diskusi, latihan soal',
              maxLength: 1000,
              maxLines: 3,
              required: true,
            ),
            const SizedBox(height: 10),
            _journalField(
              controller: _noteCtrl,
              label: 'Catatan (boleh kosong)',
              icon: Icons.sticky_note_2_rounded,
              hint: 'Contoh: lanjutkan bab berikutnya',
              maxLength: 500,
            ),
            const SizedBox(height: 11),
            _fieldLabel('Status pembelajaran'),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (value, label) in const [
                ('completed', 'Selesai sesuai rencana'),
                ('ongoing', 'Masih berlangsung'),
                ('not_completed', 'Belum selesai'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _journalStatus == value,
                  onSelected: (_) => setState(() => _journalStatus = value),
                  visualDensity: VisualDensity.compact,
                  selectedColor: AppColors.emeraldDeep,
                  labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _journalStatus == value
                          ? Colors.white
                          : AppColors.textSecondary),
                ),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: PremiumPrimaryButton(
                label: 'Simpan Jurnal',
                icon: Icons.send_rounded,
                loading: _journalSending,
                onPressed: _journalSending || _sessions.isEmpty
                    ? null
                    : _submitJournal,
              ),
            ),
          ],
        ),
      )),
    ];
  }

  Widget _sessionChip(int i) {
    final s = _sessions[i];
    final active = _sessionIndex == i;
    final filled = teacherJournalFilled(s);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => setState(() {
          _sessionChosenByUser = true;
          _sessionIndex = i;
          _journalSavedStatus = null;
          _prefillJournalFromSession(_sessions[i], force: true);
          // Kelas presensi ikut sesi yang dipilih guru, selama
          // kelas presensi belum dipilih sendiri.
          if (!_classChosenByUser) {
            _classIndex =
                teacherClassIndexForSession(_classes, _sessions[i]) ??
                    _classIndex;
          }
        }),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            gradient: active
                ? const LinearGradient(
                    colors: [AppColors.emeraldDeep, AppColors.emeraldLight])
                : null,
            color: active ? null : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
                color: active ? AppColors.goldMain : AppColors.borderLight,
                width: active ? 1.4 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.schedule_rounded,
                    size: 13,
                    color: active ? Colors.white : AppColors.emeraldMain),
                const SizedBox(width: 4),
                Text(teacherSessionTime(s),
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: active ? Colors.white : AppColors.textPrimary)),
                const SizedBox(width: 5),
                Icon(
                    filled
                        ? Icons.check_circle_rounded
                        : Icons.warning_amber_rounded,
                    size: 13,
                    color: filled
                        ? (active ? Colors.white : AppColors.emeraldMain)
                        : AppColors.goldMain),
              ]),
              const SizedBox(height: 2),
              Text(
                  '${teacherSessionShort(s)}'
                  '${teacherSessionClass(s).isEmpty ? '' : ' • ${teacherSessionClass(s)}'}',
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: active ? Colors.white : AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- Tab Presensi ----------------

  List<Widget> _attendanceTab() {
    final counts = <String, int>{
      for (final (value, _) in teacherAttendanceStatuses)
        value: _marks.values.where((v) => v == value).length,
    };
    return [
      _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _compactHeader(Icons.fact_check_rounded, 'Presensi Kelas',
              'Pilih kelas, tandai tiap siswa, lalu simpan.'),
          const SizedBox(height: 11),
          if (_classesError != null) ...[
            _banner(Icons.cloud_off_rounded,
                'Daftar kelas gagal dimuat: $_classesError'),
            const SizedBox(height: 10),
          ],
          if (_classes.isEmpty)
            _banner(Icons.groups_rounded,
                'Belum ada kelas guru dari server, presensi belum bisa diisi.')
          else
            DropdownButtonFormField<int>(
              value: _classIndex,
              isExpanded: true,
              decoration: premiumFieldDecoration(
                  label: 'Kelas', icon: Icons.groups_rounded),
              items: [
                for (var i = 0; i < _classes.length; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(teacherClassLabel(_classes[i]),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                setState(() {
                  _classChosenByUser = true;
                  _classIndex = v;
                  _students = [];
                  _marks.clear();
                });
                _loadStudents();
              },
            ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ActionChip(
              avatar: const Icon(Icons.calendar_month_rounded,
                  size: 16, color: AppColors.emeraldMain),
              label: Text(teacherWorkDateLabel(_attendanceDate)),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _attendanceDate,
                  firstDate: DateTime.now().subtract(const Duration(days: 365)),
                  lastDate: DateTime.now(),
                );
                if (picked != null && mounted) {
                  setState(() {
                    _attendanceDateChosenByUser = true;
                    _attendanceDate = picked;
                  });
                  _loadStudents();
                }
              },
            ),
            ActionChip(
              avatar: const Icon(Icons.done_all_rounded,
                  size: 16, color: AppColors.emeraldMain),
              label: const Text('Semua Hadir'),
              onPressed: _students.isEmpty
                  ? null
                  : () => setState(() {
                        for (final k in _marks.keys.toList()) {
                          _marks[k] = 'present';
                        }
                      }),
            ),
          ]),
          if (_students.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final (value, label) in teacherAttendanceStatuses) ...[
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text('$label ${counts[value] ?? 0}',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 6),
                ],
              ]),
            ),
          ],
        ],
      )),
      const SizedBox(height: AppCompact.sectionGap),
      if (_studentsLoading)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
              child: CircularProgressIndicator(color: AppColors.emeraldDeep)),
        )
      else if (_studentsError != null)
        _card(Column(children: [
          _banner(Icons.cloud_off_rounded,
              'Daftar siswa gagal dimuat: $_studentsError'),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: PremiumPrimaryButton(
              label: 'Muat Ulang Siswa',
              icon: Icons.refresh_rounded,
              onPressed: _loadStudents,
            ),
          ),
        ]))
      else if (_students.isEmpty)
        _emptyState(Icons.groups_rounded,
            'Daftar siswa kelas ini belum ada dari server untuk tanggal terpilih.')
      else ...[
        for (final student in _students) ...[
          _studentCard(student),
          const SizedBox(height: 8),
        ],
        SizedBox(
          width: double.infinity,
          child: PremiumPrimaryButton(
            label: 'Simpan Presensi (${_students.length} siswa)',
            icon: Icons.send_rounded,
            loading: _attendanceSending,
            onPressed: _attendanceSending ? null : _submitAttendance,
          ),
        ),
      ],
    ];
  }

  Widget _studentCard(Map<String, dynamic> student) {
    final id = teacherStudentId(student);
    final name = teacherStudentName(student);
    final nis = cleanField(student, ['nis', 'nisn', 'nomor_induk']);
    final selected = _marks['$id'] ?? 'present';
    return _card(Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          // Foto kecil diklik tampil agak besar (perintah Sandi
          // 2026-12-24) biar guru enak mengenali siapa siswa ini.
          Semantics(
            button: true,
            label: 'Lihat foto $name',
            child: GestureDetector(
              onTap: () => showPersonPhotoPreview(
                context,
                name: name,
                subtitle: nis.isEmpty ? '' : 'NIS $nis',
                photo: PersonAvatar.photoOf(student),
              ),
              child: Stack(clipBehavior: Clip.none, children: [
                PersonAvatar(
                    name: name,
                    photo: PersonAvatar.photoOf(student),
                    size: 32),
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldDeep,
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: AppColors.goldLight, width: 1),
                    ),
                    child: const Icon(Icons.zoom_in_rounded,
                        size: 9, color: Colors.white),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w900)),
                if (nis.isNotEmpty)
                  Text('NIS $nis',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10.8, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 7),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final (value, label) in teacherAttendanceStatuses) ...[
              ChoiceChip(
                label: Text(label),
                selected: selected == value,
                onSelected: id == null
                    ? null
                    : (_) => setState(() => _marks['$id'] = value),
                visualDensity: VisualDensity.compact,
                selectedColor: switch (value) {
                  'permit' => const Color(0xFF2563EB),
                  'sick' => const Color(0xFF7C3AED),
                  'absent' => const Color(0xFFDC2626),
                  'late' => const Color(0xFFD97706),
                  _ => AppColors.emeraldDeep,
                },
                labelStyle: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: selected == value
                        ? Colors.white
                        : AppColors.textSecondary),
              ),
              const SizedBox(width: 6),
            ],
          ]),
        ),
      ],
    ));
  }

  // ---------------- Tab Antrean Offline ----------------

  List<Widget> _queueTab() {
    final items = _preview
        ? (widget.previewQueueItems ?? const <OfflineQueueItem>[])
        : _queue.items;
    return [
      _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _compactHeader(Icons.cloud_upload_rounded, 'Antrean Offline',
              'Belum terkirim tersimpan aman di HP. Terkirim = hilang dari daftar.'),
          const SizedBox(height: 11),
          SizedBox(
            width: double.infinity,
            child: PremiumPrimaryButton(
              label: 'Kirim Sekarang',
              icon: Icons.cloud_upload_rounded,
              loading: _queueSending,
              onPressed: _queueSending || items.isEmpty ? null : _flushQueue,
            ),
          ),
        ],
      )),
      const SizedBox(height: AppCompact.sectionGap),
      if (items.isEmpty)
        _emptyState(Icons.cloud_done_rounded,
            'Antrean kosong. Semua jurnal dan presensi sudah terkirim ke server.')
      else
        for (final item in items) ...[
          _queueCard(item),
          const SizedBox(height: 8),
        ],
    ];
  }

  Widget _queueCard(OfflineQueueItem item) {
    final status = item.status;
    final (Color chipBg, Color chipFg) = switch (status) {
      OfflineQueueStatus.menungguServer => (
          AppColors.goldSoft,
          AppColors.goldDark
        ),
      OfflineQueueStatus.gagal => (
          const Color(0xFFFEF2F2),
          const Color(0xFFB91C1C)
        ),
      OfflineQueueStatus.mengirim => (
          AppColors.emeraldSoft,
          AppColors.emeraldMain
        ),
      _ => (AppColors.emeraldSoft, AppColors.emeraldDeep),
    };
    final kindLabel = switch (item.kind) {
      OfflineQueueKind.jurnal => 'Jurnal',
      OfflineQueueKind.presensi => 'Presensi',
      _ => 'Catatan',
    };
    return _card(Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
              item.kind == OfflineQueueKind.presensi
                  ? Icons.fact_check_rounded
                  : Icons.menu_book_rounded,
              color: Colors.white,
              size: 22),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(
                '$kindLabel • ${teacherWorkDateLabel(item.createdAt)}'
                '${item.attempts > 0 ? ' • dicoba ${item.attempts}x' : ''}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary),
              ),
              if (status == OfflineQueueStatus.menungguServer) ...[
                const SizedBox(height: 4),
                const Text(
                  'Server belum menyediakan endpoint simpan. '
                  'Kiriman aman di HP, belum terkirim.',
                  style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: AppColors.goldDark),
                ),
              ] else if (item.lastError.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(item.lastError,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: AppColors.textSecondary)),
              ],
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: chipBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.goldLight),
                ),
                child: Text(OfflineQueueStatus.label(status),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: chipFg)),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Hapus antrean',
          onPressed: _preview ? null : () => _confirmRemove(item),
          icon: const Icon(Icons.delete_outline_rounded,
              color: AppColors.textMuted),
        ),
      ],
    ));
  }
}
