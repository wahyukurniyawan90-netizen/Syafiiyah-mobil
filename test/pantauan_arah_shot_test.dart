import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/teaching_progress_screen.dart';

const seed = {
  'summary': {
    'journals_total': 5,
    'modules_total': 2,
    'modules_published': 1,
  },
  'items': [
    {
      'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
      'subject_code': 'AIJ',
      'class_name': 'TKJ XII',
      'planned': [
        {
          'title': 'Bab 3 — Firewall dan Pertahanan Jaringan',
          'meeting_count': 4,
          'status': 'published'
        },
        {
          'title': 'Bab 4 — Monitoring Jaringan',
          'meeting_count': 4,
          'status': 'draft'
        },
      ],
      'planned_meetings': 8,
      'journal_count': 3,
      'last_journal': {
        'date': '2026-12-22',
        'meeting': 3,
        'material': 'Bab 3 — Aturan firewall dasar',
        'next_material': 'Bab 3 — Praktik konfigurasi firewall',
        'activity': 'Penjelasan dan diskusi',
        'task': 'Buat ringkasan aturan firewall',
        'note': '',
        'status': 'selesai',
      },
    },
    {
      'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
      'subject_code': 'TJKN',
      'class_name': 'TKJ XI',
      'planned': [],
      'planned_meetings': 0,
      'journal_count': 2,
      'last_journal': {
        'date': '2026-12-21',
        'meeting': 2,
        'material': 'Pengkabelan UTP dan RJ-45',
        'next_material': '',
        'activity': 'Praktik crimping',
        'task': '',
        'note': '',
        'status': 'selesai',
      },
    },
  ],
};

Widget app() => MaterialApp(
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
      home: const TeachingProgressScreen(seedData: seed),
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

  testWidgets('pantauan arah mengajar tampil', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('PRATINJAU DATA CONTOH'), findsOneWidget);
    expect(find.text('Kinerja Mengajar Saya'), findsOneWidget);
    expect(find.text('Terakhir Mengajar'), findsOneWidget);
    expect(find.textContaining('Aturan firewall dasar'), findsWidgets);
    expect(find.textContaining('Tugas: Buat ringkasan'), findsOneWidget);
    expect(find.text('38%'), findsOneWidget);
    expect(find.textContaining('Belum ada Modul Ajar'), findsOneWidget);
    expect(find.textContaining('Tidak ada tugas'), findsOneWidget);
    await expectLater(find.byType(TeachingProgressScreen),
        matchesGoldenFile('goldens/pantauan-arah.png'));
  });

  testWidgets('pantauan arah lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(TeachingProgressScreen),
        matchesGoldenFile('goldens/pantauan-arah-320.png'));
  });
}
