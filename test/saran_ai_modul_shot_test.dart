import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/screens/modul_ajar_screen.dart';

Map<String, dynamic> seed() => {
      'can_monitor': false,
      'monitor': [],
      'modules': [],
      'assignments': [
        {
          'id_mapel': '1',
          'nama_mapel': 'Perencanaan dan Pengalamatan Jaringan (PPJ)',
          'id_kelas': '2',
          'nama_kelas': 'TKJ XI'
        },
        {
          'id_mapel': '3',
          'nama_mapel': 'Administrasi Infrastruktur Jaringan (AIJ)',
          'id_kelas': '4',
          'nama_kelas': 'TKJ XII'
        },
      ],
      'mapels': [],
      'classes': [],
    };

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

  Future<void> bukaWizard(WidgetTester tester) async {
    await tester.pumpWidget(
        MaterialApp(home: ModulAjarScreen(seedData: seed())));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.textContaining('Langkah 1 dari 5'), findsOneWidget);
    expect(find.text('Bingung mulai dari mana?'), findsOneWidget);
  }

  testWidgets('saran AI ketuk judul terisi 412', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await bukaWizard(tester);
    await tester.ensureVisible(find.text('Minta Saran AI'));
    await tester.tap(find.text('Minta Saran AI'));
    await tester.pump(const Duration(milliseconds: 600));
    // Seed tidak memanggil server: saran awal lokal berlabel jujur.
    expect(find.textContaining('Saran awal'), findsOneWidget);
    expect(find.text('Pengalamatan IP Address IPv4 dan Subnetting'), findsOneWidget);
    expect(find.textContaining('VLAN'), findsOneWidget);
    await tester.ensureVisible(
        find.text('Pengalamatan IP Address IPv4 dan Subnetting'));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/saran-ai-modul.png'));
    await tester.tap(find.text('Pengalamatan IP Address IPv4 dan Subnetting'));
    await tester.pump(const Duration(milliseconds: 400));
    // Judul terisi, keterangan belum diisi hilang, draf AI bisa diketuk.
    expect(find.textContaining('Isi dulu:'), findsNothing);
    await tester.ensureVisible(find.text('Buatkan Draf dengan AI'));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/saran-ai-modul-terpilih.png'));
  });

  testWidgets('saran AI lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await bukaWizard(tester);
    await tester.ensureVisible(find.text('Minta Saran AI'));
    await tester.tap(find.text('Minta Saran AI'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Pengalamatan IP Address IPv4 dan Subnetting'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
