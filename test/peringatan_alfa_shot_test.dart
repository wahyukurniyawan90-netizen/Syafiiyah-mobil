import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/alfa_warning_screen.dart';

// Data contoh berlabel.
const items = [
  {
    'student_id': 1,
    'student_name': 'Siswa Contoh A',
    'class_name': 'TKJ XI',
    'alfa_days': 7,
    'last_alfa_date': '2026-12-22',
    'alfa_dates': ['2026-12-22', '2026-12-18', '2026-12-15'],
  },
  {
    'student_id': 2,
    'student_name': 'Siswa Contoh B',
    'class_name': 'TKJ XII',
    'alfa_days': 5,
    'last_alfa_date': '2026-12-21',
    'alfa_dates': ['2026-12-21', '2026-12-17'],
  },
  {
    'student_id': 3,
    'student_name': 'Siswa Contoh C',
    'class_name': 'TKJ X',
    'alfa_days': 3,
    'last_alfa_date': '2026-12-20',
    'alfa_dates': ['2026-12-20'],
  },
  {
    'student_id': 4,
    'student_name': 'Siswa Contoh D',
    'class_name': 'TKJ XI',
    'alfa_days': 2,
    'last_alfa_date': '2026-12-19',
    'alfa_dates': ['2026-12-19'],
  },
];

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

  testWidgets('daftar peringatan + detail lapor OSIS', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const AlfaWarningScreen(
        previewItems: items, previewRoleLabel: 'Ketua OSIS')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('4 siswa perlu perhatian'), findsOneWidget);
    expect(find.text('Perlu BK'), findsWidgets);
    expect(find.text('Peringatan 2'), findsWidgets);
    expect(find.text('Peringatan 1'), findsWidgets);
    expect(find.text('Pantau'), findsWidgets);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(AlfaWarningScreen),
        matchesGoldenFile('goldens/peringatan-alfa.png'));

    await tester.tap(find.text('Siswa Contoh A'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Tanggal alfa'), findsOneWidget);
    expect(find.text('Lapor Pembina OSIS'), findsOneWidget);
    expect(find.text('Lapor Kesiswaan'), findsOneWidget);
    // OSIS tidak melihat tombol Catat di BK.
    expect(find.text('Catat di BK'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/peringatan-alfa-detail.png'));
  });

  testWidgets('lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const AlfaWarningScreen(
        previewItems: items, previewRoleLabel: 'Wali Kelas')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Siswa Contoh A'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(AlfaWarningScreen),
        matchesGoldenFile('goldens/peringatan-alfa-320.png'));
  });
}
