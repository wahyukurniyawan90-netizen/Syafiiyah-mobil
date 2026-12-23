import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../widgets/premium_motion.dart';
import 'app_sizes.dart';

export 'app_sizes.dart';

class AppColors {
  static const Color emeraldDark = Color(0xFF053D2E);
  static const Color emeraldDeep = Color(0xFF064E3B);
  static const Color emeraldMain = Color(0xFF0B5D47);
  static const Color emeraldLight = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFFE6F4EF);

  static const Color goldLight = Color(0xFFFDE68A);
  static const Color goldSoft = Color(0xFFFFF8E1);
  static const Color goldMain = Color(0xFFF59E0B);
  static const Color goldDark = Color(0xFFB45309);

  static const Color surfaceBg = Color(0xFFF3F6F5);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color borderLight = Color(0xFFE2E8F0);
}

/// Skala textTheme dengan aman. JANGAN pakai TextTheme.apply(
/// fontSizeFactor: ...) — gaya tanpa fontSize (mis. dari GoogleFonts
/// di Flutter Sandi) memicu assertion text_style.dart dan layar merah
/// di HP walau build berhasil (2026-12-18). Di sini hanya gaya yang
/// fontSize-nya ada yang diskalakan, sisanya dibiarkan apa adanya.
TextTheme _scaledTextTheme(TextTheme theme, double factor) {
  TextStyle? scale(TextStyle? style) {
    if (style == null || style.fontSize == null) return style;
    return style.copyWith(fontSize: style.fontSize! * factor);
  }

  return theme.copyWith(
    displayLarge: scale(theme.displayLarge),
    displayMedium: scale(theme.displayMedium),
    displaySmall: scale(theme.displaySmall),
    headlineLarge: scale(theme.headlineLarge),
    headlineMedium: scale(theme.headlineMedium),
    headlineSmall: scale(theme.headlineSmall),
    titleLarge: scale(theme.titleLarge),
    titleMedium: scale(theme.titleMedium),
    titleSmall: scale(theme.titleSmall),
    bodyLarge: scale(theme.bodyLarge),
    bodyMedium: scale(theme.bodyMedium),
    bodySmall: scale(theme.bodySmall),
    labelLarge: scale(theme.labelLarge),
    labelMedium: scale(theme.labelMedium),
    labelSmall: scale(theme.labelSmall),
  );
}

class AppTheme {
  static ThemeData get lightTheme {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.emeraldDeep,
        primary: AppColors.emeraldDeep,
        secondary: AppColors.goldMain,
        surface: AppColors.cardWhite,
      ),
      scaffoldBackgroundColor: AppColors.surfaceBg,
    );

    return base.copyWith(
      // Gerak premium ala iOS: transisi halaman spring lembut.
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: PremiumPageTransitionsBuilder(),
        TargetPlatform.iOS: PremiumPageTransitionsBuilder(),
        TargetPlatform.fuchsia: PremiumPageTransitionsBuilder(),
        TargetPlatform.linux: PremiumPageTransitionsBuilder(),
        TargetPlatform.macOS: PremiumPageTransitionsBuilder(),
        TargetPlatform.windows: PremiumPageTransitionsBuilder(),
      }),
      textTheme: _scaledTextTheme(
          GoogleFonts.plusJakartaSansTextTheme(base.textTheme), 0.93),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        color: AppColors.cardWhite,
        elevation: 2,
        shadowColor: AppColors.emeraldDeep.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          side: const BorderSide(color: AppColors.borderLight, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.inputRadius),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.inputRadius),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.inputRadius),
          borderSide:
              const BorderSide(color: AppColors.emeraldDeep, width: 1.5),
        ),
        contentPadding: AppSizes.inputPadding,
        isDense: true,
        labelStyle: const TextStyle(
            fontSize: AppSizes.inputLabelFont,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary),
        floatingLabelStyle: const TextStyle(
            fontSize: AppSizes.inputLabelFont,
            fontWeight: FontWeight.w900,
            color: AppColors.emeraldDeep),
        prefixIconColor: AppColors.emeraldMain,
      ),
      // Dialog & bottom sheet premium senada hijau-emas di semua
      // halaman (perintah Sandi 2026-12-18: tidak ada form polos).
      dialogTheme: DialogTheme(
        backgroundColor: Colors.white.withValues(alpha: 0.96),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.dialogRadius),
          side: const BorderSide(color: AppColors.goldLight, width: 1),
        ),
        titleTextStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary),
        contentTextStyle: const TextStyle(
            fontSize: 12, height: 1.35, color: AppColors.textSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.97),
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSizes.sheetRadius)),
        ),
      ),
      // Tombol Material bawaan ikut ukuran terpusat AppSizes:
      // halaman mana pun yang memakai Elevated/Filled/Outlined/
      // TextButton otomatis ±20% lebih kecil & seragam.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: AppSizes.materialButtonStyle(
          background: AppColors.emeraldDeep,
          foreground: Colors.white,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: AppSizes.materialButtonStyle(
          background: AppColors.emeraldDeep,
          foreground: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: AppSizes.materialButtonStyle(
          foreground: AppColors.emeraldDeep,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: AppSizes.materialButtonStyle(
          foreground: AppColors.emeraldDeep,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.emeraldSoft,
        selectedColor: AppColors.emeraldDeep,
        labelStyle: const TextStyle(
            fontSize: AppSizes.chipFont, fontWeight: FontWeight.w800),
        padding: AppSizes.chipPadding,
        side: const BorderSide(color: AppColors.borderLight),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
      ),
    );
  }

  /// Mode gelap premium hijau-emas (pilihan di Profil > Mode Gelap).
  static ThemeData get darkTheme {
    const bg = Color(0xFF07120E);
    const card = Color(0xFF0E211A);
    const border = Color(0xFF1E3A30);
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF34D399),
        secondary: AppColors.goldMain,
        surface: card,
        onSurface: Color(0xFFE7F2EC),
      ),
      scaffoldBackgroundColor: bg,
    );
    return base.copyWith(
      pageTransitionsTheme: lightTheme.pageTransitionsTheme,
      textTheme: _scaledTextTheme(
          GoogleFonts.plusJakartaSansTextTheme(base.textTheme), 0.93),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0A2A20),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        color: card,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.35),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          side: const BorderSide(color: border, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF122A21),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.inputRadius),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.inputRadius),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.inputRadius),
          borderSide:
              const BorderSide(color: AppColors.goldMain, width: 1.5),
        ),
        contentPadding: AppSizes.inputPadding,
        isDense: true,
      ),
      dialogTheme: DialogTheme(
        backgroundColor: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.dialogRadius),
          side: const BorderSide(color: AppColors.goldDark, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSizes.sheetRadius)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: AppSizes.materialButtonStyle(
          background: const Color(0xFF0B5D47),
          foreground: Colors.white,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: AppSizes.materialButtonStyle(
          background: const Color(0xFF0B5D47),
          foreground: Colors.white,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: AppSizes.materialButtonStyle(
          foreground: const Color(0xFF34D399),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: AppSizes.materialButtonStyle(
          foreground: const Color(0xFF34D399),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      ),
      dividerColor: border,
    );
  }
}

