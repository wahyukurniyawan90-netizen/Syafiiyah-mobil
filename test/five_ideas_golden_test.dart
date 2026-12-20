import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/offline_queue.dart';
import 'package:safiyah_mobile/core/smart_warnings.dart';
import 'package:safiyah_mobile/screens/insights_screen.dart';
import 'package:safiyah_mobile/screens/osis_expansion_screen.dart';
import 'package:safiyah_mobile/screens/principal_recap_screen.dart';
import 'package:safiyah_mobile/screens/teacher_work_screen.dart';

/// Screenshot 5 ide Sandi 2026-12-20 untuk dinilai sebelum push.
/// Data contoh berlabel pratinjau, bukan data asli.
void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    const dir =
        '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/material_fonts';
    for (final (family, file) in [
      ('Roboto', 'Roboto-Regular.ttf'),
      ('Roboto', 'Roboto-Bold.ttf'),
      ('Roboto', 'Roboto-Black.ttf'),
      ('Roboto', 'Roboto-Medium.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final loader = FontLoader(family)
        ..addFont(Future.value(
            ByteData.sublistView(File('$dir/$file').readAsBytesSync())));
      await loader.load();
    }
  });
  Widget app(Widget home) => MaterialApp(
      theme: ThemeData(fontFamily: 'Roboto', useMaterial3: true), home: home);

  Future<void> shot(WidgetTester tester, Widget home, String name) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(home));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  TeacherWorkScreen teacher(int tab) => TeacherWorkScreen(
        initialTab: tab,
        previewSessions: const [
          {
            'id': 11,
            'schedule_id': 11,
            'start_time': '07:00',
            'end_time': '07:45',
            'subject_name': 'Pemrograman Web',
            'class_name': 'TKJ XI',
            'journal_filled': false,
          },
          {
            'id': 12,
            'schedule_id': 12,
            'start_time': '08:00',
            'end_time': '08:45',
            'subject_name': 'Basis Data',
            'class_name': 'TKJ X',
            'journal_filled': true,
          },
        ],
        previewClasses: const [
          {'id': 3, 'class_name': 'TKJ XI', 'subject_name': 'Pemrograman Web'},
        ],
        previewStudents: const [
          {'student_id': 1, 'name': 'Ahmad Fauzi', 'nis': '1001', 'status': 'present'},
          {'student_id': 2, 'name': 'Budi Santoso', 'nis': '1002', 'status': 'sick'},
          {'student_id': 3, 'name': 'Citra Lestari', 'nis': '1003', 'status': 'late'},
        ],
        previewQueueItems: [
          OfflineQueueItem(
            idempotencyKey: 'contoh-1',
            kind: OfflineQueueKind.jurnal,
            title: 'Jurnal Pemrograman Web • TKJ XI',
            endpoint: '/teacher/journals',
            body: const {},
            status: OfflineQueueStatus.menungguServer,
          ),
          OfflineQueueItem(
            idempotencyKey: 'contoh-2',
            kind: OfflineQueueKind.presensi,
            title: 'Presensi TKJ XI',
            endpoint: '/teacher/classes/3/attendance',
            body: const {},
            status: OfflineQueueStatus.menunggu,
            lastError: 'Tidak dapat terhubung ke server sekolah.',
          ),
        ],
      );

  testWidgets('golden guru jurnal', (t) => shot(t, teacher(0), 'ide1-guru-jurnal'));
  testWidgets('golden guru presensi',
      (t) => shot(t, teacher(1), 'ide1-guru-presensi'));
  testWidgets('golden guru antrean offline',
      (t) => shot(t, teacher(2), 'ide3-antrean-offline'));

  testWidgets('golden peringatan pintar', (t) async {
    final warnings = SmartWarnings.fromData(
      now: DateTime(2026, 12, 20, 9),
      teacherSessions: const [
        {
          'class_name': 'TKJ XI',
          'subject_name': 'Pemrograman Web',
          'start_time': '07:00',
          'journal_filled': false,
        },
      ],
      homeroomAttendance: const [
        {'student_id': 1, 'student_name': 'Andi', 'alpa': 5},
      ],
      parentContacts: const [
        {'id': 2, 'student_name': 'Budi', 'parent_phone': null},
      ],
    );
    await shot(t, InsightsScreen(previewWarnings: warnings),
        'ide2-peringatan-pintar');
  });

  testWidgets('golden rekap kepsek', (t) async {
    await shot(
        t,
        PrincipalRecapScreen(
          previewData: PrincipalRecapPreviewData(
            date: DateTime(2026, 12, 20),
            summary: const {
              'students_total': 512,
              'teachers_total': 38,
              'classes_total': 18,
              'permissions_pending': 3,
              'attendance_students': {
                'hadir': 480,
                'izin': 10,
                'sakit': 8,
                'alpa': 4,
                'belum': 10
              },
            },
            journals: const [
              {
                'teacher_name': 'Guru A',
                'subject_name': 'Pemrograman Web',
                'class_name': 'TKJ XI',
                'start_time': '07:00',
                'journal_filled': false,
              },
              {'teacher_name': 'Guru B', 'journal_filled': true},
            ],
            attendance: const {
              'classes': [
                {
                  'class_name': 'TKJ XI',
                  'hadir': 30,
                  'sakit': 1,
                  'izin': 1,
                  'alpa': 2,
                  'total': 34
                },
              ],
            },
            delegations: const {
              'requests': [
                {
                  'subject_name': 'Matematika',
                  'class_name': 'XI RPL',
                  'teacher_name': 'Guru A',
                  'substitute_teacher_name': 'Guru B',
                  'date': '2026-12-20',
                  'start_time': '09:00',
                  'status': 'pending',
                },
              ],
            },
          ),
        ),
        'ide4-rekap-kepsek');
  });

  testWidgets('golden osis aspirasi', (t) => shot(
      t,
      const OsisExpansionScreen(previewSample: true, previewOsisRole: 'ketua'),
      'ide5-osis-aspirasi'));
  testWidgets('golden osis surat qr', (t) => shot(
      t,
      const OsisExpansionScreen(
          previewSample: true, previewOsisRole: 'ketua', initialTab: 3),
      'ide5-osis-surat-qr'));
}
