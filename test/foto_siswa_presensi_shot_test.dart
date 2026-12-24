import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/teacher_work_screen.dart';
import 'package:safiyah_mobile/widgets/premium_form.dart';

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

  Widget app() => MaterialApp(
        debugShowCheckedModeBanner: false,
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
        home: const TeacherWorkScreen(
          initialTab: 1,
          previewSessions: [
            {
              'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
              'class_name': 'TKJ XII',
              'start_time': '11:15',
              'end_time': '12:25',
              'journal_filled': false,
            },
          ],
          previewClasses: [
            {'id': 1, 'class_name': 'TKJ XII', 'subject_name': 'AIJ'},
          ],
          previewStudents: [
            {'id': 1, 'name': 'HIBBY SYAFIQOH ULYA', 'nis': '3100752386'},
            {'id': 2, 'name': 'FRINDANI OCTAVIANA', 'nis': '0081548197'},
            {'id': 3, 'name': 'MOH. JA\'FAR HANAFI', 'nis': '3093914330'},
          ],
        ),
      );

  for (final (w, h, golden) in [
    (412.0, 915.0, 'goldens/foto-siswa-presensi-412.png'),
    (320.0, 700.0, 'goldens/foto-siswa-presensi-320.png'),
  ]) {
    testWidgets('foto siswa diklik lingkaran besar di pop-up kecil lebar $w',
        (tester) async {
      tester.view.physicalSize = Size(w * 2, h * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('HIBBY SYAFIQOH ULYA'), findsOneWidget);
      // Ketuk foto siswa pertama.
      await tester.tap(find.byIcon(Icons.zoom_in_rounded).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(PersonPhotoPreviewDialog), findsOneWidget);
      expect(find.text('Foto belum ada'), findsOneWidget);
      // Fokus foto saja: tanpa NIS dan tanpa tombol Tutup besar
      // di dalam dialog (NIS di daftar belakang tetap ada).
      expect(
          find.descendant(
              of: find.byType(PersonPhotoPreviewDialog),
              matching: find.textContaining('NIS')),
          findsNothing);
      expect(
          find.descendant(
              of: find.byType(PersonPhotoPreviewDialog),
              matching: find.text('Tutup')),
          findsNothing);
      final dialogSize = tester.getSize(find
          .descendant(
              of: find.byType(PersonPhotoPreviewDialog),
              matching: find.byType(Container))
          .first);
      expect(dialogSize.width, lessThanOrEqualTo(214), reason: '$dialogSize');
      expect(dialogSize.height, lessThan(260), reason: '$dialogSize');
      // Lingkaran foto besar di dalam pop-up kecil.
      final circleSize = tester
          .getSize(find.byKey(const ValueKey('person-photo-circle')));
      expect(circleSize.width, greaterThanOrEqualTo(150),
          reason: '$circleSize');
      expect(circleSize.width, circleSize.height, reason: '$circleSize');
      expect(tester.takeException(), isNull);
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(golden));
      // Tutup mudah lewat X kecil.
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(PersonPhotoPreviewDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
