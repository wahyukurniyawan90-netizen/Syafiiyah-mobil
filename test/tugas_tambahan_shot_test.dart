import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/teacher_duties_screen.dart';

// Data contoh berlabel: nama guru contoh, tugas contoh.
const data = {
  'items': [
    {
      'teacher_id': 1,
      'name': 'Guru Contoh Satu',
      'code': 'A',
      'position': 'Guru Mapel',
      'duties': ['Kesiswaan'],
    },
    {
      'teacher_id': 2,
      'name': 'Guru Contoh Dua',
      'code': 'B',
      'position': 'Guru Mapel',
      'duties': ['BK', 'Pembina OSIS'],
    },
    {
      'teacher_id': 3,
      'name': 'Guru Contoh Tiga',
      'code': 'C',
      'position': 'Guru Mapel',
      'duties': <String>[],
    },
    {
      'teacher_id': 4,
      'name': 'Guru Contoh Empat',
      'code': 'D',
      'position': 'Guru Mapel',
      'duties': ['Kurikulum'],
    },
    {
      'teacher_id': 5,
      'name': 'Guru Contoh Lima',
      'code': 'E',
      'position': 'Guru Mapel',
      'duties': <String>[],
    },
  ],
};

Widget wrap(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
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

  testWidgets('daftar tugas tambahan + edit pilihan', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const TeacherDutiesScreen(previewData: data)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Siapa jadi apa di sekolah'), findsOneWidget);
    expect(find.textContaining('5 guru'), findsOneWidget);
    expect(find.textContaining('2 belum diisi'), findsOneWidget);
    expect(find.text('Belum ada tugas tambahan'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(TeacherDutiesScreen),
        matchesGoldenFile('goldens/tugas-tambahan-guru.png'));

    await tester.tap(find.text('Guru Contoh Tiga'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Ketuk tugasnya, boleh lebih dari satu.'),
        findsOneWidget);
    expect(find.text('Simpan Tugas'), findsOneWidget);
    await tester.tap(find.text('Kesiswaan').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/tugas-tambahan-edit.png'));

    await tester.tap(find.text('Simpan Tugas'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('tersimpan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const TeacherDutiesScreen(previewData: data)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Guru Contoh Satu'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(TeacherDutiesScreen),
        matchesGoldenFile('goldens/tugas-tambahan-guru-320.png'));
  });
}
