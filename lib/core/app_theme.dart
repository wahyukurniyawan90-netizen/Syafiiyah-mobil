import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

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
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardTheme(
        color: AppColors.cardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderLight, width: 0.8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.emeraldDeep, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
    final baseH = size.height - 22;
    path.lineTo(0, baseH - 12);
    path.quadraticBezierTo(0, baseH, 24, baseH);
    path.lineTo(size.width * 0.36, baseH);
    path.quadraticBezierTo(size.width * 0.44, baseH, size.width * 0.50, baseH - 18);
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
