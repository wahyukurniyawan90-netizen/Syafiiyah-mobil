import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/reminder_service.dart';
import 'package:safiyah_mobile/screens/teacher_attendance_screen.dart';

// Data contoh berlabel (bukan data live): simulasi guru Sandi
// 2026-12-23 — absen masuk, pop-up persiapan, selesai belum
// jurnal/absensi, rekap kepsek/admin.
const belumAbsen = {
  'date': '2026-12-23',
  'me': {'check_in_at': null, 'check_out_at': null},
};
const sudahAbsen = {
  'date': '2026-12-23',
  'me': {
    'check_in_at': '2026-12-23T06:42:00+07:00',
    'check_out_at': null,
  },
};
const rekapData = {
  'date': '2026-12-23',
  'me': {
    'check_in_at': '2026-12-23T06:40:00+07:00',
    'check_out_at': null,
  },
  'rekap': [
    {
      'teacher_id': 1,
      'name': 'Guru Contoh A',
      'check_in_at': '2026-12-23T06:42:00+07:00',
      'check_out_at': null,
    },
    {
      'teacher_id': 2,
      'name': 'Guru Contoh B',
      'check_in_at': '2026-12-23T06:55:00+07:00',
      'check_out_at': '2026-12-23T14:05:00+07:00',
    },
    {
      'teacher_id': 3,
      'name': 'Guru Contoh C',
      'check_in_at': null,
      'check_out_at': null,
    },
    {
      'teacher_id': 4,
      'name': 'Guru Contoh D',
      'check_in_at': null,
      'check_out_at': null,
    },
  ],
};

final session = LessonSessionInfo(
  id: '12',
  subject: 'Administrasi Infrastruktur Jaringan (AIJ)',
  className: 'TKJ XII',
  start: DateTime(2026, 12, 23, 8, 40),
  end: DateTime(2026, 12, 23, 9, 50),
  journalFilled: false,
  attendanceFilled: false,
);

const prepData = {
  'last_meeting': {
    'date': '2026-12-16',
    'date_label': '16-12-2026',
    'pertemuan_ke': 14,
    'materi': 'Bab Konfigurasi VLAN dan trunking',
    'tugas': 'Latihan membuat VLAN 10 dan 20',
    'journal_filled': false,
  },
  'modul_ajar': {'id': 3, 'title': 'Modul AIJ — VLAN Lanjutan'},
  'today_journal_filled': false,
  'today_presensi_done': false,
};

Widget wrap(Widget home) => MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.emeraldDeep,
            primary: AppColors.emeraldDeep,
            secondary: AppColors.goldMain,
            surface: AppColors.cardWhite),
        scaffoldBackgroundColor: AppColors.surfaceBg,
      ),
      home: home,
    );

