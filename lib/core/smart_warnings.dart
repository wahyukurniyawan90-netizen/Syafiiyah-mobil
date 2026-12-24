/// Peringatan Pintar per peran (bagian B, 2026-12-20): logika MURNI
/// dari data asli yang sudah bisa diambil aplikasi. Tidak ada
/// Flutter/API di sini agar mudah dites.
///
/// Aturan jujur (wajib): peringatan hanya dibuat bila field penentu
/// benar-benar ada di data server. Sumber yang tidak diberikan
/// (null) tidak dinilai; sumber yang diberikan tetapi field
/// penentunya tidak ada sama sekali masuk [SmartWarningsResult]
/// .unavailableSources ("data belum tersedia"), BUKAN dihitung
/// sebagai masalah dan BUKAN diklaim aman.
library;

import 'json_value.dart';

enum SmartWarningKind {
  journalMissing,
  frequentAbsent,
  parentWaMissing,
  taskPending,
}

class SmartWarning {
  const SmartWarning({
    required this.kind,
    required this.title,
    required this.detail,
    required this.count,
    required this.priority,
    required this.names,
    required this.routeKey,
  });

  final SmartWarningKind kind;
  final String title;
  final String detail;

  /// Jumlah satuan masalah (sesi/siswa/tugas), dari data asli.
  final int count;

  /// Makin besar makin didahulukan (daftar sudah terurut).
  final int priority;

  /// Baris nama/contoh untuk ditampilkan (boleh dipotong UI).
  final List<String> names;

  /// Kunci tujuan ketuk: 'jurnal' | 'kehadiran' | 'wa-ortu' | 'tugas'.
  final String routeKey;
}

class SmartWarningsResult {
  const SmartWarningsResult({
    required this.warnings,
    required this.unavailableSources,
  });

  /// Terurut prioritas tertinggi dulu.
  final List<SmartWarning> warnings;

  /// Label sumber yang datanya belum tersedia/gagal dimuat,
  /// mis. 'status jurnal'. Ditampilkan jujur di UI.
  final List<String> unavailableSources;

  int get totalCount => warnings.fold(0, (a, w) => a + w.count);
  bool get isEmpty => warnings.isEmpty;
}

class SmartWarnings {
  SmartWarnings._();

  /// "Sering alfa" = minimal sekian catatan alfa pada data yang
  /// diberikan pemanggil (wali kelas: rentang semester berjalan).
  static const int frequentAbsentThreshold = 3;

  /// [teacherSessions]: sesi mengajar guru hari ini
  /// (GET /teacher/sessions?date=hari-ini).
  /// [principalJournals]: jurnal semua guru hari ini
  /// (GET /principal/journals?date=hari-ini).
  /// [homeroomAttendance]: kehadiran kelas wali, per catatan
  /// {status} dan/atau rekap per siswa {alpa: n}.
  /// [parentContacts] + [homeroomStudents]: kontak WA orang tua
  /// digabung daftar siswa (yang belum punya WA ikut terhitung).
  /// [tasks]: tugas; [tasksAreOwnSubmissions] true untuk
  /// siswa/orang tua (status kumpul milik sendiri), false untuk
  /// guru (hanya field hitungan belum-kumpul bila server kirim).
  /// [unavailableSources]: label sumber yang gagal dimuat
  /// pemanggil, diteruskan apa adanya.
  static SmartWarningsResult fromData({
    DateTime? now,
    Iterable<dynamic>? teacherSessions,
    Iterable<dynamic>? principalJournals,
    Iterable<dynamic>? homeroomAttendance,
    Iterable<dynamic>? parentContacts,
    Iterable<dynamic>? homeroomStudents,
    Iterable<dynamic>? tasks,
    bool tasksAreOwnSubmissions = true,
    Iterable<String> unavailableSources = const [],
  }) {
    final at = now ?? DateTime.now();
    final warnings = <SmartWarning>[];
    final unavailable = <String>[...unavailableSources];

    final journalRows = <dynamic>[
      ...?teacherSessions,
      ...?principalJournals,
    ];
    if (teacherSessions != null || principalJournals != null) {
      final w = _journalWarning(journalRows, at, unavailable);
      if (w != null) warnings.add(w);
    }
    if (homeroomAttendance != null) {
      final w = _absentWarning(homeroomAttendance, unavailable);
      if (w != null) warnings.add(w);
    }
    if (parentContacts != null || homeroomStudents != null) {
      final w = _waWarning(parentContacts ?? const [],
          homeroomStudents ?? const [], unavailable);
      if (w != null) warnings.add(w);
    }
    if (tasks != null) {
      final w = _taskWarning(tasks, at, tasksAreOwnSubmissions, unavailable);
      if (w != null) warnings.add(w);
    }

    warnings.sort((a, b) {
      final p = b.priority.compareTo(a.priority);
      return p != 0 ? p : b.count.compareTo(a.count);
    });
    return SmartWarningsResult(
      warnings: warnings,
      unavailableSources: unavailable.toSet().toList(),
    );
  }

