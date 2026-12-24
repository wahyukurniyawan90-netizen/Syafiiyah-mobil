import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/academic_module_screen.dart';

void main() {
  setUpAll(() async {
    const dir =
        '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(
          File('$dir/MaterialIcons-Regular.otf').readAsBytesSync())));
    await loader.load();
    for (final fam in ['Roboto', 'PlusJakartaSans']) {
      final l = FontLoader(fam)
        ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
      await l.load();
    }
  });

  String tgl(int addDays, int h) {
    final d = DateTime.now().add(Duration(days: addDays));
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} ${h.toString().padLeft(2, '0')}:00:00';
  }

  // Sengaja acak: lampau dulu, mendatang jauh sebelum dekat.
  List<dynamic> contoh() => [
        {'title': 'Rapat Evaluasi Semester', 'category': 'Rapat', 'location': 'Ruang Guru', 'start_at': tgl(-6, 9)},
        {'title': 'Persiapan MPLS Tahun Pelajaran 2026/2027', 'category': 'Sekolah', 'location': 'Aula Sekolah', 'start_at': tgl(21, 8)},
        {'title': 'Rapat Persiapan PPDB Gelombang II', 'category': 'Rapat', 'location': 'Ruang Guru', 'start_at': tgl(2, 8)},
        {'title': 'Pemilihan Ketua OSIS SMK Salafiyah Syafi\'iyah', 'category': 'OSIS', 'location': 'Aula Sekolah', 'start_at': tgl(9, 10)},
        {'title': 'Upacara Bendera', 'category': 'Sekolah', 'location': 'Halaman Sekolah', 'start_at': tgl(-13, 7)},
      ];

  Future<void> buka(WidgetTester tester, Size size) async {
    tester.view.physicalSize = Size(size.width * 2, size.height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'PlusJakartaSans',
          scaffoldBackgroundColor: AppColors.surfaceBg),
      home: AcademicModuleScreen(
        type: AcademicModuleType.agenda,
        title: 'Agenda Sekolah',
        previewItems: contoh(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('agenda mendatang di atas lampau di bawah 412', (tester) async {
    await buka(tester, const Size(412, 900));
    expect(find.text('Mendatang'), findsWidgets);
    expect(find.text('Sudah lewat'), findsOneWidget);
    expect(find.text('3 mendatang'), findsOneWidget);
    final dekat = tester.getTopLeft(find.textContaining('Rapat Persiapan PPDB')).dy;
    final jauh = tester.getTopLeft(find.textContaining('Persiapan MPLS')).dy;
    final lampau = tester.getTopLeft(find.textContaining('Rapat Evaluasi')).dy;
    expect(dekat, lessThan(jauh));
    expect(jauh, lessThan(lampau));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/agenda-sekolah.png'));
  });

  testWidgets('agenda 320 tanpa overflow', (tester) async {
    await buka(tester, const Size(320, 760));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/agenda-sekolah-320.png'));
  });
}