Widget label(String text, Widget child) => Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.goldMain),
              ),
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AppColors.goldDark)),
            ),
            const SizedBox(height: 10),
            child,
          ]),
        ),
      ),
    );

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

  group('logika pop-up', () {
    final day = DateTime(2026, 12, 23);
    LessonSessionInfo s(String id, int h1, int m1, int h2, int m2,
            {bool? j, bool? a}) =>
        LessonSessionInfo(
          id: id,
          subject: 'AIJ',
          className: 'TKJ XII',
          start: DateTime(day.year, day.month, day.day, h1, m1),
          end: DateTime(day.year, day.month, day.day, h2, m2),
          journalFilled: j,
          attendanceFilled: a,
        );

    test('persiapan tampil <=15 menit, tidak berulang', () {
      final now = DateTime(2026, 12, 23, 8, 30);
      final c = chooseLessonPopup(
          sessions: [s('1', 8, 40, 9, 50)],
          now: now,
          shown: const {},
          date: '2026-12-23');
      expect(c?.kind, LessonPopupKind.prep);
      final again = chooseLessonPopup(
          sessions: [s('1', 8, 40, 9, 50)],
          now: now,
          shown: {c!.shownKey('2026-12-23')},
          date: '2026-12-23');
      expect(again, isNull);
    });

    test('terlalu awal tidak tampil; sedang berlangsung tampil', () {
      expect(
          chooseLessonPopup(
              sessions: [s('1', 10, 0, 11, 0)],
              now: DateTime(2026, 12, 23, 8, 0),
              shown: const {},
              date: '2026-12-23'),
          isNull);
      expect(
          chooseLessonPopup(
                  sessions: [s('1', 8, 40, 9, 50)],
                  now: DateTime(2026, 12, 23, 9, 0),
                  shown: const {},
                  date: '2026-12-23')
              ?.kind,
          LessonPopupKind.prep);
    });

    test('selesai belum jurnal tampil; sudah lengkap tidak mengganggu', () {
      final now = DateTime(2026, 12, 23, 10, 5);
      expect(
          chooseLessonPopup(
                  sessions: [s('1', 8, 40, 9, 50, j: false, a: true)],
                  now: now,
                  shown: const {},
                  date: '2026-12-23')
              ?.kind,
          LessonPopupKind.finished);
      expect(
          chooseLessonPopup(
              sessions: [s('1', 8, 40, 9, 50, j: true, a: true)],
              now: now,
              shown: const {},
              date: '2026-12-23'),
          isNull);
    });

    test('payload notifikasi membawa sesi prep/done', () {
      final items = ReminderService.lessonItems(
        idStart: 1,
        start: DateTime(2026, 12, 23, 8, 40),
        end: DateTime(2026, 12, 23, 9, 50),
        minutesBefore: 15,
        subject: 'AIJ',
        className: 'TKJ XII',
        isTeacher: true,
        journalFilled: false,
        attendanceFilled: false,
        payloadBase: 'lesson:12',
        now: DateTime(2026, 12, 23, 7, 0),
      );
      expect(items.map((e) => e.payload),
          containsAll(['lesson:12:prep', 'lesson:12:done']));
      expect(
          items.last.body, contains('jangan lupa isi jurnal & absensi siswa'));
    });
  });

  testWidgets('dashboard absensi belum + sudah absen', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(label(
      'RENDER CONTOH • Dashboard Guru • data contoh, bukan HP/live',
      const Column(children: [
        TeacherAttendanceCard(previewData: belumAbsen),
        SizedBox(height: 10),
        TeacherAttendanceCard(previewData: sudahAbsen),
      ]),
    )));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Belum absen masuk'), findsOneWidget);
    expect(find.text('Absen Masuk'), findsOneWidget);
    expect(find.textContaining('Masuk 06:42'), findsOneWidget);
    expect(find.text('Absen Pulang'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/absensi-guru-dashboard.png'));
  });

  testWidgets('pop-up sebelum mengajar', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(label(
      'RENDER CONTOH • Pop-up Persiapan Mengajar • data contoh',
      LessonPrepDialog(
          session: session, prep: prepData, now: DateTime(2026, 12, 23, 8, 30)),
    )));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Siap-siap Mengajar'), findsOneWidget);
    expect(find.textContaining('10 menit lagi'), findsOneWidget);
    expect(find.textContaining('Konfigurasi VLAN'), findsOneWidget);
    expect(find.textContaining('Latihan membuat VLAN'), findsOneWidget);
    expect(find.text('Anda belum mengisi jurnal pertemuan sebelumnya'),
        findsOneWidget);
    expect(find.textContaining('Modul AIJ'), findsOneWidget);
    expect(find.text('Siap, Masuk Kelas'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/absensi-guru-popup-persiapan.png'));
  });

  testWidgets('pop-up sebelum mengajar lebar 320', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(label(
      'RENDER CONTOH • Pop-up Persiapan 320 • data contoh',
      LessonPrepDialog(
          session: session, prep: prepData, now: DateTime(2026, 12, 23, 8, 30)),
    )));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Siap-siap Mengajar'), findsOneWidget);
    expect(find.textContaining('10 menit lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/absensi-guru-popup-persiapan-320.png'));
  });

  testWidgets('pop-up selesai belum jurnal/absensi lebar 320', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(label(
      'RENDER CONTOH • Selesai Mengajar 320 • data contoh',
      FinishedLessonDialog(session: session, prep: prepData),
    )));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Jam Mengajar Selesai'), findsOneWidget);
    expect(find.textContaining('Belum mengisi jurnal dan absensi siswa'),
        findsOneWidget);
    expect(find.text('Isi Jurnal / Presensi'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/absensi-guru-popup-selesai-320.png'));
  });

  testWidgets('rekap kepsek/admin', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        wrap(const TeacherAttendanceScreen(previewData: rekapData)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('2 dari 4 guru sudah absen'), findsOneWidget);
    expect(find.text('Belum absen'), findsNWidgets(2));
    expect(find.textContaining('Masuk 06:42'), findsWidgets);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/absensi-guru-rekap.png'));
  });
}