  /// Status jurnal satu sesi: true terisi, false terbukti belum,
  /// null field penentu tidak dikirim server. Dipakai juga layar
  /// Rekap Kepala Sekolah agar kesimpulannya sama persis.
  static bool? journalFilledOf(Map<String, dynamic> session) =>
      _journalFilled(session);

  // ---------- Jurnal guru belum diisi ----------
  static SmartWarning? _journalWarning(
      List<dynamic> rows, DateTime now, List<String> unavailable) {
    var determinable = 0;
    final missing = <String>[];
    for (final raw in _rows(rows)) {
      if (jsonBool(raw['is_break']) || '${raw['type']}' == 'break') continue;
      // Sesi tanggal lain bukan urusan hari ini.
      final date = _dateOf(raw, ['date', 'tanggal', 'session_date']);
      if (date != null && !_sameDay(date, now)) continue;
      // Sesi yang belum mulai wajar belum berjurnal.
      final start = _timeOf(raw, ['start_time', 'jam_mulai', 'mulai']);
      if (start != null &&
          DateTime(now.year, now.month, now.day, start.$1, start.$2)
              .isAfter(now)) {
        continue;
      }
      final filled = _journalFilled(raw);
      if (filled == null) continue; // field penentu tidak ada
      determinable++;
      if (!filled) {
        final parts = [
          _str(raw, ['teacher_name', 'teacher', 'nama_guru', 'name']),
          _str(raw, ['class_name', 'kelas']),
          _str(raw, ['subject_name', 'mapel', 'subject']),
          if (start != null)
            '${start.$1.toString().padLeft(2, '0')}.${start.$2.toString().padLeft(2, '0')}',
        ].where((e) => e.isNotEmpty).join(' • ');
        missing.add(parts.isEmpty ? 'Sesi mengajar' : parts);
      }
    }
    if (missing.isEmpty) {
      if (rows.isNotEmpty && determinable == 0) {
        unavailable.add('status jurnal');
      }
      return null;
    }
    return SmartWarning(
      kind: SmartWarningKind.journalMissing,
      title: 'Jurnal Belum Diisi',
      detail: '${missing.length} sesi hari ini jurnalnya belum terisi.',
      count: missing.length,
      priority: 80,
      names: missing,
      routeKey: 'jurnal',
    );
  }

