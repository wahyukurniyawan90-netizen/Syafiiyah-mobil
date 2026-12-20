import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'premium_motion.dart';

/// Maskot Syafiiyah final pilihan Sandi (2026-12-20): burung hantu
/// berpeci hitam bersabit + syal hijau-emas berkibar (pilihan B dari
/// tiga pilihan religi modern; A santri kecil & C robot santri tidak
/// dipakai). Digambar vektor CustomPainter, tanpa gambar/video berat.
/// Animasi satu controller ringan: melambai, berkedip, syal berkibar.
/// Berhenti sendiri saat tidak tampil (TickerMode), diam bila HP
/// kurangi-animasi, dan berhenti sesudah ±5 detik.
class SyafiiyahMascot extends StatefulWidget {
  final double size;
  final bool purple;
  final bool waving;

  /// Animasi hanya sebentar saat muncul (tour), lalu diam.
  /// Checklist Beranda memakai animate:false agar tidak ada
  /// animasi jalan terus di halaman utama (anti lambat).
  final bool animate;
  const SyafiiyahMascot({
    super.key,
    this.size = 72,
    this.purple = false,
    this.waving = true,
    this.animate = true,
  });

  @override
  State<SyafiiyahMascot> createState() => _SyafiiyahMascotState();
}

class _SyafiiyahMascotState extends State<SyafiiyahMascot>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;
  Timer? _stopTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || AppMotion.reduced(context)) {
      _c?.stop();
      return;
    }
    _c ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (!_c!.isAnimating) {
      _c!.repeat(reverse: true);
      _stopTimer?.cancel();
      _stopTimer = Timer(const Duration(seconds: 5), () => _c?.stop());
    }
  }

  @override
  void dispose() {
    _stopTimer?.cancel();
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mascot = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c ?? const AlwaysStoppedAnimation(0.5),
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: _MascotPainter(
            t: _c?.value ?? 0.5,
            purple: widget.purple,
            waving: widget.waving,
          ),
        ),
      ),
    );
    return Semantics(
      image: true,
      label: 'Maskot Syafiiyah hantu berpeci memandu',
      child: SizedBox.square(dimension: widget.size, child: mascot),
    );
  }
}

class _MascotPainter extends CustomPainter {
  final double t; // 0..1 bolak-balik
  final bool purple;
  final bool waving;
  const _MascotPainter(
      {required this.t, required this.purple, required this.waving});

  static const _ink = Color(0xFF12312A);
  static const _peci = Color(0xFF17211E);
  static const _cream = Color(0xFFFFF7E0);

  Color get _main => purple ? const Color(0xFF7C3AED) : AppColors.emeraldMain;
  Color get _deep => purple ? const Color(0xFF4C1D95) : AppColors.emeraldDeep;
  Color get _light => purple ? const Color(0xFFA78BFA) : AppColors.emeraldLight;
  Color get _accent => purple ? const Color(0xFFEC4899) : AppColors.goldMain;

