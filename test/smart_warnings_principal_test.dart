import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/smart_warnings.dart';
import 'package:safiyah_mobile/screens/insights_screen.dart';
import 'package:safiyah_mobile/screens/principal_recap_screen.dart';

void main() {
  final now = DateTime(2026, 12, 20, 10, 0);

  group('SmartWarnings jurnal', () {
    test('hanya sesi terbukti belum diisi yang diperingatkan', () {
      final r = SmartWarnings.fromData(now: now, teacherSessions: [
        {
          'teacher_name': 'Guru A',
          'class_name': 'X RPL',
          'subject_name': 'Matematika',
          'start_time': '07:00',
          'journal_filled': false,
        },
        {'start_time': '08:00', 'journal_filled': true},
        {'start_time': '08:30', 'journal': null}, // terbukti belum
        {'start_time': '09:00'}, // status tidak dikirim: jangan dituduh
        {'start_time': '13:00', 'journal_filled': false}, // belum mulai
        {
          'date': '2026-12-19',
          'start_time': '07:00',
          'journal_filled': false
        }, // bukan hari ini
        {'is_break': true, 'start_time': '09:30', 'journal_filled': false},
      ]);
      expect(r.warnings, hasLength(1));
      expect(r.warnings.single.kind, SmartWarningKind.journalMissing);
      expect(r.warnings.single.count, 2);
      expect(r.warnings.single.names.first, contains('Guru A'));
      expect(r.unavailableSources, isEmpty);
    });

    test('tanpa field status jurnal = data belum tersedia, bukan aman', () {
      final r = SmartWarnings.fromData(now: now, principalJournals: [
        {'teacher_name': 'Guru B', 'start_time': '07:00'},
      ]);
      expect(r.warnings, isEmpty);
      expect(r.unavailableSources, contains('status jurnal'));
    });

    test('sumber null tidak dinilai sama sekali', () {
      final r = SmartWarnings.fromData(now: now);
      expect(r.warnings, isEmpty);
      expect(r.unavailableSources, isEmpty);
      expect(r.totalCount, 0);
    });
  });

  group('SmartWarnings sering alfa', () {
    test('rekap per siswa dan catatan per hari sama-sama terbaca', () {
      final r = SmartWarnings.fromData(now: now, homeroomAttendance: [
        {'student_id': 1, 'student_name': 'Andi', 'alpa': 4},
        {'student_id': 2, 'student_name': 'Budi', 'alpa': 2},
        for (var i = 0; i < 3; i++)
          {'student_id': 3, 'student_name': 'Citra', 'status': 'alfa'},
        for (var i = 0; i < 5; i++)
          {'student_id': 4, 'student_name': 'Dedi', 'status': 'sakit'},
        {'student_id': 5, 'student_name': 'Eka', 'status': 'tidak hadir'},
        {'student_id': 5, 'student_name': 'Eka', 'status': 'izin'},
      ]);
      expect(r.warnings, hasLength(1));
      final w = r.warnings.single;
      expect(w.kind, SmartWarningKind.frequentAbsent);
      expect(w.count, 2); // Andi + Citra saja
      expect(w.names.first, contains('Andi'));
      expect(w.names.first, contains('4x alfa'));
    });
  });

  group('SmartWarnings WA orang tua', () {
    test('gabung kontak + siswa, dedupe, nomor dari sumber mana pun', () {
      final r = SmartWarnings.fromData(
        now: now,
        parentContacts: [
          {'id': 1, 'student_name': 'Andi', 'parent_phone': '628123'},
          {'id': 2, 'student_name': 'Budi', 'parent_phone': null},
        ],
        homeroomStudents: [
          {'id': 2, 'name': 'Budi'}, // sama, tetap kosong
          {'id': 3, 'name': 'Citra', 'parent_phone': ''},
          {'id': 4, 'name': 'Dedi', 'whatsapp': '628999'},
        ],
      );
      final w = r.warnings.single;
      expect(w.kind, SmartWarningKind.parentWaMissing);
      expect(w.count, 2);
      expect(w.detail, contains('2 dari 4'));
      expect(w.names, ['Budi', 'Citra']);
    });

    test('field nomor tidak dikirim server = belum tersedia', () {
      final r = SmartWarnings.fromData(now: now, homeroomStudents: [
        {'id': 1, 'name': 'Andi'},
        {'id': 2, 'name': 'Budi'},
      ]);
      expect(r.warnings, isEmpty);
      expect(r.unavailableSources, contains('nomor WA orang tua'));
    });
  });

  group('SmartWarnings tugas', () {
    test('tugas siswa lewat tenggat jadi prioritas tertinggi', () {
      final r = SmartWarnings.fromData(
        now: now,
        teacherSessions: [
          {'start_time': '07:00', 'journal_filled': false},
        ],
        tasks: [
          {
            'title': 'PR Lama',
            'status': 'not_submitted',
            'deadline': '2026-12-18'
          },
          {'title': 'PR Baru', 'is_submitted': false, 'deadline': '2026-12-25'},
          {'title': 'PR Beres', 'status': 'submitted'},
          {'title': 'PR Misteri', 'status': 'published'},
        ],
      );
      expect(r.warnings.first.kind, SmartWarningKind.taskPending);
      expect(r.warnings.first.count, 2);
      expect(r.warnings.first.detail, contains('1 di antaranya lewat tenggat'));
      expect(r.totalCount, 3);
    });

    test('tugas guru hanya dari field hitungan server', () {
      final withCounts = SmartWarnings.fromData(
        now: now,
        tasksAreOwnSubmissions: false,
        tasks: [
          {'title': 'Kuis', 'not_submitted_count': 5},
          {'title': 'Latihan', 'total_students': 30, 'submitted_count': 30},
        ],
      );
      expect(withCounts.warnings.single.count, 5);
      expect(withCounts.warnings.single.detail, contains('5 siswa'));

      final noCounts = SmartWarnings.fromData(
        now: now,
        tasksAreOwnSubmissions: false,
        tasks: [
          {'title': 'Kuis', 'status': 'published'},
        ],
      );
      expect(noCounts.warnings, isEmpty);
      expect(noCounts.unavailableSources, contains('status pengumpulan tugas'));
    });

    test('sumber gagal dimuat diteruskan jujur', () {
      final r =
          SmartWarnings.fromData(now: now, unavailableSources: ['jurnal guru']);
      expect(r.warnings, isEmpty);
      expect(r.unavailableSources, ['jurnal guru']);
    });
  });

  // ---------- Widget: overflow 320/360/412 skala 1.3 ----------
  Widget wrap(Widget home, double width, double scale) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    );
  }

  final recapPreview = PrincipalRecapPreviewData(
    date: DateTime(2026, 12, 20),
    summary: const {
      'students_total': 512,
      'teachers_total': 38,
      'classes_total': 18,
      'permissions_pending': 3,
      'exams_today': 2,
      'announcements_active': 5,
      'attendance_students': {
        'hadir': 480,
        'izin': 10,
        'sakit': 8,
        'alpa': 4,
        'belum': 10,
      },
      'attendance_teachers': {
        'hadir': 35,
        'izin': 1,
        'sakit': 1,
        'alpa': 0,
        'belum': 1,
      },
    },
    journals: const [
      {
        'teacher_name': 'Guru Dengan Nama Sangat Panjang Sekali',
        'subject_name': 'Pemrograman Berorientasi Objek',
        'class_name': 'XII Rekayasa Perangkat Lunak 1',
        'start_time': '07:00',
        'end_time': '08:30',
        'journal_filled': false,
      },
      {'teacher_name': 'Guru B', 'journal_filled': true},
      {'teacher_name': 'Guru C'}, // status tidak dikirim
    ],
    attendance: const {
      'classes': [
        {
          'class_name': 'XII Rekayasa Perangkat Lunak 1',
          'hadir': 30,
          'sakit': 1,
          'izin': 1,
          'alpa': 2,
          'total': 34,
        },
        {'class_name': 'X TKJ', 'hadir': 28, 'total': 30},
      ],
    },
    delegations: const {
      'requests': [
        {
          'subject_name': 'Matematika',
          'class_name': 'XI RPL',
          'teacher_name': 'Guru A',
          'substitute_teacher_name': 'Guru Pengganti Nama Panjang',
          'date': '2026-12-20',
          'start_time': '09:00',
          'end_time': '10:30',
          'status': 'pending',
        },
        {
          'subject_name': 'Bahasa Inggris',
          'class_name': 'X RPL',
          'date': '2026-12-19', // bukan hari ini, tidak tampil
          'status': 'approved',
        },
      ],
    },
  );

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('rekap kepsek + peringatan pintar $width skala 1.3',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
          wrap(PrincipalRecapScreen(previewData: recapPreview), width, 1.3));
      await tester.pump();
      expect(find.text('Rekap Kepala Sekolah'), findsOneWidget);
      expect(find.textContaining('Terisi 1 • belum 1'), findsOneWidget);
      expect(
          find.textContaining('status tidak dikirim server 1'), findsOneWidget);
      // Gulir sampai bawah: semua kartu harus bebas overflow.
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pump();
      expect(find.textContaining('Matematika'), findsOneWidget);
      expect(find.textContaining('Bahasa Inggris'), findsNothing);
      expect(tester.takeException(), isNull);

      final warnings = SmartWarnings.fromData(
        now: now,
        teacherSessions: [
          {
            'teacher_name': 'Guru Nama Sangat Panjang Sekali',
            'class_name': 'XII RPL 1',
            'subject_name': 'Pemrograman',
            'start_time': '07:00',
            'journal_filled': false,
          },
        ],
        homeroomAttendance: [
          {'student_id': 1, 'student_name': 'Andi', 'alpa': 5},
        ],
        parentContacts: [
          {'id': 2, 'student_name': 'Budi', 'parent_phone': null},
        ],
        tasks: [
          {'title': 'Tugas Sangat Panjang Judulnya Sekali', 'status': 'belum'},
        ],
        unavailableSources: ['riwayat kehadiran kelas'],
      );
      await tester.pumpWidget(
          wrap(InsightsScreen(previewWarnings: warnings), width, 1.3));
      await tester.pump();
      expect(find.text('Peringatan Pintar'), findsOneWidget);
      expect(find.textContaining('Jurnal Belum Diisi'), findsOneWidget);
      expect(find.textContaining('Siswa Sering Alfa'), findsOneWidget);
      expect(find.textContaining('WA Orang Tua Kosong'), findsOneWidget);
      expect(find.textContaining('Data belum tersedia'), findsOneWidget);
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('rekap kepsek Titip KBM 403 jujur menunggu API', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(
      PrincipalRecapScreen(
        previewData: PrincipalRecapPreviewData(
          date: DateTime(2026, 12, 20),
          delegationsForbidden: true,
          failedSources: const ['ringkasan'],
        ),
      ),
      360,
      1.3,
    ));
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -1400));
    await tester.pump();
    expect(find.textContaining('Menunggu API kepala sekolah'), findsOneWidget);
    expect(find.textContaining('bukan berarti tidak ada Titip KBM'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('golden rekap kepsek 360', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        wrap(PrincipalRecapScreen(previewData: recapPreview), 360, 1.0));
    await tester.pump();
    await expectLater(find.byType(PrincipalRecapScreen),
        matchesGoldenFile('goldens/principal-recap-360.png'));
  });
}
