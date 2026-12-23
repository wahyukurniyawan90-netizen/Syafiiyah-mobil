import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/academic_module_screen.dart';
import 'package:safiyah_mobile/screens/bank_soal_screen.dart';

// Data contoh berlabel, judul menyerupai foto HP Sandi:
// TJKN, AIJ Bab 1-7, dan PAI (bukan ampunan Sandi).
const contexts = [
  {'class_id': 1, 'class_name': 'TKJ X', 'subject_id': 11,
   'subject_name': 'Perencanaan dan Pengalamatan Jaringan (PPJ)'},
  {'class_id': 2, 'class_name': 'TKJ XI', 'subject_id': 12,
   'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)'},
  {'class_id': 3, 'class_name': 'TKJ XII', 'subject_id': 13,
   'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)'},
];

const items = [
  {
    'id': 3,
    'title': 'AIJ Bab 1–7: Administrasi Infrastruktur Jaringan',
    'nama_mapel': 'Administrasi Infrastruktur Jaringan (AIJ)',
    'subject_id': 13,
    'total_questions': 40,
    'tampil_pg': 30,
    'tampil_esai': 5,
    'kkm': 75,
    'bank_level': 12,
    'status': 1,
    'total_schedules': 1,
    'questions': [
      {
        'nomor_soal': 1, 'jenis': 1, 'kesulitan': 2,
        'soal': 'Perangkat yang menghubungkan dua jaringan berbeda '
            'dan menentukan jalur paket adalah…',
        'opsi_a': 'Hub', 'opsi_b': 'Router', 'opsi_c': 'Repeater',
        'opsi_d': 'Modem analog', 'opsi_e': 'Kabel UTP',
        'jawaban': 'B',
      },
      {
        'nomor_soal': 2, 'jenis': 1, 'kesulitan': 1,
        'soal': 'Alamat IP versi 4 terdiri dari berapa bit?',
        'opsi_a': '16 bit', 'opsi_b': '32 bit', 'opsi_c': '64 bit',
        'opsi_d': '128 bit', 'opsi_e': '256 bit',
        'jawaban': 'B',
      },
      {
        'nomor_soal': 3, 'jenis': 2, 'kesulitan': 3,
        'soal': 'Jelaskan langkah konfigurasi VLAN pada switch '
            'dan alasan pemisahan broadcast domain.',
        'jawaban': '',
      },
    ],
  },
  {
    'id': 2,
    'title': 'TJKN: Pengkabelan UTP dan Jaringan Nirkabel',
    'nama_mapel': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
    'subject_id': 12,
    'total_questions': 30,
    'tampil_pg': 25,
    'tampil_esai': 5,
    'kkm': 75,
    'bank_level': 11,
    'status': 1,
    'total_schedules': 0,
  },
  {
    'id': 1,
    'title': 'Pendidikan Agama Islam (PAI)',
    'nama_mapel': 'Pendidikan Agama Islam (PAI)',
    'subject_id': 99,
    'total_questions': 11,
    'tampil_pg': 10,
    'tampil_esai': 0,
    'kkm': 70,
    'bank_level': 10,
    'status': 1,
    'total_schedules': 0,
  },
];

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
      home: const AcademicModuleScreen(
        type: AcademicModuleType.exams,
        title: 'Bank Soal CBT',
        previewItems: items,
        previewContexts: contexts,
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

  test('saringan ampunan: PAI hilang untuk guru PPJ/TJKN/AIJ', () {
    final taught = TaughtSubjects.fromContexts(
        contexts.map((e) => Map<String, dynamic>.from(e)).toList());
    final maps =
        items.map((e) => Map<String, dynamic>.from(e)).toList();
    final shown = filterBankSoal(maps, taught: taught, seeAll: false);
    expect(shown.map(bankSubjectCode), ['AIJ', 'TJKN']);
    // Tanpa subject_id pun kode/nama mapel tetap menyaring.
    final noIds = maps.map((e) => {...e}..remove('subject_id')).toList();
    expect(filterBankSoal(noIds, taught: taught, seeAll: false).length, 2);
    // Admin/kepala sekolah melihat semua termasuk PAI.
    expect(filterBankSoal(maps, taught: taught, seeAll: true).length, 3);
    final a = bankListAnalysis(shown);
    expect(a['banks'], 2);
    expect(a['questions'], 70); // 40 AIJ + 30 TJKN dari API
    final qa = questionAnalysis(items.first['questions'] as List);
    expect(qa['jenis'], {'Pilihan Ganda': 2, 'Esai': 1});
    expect(qa['kesulitan'], {'Sedang': 1, 'Mudah': 1, 'Sulit': 1});
  });

  testWidgets('daftar premium, PAI tidak tampil, detail+preview',
      (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('2 bank soal'), findsOneWidget);
    expect(find.textContaining('Sesuai mapel ampunan Anda'),
        findsOneWidget);
    expect(find.textContaining('1 bank di luar ampunan'),
        findsOneWidget);
    expect(find.textContaining('Pendidikan Agama Islam'), findsNothing);
    expect(find.text('Buat Bank Soal'), findsOneWidget);
    expect(find.text('Edit'), findsNWidgets(2));
    expect(find.text('Hapus'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(AcademicModuleScreen),
        matchesGoldenFile('goldens/bank-soal-daftar.png'));
    await tester.tap(find.textContaining('AIJ Bab 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(BankSoalDetailScreen), findsOneWidget);
    expect(find.textContaining('Analisis bank soal'), findsOneWidget);
    expect(find.textContaining('Pilihan Ganda: 2'), findsOneWidget);
    expect(find.textContaining('Kunci jawaban: B'), findsNWidgets(2));
    expect(find.textContaining('belum ada nilai ujian'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(BankSoalDetailScreen),
        matchesGoldenFile('goldens/bank-soal-detail.png'));
  });

  testWidgets('form buat bank + bantuan AI, mapel hanya ampunan',
      (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Buat Bank Soal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(BankSoalFormScreen), findsOneWidget);
    expect(find.textContaining('Bantuan AI'), findsOneWidget);
    expect(find.text('Buat Soal dengan AI'), findsOneWidget);
    expect(find.text('Simpan Bank Soal'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(BankSoalFormScreen),
        matchesGoldenFile('goldens/bank-soal-form.png'));
  });

  testWidgets('lebar 320 daftar/detail/form tanpa overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('AIJ Bab 1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Buat Bank Soal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(BankSoalFormScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
