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

  static const Color surfaceBg = Color(0xFFEFF6F1);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color borderLight = Color(0xFFE2E8F0);

  // Mode gelap (tes Vivo 2026-12-25: kartu tetap putih, judul pucat).
  // Halaman JANGAN menulis Colors.white/textPrimary untuk kartu:
  // pakai context.premium (di bawah) atau PremiumCard.
  static const Color darkBg = Color(0xFF07120E);
  static const Color darkCard = Color(0xFF10261D);
  static const Color darkCardAlt = Color(0xFF163127);
  static const Color darkBorder = Color(0xFF2A4A3C);
  static const Color darkText = Color(0xFFF2F8F4);
  static const Color darkMuted = Color(0xFFBFD8CC);
}

/// Palet permukaan adaptif terang/gelap, satu sumber untuk semua
/// halaman: `final pal = context.premium;` lalu pal.surface,
/// pal.onSurface, pal.muted, pal.border, pal.chipBg/chipFg.
class AppPalette {
  final bool dark;
  final Color surface, surfaceAlt, onSurface, muted, border;
  final Color chipBg, chipFg, chipSelectedBg, chipSelectedFg;
  final Color softGreen, softGold, iconBox, iconFg;
  const AppPalette._(this.dark, this.surface, this.surfaceAlt,
      this.onSurface, this.muted, this.border, this.chipBg, this.chipFg,
      this.chipSelectedBg, this.chipSelectedFg, this.softGreen,
      this.softGold, this.iconBox, this.iconFg);
  static const light = AppPalette._(
      false, Colors.white, Color(0xFFF7FBF8), AppColors.textPrimary,
      Color(0xFF3F5468), Color(0xFFD8E4DC), Color(0xFFDFF0E7),
      AppColors.emeraldDark, AppColors.emeraldDeep, Colors.white,
      AppColors.emeraldSoft, AppColors.goldSoft, AppColors.emeraldSoft,
      AppColors.emeraldDeep);
  static const darkPal = AppPalette._(
      true, AppColors.darkCard, AppColors.darkCardAlt, AppColors.darkText,
      AppColors.darkMuted, AppColors.darkBorder, Color(0xFF1B3D2F),
      Color(0xFFEAF6EF), AppColors.goldMain, AppColors.emeraldDark,
      Color(0xFF173A2C), Color(0xFF3A2E12), Color(0xFF1B3D2F),
      Color(0xFF7EE2B8));
  /// Gradasi kartu premium (bukan putih polos): putih kehijauan ->
  /// krem emas tipis di terang; hijau gelap berlapis di gelap.
  LinearGradient get cardGradient => LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: dark
            ? const [Color(0xFF143126), AppColors.darkCard]
            : const [Colors.white, Color(0xFFF0FAF4), Color(0xFFFFF7E0)],
      );
  BoxDecoration cardDecoration({double radius = AppSizes.premiumCardRadius}) =>
      BoxDecoration(
        gradient: cardGradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
            color: dark
                ? AppColors.darkBorder.withValues(alpha: 0.75)
                : const Color(0xFFD9EBDF),
            width: 0.8),
        boxShadow: [
          BoxShadow(
              color: AppColors.emeraldDeep.withValues(alpha: dark ? 0.32 : 0.07),
              blurRadius: 22, spreadRadius: -4, offset: const Offset(0, 8)),
          BoxShadow(
              color: AppColors.goldMain.withValues(alpha: dark ? 0.08 : 0.05),
              blurRadius: 16, spreadRadius: -6, offset: const Offset(0, 4)),
        ],
      );
}

