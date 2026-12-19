// Fitur baru 2026-12-19: Kalender Sekolah, Kotak Saran, Kontak
// Penting, banner offline — anti-overflow 320/360/412 skala 1 & 1.3.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/text_clean.dart';
import 'package:safiyah_mobile/screens/important_contacts_screen.dart';
import 'package:safiyah_mobile/screens/notifications_screen.dart';
import 'package:safiyah_mobile/screens/school_calendar_screen.dart';
import 'package:safiyah_mobile/screens/suggestion_box_screen.dart';
import 'package:safiyah_mobile/widgets/offline_banner.dart';

Widget _app(Widget home, double scale) => MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => initializeDateFormatting('id_ID'));
  final now = DateTime.now();
  String iso(int day, int h) =>
      DateTime(now.year, now.month, day, h).toIso8601String();

  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('fitur baru $width skala $scale', (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_app(
            SchoolCalendarScreen(seedEvents: [
              {
                'kind': 'agenda',
                'title': 'Upacara Bendera dan Pembinaan Karakter Siswa',
                'body': 'Di lapangan sekolah.',
                'start_at': iso(5, 7),
                'location': 'Lapangan',
              },
              {
                'kind': 'pengumuman',
                'title': 'Libur Semester Ganjil',
                'body': 'Masuk kembali sesuai jadwal.',
                'published_at': iso(5, 9),
              },
              {
                'kind': 'ujian',
                'title': 'Ujian Matematika Kelas XII TKJ',
                'start_at': iso(12, 8),
              },
            ]),
            scale));
        await tester.pump();
        expect(find.text('Kalender Sekolah'), findsOneWidget);
        await tester.ensureVisible(find.text('Ujian').first);
        await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.text('Ujian').first);
        await tester.pump();
        expect(find.textContaining('Ujian Matematika'), findsWidgets);
        await tester.ensureVisible(
            find.textContaining('Ujian Matematika').first);
        await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(find.textContaining('Ujian Matematika').first);
        await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Tutup'), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(_app(
            const SuggestionBoxScreen(seedSuggestions: [
              {
                'category': 'Fasilitas',
                'body': 'Mohon kipas angin kelas diperbaiki.',
                'is_anonymous': true,
                'status': 'baru',
                'created_at': '2026-12-19T08:00:00',
              },
            ]),
            scale));
        await tester.pump();
        expect(find.text('Kotak Saran'), findsOneWidget);
        expect(find.text('Kirim sebagai anonim'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Anonim'), 200,
            scrollable: find.byType(Scrollable).first);
        expect(find.text('Anonim'), findsOneWidget);
        // Validasi isi terlalu pendek.
        await tester.ensureVisible(find.text('Kirim Saran'));
        await tester.tap(find.text('Kirim Saran'));
        await tester.pump();
        expect(find.textContaining('minimal 10 huruf'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(_app(
            const ImportantContactsScreen(seedContacts: [
              {
                'name': 'Tata Usaha',
                'role_label': 'Administrasi',
                'phone': '081234567890',
              },
              {'name': 'Kepala Sekolah', 'role_label': 'Pimpinan'},
            ]),
            scale));
        await tester.pump();
        expect(find.text('Kontak Penting'), findsOneWidget);
        expect(find.text('WhatsApp'), findsWidgets);
        expect(find.textContaining('Nomor belum diisi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(_app(
            Scaffold(
                body: OfflineBanner(
                    savedAt: DateTime(2026, 12, 19, 14, 30),
                    onRetry: () {})),
            scale));
        await tester.pump();
        expect(find.textContaining('Offline • data terakhir'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('strip HTML + agenda mendatang', () {
    test('HTML pengumuman jadi teks rapi', () {
      expect(
        stripHtml('<p style="text-align:center"><strong>Libur</strong> '
            'semester &amp; masuk kembali</p><p>Baris&nbsp;kedua &#8212; rapi</p>'),
        'Libur semester & masuk kembali\n\nBaris kedua — rapi',
      );
      expect(stripHtmlInline('<ul><li>Satu</li><li>Dua</li></ul>'),
          '• Satu • Dua');
      expect(stripHtml('<script>alert(1)</script>Halo'), 'Halo');
      expect(stripHtml('Teks biasa'), 'Teks biasa');
      expect(stripHtml(null), '');
    });

    test('agenda dashboard hanya mendatang, urut terdekat', () {
      final now = DateTime(2026, 12, 19, 18);
      final result = upcomingAgenda([
        {'title': 'Sudah lewat', 'start_at': '2026-10-31 07:00:00'},
        {'title': 'Besok', 'start_at': '2026-12-20 07:00:00'},
        {'title': 'Hari ini pagi', 'start_at': '2026-12-19 07:00:00'},
        {'title': 'Tanpa tanggal'},
        {'title': 'Minggu depan', 'date': '2026-12-26'},
      ], now: now);
      expect(result.map((e) => e['title']).toList(),
          ['Hari ini pagi', 'Besok', 'Minggu depan']);
      expect(formatDateId('2026-10-31 07:00:00'), contains('31 Okt 2026'));
    });

    testWidgets('notifikasi: isi bersih, chip jenis, tanpa HTML',
        (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(
          const NotificationsScreen(
            seedAnnouncements: [
              {
                'title': 'Libur Semester',
                'category': 'pengumuman',
                'body': '<p style="x"><strong>Libur</strong> mulai Senin &amp; Selasa</p>',
                'published_at': '2026-12-19 08:00:00',
              },
              {
                'title': 'Siswa Berprestasi',
                'category': 'berita',
                'body': '<p>Juara <em>olimpiade</em> kabupaten</p>',
                'published_at': '2026-12-18 08:00:00',
              },
            ],
            seedAgenda: [
              {
                'title': 'Rapat Wali Kelas',
                'start_at': '2026-12-21 08:00:00',
                'location': 'Aula',
                'description': '<p>Bawa <strong>rapor</strong></p>',
              },
            ],
          ),
          1.0));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Notifikasi & Pengumuman'), findsOneWidget);
      expect(find.textContaining('<p'), findsNothing);
      expect(find.textContaining('Libur mulai Senin'), findsOneWidget);
      expect(find.text('Berita'), findsWidgets);
      await tester.tap(find.text('Libur Semester'));
      await tester.pump(); await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Bagikan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

// Unit: strip HTML + filter agenda mendatang (screenshot HP Sandi
// 2026-12-19: HTML mentah + agenda lewat tampil di dashboard).
// Ditulis sebagai grup terpisah agar mudah dibaca.