/// Pola kompak bersama semua halaman (permintaan Sandi: tampilan lebih
/// kecil dan rapi, tidak banyak gap/kosong). Font dasar turun ~1pt lewat
/// textTheme 0.93 + ukuran eksplisit halaman, padding kartu 10-13,
/// jarak antarbagian 8-10, ubin layanan ramping. Target sentuh tetap
/// minimal 48dp dan textScaler HP besar tetap dibatasi wajar.
class AppCompact {
  // Nilai lama sekarang satu sumber di AppSizes (app_sizes.dart).
  static const double cardPadding = AppSizes.cardPadding;
  static const double sectionGap = AppSizes.sectionGap;
  static const double tileIcon = AppSizes.tileIcon;
}

/// Pola responsif bersama semua halaman (lihat AGENTS.md).
/// Breakpoint: kecil <360, umum 360-599, besar 600-839, tablet >=840.
class AppResponsive {
  static double widthOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  static bool isCompact(BuildContext context) => widthOf(context) < 360;
  static bool isTablet(BuildContext context) => widthOf(context) >= 840;

  /// Padding tepi halaman menyesuaikan lebar layar.
  static double horizontalPadding(BuildContext context) {
    final w = widthOf(context);
    if (w < 360) return 12;
    if (w < 600) return 14;
    return 20;
  }

  static EdgeInsets pagePadding(
    BuildContext context, {
    double top = 12,
    double bottom = 110,
  }) {
    final h = horizontalPadding(context);
    return EdgeInsets.fromLTRB(h, top, h, bottom);
  }

  /// Skala huruf dibatasi wajar agar huruf besar dari pengaturan HP
  /// tidak merusak tata letak, tapi tetap lebih besar dari normal.
  static TextScaler clampedTextScaler(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final scale = scaler.scale(1).clamp(0.85, 1.15);
    return TextScaler.linear(scale);
  }
}

/// Isi halaman dibatasi lebar maksimum dan di tengah di layar besar/tablet,
/// menyesuaikan penuh di HP kecil.
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = 720,
  });

  @override
  Widget build(BuildContext context) {
    // Align + heightFactor: tidak mengembang penuh seperti Center
    // (penting untuk menu bawah), isi tetap di tengah secara horizontal.
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE2E8F0),
      highlightColor: const Color(0xFFF8FAFC),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// Islamic arch silhouette curve used on the Golden Edition Santri header.
class IslamicHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final baseH = size.height - 4;
    path.lineTo(0, baseH - 12);
    path.quadraticBezierTo(0, baseH, 24, baseH);
    path.lineTo(size.width * 0.36, baseH);
    path.quadraticBezierTo(
        size.width * 0.44, baseH, size.width * 0.50, baseH - 18);
    path.quadraticBezierTo(size.width * 0.56, baseH, size.width * 0.64, baseH);
    path.lineTo(size.width - 24, baseH);
    path.quadraticBezierTo(size.width, baseH, size.width, baseH - 12);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
