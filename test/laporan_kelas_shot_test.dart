import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/api_features_screen.dart';

// Data contoh berlabel, 5 kelas-mapel persis foto HP Sandi.
const classes = [
  {'id': 2, 'class_name': 'TKJ XI', 'subject_id': 11, 'student_count': 16,
   'subject_name': 'Perencanaan dan Pengalamatan Jaringan (PPJ)'},
  {'id': 2, 'class_name': 'TKJ XI', 'subject_id': 12, 'student_count': 16,
   'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)'},
  {'id': 3, 'class_name': 'TKJ XII', 'subject_id': 12, 'student_count': 10,
   'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)'},
  {'id': 2, 'class_name': 'TKJ XI', 'subject_id': 13, 'student_count': 16,
   'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)'},
  {'id': 3, 'class_name': 'TKJ XII', 'subject_id': 13, 'student_count': 10,
   'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)'},
];

const grades = {
  'students': [
    {'name': 'Amelia', 'scores': {'assignment_avg': 88, 'midterm': 82, 'final': 90, 'final_grade': 87}},
    {'name': 'Romdhania', 'scores': {'assignment_avg': 76, 'midterm': 70, 'final': 74, 'final_grade': 73}},
    {'name': 'Dini Yunisa Lestari', 'scores': {'assignment_avg': 92, 'midterm': 89, 'final': 94, 'final_grade': 92}},
    {'name': 'Hibby', 'scores': {'assignment_avg': null, 'midterm': null, 'final': null}},
  ],
};
const attendance = {
  'summary': {'present': 13, 'sick': 1, 'permit': 1, 'late': 1, 'absent': 0},
  'students': [
    {'name': 'Amelia', 'status': 'present'},
    {'name': 'Romdhania', 'status': 'sick'},
    {'name': 'Dini Yunisa Lestari', 'status': 'late'},
    {'name': 'Hibby', 'status': 'permit'},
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

  testWidgets('daftar berkelompok + detail nilai/kehadiran', (tester) async {
    tester.view.physicalSize = const Size(412 * 2, 915 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        wrap(const TeacherClassReportScreen(previewClasses: classes)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Kelas yang Anda Ajar'), findsOneWidget);
    expect(find.text('TKJ XI'), findsOneWidget);
    expect(find.text('TKJ XII'), findsOneWidget);
    expect(find.text('3 mata pelajaran'), findsOneWidget);
    expect(find.text('2 mata pelajaran'), findsOneWidget);
    expect(find.textContaining('16 siswa'), findsNWidgets(3));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(TeacherClassReportScreen),
        matchesGoldenFile('goldens/laporan-kelas-daftar.png'));

    await tester.pumpWidget(wrap(const ClassReportDetailScreen(
      cls: {
        'id': 2, 'class_name': 'TKJ XI', 'subject_id': 11, 'student_count': 16,
        'subject_name': 'Perencanaan dan Pengalamatan Jaringan (PPJ)'
      },
      previewGrades: grades,
      previewAttendance: attendance,
    )));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Rata-rata nilai akhir'), findsOneWidget);
    expect(find.textContaining('3 dari 4 siswa sudah dinilai'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(ClassReportDetailScreen),
        matchesGoldenFile('goldens/laporan-kelas-detail-nilai.png'));
    await tester.tap(find.text('Kehadiran'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Hadir 13'), findsOneWidget);
    expect(find.text('Terlambat'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(ClassReportDetailScreen),
        matchesGoldenFile('goldens/laporan-kelas-detail-kehadiran.png'));
  });

  testWidgets('lebar 320 tanpa overflow', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 700 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        wrap(const TeacherClassReportScreen(previewClasses: classes)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(TeacherClassReportScreen),
        matchesGoldenFile('goldens/laporan-kelas-320.png'));
  });
}
