import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/academic_module_screen.dart';
import 'package:safiyah_mobile/widgets/premium_form.dart';

Widget _piket() {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: const AcademicModuleScreen(
      type: AcademicModuleType.teacherDuty,
      title: 'Piket Guru',
      previewItems: [
        {
          'teacher_name': 'WAHYU KURNIYAWAN, S.Kom',
          'day_label': 'Piket Senin',
          'duty_note': 'Piket',
          'foto': 'uploads/guru/wahyu.jpg',
        },
        {
          'teacher_name': 'RENI KURNIAWATY, S.Pd',
          'day_label': 'Piket Senin',
          'duty_note': 'Pendamping',
          'foto': '',
        },
      ],
    ),
  );
}

void main() {
  testWidgets('Piket Guru tampil foto guru, bukan ikon perisai saja',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_piket());
    await tester.pump();

    expect(find.text('WAHYU KURNIYAWAN, S.Kom'), findsOneWidget);
    // Dua kartu = dua avatar foto/inisial kecil.
    expect(find.byType(PersonAvatar), findsNWidgets(2));
    // Guru tanpa foto: inisial nama, bukan lingkaran kosong.
    expect(find.text('RK'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Ketuk foto = pop-up foto lingkaran besar + nama.
    await tester.tap(find.byType(PersonAvatar).first);
    // Animasi latar premium tidak pernah settle; pompa secukupnya.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Tutup'), findsOneWidget);
    expect(find.byType(PersonAvatar), findsNWidgets(3));
  });
}
