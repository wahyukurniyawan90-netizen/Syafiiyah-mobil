// Menu otomatis Guru Pamong & OSIS + halaman Gen Z:
// - kartu Guru Pamong hanya tampil untuk guru pamong,
// - kartu OSIS hanya tampil untuk siswa OSIS,
// - pratinjau OSIS tidak overflow 320/360/412dp skala 1.0 & 1.3.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/role_markers.dart';
import 'package:safiyah_mobile/screens/osis_screen.dart';
import 'package:safiyah_mobile/widgets/role_menu_cards.dart';

Widget _wrap(Widget child, {double width = 360, double scale = 1.0}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 900),
        textScaler: TextScaler.linear(scale),
      ),
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  group('RoleMarkers guru pamong', () {
    test('field resmi is_ppl_mentor + jumlah peserta', () {
      final user = {
        'role': 'guru',
        'teacher': {'is_ppl_mentor': true, 'ppl_mentee_count': 3},
      };
      expect(RoleMarkers.isPplMentor(user), isTrue);
      expect(RoleMarkers.pplMenteeCount(user), 3);
    });

    test('bentuk lain: school_role guru_pamong', () {
      expect(
          RoleMarkers.isPplMentor({
            'teacher': {'school_role': 'guru_pamong'}
          }),
          isTrue);
      expect(
          RoleMarkers.isPplMentor({
            'ppl_mentees': [
              {'id': 1}
            ]
          }),
          isTrue);
    });

    test('guru biasa bukan pamong', () {
      expect(
          RoleMarkers.isPplMentor({
            'role': 'guru',
            'teacher': {'code': 'G01', 'is_homeroom': true}
          }),
          isFalse);
      expect(RoleMarkers.isPplMentor(null), isFalse);
    });
  });

  group('RoleMarkers OSIS', () {
    test('field resmi is_osis + osis_role', () {
      final user = {
        'role': 'siswa',
        'student': {'is_osis': true, 'osis_role': 'ketua_osis'},
      };
      expect(RoleMarkers.isOsisStudent(user, 'siswa'), isTrue);
      expect(RoleMarkers.osisRoleLabel(user), 'Ketua OSIS');
    });

    test('bentuk lain: organization mengandung OSIS', () {
      expect(
          RoleMarkers.isOsisStudent({
            'student': {'organization': 'OSIS'}
          }, 'siswa'),
          isTrue);
      expect(
          RoleMarkers.isOsisStudent({
            'organizations': ['Pramuka', 'OSIS']
          }, 'siswa'),
          isTrue);
    });

    test('siswa biasa dan guru berpenanda OSIS tidak tampil', () {
      expect(
          RoleMarkers.isOsisStudent({
            'student': {'class_name': 'TKJ XI'}
          }, 'siswa'),
          isFalse);
      expect(
          RoleMarkers.isOsisStudent({
            'is_osis': true
          }, 'guru'),
          isFalse);
    });
  });

  testWidgets('kartu Guru Pamong hanya untuk pamong', (tester) async {
    await tester.pumpWidget(_wrap(GuruPamongCard(
      user: const {
        'teacher': {'is_ppl_mentor': true, 'ppl_mentee_count': 2}
      },
      onTap: () {},
    )));
    await tester.pump();
    expect(find.text('Guru Pamong PPL'), findsOneWidget);
    expect(find.textContaining('2 peserta'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_wrap(GuruPamongCard(
      user: const {
        'teacher': {'code': 'G01'}
      },
      onTap: () {},
    )));
    await tester.pump();
    expect(find.text('Guru Pamong PPL'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kartu OSIS hanya untuk siswa OSIS', (tester) async {
    await tester.pumpWidget(_wrap(OsisCard(
      user: const {
        'student': {'is_osis': true, 'osis_role': 'sekretaris'}
      },
      role: 'siswa',
      onTap: () {},
    )));
    await tester.pump();
    expect(find.text('Menu OSIS'), findsOneWidget);
    expect(find.textContaining('Sekretaris'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_wrap(OsisCard(
      user: const {
        'student': {'class_name': 'TKJ X'}
      },
      role: 'siswa',
      onTap: () {},
    )));
    await tester.pump();
    expect(find.text('Menu OSIS'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('OSIS pratinjau ${width}dp skala $scale', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 900),
              textScaler: TextScaler.linear(scale),
            ),
            child: const OsisScreen(previewSample: true),
          ),
        ));
        await tester.pump();
        expect(find.textContaining('PRATINJAU DATA CONTOH'), findsWidgets);
        await tester.scrollUntilVisible(find.text('Modul OSIS'), 200,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(find.text('Modul OSIS'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
            find.textContaining('Contoh: Nadia'), 300,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(find.textContaining('Ketua OSIS'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
            find.text('Program Kerja'), 300,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        await tester.scrollUntilVisible(
            find.text('Agenda Kegiatan'), 300,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        await tester.scrollUntilVisible(
            find.textContaining('Pengurus wajib hadir'), 300,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
