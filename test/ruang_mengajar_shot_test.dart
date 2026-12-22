import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/academic_module_screen.dart';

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
  testWidgets('ruang mengajar premium', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    String hm(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    await tester.pumpWidget(MaterialApp(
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
      home: AcademicModuleScreen(
        type: AcademicModuleType.teacherSessions,
        title: 'Ruang Mengajar',
        previewItems: [
          {
            'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
            'class_name': 'TKJ XI',
            'start_time': hm(now.subtract(const Duration(minutes: 30))),
            'end_time': hm(now.add(const Duration(minutes: 40))),
            'journal_filled': false,
          },
          {
            'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
            'class_name': 'TKJ XII',
            'start_time': hm(now.subtract(const Duration(hours: 3))),
            'end_time': hm(now.subtract(const Duration(hours: 2))),
            'journal_filled': false,
          },
        ],
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Isi Jurnal'), findsNWidgets(2));
    expect(find.text('2 sesi hari ini'), findsOneWidget);
    expect(find.text('2 jurnal belum diisi'), findsOneWidget);
    expect(find.text('Presensi belum dicek'), findsNWidgets(2));
    expect(find.text('Berlangsung'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Jurnal belum diisi'), findsNWidgets(2));
    await expectLater(find.byType(AcademicModuleScreen),
        matchesGoldenFile('goldens/ruang-mengajar-premium.png'));
  });
}
