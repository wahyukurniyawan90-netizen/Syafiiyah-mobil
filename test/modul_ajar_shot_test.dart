import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/screens/modul_ajar_screen.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    const dir = '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/material_fonts';
    for (final (family, file) in [
      ('Roboto', 'Roboto-Regular.ttf'), ('Roboto', 'Roboto-Bold.ttf'),
      ('Roboto', 'Roboto-Black.ttf'), ('Roboto', 'Roboto-Medium.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(File('$dir/$file').readAsBytesSync())));
      await loader.load();
    }
  });
  testWidgets('modul ajar daftar + wizard', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: ModulAjarScreen(seedData: {
        'can_monitor': true,
        'monitor': [
          {'nama_guru': 'WAHYU KURNIYAWAN, S.Kom', 'total': 1, 'sudah': true},
          {'nama_guru': 'RENI', 'total': 0, 'sudah': false},
        ],
        'modules': [
          {'id': 1, 'title': 'Pengalamatan IP dan Subnetting', 'nama_mapel': 'Perencanaan dan Pengalamatan Jaringan (PPJ)', 'nama_kelas': 'TKJ XI', 'status': 'published', 'nama_guru': 'WAHYU KURNIYAWAN, S.Kom'},
          {'id': 2, 'title': 'Kabel UTP dan Crimping', 'nama_mapel': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)', 'nama_kelas': 'TKJ XII', 'status': 'draft', 'nama_guru': 'WAHYU KURNIYAWAN, S.Kom'},
        ],
        'assignments': [
          {'id_mapel': 45, 'nama_mapel': 'Perencanaan dan Pengalamatan Jaringan (PPJ)', 'id_kelas': 2, 'nama_kelas': 'TKJ XI'},
        ],
        'mapels': [], 'classes': [],
      }),
    ));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Modul Ajar Saya'), findsOneWidget);
    expect(find.text('Pantauan Kelengkapan Guru'), findsOneWidget);
    await expectLater(find.byType(ModulAjarScreen),
        matchesGoldenFile('goldens/modul-ajar.png'));
    await tester.ensureVisible(find.byType(FloatingActionButton));
    await tester.tap(find.byType(FloatingActionButton), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.textContaining('Langkah 1 dari 5'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Subnetting Dasar');
    await tester.tap(find.text('Buatkan Draf dengan AI'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Lanjut'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.textContaining('Langkah 2 dari 5'), findsOneWidget);
  });
}