  Paint _grad(Color a, Color b, Rect r) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [a, b],
    ).createShader(r);

  double get _blink => t > 0.92 ? 0.12 : 1.0;
  double get _wave => math.sin(t * math.pi * 2);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    canvas.drawOval(
      const Rect.fromLTWH(24, 92, 52, 6),
      Paint()..color = _deep.withValues(alpha: 0.16),
    );
    canvas.translate(0, -math.sin(t * math.pi) * 1.8);
    _paintOwl(canvas);
    _sparkle(canvas, const Offset(88, 16), 5);
    _sparkle(canvas, const Offset(11, 30), 3.6);
  }

  void _sparkle(Canvas c, Offset o, double r) {
    final a = (0.5 + 0.5 * math.sin(t * math.pi * 2)).clamp(0.2, 1.0);
    c.save();
    c.translate(o.dx, o.dy);
    c.drawPath(
      Path()
        ..moveTo(0, -r)
        ..quadraticBezierTo(r * 0.25, -r * 0.25, r, 0)
        ..quadraticBezierTo(r * 0.25, r * 0.25, 0, r)
        ..quadraticBezierTo(-r * 0.25, r * 0.25, -r, 0)
        ..quadraticBezierTo(-r * 0.25, -r * 0.25, 0, -r)
        ..close(),
      Paint()..color = _accent.withValues(alpha: a),
    );
    c.restore();
  }

  void _crescent(Canvas c, Offset o, double r, Color color) {
    final q = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: o, radius: r))
      ..addOval(Rect.fromCircle(
          center: o + Offset(r * 0.48, -r * 0.22), radius: r * 0.84));
    c.drawPath(q, Paint()..color = color);
  }

  void _eyes(Canvas c, double y, double dx,
      {double w = 8.5, double h = 11, Color color = _ink}) {
    for (final cx in [50 - dx, 50 + dx]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(cx, y), width: w, height: h * _blink),
        Paint()..color = color,
      );
      if (_blink > 0.5) {
        c.drawCircle(Offset(cx - w * 0.18, y - h * 0.22), w * 0.20,
            Paint()..color = Colors.white);
        c.drawCircle(Offset(cx + w * 0.20, y + h * 0.18), w * 0.11,
            Paint()..color = Colors.white.withValues(alpha: 0.9));
      }
    }
  }

  void _blush(Canvas c, double y, double dx) {
    final p = Paint()..color = const Color(0xFFF9A8D4).withValues(alpha: 0.75);
    c.drawOval(
        Rect.fromCenter(center: Offset(50 - dx, y), width: 10, height: 6), p);
    c.drawOval(
        Rect.fromCenter(center: Offset(50 + dx, y), width: 10, height: 6), p);
  }

  /// Peci hitam miring sedikit + pita emas + sabit.
  void _peciHat(Canvas c, double cx, double cy, double w) {
    c.save();
    c.translate(cx, cy);
    c.rotate(-0.07 + _wave * 0.02);
    final h = w * 0.42;
    final body = Path()
      ..moveTo(-w / 2, h * 0.55)
      ..quadraticBezierTo(-w / 2, -h * 0.55, -w * 0.34, -h * 0.62)
      ..lineTo(w * 0.34, -h * 0.62)
      ..quadraticBezierTo(w / 2, -h * 0.55, w / 2, h * 0.55)
      ..quadraticBezierTo(0, h * 0.85, -w / 2, h * 0.55)
      ..close();
    c.drawPath(
        body,
        _grad(const Color(0xFF2B3A35), _peci,
            Rect.fromLTWH(-w / 2, -h, w, h * 2)));
    // Pita emas bawah peci.
    c.save();
    c.clipPath(body);
    c.drawRect(
        Rect.fromLTWH(-w / 2, h * 0.28, w, h * 0.30), Paint()..color = _accent);
    c.restore();
    _crescent(c, Offset(0, -h * 0.12), w * 0.11, AppColors.goldLight);
    c.restore();
  }

  // Burung hantu berpeci + syal (pilihan B Sandi, final).
  void _paintOwl(Canvas c) {
    final foot = Paint()..color = _accent;
    c.drawOval(const Rect.fromLTWH(31, 89, 16, 7), foot);
    c.drawOval(const Rect.fromLTWH(54, 89, 16, 7), foot);
    // Sayap kiri diam, kanan melambai.
    final wing = _grad(_light, _deep, const Rect.fromLTWH(10, 40, 80, 55));
    c.save();
    c.translate(19, 60);
    c.rotate(0.45);
    c.drawOval(const Rect.fromLTWH(-8, -4, 16, 32), wing);
    c.restore();
    c.save();
    c.translate(81, 54);
    c.rotate(waving ? -0.95 + _wave * 0.4 : 0.45);
    c.drawOval(const Rect.fromLTWH(-8, -28, 16, 32), wing);
    c.restore();
    // Badan.
    c.drawOval(const Rect.fromLTWH(17, 22, 66, 72),
        _grad(_light, _deep, const Rect.fromLTWH(17, 22, 66, 72)));
    // Perut krem + garis kitab.
    c.drawOval(const Rect.fromLTWH(33, 60, 34, 28), Paint()..color = _cream);
    final line = Paint()
      ..color = _accent.withValues(alpha: 0.8)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(41, 70), const Offset(59, 70), line);
    c.drawLine(const Offset(43, 76), const Offset(57, 76), line);
    _crescent(c, const Offset(50, 64), 3.2, _accent);
    // Wajah hati krem.
    final face = Path()
      ..moveTo(50, 63)
      ..cubicTo(27, 52, 26, 29, 39, 27)
      ..cubicTo(46, 26, 50, 31, 50, 35)
      ..cubicTo(50, 31, 54, 26, 61, 27)
      ..cubicTo(74, 29, 73, 52, 50, 63)
      ..close();
    c.drawPath(face, Paint()..color = Colors.white);
    _eyes(c, 42, 9.5, w: 12, h: 14.5);
    final beak = Path()
      ..moveTo(44.5, 50)
      ..lineTo(55.5, 50)
      ..lineTo(50, 57.5)
      ..close();
    c.drawPath(beak, Paint()..color = _accent);
    _blush(c, 50, 17);
    // Syal hijau-emas melingkar + ekor berkibar.
    c.save();
    c.translate(72, 66);
    c.rotate(0.25 + _wave * 0.12);
    final tail = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5, 0, 11, 24), const Radius.circular(5));
    c.drawRRect(tail, Paint()..color = _main);
    c.save();
    c.clipRRect(tail);
    c.drawRect(const Rect.fromLTWH(-5, 6, 11, 3.4), Paint()..color = _accent);
    c.drawRect(const Rect.fromLTWH(-5, 13, 11, 3.4), Paint()..color = _accent);
    c.restore();
    final fringe = Paint()
      ..color = AppColors.goldLight
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (final x in [-3.0, 0.0, 3.0]) {
      c.drawLine(Offset(x, 24), Offset(x, 28.5), fringe);
    }
    c.restore();
    final scarf = Path()
      ..moveTo(28, 58)
      ..quadraticBezierTo(50, 70, 72, 58)
      ..lineTo(72, 66)
      ..quadraticBezierTo(50, 78, 28, 66)
      ..close();
    c.drawPath(
        scarf, _grad(_light, _main, const Rect.fromLTWH(28, 56, 44, 22)));
    c.save();
    c.clipPath(scarf);
    final stripe = Paint()
      ..color = _accent.withValues(alpha: 0.85)
      ..strokeWidth = 2.6;
    for (var x = 32.0; x < 72; x += 9) {
      c.drawLine(Offset(x, 55), Offset(x - 4, 78), stripe);
    }
    c.restore();
    _peciHat(c, 50, 20, 40);
  }

  @override
  bool shouldRepaint(covariant _MascotPainter old) =>
      old.t != t || old.purple != purple || old.waving != waving;
}
