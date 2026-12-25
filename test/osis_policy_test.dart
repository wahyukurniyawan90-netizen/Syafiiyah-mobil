// Audit hak OSIS per jabatan (2026-12-20): pintu menu +
// hak tambah aplikasi diselaraskan rule portal Lisa.
// Ketua/Wakil, Sekretaris, Admin: agenda/proker/pengumuman/
// dokumentasi. Koordinator: tanpa pengumuman. Bendahara &
// Anggota: dokumentasi saja. Pembina: lihat saja.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/osis_policy.dart';
import 'package:safiyah_mobile/screens/osis_screen.dart';
import 'package:safiyah_mobile/widgets/role_menu_cards.dart';

Widget _wrap(Widget child, double w, double scale) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    // Tema polos Roboto lokal: tema aplikasi memakai
    // GoogleFonts yang fetch jaringan saat tes.
    theme: ThemeData(fontFamily: 'Roboto'),
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(w, 900),
        textScaler: TextScaler.linear(scale),
      ),
      child: child,
    ),
  );
}

Future<void> _loadRealFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'] ??
      '${Platform.environment['HOME']}/workspace/tools/flutter';
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    var any = false;
    for (final f in files) {
      final file = File('$dir/$f');
      if (file.existsSync()) {
        loader.addFont(
            Future.value(ByteData.view(file.readAsBytesSync().buffer)));
        any = true;
      }
    }
    if (any) await loader.load();
  }

  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

