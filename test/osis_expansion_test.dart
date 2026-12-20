// OSIS diperluas bagian C (2026-12-20): matriks hak jabatan
// aspirasi/pengajuan/absensi/surat QR + widget 4 tab ungu
// Gen Z tanpa overflow 320/360/412 skala huruf 1.3, form
// premium ungu, QR hanya dari server (DRAF tanpa QR palsu),
// tulis belum tersambung jujur menunggu server.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:safiyah_mobile/core/api_client.dart';
import 'package:safiyah_mobile/core/osis_policy.dart';
import 'package:safiyah_mobile/screens/osis_expansion_screen.dart';

Widget _wrap(Widget child, double w, double scale) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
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

OsisAccess _siswa(String role) =>
    OsisPolicy.access({'is_osis': true, 'osis_role': role}, 'siswa');

void main() {
  setUpAll(_loadRealFonts);

  group('matriks hak perluasan OSIS', () {
    test('ketua/wakil/sekretaris/admin: luas semua modul', () {
      final cases = <OsisAccess>[
        _siswa('ketua'),
        _siswa('wakil_ketua'),
        _siswa('sekretaris'),
        OsisPolicy.access({'osis_role': 'admin_sistem'}, 'admin'),
      ];
      for (final a in cases) {
        expect(a.canView, isTrue, reason: a.label);
        expect(a.expansionViewModules, OsisAccess.expansionModules,
            reason: a.label);
        expect(a.canSubmitAspiration, isTrue, reason: a.label);
        expect(a.canManageAspirations, isTrue, reason: a.label);
        expect(a.canSubmitProposal, isTrue, reason: a.label);
        expect(a.canApproveProposals, isTrue, reason: a.label);
        expect(a.canManageAttendance, isTrue, reason: a.label);
        expect(a.canCreateLetters, isTrue, reason: a.label);
        expect(a.expansionCreateModules, OsisAccess.expansionModules,
            reason: a.label);
        for (final m in OsisAccess.expansionModules) {
          expect(a.canCreate(m), isTrue, reason: '${a.label} $m');
          expect(a.canViewExpansion(m), isTrue, reason: '${a.label} $m');
        }
      }
    });

    test('koordinator: ajukan kegiatan + absensi seksi saja', () {
      final a = _siswa('koordinator');
      expect(a.canSubmitAspiration, isTrue);
      expect(a.canManageAspirations, isFalse);
      expect(a.canSubmitProposal, isTrue);
      expect(a.canApproveProposals, isFalse);
      expect(a.canManageAttendance, isTrue);
      expect(a.canCreateLetters, isFalse);
      expect(a.expansionCreateModules,
          {'aspirations', 'activity_proposals', 'attendance'});
      expect(a.canCreate('letters'), isFalse);
      // Hak lama tidak berubah: koordinator tanpa pengumuman.
      expect(a.canCreate('announcements'), isFalse);
      expect(a.canCreate('agenda'), isTrue);
    });

    test('bendahara: kirim aspirasi + lihat pengajuan saja', () {
      final a = _siswa('bendahara');
      expect(a.canViewExpansion('activity_proposals'), isTrue);
      expect(a.canSubmitAspiration, isTrue);
      expect(a.canSubmitProposal, isFalse);
      expect(a.canApproveProposals, isFalse);
      expect(a.canManageAttendance, isFalse);
      expect(a.canCreateLetters, isFalse);
      expect(a.canManageAspirations, isFalse);
      expect(a.expansionCreateModules, {'aspirations'});
    });

    test('anggota: aspirasi + lihat saja sisanya', () {
      final a = _siswa('anggota');
      expect(a.expansionViewModules, OsisAccess.expansionModules);
      expect(a.canSubmitAspiration, isTrue);
      expect(a.canManageAspirations, isFalse);
      expect(a.canSubmitProposal, isFalse);
      expect(a.canApproveProposals, isFalse);
      expect(a.canManageAttendance, isFalse);
      expect(a.canCreateLetters, isFalse);
      expect(a.expansionCreateModules, {'aspirations'});
    });

    test('pembina: lihat saja semuanya, tidak kirim aspirasi', () {
      final a = OsisPolicy.access(
          {'osis_role': 'pembina', 'is_osis_pembina': true}, 'guru');
      expect(a.jabatan, OsisJabatan.pembina);
      expect(a.expansionViewModules, OsisAccess.expansionModules);
      expect(a.canSubmitAspiration, isFalse);
      expect(a.expansionCreateModules, isEmpty);
      for (final m in OsisAccess.expansionModules) {
        expect(a.canCreate(m), isFalse, reason: m);
      }
    });

    test('bukan OSIS: tidak bisa modul perluasan', () {
      for (final (user, role) in <(Map<String, dynamic>, String)>[
        ({'name': 'Siswa Biasa'}, 'siswa'),
        ({'name': 'Guru Biasa'}, 'guru'),
        ({'name': 'Orang Tua'}, 'orang_tua'),
        ({'name': 'PPL'}, 'ppl'),
        ({'name': 'Admin Tanpa Penanda'}, 'admin'),
      ]) {
        final a = OsisPolicy.access(user, role);
        expect(a.canView, isFalse, reason: role);
        expect(a.expansionViewModules, isEmpty, reason: role);
        expect(a.expansionCreateModules, isEmpty, reason: role);
        expect(a.canSubmitAspiration, isFalse, reason: role);
        expect(a.canApproveProposals, isFalse, reason: role);
      }
    });

    test('siswa biasa boleh kirim aspirasi, peran lain tidak', () {
      expect(
          OsisPolicy.canSubmitAspiration({'name': 'Siswa'}, 'siswa'), isTrue);
      expect(
          OsisPolicy.canSubmitAspiration(
              {'is_osis': true, 'osis_role': 'anggota'}, 'siswa'),
          isTrue);
      for (final role in [
        'guru',
        'orang_tua',
        'ppl',
        'admin',
        'kepala_sekolah'
      ]) {
        expect(OsisPolicy.canSubmitAspiration({'name': 'X'}, role), isFalse,
            reason: role);
      }
      expect(OsisPolicy.canSubmitAspiration(null, 'siswa'), isFalse);
    });

    test('permissions server membatasi, tidak melonggarkan', () {
      final a = OsisPolicy.access({
        'is_osis': true,
        'osis_role': 'ketua',
        'permissions': ['aspirations.create', 'letters.create'],
      }, 'siswa');
      expect(a.canCreate('aspirations'), isTrue);
      expect(a.canCreate('letters'), isTrue);
      expect(a.canCreate('attendance'), isFalse);
      expect(a.canCreate('activity_proposals'), isFalse);
      // Anggota tidak jadi bisa surat walau permissions bilang bisa.
      final b = OsisPolicy.access({
        'is_osis': true,
        'osis_role': 'anggota',
        'permissions': ['letters.create'],
      }, 'siswa');
      expect(b.canCreate('letters'), isFalse);
    });
  });

  group('widget OSIS Lanjutan pratinjau', () {
    for (final w in [320.0, 360.0, 412.0]) {
      testWidgets('4 tab tanpa overflow lebar $w skala 1.3', (t) async {
        await t.pumpWidget(_wrap(
          const OsisExpansionScreen(
              previewSample: true, previewOsisRole: 'ketua'),
          w,
          1.3,
        ));
        await t.pump(const Duration(milliseconds: 600));
        expect(find.text('Aspirasi'), findsWidgets);
        expect(t.takeException(), isNull);

        for (final tab in ['Pengajuan', 'Absensi', 'Surat QR', 'Aspirasi']) {
          await t.tap(find.text(tab).first);
          await t.pump(const Duration(milliseconds: 600));
          // Gulir isi tab sampai bawah: kartu panjang tidak overflow.
          await t.drag(find.byType(ListView), const Offset(0, -700));
          await t.pump(const Duration(milliseconds: 400));
          await t.drag(find.byType(ListView), const Offset(0, -700));
          await t.pump(const Duration(milliseconds: 400));
          expect(t.takeException(), isNull, reason: 'tab $tab lebar $w');
          // Kembali ke atas agar tab bar terlihat lagi.
          await t.drag(find.byType(ListView), const Offset(0, 2000));
          await t.pump(const Duration(milliseconds: 400));
        }
      });
    }

    testWidgets('surat: QR hanya dari server, draf berlabel tanpa QR palsu',
        (t) async {
      await t.pumpWidget(_wrap(
        const OsisExpansionScreen(
            previewSample: true, previewOsisRole: 'ketua', initialTab: 3),
        360,
        1.3,
      ));
      await t.pump(const Duration(milliseconds: 600));
      // Satu surat contoh ber-qr_payload, satu draf tanpa QR.
      expect(find.byType(QrImageView), findsOneWidget);
      expect(
          find.textContaining(
              'Ditandatangani secara elektronik oleh Ketua OSIS'),
          findsOneWidget);
      expect(find.text('Contoh: Nadia Prameswari'), findsOneWidget);
      expect(find.textContaining('Disetujui'), findsOneWidget);
      expect(
          find.textContaining('Tidak perlu tanda tangan manual'),
          findsOneWidget);
      await t.drag(find.byType(ListView), const Offset(0, -700));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('DRAF — BELUM RESMI'), findsOneWidget);
      expect(find.textContaining('Belum ditandatangani'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('QR berstatus menunggu tidak tampil sebagai tanda tangan',
        (t) async {
      await t.pumpWidget(_wrap(
        OsisExpansionScreen(
          initialTab: 3,
          accessOverride: _siswa('ketua'),
          loader: (module) async => module == 'letters'
              ? [
                  {
                    'id': 9,
                    'title': 'Izin belum disetujui',
                    'status': 'menunggu',
                    'qr_payload': 'BELUM-DISETUJUI',
                  }
                ]
              : <Map<String, dynamic>>[],
        ),
        360,
        1.3,
      ));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('DRAF — BELUM RESMI'), findsOneWidget);
      expect(
          find.textContaining('Ditandatangani secara elektronik'),
          findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('form aspirasi premium ungu tanpa overflow 320 skala 1.3',
        (t) async {
      await t.pumpWidget(_wrap(
        const OsisExpansionScreen(
            previewSample: true, previewOsisRole: 'anggota'),
        320,
        1.3,
      ));
      await t.pump(const Duration(milliseconds: 600));
      await t.tap(find.text('Kirim Aspirasi').first);
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Judul aspirasi'), findsOneWidget);
      expect(find.text('Isi aspirasi'), findsOneWidget);
      await t.drag(
          find.byType(SingleChildScrollView).last, const Offset(0, -400));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
    });

    testWidgets('anggota tidak melihat tombol setujui/buat surat', (t) async {
      await t.pumpWidget(_wrap(
        const OsisExpansionScreen(
            previewSample: true, previewOsisRole: 'anggota', initialTab: 1),
        360,
        1.0,
      ));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Setujui'), findsNothing);
      expect(find.text('Ajukan Kegiatan'), findsNothing);
      await t.tap(find.text('Surat QR').first);
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Buat Surat Izin Kegiatan'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('pembina lihat saja: tanpa tombol kirim aspirasi', (t) async {
      await t.pumpWidget(_wrap(
        const OsisExpansionScreen(
          previewSample: true,
          previewOsisRole: 'pembina',
          previewAppRole: 'guru',
        ),
        360,
        1.3,
      ));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.text('Kirim Aspirasi'), findsNothing);
      expect(find.textContaining('Pembina lihat saja'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('tulis jujur menunggu server', () {
    testWidgets('callback belum tersambung: tidak mengaku terkirim', (t) async {
      await t.pumpWidget(_wrap(
        OsisExpansionScreen(
          accessOverride: _siswa('ketua'),
          loader: (m) async => [],
        ),
        360,
        1.3,
      ));
      await t.pump(const Duration(milliseconds: 600));
      await t.tap(find.text('Kirim Aspirasi').first);
      await t.pump(const Duration(milliseconds: 600));
      await t.enterText(
          find.widgetWithText(TextField, 'Judul aspirasi'), 'Judul uji');
      await t.enterText(
          find.widgetWithText(TextField, 'Isi aspirasi'), 'Isi uji');
      await t.ensureVisible(find.text('Kirim Aspirasi').last);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Kirim Aspirasi').last);
      await t.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('Menunggu server'), findsWidgets);
      expect(find.textContaining('belum terkirim'), findsWidgets);
      // Sheet tetap terbuka, isian tidak hilang.
      expect(find.text('Judul uji'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('server 404 saat baca: banner menunggu server jujur',
        (t) async {
      await t.pumpWidget(_wrap(
        OsisExpansionScreen(
          accessOverride: _siswa('ketua'),
          loader: (m) async =>
              throw ApiException('tidak ditemukan', statusCode: 404),
        ),
        320,
        1.3,
      ));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('Menunggu server: modul Aspirasi'),
          findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('callback tersambung: kirim aspirasi benar-benar dipanggil',
        (t) async {
      String? gotModule;
      Map<String, dynamic>? gotBody;
      await t.pumpWidget(_wrap(
        OsisExpansionScreen(
          accessOverride: _siswa('anggota'),
          loader: (m) async => [],
          onCreate: (module, body) async {
            gotModule = module;
            gotBody = body;
          },
        ),
        360,
        1.0,
      ));
      await t.pump(const Duration(milliseconds: 600));
      await t.tap(find.text('Kirim Aspirasi').first);
      await t.pump(const Duration(milliseconds: 600));
      await t.enterText(
          find.widgetWithText(TextField, 'Judul aspirasi'), 'Judul uji');
      await t.enterText(
          find.widgetWithText(TextField, 'Isi aspirasi'), 'Isi uji');
      await t.ensureVisible(find.text('Kirim Aspirasi').last);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Kirim Aspirasi').last);
      await t.pump(const Duration(milliseconds: 600));
      expect(gotModule, 'aspirations');
      expect(gotBody?['title'], 'Judul uji');
      expect(gotBody?['body'], 'Isi uji');
      expect(gotBody?['is_anonymous'], isFalse);
      expect(t.takeException(), isNull);
    });
  });
}
