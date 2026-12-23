import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/bolos_jam_screen.dart';

// Data contoh berlabel: hadir jam 1-2, alfa jam 3-4, kembali
// jam 5; satu sesi guru belum presensi = belum dicek.
const data = {
  'date': '2026-12-23',
  'items': [
    {
      'student_id': 1,
      'student_name': 'Siswa Contoh A',
      'class_name': 'TKJ XI',
      'bolos_from_jam': 3,
      'kembali_jam': 5,
      'bolos_days_semester': 3,
      'timeline': [
        {'jam_ke': 1, 'subject_name': 'PPJ', 'status': 'H'},
        {'jam_ke': 2, 'subject_name': 'PPJ', 'status': 'H'},
        {'jam_ke': 3, 'subject_name': 'TJKN', 'status': 'A'},
        {'jam_ke': 4, 'subject_name': 'TJKN', 'status': 'A'},
        {'jam_ke': 5, 'subject_name': 'AIJ', 'status': 'H'},
        {'jam_ke': 6, 'subject_name': 'AIJ', 'status': '?'},
      ],
    },
    {
      'student_id': 2,
      'student_name': 'Siswa Contoh B',
      'class_name': 'TKJ XII',
      'bolos_from_jam': 2,
      'kembali_jam': null,
      'bolos_days_semester': 1,
      'timeline': [
        {'jam_ke': 1, 'subject_name': 'AIJ', 'status': 'H'},
        {'jam_ke': 2, 'subject_name': 'TJKN', 'status': 'A'},
        {'jam_ke': 3, 'subject_name': 'TJKN', 'status': '?'},
      ],
    },
  ],
  'unchecked_sessions': [
    {
      'class_name': 'TKJ XI',
      'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
      'jam_label': '6',
      'teacher_name': 'Guru Contoh',
    },
    {
      'class_name': 'TKJ XII',
      'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
      'jam_label': '3-4',
      'teacher_name': '',
    },
  ],
};

const simpleData = {
  'date': '2026-12-23',
  'viewer': {'role': 'guru', 'simple_teacher': true},
  'items': [],
  'unchecked_sessions': [],
  'my_sessions': [
    {
      'jam_ke': 3,
      'class_name': 'TKJ XI',
      'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel',
      'subject_code': 'TJKN',
      'materi': 'Pengkabelan UTP dan crimping',
      'checked': true,
      'absent': [
        {'student_name': 'Siswa Contoh A', 'status': 'Alfa'},
        {'student_name': 'Siswa Contoh B', 'status': 'Izin'},
      ],
    },
    {
      'jam_ke': 5,
      'class_name': 'TKJ XII',
      'subject_name': 'Administrasi Infrastruktur Jaringan',
      'subject_code': 'AIJ',
      'materi': 'Konfigurasi VLAN',
      'checked': true,
      'absent': [],
    },
    {
      'jam_ke': 7,
      'class_name': 'TKJ XI',
      'subject_name': 'Perencanaan dan Pengalamatan Jaringan',
      'subject_code': 'PPJ',
      'materi': null,
      'checked': false,
      'absent': [],
    },
  ],
};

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

  testWidgets('daftar bolos jam + belum dicek + detail', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const BolosJamScreen(previewData: data)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('2 siswa bolos jam'), findsOneWidget);
    expect(find.textContaining('bolos mulai jam 3'), findsOneWidget);
    expect(find.textContaining('kembali jam 5'), findsOneWidget);
    expect(find.text('J1 Hadir'), findsWidgets);
    expect(find.text('J3 Alfa'), findsWidgets);
    expect(find.text('J6 Belum dicek'), findsOneWidget);
    expect(find.text('Belum Dicek Guru'), findsOneWidget);
    expect(find.textContaining('TIDAK dianggap alfa'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(BolosJamScreen),
        matchesGoldenFile('goldens/pantauan-bolos-jam.png'));

    await tester.tap(find.text('Siswa Contoh A'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Presensi per jam hari ini'), findsOneWidget);
    expect(find.text('Lapor Pembina OSIS'), findsOneWidget);
    expect(find.text('Lapor Kesiswaan'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/pantauan-bolos-jam-detail.png'));
  });

  testWidgets('guru simple: jam sendiri, tidak masuk + materi', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(wrap(const BolosJamScreen(previewData: simpleData)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Jam Mengajar Saya'), findsOneWidget);
    expect(find.textContaining('Materi: Pengkabelan UTP'), findsOneWidget);
    expect(find.text('3 sesi'), findsOneWidget);
    expect(find.text('2 absen'), findsOneWidget);
    expect(find.text('2 tidak masuk'), findsOneWidget);
    expect(find.text('Siswa Contoh A • Alfa'), findsOneWidget);
    expect(find.text('Siswa Contoh B • Izin'), findsOneWidget);
    expect(find.text('Semua siswa masuk.'), findsOneWidget);
    expect(find.textContaining('Belum presensi'), findsWidgets);
    expect(find.text('Bolos Jam'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(BolosJamScreen),
        matchesGoldenFile('goldens/pantauan-bolos-jam-guru-simple.png'));
  });

  testWidgets('guru simple lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(wrap(const BolosJamScreen(previewData: simpleData)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Jam Mengajar Saya'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(BolosJamScreen),
        matchesGoldenFile('goldens/pantauan-bolos-jam-guru-simple-320.png'));
  });

  testWidgets('lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const BolosJamScreen(previewData: data)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Siswa Contoh A'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(BolosJamScreen),
        matchesGoldenFile('goldens/pantauan-bolos-jam-320.png'));
  });
}