  /// true terisi, false terbukti belum, null tidak bisa dipastikan.
  static bool? _journalFilled(Map<String, dynamic> m) {
    for (final k in [
      'journal_filled',
      'has_journal',
      'is_journal_filled',
      'filled',
    ]) {
      if (m.containsKey(k) && m[k] != null) return _truthy(m[k]);
    }
    final j = m['journal'];
    if (j is Map) {
      return j.values
          .any((v) => v != null && v != false && '$v'.trim().isNotEmpty);
    }
    if (j is String && j.trim().isNotEmpty) return true;
    for (final k in ['journal_note', 'journal_content', 'catatan_jurnal']) {
      if ('${m[k] ?? ''}'.trim().isNotEmpty) return true;
    }
    final status = _str(m, ['journal_status', 'status_jurnal']).toLowerCase();
    if (status.isNotEmpty) {
      if (status.contains('belum') ||
          status.contains('kosong') ||
          status.contains('empty') ||
          status.contains('pending') ||
          status.contains('not_filled')) {
        return false;
      }
      if (status.contains('terisi') ||
          status.contains('filled') ||
          status.contains('selesai') ||
          status.contains('done')) {
        return true;
      }
    }
    // Kunci journal ada tetapi null/kosong = terbukti belum diisi
    // (bentuk sesi guru: journal: null).
    if (m.containsKey('journal')) return false;
    return null;
  }

  // ---------- Siswa sering alfa ----------
  static SmartWarning? _absentWarning(
      Iterable<dynamic> rows, List<String> unavailable) {
    final list = _rows(rows);
    // key siswa -> (nama, jumlah alfa)
    final counts = <String, (String, int)>{};
    var determinable = 0;
    for (final raw in list) {
      final name = _studentName(raw);
      final key = _studentKey(raw, name);
      if (key.isEmpty) continue;
      // Bentuk rekap per siswa: {alpa: n} / {absent: n}.
      final aggregate = _numOf(raw, ['alpa', 'alpha', 'absent', 'jumlah_alpa']);
      if (aggregate != null) {
        determinable++;
        final prev = counts[key];
        // Rekap yang sama bisa terkirim dobel: ambil terbesar,
        // jangan dijumlahkan (mengarang).
        if (prev == null || aggregate > prev.$2) {
          counts[key] = (name, aggregate);
        }
        continue;
      }
      final status = _str(raw, ['status', 'keterangan']).toLowerCase();
      if (status.isEmpty) continue;
      determinable++;
      if (_isAbsentStatus(status)) {
        final prev = counts[key];
        counts[key] = (name, (prev?.$2 ?? 0) + 1);
      } else {
        counts.putIfAbsent(key, () => (name, 0));
      }
    }
    final frequent = counts.values
        .where((e) => e.$2 >= frequentAbsentThreshold)
        .toList()
      ..sort((a, b) => b.$2.compareTo(a.$2));
    if (frequent.isEmpty) {
      if (list.isNotEmpty && determinable == 0) {
        unavailable.add('status kehadiran');
      }
      return null;
    }
    return SmartWarning(
      kind: SmartWarningKind.frequentAbsent,
      title: 'Siswa Sering Alfa',
      detail: '${frequent.length} siswa alfa '
          '$frequentAbsentThreshold kali atau lebih pada data kehadiran.',
      count: frequent.length,
      priority: 70,
      names: [
        for (final e in frequent)
          '${e.$1.isEmpty ? 'Siswa' : e.$1} — ${e.$2}x alfa',
      ],
      routeKey: 'kehadiran',
    );
  }

  static bool _isAbsentStatus(String s) =>
      s.contains('alfa') ||
      s.contains('alpa') ||
      s.contains('alpha') ||
      s.contains('absent') ||
      s == 'a' ||
      // "tidak hadir" tanpa keterangan sakit/izin = alfa.
      (s.contains('tidak hadir') &&
          !s.contains('sakit') &&
          !s.contains('izin'));

