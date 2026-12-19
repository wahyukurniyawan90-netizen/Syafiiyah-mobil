import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/bk_policy.dart';
import 'package:safiyah_mobile/core/osis_officers.dart';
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

        await tester.tap(find.text('Pengurus'));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.textContaining('Struktur OSIS'), findsOneWidget);
        expect(find.text('PENGURUS INTI'), findsOneWidget);
        expect(find.textContaining('Ketua OSIS'), findsWidgets);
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
  group('pengurus OSIS tidak kosong padahal data ada', () {
    // Bentuk live GET /osis 2026-12-19 23.08 WIB: 12 seksi,
    // 5 koordinator terisi, tanpa kunci officers/members.
    final divisions = [
      {'name': 'Keagamaan', 'coordinator_name': ''},
      {'name': 'Kedisiplinan', 'coordinator_name': 'Contoh Koordinator A'},
      {'name': 'Pendidikan', 'coordinator_name': 'Contoh Koordinator B'},
      {'name': 'Olahraga', 'coordinator_name': ''},
      {'name': 'Keamanan', 'coordinator_name': 'Contoh Koordinator C'},
      {'name': 'Keterampilan', 'coordinator_name': 'Contoh Koordinator D'},
      {'name': 'Kebersihan', 'coordinator_name': 'Contoh Koordinator E'},
    ];

    test('koordinator seksi + akun Ketua tampil walau members kosong', () {
      final officers = mergeOsisOfficers(
        divisions: divisions,
        currentUser: {
          'name': 'Contoh Ketua',
          'student': {'class_name': 'TKJ XI'}
        },
        currentJabatan: 'Ketua OSIS',
      );
      expect(officers.length, 6);
      expect(officers.first['name'], 'Contoh Ketua');
      expect(officers.first['osis_role'], 'Ketua OSIS');
      expect(
          officers.map((o) => o['osis_role']),
          contains('Koordinator Seksi Kedisiplinan'));
    });

    test('members resmi menang, orang sama tidak dobel, divisi dilengkapi',
        () {
      final officers = mergeOsisOfficers(
        members: [
          {
            'full_name': 'Contoh Koordinator A',
            'position': 'Sekretaris',
            'kelas': 'TKJ X'
          },
          {'name': '', 'osis_role': 'Bendahara'},
        ],
        divisions: divisions,
      );
      expect(officers.length, 5);
      final a = officers.firstWhere((o) => o['name'] == 'Contoh Koordinator A');
      expect(a['osis_role'], 'Sekretaris');
      expect(a['class_name'], 'TKJ X');
      expect(a['division'], 'Kedisiplinan');
    });

    test('tingkat bagan struktur: ketua sampai koordinator', () {
      expect(osisOfficerRank('Ketua OSIS'), 0);
      expect(osisOfficerRank('Wakil Ketua'), 1);
      expect(osisOfficerRank('Sekretaris'), 2);
      expect(osisOfficerRank('Bendahara'), 3);
      expect(osisOfficerRank('Sie Olahraga'), 4);
      expect(osisOfficerRank('Koordinator Seksi Keamanan'), 5);
    });

    test('foto pengurus ikut dari members, akun login, koordinator', () {
      final officers = mergeOsisOfficers(
        members: [
          {
            'name': 'Contoh Sekretaris',
            'osis_role': 'Sekretaris',
            'avatar': '/uploads/foto/sekretaris.jpg',
          },
          {
            'name': 'Contoh Bendahara',
            'osis_role': 'Bendahara',
            'student': {'foto': 'https://contoh.sch.id/bendahara.png'},
          },
        ],
        divisions: [
          {
            'name': 'Keamanan',
            'coordinator_name': 'Contoh Koordinator C',
            'coordinator_photo_url': '/uploads/foto/keamanan.jpg',
            'coordinator_class_name': 'TKJ XI',
          },
          {
            'name': 'Kebersihan',
            'coordinator': {
              'name': 'Contoh Koordinator E',
              'photo_url': '/uploads/foto/kebersihan.jpg',
            },
          },
        ],
        currentUser: {
          'name': 'Contoh Ketua',
          'photo_url': '/uploads/foto/ketua.jpg',
          'student': {'class_name': 'TKJ XI'},
        },
        currentJabatan: 'Ketua OSIS',
      );
      String foto(String nama) =>
          officers.firstWhere((o) => o['name'] == nama)['photo_url'] as String;
      expect(foto('Contoh Ketua'), '/uploads/foto/ketua.jpg');
      expect(foto('Contoh Sekretaris'), '/uploads/foto/sekretaris.jpg');
      expect(foto('Contoh Bendahara'), 'https://contoh.sch.id/bendahara.png');
      expect(foto('Contoh Koordinator C'), '/uploads/foto/keamanan.jpg');
      expect(foto('Contoh Koordinator E'), '/uploads/foto/kebersihan.jpg');
      expect(
          officers.firstWhere(
              (o) => o['name'] == 'Contoh Koordinator C')['class_name'],
          'TKJ XI');
    });

    test('foto kosong dilengkapi sumber lain, tidak dobel', () {
      final officers = mergeOsisOfficers(
        members: [
          {'name': 'Contoh Koordinator C', 'osis_role': 'Wakil Ketua'},
        ],
        divisions: [
          {
            'name': 'Keamanan',
            'coordinator_name': 'Contoh Koordinator C',
            'coordinator_avatar_url': '/uploads/foto/keamanan.jpg',
          },
        ],
      );
      expect(officers.length, 1);
      expect(officers.single['osis_role'], 'Wakil Ketua');
      expect(officers.single['photo_url'], '/uploads/foto/keamanan.jpg');
    });

    test('tanpa data apa pun tetap kosong jujur', () {
      expect(mergeOsisOfficers(), isEmpty);
      expect(
          mergeOsisOfficers(divisions: [
            {'name': 'Keagamaan', 'coordinator_name': '  '}
          ]),
          isEmpty);
    });
  });

}
