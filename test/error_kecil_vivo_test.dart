import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/text_clean.dart';
import 'package:safiyah_mobile/screens/modul_ajar_screen.dart';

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

  test('error kecil: label, nama dobel, judul aspirasi, data mentah', () {
    expect(categoryLabelId('saran'), 'Umum');
    expect(categoryLabelId('Umum'), 'Umum');
    expect(dedupeRepeatedName('AMELIA AMELIA'), 'AMELIA');
    final title = aspirationTitleOf({
      'title': 'Kantin lebih bersih dan antrean tertib setiap istirahat',
      'content': 'Kantin lebih bersih dan antrean tertib setiap istirahat',
    });
    expect(title, isNot('Kantin lebih bersih dan antrean tertib setiap istirahat'));
    expect(isHiddenRawField('class_id'), isTrue);
    expect(isHiddenRawField('php_version'), isTrue);
    expect(fieldLabelId('category'), 'Kategori');
    expect(fieldValueId('status', 'acc'), 'Disetujui');
    expect(fieldValueId('status', 'pending'), 'Menunggu');
    expect(excerptAtWordBoundary('satu dua tiga empat lima', maxChars: 12),
        isNot(contains('tig…')));
  });

  test('modul ajar tanpa proyektor/infocus', () {
    final out = modulTanpaProyektor(
        'Papan tulis, proyektor, lembar kerja. Ditayangkan lewat infocus.');
    expect(out.toLowerCase(), isNot(contains('proyektor')));
    expect(out.toLowerCase(), isNot(contains('infocus')));
    expect(out, contains('papan tulis'));
  });

  testWidgets('shot contoh: kartu premium error kecil terang+gelap',
      (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    Widget card(BuildContext context, String title, String body, IconData icon) {
      final pal = context.premium;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: pal.cardDecoration(),
        child: Row(children: [
          Icon(icon, color: AppColors.emeraldMain),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w900, color: pal.onSurface)),
                Text(body, style: TextStyle(color: pal.muted, fontSize: 12)),
              ],
            ),
          ),
        ]),
      );
    }

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme.copyWith(fontFamily: 'Roboto'),
      darkTheme: AppTheme.darkTheme.copyWith(fontFamily: 'Roboto'),
      themeMode: ThemeMode.dark,
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Render contoh — bukan HP')),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            card(context, 'Aspirasi OSIS',
                'Kategori: ${categoryLabelId('saran')} • ${dedupeRepeatedName('AMELIA AMELIA')}',
                Icons.campaign_rounded),
            card(context, 'Modul Ajar tanpa proyektor',
                modulTanpaProyektor('Papan tulis, proyektor, HP siswa'),
                Icons.menu_book_rounded),
            card(context, 'Status PPL',
                '${fieldLabelId('status')}: ${fieldValueId('status', 'acc')}',
                Icons.badge_rounded),
            card(context, 'Tugas & PR Guru',
                'Tombol Buat Tugas tampil, menunggu server bila API belum ada',
                Icons.assignment_rounded),
            card(context, 'Kontak Penting',
                'Nomor belum diisi — tombol WA/telepon disembunyikan',
                Icons.contact_phone_rounded),
          ]),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('Kategori: Umum'), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/error-kecil-premium-gelap.png'));
  });
}