  // ---------- WA orang tua kosong ----------
  static SmartWarning? _waWarning(Iterable<dynamic> contacts,
      Iterable<dynamic> students, List<String> unavailable) {
    const phoneKeys = [
      'parent_phone',
      'parent_whatsapp',
      'whatsapp',
      'wa',
      'phone',
      'no_hp',
      'parent_phone_alt',
    ];
    final entries = <String, (String, String)>{}; // key -> (nama, wa)
    var fieldKnown = false;
    void absorb(Iterable<dynamic> rows) {
      for (final raw in _rows(rows)) {
        final name = _studentName(raw);
        final key = _studentKey(raw, name);
        if (key.isEmpty) continue;
        if (phoneKeys.any(raw.containsKey)) fieldKnown = true;
        final phone = _str(raw, phoneKeys);
        final prev = entries[key];
        // Nomor dari sumber mana pun menang atas kosong.
        if (prev == null || (prev.$2.isEmpty && phone.isNotEmpty)) {
          entries[key] = (name.isEmpty ? (prev?.$1 ?? '') : name, phone);
        }
      }
    }

    absorb(contacts);
    absorb(students);
    if (entries.isEmpty) return null;
    if (!fieldKnown) {
      // Server tidak mengirim field nomor sama sekali: jangan
      // tuduh semua siswa belum punya WA.
      unavailable.add('nomor WA orang tua');
      return null;
    }
    final missing = entries.values.where((e) => e.$2.isEmpty).toList()
      ..sort((a, b) => a.$1.compareTo(b.$1));
    if (missing.isEmpty) return null;
    return SmartWarning(
      kind: SmartWarningKind.parentWaMissing,
      title: 'WA Orang Tua Kosong',
      detail: '${missing.length} dari ${entries.length} siswa '
          'belum punya nomor WA orang tua.',
      count: missing.length,
      priority: 50,
      names: [for (final e in missing) e.$1.isEmpty ? 'Siswa' : e.$1],
      routeKey: 'wa-ortu',
    );
  }

  // ---------- Tugas belum dikumpul ----------
  static SmartWarning? _taskWarning(Iterable<dynamic> rows, DateTime now,
      bool ownSubmissions, List<String> unavailable) {
    final list = _rows(rows);
    var determinable = 0;
    var pendingStudents = 0; // guru: jumlah siswa belum kumpul
    final pending = <String>[];
    var overdue = 0;
    for (final raw in list) {
      final title = _str(raw, ['title', 'judul', 'name']);
      final label = title.isEmpty ? 'Tugas' : title;
      // Field hitungan server (tugas guru): hanya bila benar ada.
      final notSubmitted = _numOf(raw, [
        'not_submitted_count',
        'belum_kumpul',
        'belum_dikumpul',
        'unsubmitted_count',
      ]);
      final total =
          _numOf(raw, ['total_students', 'students_total', 'total_siswa']);
      final submittedCount =
          _numOf(raw, ['submitted_count', 'terkumpul', 'sudah_kumpul']);
      if (notSubmitted != null || (total != null && submittedCount != null)) {
        determinable++;
        final n = notSubmitted ?? (total! - submittedCount!);
        if (n > 0) {
          pendingStudents += n;
          pending.add('$label — $n siswa belum kumpul');
        }
        continue;
      }
      if (!ownSubmissions) continue; // guru tanpa field hitungan
      final done = _taskDone(raw);
      if (done == null) continue;
      determinable++;
      if (!done) {
        final due = _dateOf(raw, ['deadline', 'due_date', 'tenggat', 'due_at']);
        final isOverdue = due != null &&
            DateTime(due.year, due.month, due.day)
                .isBefore(DateTime(now.year, now.month, now.day));
        if (isOverdue) overdue++;
        pending.add(isOverdue ? '$label — lewat tenggat' : label);
      }
    }
    if (pending.isEmpty) {
      if (list.isNotEmpty && determinable == 0) {
        unavailable.add('status pengumpulan tugas');
      }
      return null;
    }
    final count = ownSubmissions ? pending.length : pendingStudents;
    return SmartWarning(
      kind: SmartWarningKind.taskPending,
      title: 'Tugas Belum Dikumpul',
      detail: ownSubmissions
          ? '${pending.length} tugas belum dikumpul'
              '${overdue > 0 ? ', $overdue di antaranya lewat tenggat' : ''}.'
          : '$pendingStudents siswa belum mengumpulkan '
              '${pending.length} tugas.',
      count: count,
      priority: overdue > 0 ? 90 : 60,
      names: pending,
      routeKey: 'tugas',
    );
  }

