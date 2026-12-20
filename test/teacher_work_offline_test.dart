import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/offline_queue.dart';
import 'package:safiyah_mobile/screens/kbm_delegation_screen.dart';
import 'package:safiyah_mobile/screens/teacher_work_screen.dart';

OfflineQueue _queue(String account, OfflineQueueSender sender) =>
    OfflineQueue(accountKey: account, sender: sender);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('OfflineQueue', () {
    test('per akun: antrean akun A tidak terlihat akun B', () async {
      final a = _queue('guru-a', (_) async {
        throw const OfflineQueueSendException('offline');
      });
      await a.enqueue(
        kind: OfflineQueueKind.jurnal,
        title: 'Jurnal A',
        endpoint: '/teacher/journals',
        body: {'material': 'Bab 1'},
        idempotencyKey: 'jurnal-a-1',
      );
      expect(a.length, 1);

      final b = _queue('guru-b', (_) async {});
      await b.load();
      expect(b.isEmpty, isTrue);

      // Akun sama di instance baru (aplikasi dibuka lagi): tetap ada.
      final a2 = _queue('guru-a', (_) async {});
      await a2.load();
      expect(a2.length, 1);
      expect(a2.items.single.idempotencyKey, 'jurnal-a-1');
      expect(a2.items.single.status, OfflineQueueStatus.menunggu);
    });

    test('dedupe key sama: tidak dobel, isi diperbarui', () async {
      final q = _queue('guru-a', (_) async {
        throw const OfflineQueueSendException('offline');
      });
      await q.enqueue(
        kind: OfflineQueueKind.presensi,
        title: 'Presensi lama',
        endpoint: '/teacher/classes/1/attendance',
        body: {'date': '2026-12-20', 'records': []},
        idempotencyKey: 'presensi-1',
      );
      await q.enqueue(
        kind: OfflineQueueKind.presensi,
        title: 'Presensi koreksi',
        endpoint: '/teacher/classes/1/attendance',
        body: {
          'date': '2026-12-20',
          'records': [
            {'student_id': 7, 'status': 'sick'}
          ]
        },
        idempotencyKey: 'presensi-1',
      );
      expect(q.length, 1);
      expect(q.items.single.title, 'Presensi koreksi');
      expect((q.items.single.body['records'] as List).length, 1);
    });

    test('BK ditolak: jenis bk dan path /bk/', () async {
      final q = _queue('guru-a', (_) async {});
      await expectLater(
        q.enqueue(
          kind: 'bk',
          title: 'BK',
          endpoint: '/bk/records',
          body: {'note': 'rahasia'},
        ),
        throwsA(isA<OfflineQueueRejected>()),
      );
      await expectLater(
        q.enqueue(
          kind: OfflineQueueKind.catatan,
          title: 'Catatan',
          endpoint: '/bk/records',
          body: {'note': 'rahasia'},
        ),
        throwsA(isA<OfflineQueueRejected>()),
      );
      await expectLater(
        q.enqueue(
          kind: 'bk_records',
          title: 'BK',
          endpoint: '/teacher/notes',
          body: {},
        ),
        throwsA(isA<OfflineQueueRejected>()),
      );
      expect(q.isEmpty, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(
          prefs.getKeys().where((k) => k.contains('offline_queue')), isEmpty);
    });

    test('sukses terkirim: item terhapus dari antrean + simpanan', () async {
      final sent = <String>[];
      final q = _queue('guru-a', (item) async {
        sent.add(item.idempotencyKey);
      });
      final result = await q.enqueue(
        kind: OfflineQueueKind.jurnal,
        title: 'Jurnal',
        endpoint: '/teacher/journals',
        body: {'material': 'Bab 2'},
        idempotencyKey: 'jurnal-sukses',
      );
      expect(result.sent, isTrue);
      expect(sent, ['jurnal-sukses']);
      expect(q.isEmpty, isTrue);
      final reloaded = _queue('guru-a', (_) async {});
      await reloaded.load();
      expect(reloaded.isEmpty, isTrue);
    });

    test('gagal validasi tetap antre berstatus gagal + error', () async {
      final q = _queue('guru-a', (_) async {
        throw const OfflineQueueSendException('Materi wajib diisi',
            statusCode: 422);
      });
      final result = await q.enqueue(
        kind: OfflineQueueKind.jurnal,
        title: 'Jurnal',
        endpoint: '/teacher/journals',
        body: {},
        idempotencyKey: 'jurnal-gagal',
      );
      expect(result.sent, isFalse);
      expect(result.failed, isTrue);
      expect(q.length, 1);
      expect(q.items.single.status, OfflineQueueStatus.gagal);
      expect(q.items.single.lastError, 'Materi wajib diisi');
    });

    test('404 menunggu_server: tidak auto-retry, flush paksa mencoba',
        () async {
      var attempts = 0;
      var endpointReady = false;
      final q = _queue('guru-a', (_) async {
        attempts++;
        if (!endpointReady) {
          throw const OfflineQueueSendException('Not Found', statusCode: 404);
        }
      });
      final result = await q.enqueue(
        kind: OfflineQueueKind.jurnal,
        title: 'Jurnal',
        endpoint: '/teacher/journals',
        body: {'material': 'Bab 3'},
        idempotencyKey: 'jurnal-404',
      );
      expect(result.waitingServer, isTrue);
      expect(q.items.single.status, OfflineQueueStatus.menungguServer);
      expect(attempts, 1);

      // Flush biasa tidak menembak endpoint yang belum ada lagi.
      await q.flush();
      expect(attempts, 1);
      expect(q.length, 1);

      // Kirim Sekarang (paksa) sesudah server siap: terkirim.
      endpointReady = true;
      final sent = await q.flush(forceWaitingServer: true);
      expect(sent, 1);
      expect(q.isEmpty, isTrue);
    });

    test('catatan generik endpoint+body bisa antre', () async {
      final q = _queue('guru-a', (_) async {
        throw const OfflineQueueSendException('offline');
      });
      await q.enqueue(
        kind: OfflineQueueKind.catatan,
        title: 'Catatan wali',
        endpoint: '/homeroom/students/9/notes',
        body: {'type': 'umum', 'note': 'Perlu pendampingan'},
        idempotencyKey: 'catatan-1',
      );
      expect(q.items.single.kind, OfflineQueueKind.catatan);
      expect(q.items.single.endpoint, '/homeroom/students/9/notes');
    });

    test('stableKey: isi sama key sama, isi beda key beda', () {
      final a =
          OfflineQueue.stableKey('jurnal', ['guru', '2026-12-20', 'Bab 1']);
      final b =
          OfflineQueue.stableKey('jurnal', ['guru', '2026-12-20', 'Bab 1']);
      final c =
          OfflineQueue.stableKey('jurnal', ['guru', '2026-12-20', 'Bab 2']);
      expect(a, b);
      expect(a, isNot(c));
    });
  });

  group('helper fleksibel guru', () {
    test('sesi bersarang + status jurnal', () {
      final s = {
        'start_time': '07:00:00',
        'end_time': '07:45:00',
        'subject': {'name': 'Pemrograman Web'},
        'class': {'name': 'TKJ XI'},
        'journal_filled': false,
      };
      expect(teacherSessionLabel(s),
          '07:00–07:45 • Pemrograman Web • TKJ XI • jurnal belum diisi');
      expect(
          teacherJournalFilled({
            'journal': {'material': 'Bab 1'}
          }),
          isTrue);
    });

    test('daftar siswa terbungkus + status Indonesia', () {
      final students = teacherWorkItems({
        'students': [
          {'student_id': 1, 'name': 'Ahmad', 'status': 'sakit'},
          {
            'id': 2,
            'student': {'name': 'Budi'},
            'status': 'alpa'
          },
        ],
        'summary': {'present': 1},
      });
      expect(students.length, 2);
      expect(teacherStudentName(students[1]), 'Budi');
      expect(teacherAttendanceValue('sakit'), 'sick');
      expect(teacherAttendanceValue('alpa'), 'absent');
      expect(teacherAttendanceValue(''), 'present');
      // Map ringkasan tanpa daftar bukan 1 siswa palsu.
      expect(
          teacherWorkItems({
            'summary': {'present': 3}
          }),
          isEmpty);
    });
  });

  Widget previewScreen(int tab) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: TeacherWorkScreen(
        initialTab: tab,
        previewSessions: const [
          {
            'id': 11,
            'schedule_id': 11,
            'start_time': '07:00',
            'end_time': '07:45',
            'subject_name': 'Pemrograman Web dan Basis Data',
            'class_name': 'TKJ XI',
            'journal_filled': false,
          },
        ],
        previewClasses: const [
          {'id': 3, 'class_name': 'TKJ XI', 'subject_name': 'Pemrograman Web'},
        ],
        previewStudents: const [
          {
            'student_id': 1,
            'name': 'Ahmad Fauzi Ramadhan',
            'nis': '1001',
            'status': 'present'
          },
          {
            'student_id': 2,
            'name': 'Budi Santoso',
            'nis': '1002',
            'status': 'sick'
          },
          {
            'student_id': 3,
            'name': 'Citra Lestari Dewi Anggraini',
            'nis': '1003',
            'status': 'late'
          },
        ],
        previewQueueItems: [
          OfflineQueueItem(
            idempotencyKey: 'pratinjau-1',
            kind: OfflineQueueKind.jurnal,
            title: 'Jurnal Pemrograman Web • TKJ XI',
            endpoint: '/teacher/journals',
            body: const {},
            status: OfflineQueueStatus.menungguServer,
          ),
          OfflineQueueItem(
            idempotencyKey: 'pratinjau-2',
            kind: OfflineQueueKind.presensi,
            title: 'Presensi TKJ XI',
            endpoint: '/teacher/classes/3/attendance',
            body: const {},
            status: OfflineQueueStatus.menunggu,
            lastError: 'Tidak dapat terhubung ke server sekolah.',
          ),
        ],
      ),
    );
  }

  for (final width in [320.0, 360.0, 412.0]) {
    for (var tab = 0; tab < 3; tab++) {
      testWidgets('layar guru tab $tab no overflow ${width}dp skala 1.3',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MediaQuery(
          data: MediaQueryData(
              size: Size(width, 900), textScaler: const TextScaler.linear(1.3)),
          child: previewScreen(tab),
        ));
        await tester.pump();
        expect(
            find.text('PRATINJAU DATA CONTOH — bukan data asli, '
                'tidak ada yang dikirim.'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('kartu titip masuk pending tampil Terima/Tolak no overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    bool? decision;
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(
          size: Size(320, 900), textScaler: TextScaler.linear(1.3)),
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: kbmDelegationCard(
              const {
                'id': 5,
                'subject_name': 'Pemrograman Web',
                'class_name': 'TKJ XI',
                'date': '2026-12-21',
                'start_time': '07:00',
                'end_time': '07:45',
                'from_teacher_name': 'Wahyu Kurniyawan',
                'reason': 'Ada keperluan keluarga',
                'task_for_students': 'Kerjakan LKS halaman 12',
                'status': 'pending',
              },
              incoming: true,
              onDecision: (accept) => decision = accept,
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('Terima'), findsOneWidget);
    expect(find.text('Tolak'), findsOneWidget);
    await tester.tap(find.text('Terima'));
    expect(decision, isTrue);
    expect(tester.takeException(), isNull);
  });
}
