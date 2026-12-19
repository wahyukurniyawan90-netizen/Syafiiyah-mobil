import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/role_markers.dart';
import 'package:safiyah_mobile/core/text_clean.dart';
import 'package:safiyah_mobile/screens/academic_module_screen.dart';
import 'package:safiyah_mobile/widgets/premium_form.dart';

void main() {
  setUpAll(() async {
    // Font asli untuk screenshot golden (bila tersedia di mesin ini).
    const base =
        '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/material_fonts';
    Future<void> load(String family, String file) async {
      final f = File('$base/$file');
      if (!f.existsSync()) return;
      final loader = FontLoader(family)
        ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      await loader.load();
    }

    await load('Roboto', 'Roboto-Regular.ttf');
    await load('Roboto', 'Roboto-Bold.ttf');
    await load('MaterialIcons', 'MaterialIcons-Regular.otf');
  });

  test('gradeValueOf semua kunci nilai', () {
    expect(gradeValueOf({'akhir': 90}), 90);
    expect(gradeValueOf({'final_grade': '85'}), 85);
    expect(gradeValueOf({'nilai': 80}), 80);
    expect(gradeValueOf({'score': 75}), 75);
    expect(gradeValueOf({}), isNull);
  });

  test('stripHtml tabel dan entitas', () {
    expect(stripHtmlInline('<table><tr><td>A</td><td>B</td></tr></table>'),
        contains('A B'));
    expect(stripHtmlInline('<p>Halo &amp; selamat</p>'), 'Halo & selamat');
  });

  test('parseServerDate format Indonesia dan epoch', () {
    expect(parseServerDate('19/12/2026')?.day, 19);
    expect(parseServerDate(1797696000)?.year, 2026);
  });

  test('upcomingAgenda multi-hari sedang berlangsung tetap tampil', () {
    final now = DateTime(2026, 12, 19);
    final items = upcomingAgenda([
      {'title': 'Kemah', 'start_at': '2026-12-18', 'end_at': '2026-12-20'},
      {'title': 'Lewat', 'start_at': '2026-12-10', 'end_at': '2026-12-11'},
    ], now: now);
    expect(items.length, 1);
    expect(items.first['title'], 'Kemah');
  });

  test('academicItems membuka bungkus data, ringkasan bukan kartu', () {
    expect(
        academicItems({
          'data': [
            {'title': 'Tugas 1'}
          ]
        }).length,
        1);
    expect(academicItems({'hadir': 10, 'izin': 1, 'total': 11}), isEmpty);
    expect(academicItems({'data': []}), isEmpty);
  });

  test('deteksi kepsek dan wali bersarang', () {
    expect(
        RoleMarkers.isPrincipal({
          'role': 'guru',
          'teacher': {'school_role': 'kepala_sekolah'}
        }),
        isTrue);
    expect(RoleMarkers.isHomeroom({'role': 'guru', 'is_homeroom': 1}),
        isTrue);
    expect(RoleMarkers.isHomeroom({'role': 'wali_kelas'}), isTrue);
    expect(RoleMarkers.isPrincipal({'role': 'guru'}), isFalse);
  });

  test('PersonAvatar.photoOf multi-kunci bersarang', () {
    expect(PersonAvatar.photoOf({'photo_url': 'a.jpg'}), 'a.jpg');
    expect(
        PersonAvatar.photoOf({
          'student': {'photo_url': 'b.jpg'}
        }),
        'b.jpg');
    expect(PersonAvatar.photoOf({}), '');
  });

  testWidgets('screenshot audit: header hidup + foto + kartu rapi',
      (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: premiumAppBar(title: 'Audit Semua Menu'),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Text('PRATINJAU CONTOH — header hidup, foto, kartu rapi',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
            SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: PersonAvatar(name: 'Siti Rahmawati', size: 48),
                title: Text('Siti Rahmawati'),
                subtitle: Text('Ketua OSIS • TKJ XI • foto tampil'),
              ),
            ),
            Card(
              child: ListTile(
                leading: PersonAvatar(name: 'Ahmad Fauzi', size: 48),
                title: Text('Ahmad Fauzi'),
                subtitle: Text('Koordinator Kedisiplinan • inisial bila foto kosong'),
              ),
            ),
            Card(
              child: ListTile(
                leading: Icon(Icons.fact_check_rounded),
                title: Text('Kehadiran kelas'),
                subtitle: Text('Persen hilang tampil -, bukan 0% palsu'),
              ),
            ),
          ],
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Audit Semua Menu'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(Scaffold),
        matchesGoldenFile('goldens/audit_semua_menu.png'));
  });
}
