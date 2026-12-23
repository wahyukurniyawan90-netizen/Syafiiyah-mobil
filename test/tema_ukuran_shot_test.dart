import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/modul_ajar_screen.dart';
import 'package:safiyah_mobile/widgets/premium_form.dart';

/// Tema ukuran terpusat (AppSizes): tombol/kotak ±20% lebih kecil,
/// seragam, satu tempat ubah. Screenshot Buat Modul Ajar Langkah 1
/// (halaman di foto Sandi 2026-12-23) lebar 412 + 320.
void main() {
  setUpAll(() async {
    const dir =
        '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/material_fonts';
    for (final (family, file) in [
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final loader = FontLoader(family)
        ..addFont(Future.value(
            ByteData.sublistView(File('$dir/$file').readAsBytesSync())));
      await loader.load();
    }
    final roboto = FontLoader('Roboto')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
    await roboto.load();
    final jakarta = FontLoader('PlusJakartaSans')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
    await jakarta.load();
  });

  // Cermin bagian ukuran AppTheme.lightTheme tanpa GoogleFonts
  // (font itu gagal dimuat di lingkungan tes; di HP normal).
  // Nilai ukurannya tetap satu sumber: AppSizes.
  ThemeData themeTes() {
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      scaffoldBackgroundColor: AppColors.surfaceBg,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: AppSizes.materialButtonStyle(
          background: AppColors.emeraldDeep,
          foreground: Colors.white,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        isDense: true,
        contentPadding: AppSizes.inputPadding,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.inputRadius),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
      ),
    );
  }

  test('AppSizes satu sumber: tombol lebih kecil dari ukuran lama', () {
    expect(AppSizes.skala, 0.8);
    expect(AppSizes.buttonHeight, lessThan(52)); // dulu 52
    expect(AppSizes.buttonHeight, greaterThanOrEqualTo(44));
    expect(AppSizes.inputPadding.vertical, lessThan(24)); // dulu 12+12
    expect(AppSizes.cardRadius, lessThan(20));
    expect(AppCompact.cardPadding, AppSizes.cardPadding);
    expect(AppCompact.sectionGap, AppSizes.sectionGap);
  });

  Future<void> bukaWizard(WidgetTester tester, Size size) async {
    tester.view.physicalSize = Size(size.width * 2, size.height * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: themeTes(),
      home: ModulAjarScreen(seedData: {
        'can_monitor': false,
        'monitor': [],
        'modules': [],
        'assignments': [
          {
            'id_mapel': 45,
            'nama_mapel': 'Perencanaan dan Pengalamatan Jaringan (PPJ)',
            'id_kelas': 2,
            'nama_kelas': 'TKJ XI'
          },
        ],
        'mapels': [],
        'classes': [],
      }),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.textContaining('Langkah 1 dari 5'), findsOneWidget);
    expect(find.text('Bingung mulai dari mana?'), findsOneWidget);
    expect(find.text('Minta Saran AI'), findsOneWidget);
    // Tombol utama sekarang setinggi AppSizes.buttonHeight (44),
    // bukan 52+ seperti sebelumnya.
    final tombolSaran = find.ancestor(
      of: find.text('Minta Saran AI'),
      matching: find.byType(PremiumPrimaryButton),
    );
    expect(tester.getSize(tombolSaran).height,
        closeTo(AppSizes.buttonHeight, 1));
    final tombolLanjut = find.ancestor(
      of: find.text('Lanjut'),
      matching: find.byType(PremiumPrimaryButton),
    );
    expect(tester.getSize(tombolLanjut).height,
        closeTo(AppSizes.buttonHeight, 1));
    expect(tester.takeException(), isNull);
  }

  testWidgets('Buat Modul Ajar kompak 412', (tester) async {
    await bukaWizard(tester, const Size(412, 915));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/tema-ukuran-modul-ajar.png'));
  });

  testWidgets('Buat Modul Ajar kompak 320 tanpa overflow', (tester) async {
    await bukaWizard(tester, const Size(320, 700));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/tema-ukuran-modul-ajar-320.png'));
  });

  testWidgets('tombol Material bawaan ikut AppSizes', (tester) async {
    tester.view.physicalSize = const Size(412, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: themeTes(),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton(onPressed: () {}, child: const Text('Simpan')),
              const SizedBox(height: AppSizes.sectionGap),
              const TextField(
                decoration: InputDecoration(labelText: 'Judul'),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(tester.getSize(find.byType(ElevatedButton)).height,
        closeTo(AppSizes.buttonHeight, 1));
    expect(tester.takeException(), isNull);
  });
}
