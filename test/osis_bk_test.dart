import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/bk_policy.dart';
import 'package:safiyah_mobile/screens/bk_records_screen.dart';
import 'package:safiyah_mobile/screens/osis_screen.dart';

Widget _wrap(Widget child, double w, double scale) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(w, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: child,
    ),
  );
}

void main() {
  group('aturan akses BK', () {
    test('guru BK, wali kelas, kepsek, admin boleh', () {
      expect(BkPolicy.canAccess({'is_guru_bk': true}, 'guru'), isTrue);
      expect(
          BkPolicy.canAccess({'school_role': 'guru_bk'}, 'guru'), isTrue);
      expect(BkPolicy.canAccess({'is_homeroom': true}, 'guru'), isTrue);
      expect(
          BkPolicy.canAccess(
              {'homeroom_class_name': 'TKJ XI'}, 'guru'),
          isTrue);
      expect(BkPolicy.canAccess({}, 'kepala_sekolah'), isTrue);
      expect(
          BkPolicy.canAccess(
              {'school_role': 'kepala_sekolah'}, 'guru'),
          isTrue);
      expect(BkPolicy.canAccess({}, 'admin'), isTrue);
    });

    test('siswa, orang tua, PPL, guru biasa ditolak mutlak', () {
      expect(BkPolicy.canAccess({'is_guru_bk': true}, 'siswa'), isFalse);
      expect(
          BkPolicy.canAccess({'is_homeroom': true}, 'orang_tua'), isFalse);
      expect(BkPolicy.canAccess({}, 'ppl'), isFalse);
      expect(BkPolicy.canAccess({}, 'guru'), isFalse);
      expect(BkPolicy.canAccess(null, 'guru'), isFalse);
    });
  });

  for (final w in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('OSIS rombak + BK tanpa overflow ${w}dp skala $scale',
          (tester) async {
        tester.view.physicalSize = Size(w, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
            _wrap(const OsisScreen(previewSample: true), w, scale));
        await tester.pump(const Duration(milliseconds: 900));
        await tester.scrollUntilVisible(find.text('Beranda'), 120,
            scrollable: find.byType(Scrollable).first);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Kegiatan'), findsOneWidget);
        expect(find.text('Mau ngapain hari ini?'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Seksi'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.textContaining('Seksi Bidang'), findsWidgets);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
            _wrap(const BkRecordsScreen(previewSample: true), w, scale));
        await tester.pump(const Duration(milliseconds: 900));
        expect(find.textContaining('PRATINJAU DATA CONTOH'),
            findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
            _wrap(const BkRecordFormScreen(previewSample: true), w, scale));
        await tester.pump(const Duration(milliseconds: 900));
        expect(find.text('Identitas Siswa'), findsOneWidget);
        for (var i = 0;
            i < 24 && find.text('Tanda Tangan').evaluate().isEmpty;
            i++) {
          await tester.dragFrom(const Offset(24, 400), const Offset(0, -600));
          await tester.pump(const Duration(milliseconds: 250));
        }
        expect(find.text('Tanda Tangan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
