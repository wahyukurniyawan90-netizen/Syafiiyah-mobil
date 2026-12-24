import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/reminder_service.dart';
import 'package:safiyah_mobile/screens/smart_tools_screen.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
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

  test('pagi: ada sesi bunyi 06.00 berisi semua sesi', () {
    final item = ReminderService.morningTeachingItem(
      id: 10,
      day: DateTime(2026, 12, 24),
      now: DateTime(2026, 12, 23, 20),
      sessions: [
        (
          start: DateTime(2026, 12, 24, 11, 15),
          subject: 'Administrasi Infrastruktur Jaringan (AIJ)',
          className: 'TKJ XII'
        ),
        (
          start: DateTime(2026, 12, 24, 8, 40),
          subject: 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
          className: 'TKJ XI'
        ),
      ],
    );
    expect(item, isNotNull);
    expect(item!.when, DateTime(2026, 12, 24, 6));
    expect(item.title, 'Hari ini Anda mengajar 2 sesi');
    expect(item.body, contains('08.40 TJKN • TKJ XI'));
    expect(item.body, contains('11.15 AIJ • TKJ XII'));
    expect(item.body, contains('absen masuk'));
    expect(item.kind, 'jadwal_pagi');
  });

  test('pagi: tidak ada sesi atau jam sudah lewat tidak bunyi', () {
    expect(
      ReminderService.morningTeachingItem(
        id: 11,
        day: DateTime(2026, 12, 24),
        now: DateTime(2026, 12, 23, 20),
        sessions: const [],
      ),
      isNull,
    );
    expect(
      ReminderService.morningTeachingItem(
        id: 12,
        day: DateTime(2026, 12, 24),
        now: DateTime(2026, 12, 24, 7),
        sessions: [
          (
            start: DateTime(2026, 12, 24, 8, 40),
            subject: 'TJKN',
            className: 'TKJ XI'
          ),
        ],
      ),
      isNull,
    );
  });

  for (final w in [412.0, 320.0]) {
    testWidgets('notifikasi pagi mengajar premium $w', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = Size(w, 1180);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final morning = ReminderService.morningTeachingItem(
        id: 1,
        day: tomorrow,
        now: now,
        sessions: [
          (
            start: DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 8, 40),
            subject: 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
            className: 'TKJ XI'
          ),
          (
            start:
                DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 11, 15),
            subject: 'Administrasi Infrastruktur Jaringan (AIJ)',
            className: 'TKJ XII'
          ),
        ],
      )!;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Roboto',
          colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.emeraldDeep,
              primary: AppColors.emeraldDeep,
              secondary: AppColors.goldMain,
              surface: AppColors.cardWhite),
          scaffoldBackgroundColor: AppColors.surfaceBg,
        ),
        home: ReminderSettingsScreen(
          items: [
            morning,
            ReminderItem(
              id: 2,
              title: 'Siap-siap mengajar: TJKN',
              body: '15 menit lagi di TKJ XI • siapkan materi dan kelas',
              when: DateTime(
                  tomorrow.year, tomorrow.month, tomorrow.day, 8, 25),
              kind: 'siap_mengajar',
            ),
            ReminderItem(
              id: 3,
              title: 'Saatnya mengajar: TJKN',
              body: 'TJKN • TKJ XI',
              when: DateTime(
                  tomorrow.year, tomorrow.month, tomorrow.day, 8, 40),
              kind: 'saatnya_mengajar',
            ),
          ],
          onReschedule: () async => 3,
        ),
      ));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Notifikasi Pagi Mengajar'), findsOneWidget);
      expect(find.textContaining('Hari ini Anda mengajar 2 sesi'),
          findsWidgets);
      expect(find.textContaining('08.40 TJKN'), findsWidgets);
      await expectLater(
          find.byType(ReminderSettingsScreen),
          matchesGoldenFile(
              'goldens/notifikasi-pagi-mengajar-${w.toInt()}.png'));
    });
  }
}
