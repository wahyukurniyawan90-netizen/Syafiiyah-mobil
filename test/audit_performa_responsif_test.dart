// Audit semua menu/peran: responsif + cepat (Sandi 2026-12-20).
// - Layar nyata perwakilan peran (OSIS, BK, PPL, orang tua,
//   wali kelas kontak ortu) dirender data contoh berlabel pada
//   lebar 320/360/412dp skala huruf 1.0 & 1.3, digulir sampai
//   bawah, tidak boleh overflow/error.
// - Isi header hidup (LivingGradient child + GenZHero) tidak
//   dibangun ulang tiap frame animasi (dulu 61x/detik).
// - Screenshot bukti perwakilan peran (golden audit_*).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/bk_records_screen.dart';
import 'package:safiyah_mobile/screens/homeroom_parent_contacts_screen.dart';
import 'package:safiyah_mobile/screens/osis_screen.dart';
import 'package:safiyah_mobile/screens/parent_dashboard_screen.dart';
import 'package:safiyah_mobile/screens/ppl_screen.dart';
import 'package:safiyah_mobile/widgets/genz_premium.dart';

class _Probe extends StatelessWidget {
  static int builds = 0;
  const _Probe();
  @override
  Widget build(BuildContext context) {
    builds++;
    return const Text('isi header contoh');
  }
}

Widget _wrap(Widget child, double w, double scale) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme.copyWith(
      textTheme: AppTheme.lightTheme.textTheme.apply(fontFamily: 'Roboto'),
      primaryTextTheme:
          AppTheme.lightTheme.primaryTextTheme.apply(fontFamily: 'Roboto'),
    ),
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(w, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: child,
    ),
  );
}

const _screens = <String, Widget>{
  'OSIS': OsisScreen(previewSample: true),
  'BK': BkRecordsScreen(previewSample: true),
  'PPL': PplScreen(previewSample: true),
  'Orang Tua': ParentDashboardScreen(previewSample: true),
  'Wali Kelas Kontak Ortu': HomeroomParentContactsScreen(previewSample: true),
};

/// Muat font + ikon asli agar screenshot bukti terbaca Sandi
/// (bukan blok-blok font uji). Bila file font tidak ada di mesin
/// ini, lewati — tes tetap jalan.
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
  testWidgets('isi LivingGradient child tidak rebuild tiap frame',
      (tester) async {
    _Probe.builds = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LivingGradient(
          colors: const [Colors.green, Colors.teal],
          shadowColor: Colors.green,
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: _Probe(),
          ),
        ),
      ),
    ));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(_Probe.builds, lessThanOrEqualTo(2),
        reason: 'isi header dibangun ${_Probe.builds}x dalam 1 detik');
  });

  testWidgets('isi GenZHero tidak rebuild tiap frame', (tester) async {
    _Probe.builds = 0;
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: GenZHero(
          icon: Icons.school_rounded,
          title: 'Judul Contoh',
          subtitle: 'Subjudul contoh',
          chips: [_Probe()],
        ),
      ),
    ));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(_Probe.builds, lessThanOrEqualTo(2),
        reason: 'chip hero dibangun ${_Probe.builds}x dalam 1 detik');
  });

  test('shell: halaman tab dicache + tombol tengah terisolasi', () {
    final shell = File('lib/screens/main_shell.dart').readAsStringSync();
    expect(shell.contains('late final List<Widget> _pages'), isTrue,
        reason: 'halaman tab harus dibangun sekali');
    expect(shell.contains('_centerPressed = ValueNotifier<bool>'), isTrue,
        reason: 'tekan tombol tengah tidak boleh rebuild shell');
    final home =
        File('lib/screens/home_dashboard_screen.dart').readAsStringSync();
    expect(home.contains('if (mounted && _visible) setState'), isTrue,
        reason: 'timer dashboard harus melewati tab tersembunyi');
    final insights =
        File('lib/screens/insights_screen.dart').readAsStringSync();
    expect('Future.wait'.allMatches(insights).length, greaterThanOrEqualTo(5),
        reason: 'wawasan harus memuat request bersamaan');
  });

  for (final entry in _screens.entries) {
    for (final w in [320.0, 360.0, 412.0]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('${entry.key} tanpa overflow ${w.toInt()}dp skala $scale',
            (tester) async {
          tester.view.physicalSize = Size(w, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(_wrap(entry.value, w, scale));
          await tester.pump(const Duration(milliseconds: 900));
          expect(tester.takeException(), isNull,
              reason: '${entry.key} error saat dibuka ${w}dp/$scale');
          // Gulir sampai bawah bertahap: overflow di bagian bawah
          // daftar ikut ketahuan.
          for (var i = 0; i < 6; i++) {
            await tester.dragFrom(Offset(w / 2, 600), const Offset(0, -500));
            await tester.pump(const Duration(milliseconds: 350));
            expect(tester.takeException(), isNull,
                reason:
                    '${entry.key} overflow saat gulir ${w}dp/$scale langkah $i');
          }
        });
      }
    }
  }

  // Screenshot bukti perwakilan peran, 360dp skala normal.
  for (final entry in _screens.entries) {
    final slug = entry.key
        .toLowerCase()
        .replaceAll(' ', '-')
        .replaceAll('kontak-ortu', 'kontak');
    testWidgets('screenshot audit ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(720, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_wrap(entry.value, 360, 1.0));
      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.takeException(), isNull);
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/audit-$slug.png'));
    });
  }
}
