import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/academic_module_screen.dart';
import 'package:safiyah_mobile/screens/material_picker_screen.dart';

const items = [
  {
    'id': 8,
    'title': 'Mastering Network Security: Implementasi Firewall dan '
        'Arsitektur Pertahanan Jaringan Industri',
    'nama_mapel': 'Administrasi Infrastruktur Jaringan (AIJ)',
    'nama_kelas': 'TKJ XII',
    'description': '<html><body><div><h3>1. Pendahuluan &amp; Tujuan '
        'Pembelajaran</h3><p>Modul ini dirancang khusus untuk siswa '
        'TKJ XII memahami firewall dan pertahanan jaringan.</p>'
        '<h3>2. Materi Inti</h3><p>Firewall menyaring lalu lintas '
        'jaringan berdasarkan aturan keamanan yang ditetapkan.</p>'
        '</div></body></html>',
    'link_file': null,
    'youtube': '',
    'file': 'a:0:{}',
  },
  {
    'id': 7,
    'title': 'Mastering Physical Layer: Standar Internasional '
        'Pengkabelan UTP dan Implementasi RJ-45 untuk Profesional TJKT',
    'nama_mapel': 'Administrasi Infrastruktur Jaringan (AIJ)',
    'nama_kelas': 'TKJ XII',
    'description': '<p>1. Pendahuluan</p><p>Pengkabelan UTP memakai '
        'standar T568A dan T568B untuk konektor RJ-45.</p>',
    'link_file': null,
    'youtube': '',
    'file': 'a:0:{}',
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
        type: AcademicModuleType.materials,
        title: 'Materi Ajar',
        previewItems: items,
        previewContexts: [
          {
            'class_id': 3,
            'class_name': 'TKJ XII',
            'subject_id': 9,
            'subject_name': 'AIJ',
          },
          {
            'class_id': 2,
            'class_name': 'TKJ XI',
            'subject_id': 9,
            'subject_name': 'AIJ',
          },
        ],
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

  testWidgets('materi ajar bisa dibuka detailnya', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('2 materi'), findsOneWidget);
    expect(find.text('2 siap dibuka'), findsOneWidget);
    expect(find.text('Ketuk untuk membuka'), findsNWidgets(2));
    expect(find.text('Buat Materi'), findsOneWidget);
    expect(find.text('Edit'), findsNWidgets(2));
    await expectLater(find.byType(AcademicModuleScreen),
        matchesGoldenFile('goldens/materi-ajar.png'));
    // Ketuk kartu pertama -> detail isi materi tampil.
    await tester.tap(find.textContaining('Mastering Network Security'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(MaterialDetailScreen), findsOneWidget);
    expect(find.textContaining('Pendahuluan'), findsWidgets);
    expect(find.textContaining('Firewall menyaring'), findsOneWidget);
    await expectLater(find.byType(MaterialDetailScreen),
        matchesGoldenFile('goldens/materi-ajar-detail.png'));
  });

  testWidgets('materi ajar lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Mastering Network Security'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('form buat dan edit materi premium', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Buat Materi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(MaterialFormScreen), findsOneWidget);
    expect(find.textContaining('Belum diisi'), findsOneWidget);
    await tester.enterText(
        find.byType(TextField).first, 'Pengkabelan UTP dan RJ-45');
    await tester.enterText(find.byType(TextField).at(1),
        'Siswa mempraktikkan susunan kabel straight dan cross.');
    await tester.pump();
    expect(find.textContaining('Belum diisi'), findsNothing);
    await expectLater(find.byType(MaterialFormScreen),
        matchesGoldenFile('goldens/materi-ajar-form.png'));
    await tester.tap(find.text('Simpan Materi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(AcademicModuleScreen), findsOneWidget);
    // Edit materi pertama: judul terisi dari data lama.
    await tester.tap(find.text('Edit').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Edit Materi Ajar'), findsOneWidget);
    expect(find.textContaining('Mastering Network Security'),
        findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pemilih materi Titip KBM dan upload file', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Map<String, dynamic>? result;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Roboto',
          scaffoldBackgroundColor: AppColors.surfaceBg),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                result = await Navigator.of(context)
                    .push<Map<String, dynamic>>(MaterialPageRoute(
                  builder: (_) => const MaterialPickerScreen(
                    subjectName: 'AIJ',
                    className: 'TKJ XII',
                    previewItems: items,
                  ),
                ));
              },
              child: const Text('Pilih'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Pilih'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Upload file saja'), findsOneWidget);
    expect(find.textContaining('Sesuai sesi ini'), findsWidgets);
    await expectLater(find.byType(MaterialPickerScreen),
        matchesGoldenFile('goldens/materi-ajar-picker.png'));
    await tester.tap(find.textContaining('Mastering Network Security'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(result?['source'], 'material');
    expect(result?['material_id'], 8);
    // Jalur upload file seperti sebelumnya.
    await tester.tap(find.text('Pilih'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Upload file saja'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(result?['source'], 'upload');
    expect(tester.takeException(), isNull);
  });
}