  /// true sudah kumpul, false terbukti belum, null tak ada field.
  static bool? _taskDone(Map<String, dynamic> m) {
    for (final k in [
      'is_submitted',
      'submitted',
      'is_done',
      'done',
      'completed',
      'is_completed',
    ]) {
      if (m.containsKey(k) && m[k] != null) return _truthy(m[k]);
    }
    if ('${m['submitted_at'] ?? ''}'.trim().isNotEmpty) return true;
    final s = _str(m, ['submission_status', 'status']).toLowerCase();
    if (s.isEmpty) return null;
    if (s.contains('not_submitted') ||
        s.contains('belum') ||
        s.contains('pending') ||
        s.contains('assigned')) {
      return false;
    }
    if (s.contains('submitted') ||
        s.contains('graded') ||
        s.contains('terkumpul') ||
        s.contains('dikumpul') ||
        s.contains('selesai') ||
        s == 'done' ||
        s == 'late') {
      return true;
    }
    return null; // status lain (mis. published) bukan bukti kumpul
  }

  // ---------- Pembantu bentuk data server ----------
  static List<Map<String, dynamic>> _rows(Iterable<dynamic> rows) {
    final out = <Map<String, dynamic>>[];
    void add(dynamic v) {
      if (v is Map) {
        // Bungkus {items/data/sessions/...: [...]} dibuka sekali.
        var opened = false;
        for (final k in const [
          'items',
          'data',
          'sessions',
          'records',
          'students',
          'tasks',
          'journals',
          'results',
        ]) {
          if (v[k] is List) {
            for (final e in v[k] as List) {
              add(e);
            }
            opened = true;
          }
        }
        if (!opened) out.add(Map<String, dynamic>.from(v));
      } else if (v is List) {
        for (final e in v) {
          add(e);
        }
      }
    }

    for (final r in rows) {
      add(r);
    }
    return out;
  }

  static String _str(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is Map) {
        final n = '${v['name'] ?? v['nama'] ?? ''}'.trim();
        if (n.isNotEmpty && n != 'null') return n;
        continue;
      }
      final s = '${v ?? ''}'.trim();
      if (s.isNotEmpty && s != 'null') return s;
    }
    return '';
  }

  static String _studentName(Map<String, dynamic> m) {
    final direct = _str(m, ['student_name', 'name', 'nama']);
    if (direct.isNotEmpty) return direct;
    final nested = m['student'];
    if (nested is Map) {
      return '${nested['name'] ?? nested['nama'] ?? ''}'.trim();
    }
    return '';
  }

  static String _studentKey(Map<String, dynamic> m, String name) {
    final nested = m['student'];
    final id = m['student_id'] ??
        m['id'] ??
        (nested is Map ? nested['id'] : null) ??
        m['nis'];
    if (id != null && '$id'.trim().isNotEmpty && '$id' != 'null') {
      return 'id:$id';
    }
    return name.isEmpty ? '' : 'nama:${name.toLowerCase()}';
  }

  static int? _numOf(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v is num) return v.round();
      final parsed = int.tryParse('${v ?? ''}'.trim());
      if (parsed != null) return parsed;
    }
    return null;
  }

  static bool _truthy(dynamic v) =>
      v == true ||
      (v is num && v != 0) ||
      const {'1', 'true', 'ya'}.contains('${v ?? ''}'.trim().toLowerCase());

  static DateTime? _dateOf(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = m[k];
      if (v == null) continue;
      final d = DateTime.tryParse('$v'.trim().replaceFirst(' ', 'T'));
      if (d != null) return d;
    }
    return null;
  }

  static (int, int)? _timeOf(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final parts = '${m[k] ?? ''}'.trim().split(':');
      if (parts.length < 2) continue;
      final h = int.tryParse(parts[0]);
      final min = int.tryParse(parts[1].substring(0, 2));
      if (h != null && min != null && h >= 0 && h < 24 && min < 60) {
        return (h, min);
      }
    }
    return null;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
