import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/kbm_delegation_screen.dart';

Widget _form(String type) => MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.emeraldDeep,
            primary: AppColors.emeraldDeep,
            secondary: AppColors.goldMain),
      ),
      home: Scaffold(
        backgroundColor: AppColors.emeraldDeep,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: KbmDelegationForm(
            previewLabel: true,
            initialType: type,
            sessions: const [
              {
                'id': 1,
                '_date': '2026-12-22',
                'start_time': '08:40',
                'end_time': '09:50',
                'subject_name':
                    'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
                'class_name': 'TKJ XI',
              },
              {
                'id': 2,
                '_date': '2026-12-22',
                'start_time': '11:15',
                'end_time': '12:25',
                'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
                'class_name': 'TKJ XII',
              },
            ],
            teachers: const [
              {'id': 2, 'name': 'Reni'},
              {'id': 3, 'name': 'Ust. Ahmad'},
            ],
            onSubmit: (_, {attachmentBytes, attachmentName}) async {},
          ),
        ),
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
  for (final (type, name) in [
    ('guru_pengganti', 'guru-pengganti'),
    ('titip_materi', 'titip-materi'),
    ('titip_tugas', 'titip-tugas'),
  ]) {
    testWidgets('shot titip KBM $name 412', (tester) async {
      tester.view.physicalSize = const Size(824, 1830);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_form(type));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await expectLater(find.byType(KbmDelegationForm),
          matchesGoldenFile('goldens/kbm-$name-412.png'));
    });
  }
  testWidgets('shot titip KBM guru pengganti 360', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_form('guru_pengganti'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(KbmDelegationForm),
        matchesGoldenFile('goldens/kbm-guru-pengganti-360.png'));
  });

  for (final width in [320.0, 600.0, 800.0]) {
    testWidgets('form titip KBM no overflow $width skala 1.3',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MediaQuery(
        data: MediaQueryData(
            size: Size(width, 900),
            textScaler: const TextScaler.linear(1.3)),
        child: _form('titip_tugas'),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  test('label ukuran berkas lampiran', () {
    expect(kbmFileSizeLabel(512), '512 B');
    expect(kbmFileSizeLabel(2048), '2 KB');
    expect(kbmFileSizeLabel(3 * 1024 * 1024), '3.0 MB');
    expect(kbmAttachmentExtensions, containsAll(['pdf', 'jpg', 'docx']));
  });
}
