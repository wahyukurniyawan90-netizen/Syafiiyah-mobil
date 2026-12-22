import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/teacher_work_screen.dart';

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

  Widget app(int tab) => MaterialApp(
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
        home: TeacherWorkScreen(
          key: ValueKey(tab),
          initialTab: tab,
          previewSessions: const [
            {
              'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
              'class_name': 'TKJ XI',
              'start_time': '08:40',
              'end_time': '09:50',
              'journal_filled': false,
            },
            {
              'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
              'class_name': 'TKJ XII',
              'start_time': '11:15',
              'end_time': '12:25',
              'journal_filled': false,
            },
          ],
          previewClasses: const [
            {'id': 1, 'class_name': 'TKJ XI', 'subject_name': 'TJKN'},
          ],
          previewStudents: const [
            {'id': 1, 'name': 'Amelia', 'status': 'present'},
            {'id': 2, 'name': 'Romdhania', 'status': 'permit'},
            {'id': 3, 'name': 'Dini Yunisa Lestari', 'status': 'present'},
          ],
        ),
      );

  testWidgets('jurnal presensi kompak', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('08:40–09:50'), findsOneWidget);
    expect(find.text('TJKN • TKJ XI'), findsOneWidget);
    expect(find.text('AIJ • TKJ XII'), findsOneWidget);
    expect(find.text('Materi yang diajarkan *'), findsOneWidget);
    expect(find.text('Simpan Jurnal'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(TeacherWorkScreen),
        matchesGoldenFile('goldens/jurnal-presensi-kompak.png'));

    await tester.pumpWidget(app(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Presensi Kelas'), findsOneWidget);
    expect(find.text('Amelia'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(TeacherWorkScreen),
        matchesGoldenFile('goldens/presensi-kompak.png'));
  });

  testWidgets('jurnal lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });
}
