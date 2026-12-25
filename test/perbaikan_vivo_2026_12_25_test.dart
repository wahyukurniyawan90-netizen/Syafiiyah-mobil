import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/osis_policy.dart';
import 'package:safiyah_mobile/core/text_clean.dart';
import 'package:safiyah_mobile/screens/academic_module_screen.dart';
import 'package:safiyah_mobile/screens/kbm_delegation_screen.dart';
import 'package:safiyah_mobile/screens/menu_registry.dart';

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

  test('label status Indonesia', () {
    expect(statusLabelId('waiting'), 'Menunggu');
    expect(statusLabelId('pending'), 'Menunggu');
    expect(statusLabelId('permit'), 'Izin keperluan');
    expect(kbmStatusLabel('waiting'), 'Menunggu');
    expect(attendanceStatusLabel('S'), 'Sakit');
    expect(attendanceStatusLabel('H'), 'Hadir');
  });

  test('kode mapel tidak dobel', () {
    expect(subjectLabelNoDup('TJKN (TJKN)', 'TJKN'), 'TJKN');
    expect(subjectLabelNoDup('TJKN', 'TJKN'), 'TJKN');
    expect(subjectLabelNoDup('Teknologi Jaringan', 'TJKN'),
        'Teknologi Jaringan (TJKN)');
  });

  test('piket/pendamping per hari sesi', () {
    final duty = kbmDutyByWeekday({
      'roster': [
        {
          'day': 5,
          'teachers': [
            {'id': 2, 'name': 'Reni', 'duty_role': 'piket'},
            {'id': 3, 'name': 'Ahmad', 'duty_role': 'pendamping'},
          ]
        },
        {'day': 6, 'teacher_id': 4, 'teacher_name': 'Budi'},
      ]
    });
    expect(duty[5]!.map((e) => e['name']), ['Reni', 'Ahmad']);
    expect(duty[5]![1]['duty_role'], 'Pendamping');
    expect(duty[6]!.single['name'], 'Budi');
  });

  test('Ketua OSIS tidak dikunci permissions parsial', () {
    final access = OsisPolicy.access({
      'osis_role': 'ketua',
      'permissions': ['create_letters', 'create_aspirations'],
    }, 'siswa');
    expect(access.canCreate('agenda'), isTrue);
    expect(access.canCreate('announcements'), isTrue);
    expect(access.canCreate('documentation'), isTrue);
  });

  test('Pencarian admin + Data Kelas tepat', () {
    const admin = MenuAccess(role: 'admin');
    final entries = MenuRegistry.entriesFor(admin);
    for (final q in ['piket', 'titip kbm', 'bank soal', 'izin siswa']) {
      expect(entries.where((e) => e.matches(q)), isNotEmpty, reason: q);
    }
    final kelas = entries.where((e) => e.matches('data kelas')).toList();
    expect(kelas.map((e) => e.id), contains('data_kelas'));
    expect(kelas.map((e) => e.id), isNot(contains('data_ortu')));
  });

  Widget wrap(Widget child) => MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        home: child,
      );

  testWidgets('shot contoh: Simpan Materi kosong bereaksi + pesan',
      (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(const MaterialFormScreen(
      preview: true,
      contexts: [
        {
          'class_id': 1,
          'subject_id': 2,
          'class_name': 'TKJ XI',
          'subject_name': 'TJKN',
        }
      ],
    )));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.ensureVisible(find.text('Simpan Materi'));
    await tester.tap(find.text('Simpan Materi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Belum bisa disimpan'), findsWidgets);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/perbaikan-simpan-materi.png'));
  });

  testWidgets('shot contoh: Titip pengganti hanya piket/pendamping',
      (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(wrap(Scaffold(
      backgroundColor: AppColors.emeraldDeep,
      body: Align(
        alignment: Alignment.bottomCenter,
        child: KbmDelegationForm(
          previewLabel: true,
          dutyLoaded: true,
          dutyByWeekday: const {
            5: [
              {'id': 2, 'name': 'Reni', 'duty_role': 'Piket'},
              {'id': 3, 'name': 'Ahmad', 'duty_role': 'Pendamping'},
            ]
          },
          sessions: const [
            {
              'id': 1,
              '_date': '2026-12-25', // Jumat
              'start_time': '08:40',
              'end_time': '09:50',
              'subject_name': 'AIJ',
              'class_name': 'TKJ XII',
            }
          ],
          teachers: const [
            {'id': 9, 'name': 'Guru Bebas Bukan Piket'},
          ],
          onSubmit: (_, {attachmentBytes, attachmentName}) async {},
        ),
      ),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih Guru Pengganti Utama'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Reni • Piket'), findsOneWidget);
    expect(find.textContaining('Guru Bebas'), findsNothing);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/perbaikan-titip-piket.png'));
  });
}
