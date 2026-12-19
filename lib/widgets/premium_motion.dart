import 'dart:ui';

import 'package:flutter/material.dart';

/// Gerak premium ala iOS terbaru (perintah Sandi 2026-12-18):
/// halus, cair, membesar lembut, ditekan mengecil lalu kembali.
/// Ringan: hanya transform/opacity + blur kecil pada permukaan
/// kaca (menu bawah/dialog), tanpa paket baru. Hormati
/// "kurangi animasi" HP (MediaQuery.disableAnimations).
class AppMotion {
  // Kecepatan (Sandi 2026-12-20: aplikasi lambat/delay pindah
  // menu): transisi dipersingkat, kesan cair tetap.
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration page = Duration(milliseconds: 260);
  static const Curve spring = Curves.easeOutBack;
  static const Curve smooth = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.of(context).disableAnimations;

  static Duration duration(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}

/// Transisi halaman: geser halus + memudar + membesar sangat
/// lembut dari 98,5% (kesan spring iOS), kembali sebaliknya.
class PremiumPageTransitionsBuilder extends PageTransitionsBuilder {
  const PremiumPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final secondary = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 1).animate(curved),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.055, 0.012),
          end: Offset.zero,
        ).animate(curved),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: const Offset(-0.035, 0),
            ).animate(secondary),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Ditekan mengecil lembut lalu kembali membesar (spring).
/// Memakai Listener agar tidak merebut ketukan tombol di dalamnya.
class PressableScale extends StatefulWidget {
  final Widget child;
  final double pressedScale;

  const PressableScale({
    super.key,
    required this.child,
    this.pressedScale = 0.955,
  });

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: (_pressed && !reduced) ? widget.pressedScale : 1,
        duration: reduced ? Duration.zero : AppMotion.fast,
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Muncul membesar lembut + memudar (dialog/sheet/kartu).
class MotionEntrance extends StatelessWidget {
  final Widget child;
  final double fromScale;
  final Offset fromOffset;

  const MotionEntrance({
    super.key,
    required this.child,
    this.fromScale = 0.92,
    this.fromOffset = const Offset(0, 14),
  });

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.normal,
      curve: Curves.easeOutBack,
      builder: (context, t, child) {
        final clamped = t.clamp(0.0, 1.0);
        return Opacity(
          opacity: clamped,
          child: Transform.translate(
            offset: Offset(
              fromOffset.dx * (1 - t),
              fromOffset.dy * (1 - t),
            ),
            child: Transform.scale(
              scale: fromScale + (1 - fromScale) * t,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Permukaan kaca: blur ringan + putih tembus + tepi halus.
/// Blur dibatasi kecil agar Android kelas bawah tetap ringan.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final Color? tint;
  final double blur;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(28)),
    this.tint,
    this.blur = 8,
  });

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: reduced ? 0 : blur,
          sigmaY: reduced ? 0 : blur,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tint ?? Colors.white.withValues(alpha: 0.82),
            borderRadius: borderRadius,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.65),
              width: 0.8,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