void main() {
  setUpAll(_loadRealFonts);

  group('parse jabatan + hak tambah', () {
    OsisAccess siswa(String role) =>
        OsisPolicy.access({'is_osis': true, 'osis_role': role}, 'siswa');

    test('ketua, wakil, sekretaris: empat modul', () {
      for (final r in ['ketua', 'ketua_osis', 'wakil_ketua', 'sekretaris']) {
        final a = siswa(r);
        expect(a.canView, isTrue, reason: r);
        for (final m in [
          'agenda',
          'programs',
          'announcements',
          'documentation'
        ]) {
          expect(a.canCreate(m), isTrue, reason: '$r $m');
        }
        expect(a.canCreate('members'), isFalse, reason: r);
      }
      expect(siswa('wakil_ketua').jabatan, OsisJabatan.wakilKetua);
    });

    test('koordinator/sie: agenda, proker, dokumentasi; bukan pengumuman', () {
      for (final r in [
        'koordinator',
        'Sie Kerohanian',
        'Ketua Seksi Keamanan'
      ]) {
        final a = siswa(r);
        expect(a.jabatan, OsisJabatan.koordinator, reason: r);
        expect(a.canCreate('agenda'), isTrue, reason: r);
        expect(a.canCreate('programs'), isTrue, reason: r);
        expect(a.canCreate('documentation'), isTrue, reason: r);
        expect(a.canCreate('announcements'), isFalse, reason: r);
      }
    });

    test('bendahara & anggota: dokumentasi saja', () {
      for (final r in ['bendahara', 'anggota']) {
        final a = siswa(r);
        expect(a.canCreate('documentation'), isTrue, reason: r);
        for (final m in ['agenda', 'programs', 'announcements']) {
          expect(a.canCreate(m), isFalse, reason: '$r $m');
        }
      }
      // Berpenanda tanpa jabatan jelas = hak paling kecil.
      final a = OsisPolicy.access({'is_osis': true}, 'siswa');
      expect(a.jabatan, OsisJabatan.anggota);
      expect(a.canCreate('announcements'), isFalse);
    });

    test('division_id + permissions server dibaca', () {
      final a = OsisPolicy.access({
        'is_osis': true,
        'osis_role': 'koordinator',
        'division_id': 7,
        'division_name': 'Keamanan',
      }, 'siswa');
      expect(a.divisionId, '7');
      expect(a.divisionName, 'Keamanan');
      // permissions tambah yang dikenali membatasi, tidak melonggarkan.
      final b = OsisPolicy.access({
        'is_osis': true,
        'osis_role': 'ketua',
        'permissions': ['create_documentation'],
      }, 'siswa');
      expect(b.canCreate('documentation'), isTrue);
      // Ketua = pengurus inti: permissions parsial server tidak
      // mengunci hak tambah (tes Vivo Ketua ditolak agenda).
      expect(b.canCreate('agenda'), isTrue);
      // permissions portal yang tidak dikenali tidak mengunci aplikasi.
      final c = OsisPolicy.access({
        'is_osis': true,
        'osis_role': 'ketua',
        'permissions': ['common', 'review'],
      }, 'siswa');
      expect(c.canCreate('agenda'), isTrue);
    });
  });

  group('pintu menu per peran aplikasi', () {
    test('pembina guru lihat saja, guru biasa tidak melihat', () {
      final pembina = OsisPolicy.access({'osis_role': 'pembina'}, 'guru');
      expect(pembina.canView, isTrue);
      expect(pembina.jabatan, OsisJabatan.pembina);
      for (final m in [
        'agenda',
        'programs',
        'announcements',
        'documentation'
      ]) {
        expect(pembina.canCreate(m), isFalse, reason: m);
      }
      expect(
          OsisPolicy.access({'is_osis_pembina': true}, 'guru').canView, isTrue);
      expect(OsisPolicy.access({'is_osis': true}, 'guru').canView, isFalse);
      expect(
          OsisPolicy.access({'osis_role': 'ketua'}, 'guru').canView, isFalse);
      expect(OsisPolicy.access({}, 'guru').canView, isFalse);
    });

    test('admin hanya berpenanda/admin_sistem, hak penuh', () {
      final a = OsisPolicy.access({'osis_role': 'admin_sistem'}, 'admin');
      expect(a.canView, isTrue);
      expect(a.jabatan, OsisJabatan.adminSistem);
      expect(a.canCreate('announcements'), isTrue);
      expect(OsisPolicy.access({'is_osis': true}, 'admin').canView, isTrue);
      expect(OsisPolicy.access({}, 'admin').canView, isFalse);
    });

    test('bukan OSIS tidak melihat: siswa biasa, ortu, PPL, nonaktif', () {
      expect(OsisPolicy.access({}, 'siswa').canView, isFalse);
      expect(OsisPolicy.access({'osis_role': 'ketua'}, 'orang_tua').canView,
          isFalse);
      expect(OsisPolicy.access({'osis_role': 'ketua'}, 'ppl').canView, isFalse);
      expect(
          OsisPolicy.access({
            'is_osis': true,
            'osis_role': 'ketua',
            'osis_is_active': false
          }, 'siswa')
              .canView,
          isFalse);
      expect(OsisPolicy.access(null, 'siswa').canView, isFalse);
    });
  });

  // Screenshot bukti per jabatan (golden) + badge hak tampil.
  const shots = <String, (String, String, String)>{
    // slug: (osis_role, peran aplikasi, teks badge)
    'ketua': ('ketua', 'siswa', 'Bisa tambah agenda, proker, pengumuman'),
    'sekretaris': ('sekretaris', 'siswa', 'Sekretaris'),
    'bendahara-anggota': ('bendahara', 'siswa', 'dokumentasi saja'),
    'koordinator': ('koordinator', 'siswa', 'pengumuman khusus pengurus inti'),
    'pembina': ('pembina', 'guru', 'Lihat saja di aplikasi'),
  };
  for (final e in shots.entries) {
    testWidgets('screenshot OSIS jabatan ${e.key}', (tester) async {
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(
          OsisScreen(
              previewSample: true,
              previewOsisRole: e.value.$1,
              previewAppRole: e.value.$2),
          412,
          1.0));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.textContaining(e.value.$3), findsWidgets);
      expect(tester.takeException(), isNull);
      await expectLater(find.byType(OsisScreen),
          matchesGoldenFile('goldens/osis-jabatan-${e.key}.png'));
    });
  }

  // Tombol Tambah modul mengikuti hak: pengumuman hanya
  // ketua/sekretaris/admin; dokumentasi kecuali pembina.
  const fabCases = <String, (String, String, bool, bool)>{
    // jabatan: (osis_role, peran, tambah pengumuman?, tambah dokumentasi?)
    'ketua': ('ketua', 'siswa', true, true),
    'sekretaris': ('sekretaris', 'siswa', true, true),
    'koordinator': ('koordinator', 'siswa', false, true),
    'bendahara': ('bendahara', 'siswa', false, true),
    'anggota': ('anggota', 'siswa', false, true),
    'pembina': ('pembina', 'guru', false, false),
  };
  for (final e in fabCases.entries) {
    testWidgets('tombol Tambah ${e.key} sesuai hak', (tester) async {
      tester.view.physicalSize = const Size(412, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(
          OsisScreen(
              previewSample: true,
              previewOsisRole: e.value.$1,
              previewAppRole: e.value.$2),
          412,
          1.0));
      await tester.pump(const Duration(milliseconds: 600));
      // Pengumuman lewat aksi cepat Beranda.
      await tester.scrollUntilVisible(find.text('Pengumuman OSIS').first, 160,
          scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.text('Pengumuman OSIS').first);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Pengumuman OSIS').first);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Tambah'), e.value.$3 ? findsOneWidget : findsNothing,
          reason: '${e.key} pengumuman');
      if (!e.value.$3) {
        expect(find.textContaining('bukan hak jabatan ini'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.scrollUntilVisible(find.text('Dokumentasi').first, 160,
          scrollable: find.byType(Scrollable).first);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.text('Dokumentasi').first);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Dokumentasi').first);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(find.text('Tambah'), e.value.$4 ? findsOneWidget : findsNothing,
          reason: '${e.key} dokumentasi');
      expect(tester.takeException(), isNull);
    });
  }

  for (final w in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('badge jabatan OSIS tanpa overflow ${w}dp skala $scale',
          (tester) async {
        tester.view.physicalSize = Size(w, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (final role in ['ketua', 'koordinator', 'bendahara']) {
          await tester.pumpWidget(_wrap(
              OsisScreen(previewSample: true, previewOsisRole: role),
              w,
              scale));
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.textContaining('•'), findsWidgets);
          expect(tester.takeException(), isNull, reason: '$role $w $scale');
        }
        await tester.pumpWidget(_wrap(
            const OsisScreen(
                previewSample: true,
                previewOsisRole: 'pembina',
                previewAppRole: 'guru'),
            w,
            scale));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.textContaining('Pembina'), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('kartu OSIS pembina/admin tampil, bukan OSIS tidak',
      (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_wrap(
        OsisCard(
            user: const {'osis_role': 'pembina'}, role: 'guru', onTap: () {}),
        412,
        1.0));
    await tester.pump();
    expect(find.text('Menu OSIS'), findsOneWidget);
    expect(find.textContaining('Lihat saja'), findsOneWidget);

    await tester.pumpWidget(_wrap(
        OsisCard(
            user: const {'osis_role': 'admin_sistem'},
            role: 'admin',
            onTap: () {}),
        412,
        1.0));
    await tester.pump();
    expect(find.text('Menu OSIS'), findsOneWidget);

    await tester.pumpWidget(
        _wrap(OsisCard(user: const {}, role: 'guru', onTap: () {}), 412, 1.0));
    await tester.pump();
    expect(find.text('Menu OSIS'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('layar OSIS terkunci untuk bukan OSIS', (tester) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Tanpa login contoh: ApiClient belum berpenanda OSIS.
    await tester.pumpWidget(_wrap(const OsisScreen(), 412, 1.0));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('khusus pengurus & pembina'), findsOneWidget);
    expect(find.text('Mau ngapain hari ini?'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
