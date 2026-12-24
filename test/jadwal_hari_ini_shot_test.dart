import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:safiyah_mobile/screens/schedule_screen.dart';

Map<String, dynamic> _item(int day, String kelas, String mapel, String guru,
        String kode, String mulai, String selesai, String jam) =>
    {
      'day_id': day,
      'nama_kelas': kelas,
      'nama_mapel': mapel,
      'nama_guru': guru,
      'kode_guru': kode,
      'start_time': mulai,
      'end_time': selesai,
      'jam_ke': jam,
    };

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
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

  final items = [
    _item(3, 'TKJ X', 'PJOK', 'RENI KURNIAWATY, S.Pd', 'F', '07:30', '08:40',
        '1-2'),
    _item(4, 'TKJ X', 'PJOK', 'RENI KURNIAWATY, S.Pd', 'F', '07:30', '08:40',
        '1-2'),
    _item(4, 'TKJ XI', 'PJOK', 'RENI KURNIAWATY, S.Pd', 'F', '07:30', '08:40',
        '1-2'),
    _item(4, 'TKJ XII', 'Bahasa Inggris', 'USWATUN HASANAH, S.Pd', 'H',
        '07:30', '08:40', '1-2'),
    _item(4, 'TKJ X', 'DDPTK', 'DEDDY IRAWAN, S.Kom', 'D', '08:40', '09:50',
        '3-4'),
    _item(4, 'TKJ XI', 'PAI', 'MILA MARTIANI, S.Pd.I', 'I', '08:40', '09:50',
        '3-4'),
    _item(4, 'TKJ XII', 'PKK', 'LIA UMAMI, S.Pd', 'G', '08:40', '09:50', '3-4'),
    {
      'day_id': 4,
      'nama_mapel': 'ISTIRAHAT',
      'is_break': true,
      'start_time': '09:50',
      'end_time': '10:05',
    },
  ];

  testWidgets('lewat tengah malam pindah ke hari ini, status langsung',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var fakeNow = DateTime(2026, 12, 23, 17, 0); // Rabu sore
    await tester.pumpWidget(MaterialApp(
      home: ScheduleScreen(nowProvider: () => fakeNow, initialItems: items),
    ));
    await tester.pump();
    expect(find.textContaining('Rabu, 23 Desember 2026'), findsOneWidget);

    // Kamis 08.01 seperti foto Sandi: jam 1-2 sedang berlangsung.
    fakeNow = DateTime(2026, 12, 24, 8, 1);
    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    expect(find.textContaining('Kamis, 24 Desember 2026'), findsOneWidget);
    expect(find.text('Hari Ini'), findsOneWidget);
    expect(find.text('3 Berlangsung'), findsOneWidget);
    expect(find.text('3 Akan Datang'), findsOneWidget);
    await expectLater(find.byType(ScheduleScreen),
        matchesGoldenFile('goldens/jadwal-hari-ini.png'));
  });

  testWidgets('lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fakeNow = DateTime(2026, 12, 24, 8, 1);
    await tester.pumpWidget(MaterialApp(
      home: ScheduleScreen(nowProvider: () => fakeNow, initialItems: items),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(ScheduleScreen),
        matchesGoldenFile('goldens/jadwal-hari-ini-320.png'));
  });
}
