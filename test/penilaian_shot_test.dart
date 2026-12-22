import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/penilaian_screen.dart';

const _classes = <Map<String, dynamic>>[
  {
    'id': 11,
    'subject_id': 101,
    'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
    'class_name': 'TKJ XI',
    'student_count': 16,
  },
  {
    'id': 12,
    'subject_id': 102,
    'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
    'class_name': 'TKJ XII',
    'student_count': 16,
  },
  {
    'id': 11,
    'subject_id': 103,
    'subject_name': 'Perencanaan dan Pengalamatan Jaringan (PPJ)',
    'class_name': 'TKJ XI',
    'student_count': 16,
  },
  {
    'id': 11,
    'subject_id': 102,
    'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
    'class_name': 'TKJ XI',
    'student_count': 16,
  },
];

Map<String, dynamic> _grades() => {
      'students': [
        for (var i = 1; i <= 8; i++)
          {
            'id': i,
            'name': 'Santri Contoh $i',
            'scores': i <= 5
                ? {
                    'harian': 78 + i,
                    'tugas': 80 + i,
                    'praktik': 82 + i,
                    'uts': 76 + i,
                    'final_grade': 80 + i,
                  }
                : <String, dynamic>{},
          },
      ],
      'assessments': [
        {
          'title': 'Praktik crimping kabel UTP',
          'type': 'praktik',
          'date': '2026-12-20',
        },
        {'title': 'Tugas subnetting', 'type': 'tugas', 'date': '2026-12-18'},
      ],
    };

Widget _app(int tab) => MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.emeraldDeep,
            primary: AppColors.emeraldDeep,
            secondary: AppColors.goldMain),
      ),
      home: PenilaianScreen(
        previewClasses: _classes,
        previewGrades: _grades(),
        initialTab: tab,
      ),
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

  for (final (tab, name) in [
    (0, 'ringkasan'),
    (1, 'input-nilai'),
    (2, 'santri'),
  ]) {
    testWidgets('shot penilaian $name 412', (tester) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(tab));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('PRATINJAU DATA CONTOH'), findsOneWidget);
      await expectLater(find.byType(PenilaianScreen),
          matchesGoldenFile('goldens/penilaian-$name-412.png'));
    });
  }

  testWidgets('shot penilaian ringkasan 360', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(0));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(PenilaianScreen),
        matchesGoldenFile('goldens/penilaian-ringkasan-360.png'));
  });

  for (final width in [320.0, 600.0, 800.0]) {
    for (final tab in [0, 1, 2]) {
      testWidgets('penilaian tab $tab no overflow $width skala 1.3',
          (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MediaQuery(
          data: MediaQueryData(
              size: Size(width, 1000),
              textScaler: const TextScaler.linear(1.3)),
          child: _app(tab),
        ));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('rata-rata tampil garis saat belum ada nilai', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
      home: PenilaianScreen(
        previewClasses: _classes,
        previewGrades: {
          'students': [
            for (var i = 1; i <= 16; i++)
              {'id': i, 'name': 'Santri Contoh $i', 'scores': {}},
          ],
        },
      ),
    ));
    await tester.pump();
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Belum ada nilai'), findsOneWidget);
    expect(find.textContaining('16 santri belum'), findsOneWidget);
  });
}
