// Render contoh isi DALAM menu premium (Sandi 2026-12-25:
// bukan halaman depan, isi menu yang polos/kaku). Data contoh.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/widgets/premium_form.dart';

Widget _panel(String role, String title, List<Widget> children) {
  return Builder(builder: (context) {
    final pal = context.premium;
    return PremiumCard(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
                color: AppColors.emeraldDeep,
                borderRadius: BorderRadius.circular(99)),
            child: Text(role,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 8),
          Expanded(
              child: Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: pal.onSurface))),
        ]),
        const SizedBox(height: 10),
        ...children,
      ]),
    );
  });
}

Widget _screen(ThemeData theme) {
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      body: PremiumPageBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            child: Column(children: [
              const PremiumSectionTitle(
                  icon: Icons.dashboard_customize_rounded,
                  title: 'Isi Menu Premium',
                  subtitle: 'Render contoh data contoh, bukan HP'),
              const SizedBox(height: 12),
              _panel('ORANG TUA', 'Jadwal Anak Hari Ini', [
                PremiumListRow(
                    icon: Icons.menu_book_rounded,
                    iconColor: const Color(0xFF0B5D47),
                    title: 'Bahasa Inggris',
                    subtitle: 'Jam ke-1–2 • 07.30–08.40 WIB',
                    badge: 'Selesai',
                    onTap: () {}),
                PremiumListRow(
                    icon: Icons.computer_rounded,
                    iconColor: const Color(0xFF7C3AED),
                    title: 'Teknologi Layanan Jaringan',
                    subtitle: 'Nilai terbaru • ketuk untuk rincian',
                    badge: '80',
                    badgeColor: AppColors.goldDark,
                    onTap: () {}),
              ]),
              const SizedBox(height: 10),
              _panel('ADMIN / KEPSEK', 'Pengguna & Pantau Sekolah', [
                Row(children: [
                  const Expanded(
                      child: PremiumKpiTile(
                          icon: Icons.people_rounded,
                          value: '62',
                          label: 'Pengguna')),
                  const SizedBox(width: 8),
                  const Expanded(
                      child: PremiumKpiTile(
                          icon: Icons.school_rounded,
                          value: '39',
                          label: 'Siswa',
                          color: Color(0xFF2563EB))),
                  const SizedBox(width: 8),
                  const Expanded(
                      child: PremiumKpiTile(
                          icon: Icons.badge_rounded,
                          value: '13',
                          label: 'Guru',
                          color: AppColors.goldDark)),
                ]),
                const SizedBox(height: 8),
                PremiumListRow(
                    icon: Icons.person_rounded,
                    title: 'Wali Murid Uji Mobile',
                    subtitle: 'Orang Tua • terakhir masuk 25 Des',
                    badge: 'Aktif',
                    onTap: () {}),
                PremiumListRow(
                    icon: Icons.fact_check_rounded,
                    iconColor: const Color(0xFF0E7490),
                    title: 'Kehadiran guru terjadwal hari ini',
                    subtitle: 'Hadir 5 dari 8 guru terjadwal • belum 3',
                    badge: 'Belum',
                    badgeColor: const Color(0xFFB45309),
                    onTap: () {}),
              ]),
              const SizedBox(height: 10),
              _panel('PPL / SISWA', 'Absensi & Belajar Mandiri', [
                const PremiumEmptyState(
                    icon: Icons.event_busy_rounded,
                    title: 'Belum ada data absensi',
                    message:
                        'Data dari server akan tampil di sini sesudah check-in tercatat.'),
                const SizedBox(height: 8),
                PremiumListRow(
                    icon: Icons.router_rounded,
                    iconColor: const Color(0xFF7C3AED),
                    title: 'Administrasi Infrastruktur Jaringan',
                    subtitle: 'Bab 1 Pengalamatan IPv4 • guru pengampu',
                    badge: '0%',
                    onTap: () {}),
              ]),
              const SizedBox(height: 10),
              _panel('GURU / WALI', 'Materi & Data Orang Tua', [
                PremiumListRow(
                    icon: Icons.article_rounded,
                    iconColor: const Color(0xFF0E7490),
                    title: 'Mastering Network Security',
                    subtitle: 'Isi materi • 45 menit baca • ketuk membuka',
                    badge: 'Siap',
                    onTap: () {}),
                PremiumListRow(
                    icon: Icons.family_restroom_rounded,
                    iconColor: AppColors.goldDark,
                    title: 'Data Orang Tua TKJ XI',
                    subtitle: 'WA terisi 1 dari 16 • lengkapi kontak wali',
                    badge: '1/16',
                    badgeColor: const Color(0xFFB45309),
                    onTap: () {}),
              ]),
            ]),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final (name, theme, size) in [
    ('isi-menu-premium-terang', AppTheme.lightTheme, const Size(412, 915)),
    ('isi-menu-premium-gelap', AppTheme.darkTheme, const Size(412, 915)),
    ('isi-menu-premium-320', AppTheme.lightTheme, const Size(320, 760)),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_screen(theme));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Isi Menu Premium'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    });
  }
}
