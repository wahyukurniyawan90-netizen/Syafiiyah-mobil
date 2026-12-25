// Tes paket tema premium (temuan Vivo 2026-12-25): Mode Gelap
// kartu tidak putih/judul terbaca, chip saringan kontras,
// maskot B Hantu Berpeci, ruang menu bawah, landscape.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/widgets/mascot_guide.dart';
import 'package:safiyah_mobile/widgets/premium_form.dart';

double _contrast(Color a, Color b) {
  double lum(Color c) {
    double f(double v) =>
        v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * f(c.red / 255) +
        0.7152 * f(c.green / 255) +
        0.0722 * f(c.blue / 255);
  }

  final x = lum(a), y = lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

Widget _app(ThemeData theme, Widget child, {Size size = const Size(360, 800)}) {
  return MaterialApp(
    theme: theme,
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  test('kontras chip + teks kartu terang & gelap >= 4.5', () {
    for (final pal in [AppPalette.light, AppPalette.darkPal]) {
      expect(_contrast(pal.chipFg, pal.chipBg), greaterThanOrEqualTo(4.5));
      expect(_contrast(pal.chipSelectedFg, pal.chipSelectedBg),
          greaterThanOrEqualTo(4.5));
      expect(_contrast(pal.onSurface, pal.surface),
          greaterThanOrEqualTo(4.5));
      expect(_contrast(pal.muted, pal.surface), greaterThanOrEqualTo(4.5));
    }
    // Kartu gelap bukan putih, judul gelap bukan pucat.
    expect(AppPalette.darkPal.surface, isNot(Colors.white));
    expect(AppTheme.darkTheme.cardTheme.color, AppColors.darkCard);
    expect(AppTheme.darkTheme.chipTheme.labelStyle?.color,
        AppPalette.darkPal.chipFg);
    expect(AppTheme.lightTheme.chipTheme.secondaryLabelStyle?.color,
        Colors.white);
  });

  testWidgets('PremiumCard + chip + sakelar Mode Gelap terang/gelap',
      (tester) async {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      var dark = theme.brightness == Brightness.dark;
      await tester.pumpWidget(_app(
          theme,
          StatefulBuilder(builder: (context, setState) {
            return Column(children: [
              const PremiumCard(
                  child: PremiumSectionTitle(
                      icon: Icons.family_restroom_rounded,
                      title: 'Anak Saya',
                      subtitle: 'Jadwal, nilai, dan kehadiran')),
              PremiumFilterChip(
                  label: 'Belum Ada WA (16)',
                  selected: false,
                  onTap: () {}),
              PremiumFilterChip(
                  label: 'Sudah Lengkap (0)', selected: true, onTap: () {}),
              PremiumSwitchRow(
                  icon: Icons.dark_mode_rounded,
                  title: 'Mode Gelap Premium',
                  subtitle: 'hijau-emas gelap, nyaman di mata',
                  value: dark,
                  onChanged: (v) => setState(() => dark = v)),
            ]);
          })));
      expect(find.text('Anak Saya'), findsOneWidget);
      expect(find.text('Mode Gelap Premium'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('maskot B Hantu Berpeci tampil, label semantik hantu',
      (tester) async {
    await tester.pumpWidget(_app(AppTheme.lightTheme,
        const SyafiiyahMascot(size: 96, animate: false)));
    expect(find.bySemanticsLabel('Maskot Syafiiyah hantu berpeci memandu'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ruang bawah potret >= menu bawah, landscape ramping',
      (tester) async {
    late EdgeInsets portrait, landscape;
    await tester.pumpWidget(_app(AppTheme.lightTheme,
        Builder(builder: (context) {
      portrait = AppResponsive.pagePadding(context);
      return const SizedBox();
    })));
    await tester.pumpWidget(_app(
        AppTheme.lightTheme,
        Builder(builder: (context) {
          landscape = AppResponsive.pagePadding(context);
          expect(AppResponsive.isLandscape(context), isTrue);
          return const SizedBox();
        }),
        size: const Size(800, 360)));
    expect(portrait.bottom, greaterThanOrEqualTo(AppSizes.bottomNavHeight));
    expect(landscape.bottom, lessThan(portrait.bottom));
  });
}