extension AppPaletteX on BuildContext {
  AppPalette get premium =>
      Theme.of(this).brightness == Brightness.dark
          ? AppPalette.darkPal
          : AppPalette.light;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  bool get isLandscape {
    final s = MediaQuery.sizeOf(this);
    return s.width > s.height && s.height < AppSizes.landscapeMaxHeight;
  }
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

TextTheme _coloredTextTheme(TextTheme t, Color main, Color muted) {
  TextStyle? c(TextStyle? s, Color col) => s?.copyWith(color: col);
  return t.copyWith(
    displayLarge: c(t.displayLarge, main),
    displayMedium: c(t.displayMedium, main),
    displaySmall: c(t.displaySmall, main),
    headlineLarge: c(t.headlineLarge, main),
    headlineMedium: c(t.headlineMedium, main),
    headlineSmall: c(t.headlineSmall, main),
    titleLarge: c(t.titleLarge, main),
    titleMedium: c(t.titleMedium, main),
    titleSmall: c(t.titleSmall, main),
    bodyLarge: c(t.bodyLarge, main),
    bodyMedium: c(t.bodyMedium, main),
    bodySmall: c(t.bodySmall, muted),
    labelLarge: c(t.labelLarge, main),
    labelMedium: c(t.labelMedium, main),
    labelSmall: c(t.labelSmall, muted),
  );
}

ChipThemeData _chipTheme(AppPalette pal) => ChipThemeData(
      backgroundColor: pal.chipBg,
      selectedColor: pal.chipSelectedBg,
      disabledColor: pal.surfaceAlt,
      checkmarkColor: pal.chipSelectedFg,
      labelStyle: TextStyle(
          fontSize: AppSizes.chipFont,
          fontWeight: FontWeight.w800,
          color: pal.chipFg),
      secondaryLabelStyle: TextStyle(
          fontSize: AppSizes.chipFont,
          fontWeight: FontWeight.w900,
          color: pal.chipSelectedFg),
      padding: AppSizes.chipPadding,
      side: BorderSide(
          color: pal.dark ? AppColors.goldDark : AppColors.emeraldMain
              .withValues(alpha: 0.45)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
    );

SwitchThemeData _switchTheme(AppPalette pal) => SwitchThemeData(
      thumbColor: MaterialStateProperty<Color>.resolveWith((s) =>
          s.contains(MaterialState.selected)
              ? Colors.white
              : (pal.dark ? AppColors.darkMuted : Colors.white)),
      trackColor: MaterialStateProperty<Color>.resolveWith((s) =>
          s.contains(MaterialState.selected)
              ? AppColors.emeraldMain
              : (pal.dark ? const Color(0xFF33503F) : const Color(0xFFCBD5E1))),
      trackOutlineColor: MaterialStateProperty.all(
          pal.dark ? AppColors.goldDark : AppColors.borderLight),
    );

/// SnackBar premium tenang terang+gelap (tes Vivo: mode terang
/// masih balok hitam bawaan). Hijau tua lembut, teks putih
/// terbaca, aksi emas, floating sudut luwes AppSizes.
SnackBarThemeData _snackBarTheme(AppPalette pal) => SnackBarThemeData(
      backgroundColor:
          pal.dark ? const Color(0xFF1B3D2F) : const Color(0xFF0A4A38),
      contentTextStyle: const TextStyle(
          fontSize: AppSizes.snackFont,
          height: 1.3,
          fontWeight: FontWeight.w700,
          color: Colors.white),
      actionTextColor: AppColors.goldLight,
      disabledActionTextColor: Colors.white54,
      closeIconColor: Colors.white70,
      elevation: 6,
      behavior: SnackBarBehavior.floating,
      insetPadding: AppSizes.snackMargin,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.snackRadius),
        side: BorderSide(
            color: pal.dark ? AppColors.goldDark : AppColors.goldLight,
            width: 0.9),
      ),
    );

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
      textTheme: _coloredTextTheme(
          _scaledTextTheme(
              GoogleFonts.plusJakartaSansTextTheme(base.textTheme), 0.93),
          AppColors.textPrimary, const Color(0xFF3F5468)),
      iconTheme: const IconThemeData(color: AppColors.emeraldDeep),
      dividerColor: const Color(0xFFD8E4DC),
      switchTheme: _switchTheme(AppPalette.light),
      popupMenuTheme: PopupMenuThemeData(
        color: Colors.white,
        textStyle: const TextStyle(
            fontSize: 12.5, color: AppColors.textPrimary,
            fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.goldLight)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        color: const Color(0xFFF3FAF5),
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: AppColors.emeraldDeep.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.cardRadius),
          side: const BorderSide(color: AppColors.borderLight, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF0F7F2),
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
        backgroundColor: const Color(0xFFF7FCF8),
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
        backgroundColor: const Color(0xFFF7FCF8),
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
        iconColor: AppColors.emeraldDeep,
        textColor: AppColors.textPrimary,
        titleTextStyle: TextStyle(
            fontSize: 12.6, fontWeight: FontWeight.w800,
            color: AppColors.textPrimary),
        subtitleTextStyle: TextStyle(
            fontSize: 10.5, color: Color(0xFF3F5468)),
      ),
      // Chip saringan terbaca (tes Vivo: pucat tak terbaca):
      // belum terpilih hijau muda + teks hijau tua pekat,
      // terpilih hijau tua + teks putih + centang emas.
      chipTheme: _chipTheme(AppPalette.light),
      snackBarTheme: _snackBarTheme(AppPalette.light),
    );
  }

  /// Mode gelap premium hijau-emas (pilihan di Profil > Mode Gelap).
  static ThemeData get darkTheme {
    const bg = AppColors.darkBg;
    const card = AppColors.darkCard;
    const border = AppColors.darkBorder;
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF34D399),
        onPrimary: Color(0xFF04241A),
        secondary: AppColors.goldMain,
        onSecondary: AppColors.emeraldDark,
        surface: card,
        onSurface: AppColors.darkText,
        error: Color(0xFFFCA5A5),
        onError: Color(0xFF450A0A),
      ),
      scaffoldBackgroundColor: bg,
    );
    return base.copyWith(
      pageTransitionsTheme: lightTheme.pageTransitionsTheme,
      textTheme: _coloredTextTheme(
          _scaledTextTheme(
              GoogleFonts.plusJakartaSansTextTheme(base.textTheme), 0.93),
          AppColors.darkText, AppColors.darkMuted),
      iconTheme: const IconThemeData(color: Color(0xFF7EE2B8)),
      switchTheme: _switchTheme(AppPalette.darkPal),
      chipTheme: _chipTheme(AppPalette.darkPal),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.darkCardAlt,
        textStyle: const TextStyle(
            fontSize: 12.5, color: AppColors.darkText,
            fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.goldDark)),
      ),
      snackBarTheme: _snackBarTheme(AppPalette.darkPal),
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
        labelStyle: const TextStyle(
            fontSize: AppSizes.inputLabelFont,
            fontWeight: FontWeight.w700, color: AppColors.darkMuted),
        floatingLabelStyle: const TextStyle(
            fontSize: AppSizes.inputLabelFont,
            fontWeight: FontWeight.w900, color: AppColors.goldLight),
        hintStyle: const TextStyle(color: Color(0xFF8FB3A2), fontSize: 12),
        prefixIconColor: Color(0xFF7EE2B8),
        suffixIconColor: AppColors.darkMuted,
      ),
      dialogTheme: DialogTheme(
        backgroundColor: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.dialogRadius),
          side: const BorderSide(color: AppColors.goldDark, width: 1),
        ),
        titleTextStyle: const TextStyle(
            fontSize: 14.5, fontWeight: FontWeight.w900,
            color: AppColors.darkText),
        contentTextStyle: const TextStyle(
            fontSize: 12, height: 1.35, color: AppColors.darkMuted),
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
        iconColor: Color(0xFF7EE2B8),
        textColor: AppColors.darkText,
        titleTextStyle: TextStyle(
            fontSize: 12.6, fontWeight: FontWeight.w800,
            color: AppColors.darkText),
        subtitleTextStyle: TextStyle(
            fontSize: 10.5, color: AppColors.darkMuted),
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

  static bool isLandscape(BuildContext context) => context.isLandscape;

  /// Ruang bawah bawaan = tinggi menu bawah + 20 (potret), agar
  /// baris terakhir tidak tertutup menu bawah (sakelar Mode Gelap
  /// Profil, tes Vivo). Landscape menu bawah tidak menimpa isi,
  /// cukup 24. Pemanggil boleh menimpa [bottom] secara sadar.
  static EdgeInsets pagePadding(
    BuildContext context, {
    double top = 12,
    double? bottom,
  }) {
    final h = horizontalPadding(context);
    return EdgeInsets.fromLTRB(
        h, top, h,
        bottom ??
            (isLandscape(context) ? 24 : AppSizes.bottomNavClearance));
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: dark ? const Color(0xFF1B3D2F) : const Color(0xFFE2E8F0),
      highlightColor: dark ? const Color(0xFF2A4A3C) : const Color(0xFFF8FAFC),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: dark ? AppColors.darkCard : Colors.white,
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
