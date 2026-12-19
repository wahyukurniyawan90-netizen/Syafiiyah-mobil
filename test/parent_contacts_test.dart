import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/parent_contact_policy.dart';
import 'package:safiyah_mobile/core/phone_number.dart';
import 'package:safiyah_mobile/screens/homeroom_parent_contacts_screen.dart';

void main() {
  group('normalisasi nomor WA Indonesia', () {
    test('08 menjadi 628', () {
      expect(PhoneNumber.normalize('0812-3456-7890'), '6281234567890');
      expect(PhoneNumber.normalize('0812 3456 789'), '628123456789');
    });
    test('+62 dan 62 tetap baku', () {
      expect(PhoneNumber.normalize('+62 812-3456-7890'), '6281234567890');
      expect(PhoneNumber.normalize('6281234567890'), '6281234567890');
      expect(PhoneNumber.normalize('81234567890'), '6281234567890');
    });
    test('nomor tidak valid ditolak', () {
      expect(PhoneNumber.normalize(''), isNull);
      expect(PhoneNumber.normalize('0812'), isNull);
      expect(PhoneNumber.normalize('0215551234'), isNull); // telepon rumah
      expect(PhoneNumber.normalize('08123456789012345'), isNull);
      expect(PhoneNumber.normalize('bukan nomor'), isNull);
    });
    test('format + tautan WA + validasi form', () {
      expect(PhoneNumber.format('081234567890'), '+62 812-3456-7890');
      expect(PhoneNumber.waLink('081234567890', message: 'Halo Bapak/Ibu'),
          'https://wa.me/6281234567890?text=Halo%20Bapak%2FIbu');
      expect(PhoneNumber.validate('', required: true), isNotNull);
      expect(PhoneNumber.validate(''), isNull);
      expect(PhoneNumber.validate('0812'), isNotNull);
      expect(PhoneNumber.validate('0812-3456-7890', required: true), isNull);
    });
  });

  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('menu data orang tua tanpa overflow $width skala $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const HomeroomParentContactsScreen(previewSample: true),
          ),
        ));
        await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
        expect(find.textContaining('Lengkapi Data Orang Tua'), findsWidgets);
        expect(find.textContaining('WA terisi'), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Gulir sampai bawah: kartu + tombol tetap utuh.
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
      });

      testWidgets('form data orang tua tanpa overflow $width skala $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const ParentContactFormScreen(
              previewSample: true,
              className: 'TKJ XI',
              student: {
                'student_id': 2,
                'student_name': 'Contoh Siswa Dua',
                'mother_name': 'Contoh Ibu Dua',
              },
            ),
          ),
        ));
        await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
        expect(find.textContaining('Nomor WhatsApp utama'), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -900));
        await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
        expect(find.textContaining('Simpan Data Orang Tua'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('aturan akses data orang tua (Sandi: siswa jangan bisa hapus)', () {
    test('siswa tidak bisa edit/usul/hapus', () {
      const siswa = {'role': 'siswa'};
      expect(ParentContactPolicy.canEditDirect(siswa), isFalse);
      expect(ParentContactPolicy.canPropose(siswa), isFalse);
      expect(ParentContactPolicy.canDelete(siswa), isFalse);
    });
    test('orang tua hanya usul, tidak edit langsung/hapus', () {
      for (final r in ['orang_tua', 'wali_murid', 'parent']) {
        final u = {'role': r};
        expect(ParentContactPolicy.canPropose(u), isTrue, reason: r);
        expect(ParentContactPolicy.canEditDirect(u), isFalse, reason: r);
        expect(ParentContactPolicy.canDelete(u), isFalse, reason: r);
      }
    });
    test('guru biasa tidak bisa, wali kelas bisa edit bukan hapus', () {
      expect(ParentContactPolicy.canEditDirect({'role': 'guru'}), isFalse);
      const wali = {
        'role': 'guru',
        'teacher': {'is_homeroom': true, 'homeroom_class_name': 'TKJ XI'}
      };
      expect(ParentContactPolicy.canEditDirect(wali), isTrue);
      expect(ParentContactPolicy.canDelete(wali), isFalse);
    });
    test('admin bisa edit + hapus (konfirmasi/audit server)', () {
      const admin = {'role': 'admin'};
      expect(ParentContactPolicy.canEditDirect(admin), isTrue);
      expect(ParentContactPolicy.canDelete(admin), isTrue);
      expect(ParentContactPolicy.canPropose(admin), isFalse);
    });
    testWidgets('layar data orang tua menolak akun tanpa hak',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(
          home: HomeroomParentContactsScreen()));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('hanya untuk wali kelas dan admin'),
          findsOneWidget);
      expect(find.textContaining('Isi Data'), findsNothing);
      expect(find.textContaining('Hapus'), findsNothing);
    });
  });
}
