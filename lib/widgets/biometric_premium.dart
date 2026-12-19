import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'premium_motion.dart';

/// Orb biometrik premium hidup (Sandi 2026-12-20: halaman login
/// sidik jari bagus tapi kurang keren). Cincin denyut menyebar,
/// busur emas berputar mengelilingi, garis pindai naik-turun di
/// dalam lingkaran, titik emas mengorbit, inti gradasi hijau-emas
/// bernapas. Ringan: transform/opacity/painter saja, tanpa paket
/// baru. Hormati kurangi-animasi HP: berhenti di posisi bagus.
class BiometricOrb extends StatefulWidget {
  final IconData icon;
  final bool busy;
  final double size;
  final VoidCallback? onTap;

  const BiometricOrb({
    super.key,
    required this.icon,
    this.busy = false,
    this.size = 132,
    this.onTap,
  });

  @override
  State<BiometricOrb> createState() => _BiometricOrbState();
}

class _BiometricOrbState extends State<BiometricOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.stop();
      _c.value = 0.3;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final orb = AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final breath = 1 + 0.025 * math.sin(t * math.pi * 2);
        return SizedBox(
          width: s,
          height: s,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Cincin denyut menyebar keluar lalu memudar (2 gelombang).
              for (var i = 0; i < 2; i++)
                Builder(builder: (_) {
                  final p = (t + i * 0.5) % 1.0;
                  final d = s * (0.62 + 0.36 * p);
                  return Container(
                    width: d,
                    height: d,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.goldMain
                            .withValues(alpha: 0.45 * (1 - p)),
                        width: 1.6,
                      ),
                    ),
                  );
                }),
              // Busur emas + titik orbit berputar.
              Transform.rotate(
                angle: t * math.pi * 2,
                child: CustomPaint(
                  size: Size(s * 0.94, s * 0.94),
                  painter: const _OrbArcPainter(),
                ),
              ),
              Transform.rotate(
                angle: -t * math.pi * 2 * 0.6,
                child: CustomPaint(
                  size: Size(s * 0.80, s * 0.80),
                  painter: const _OrbArcPainter(reverse: true),
                ),
              ),
              // Inti orb bernapas.
              Transform.scale(
                scale: breath,
                child: Container(
                  width: s * 0.62,
                  height: s * 0.62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0F766E),
                        AppColors.emeraldDeep,
                        Color(0xFF03291F),
                      ],
                    ),
                    border: Border.all(color: AppColors.goldLight, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.goldMain.withValues(alpha: 0.45),
                        blurRadius: 26,
                        spreadRadius: 1,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Kilau kaca di atas.
                        Positioned(
                          top: s * 0.05,
                          left: s * 0.10,
                          child: Container(
                            width: s * 0.30,
                            height: s * 0.16,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(s),
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                          ),
                        ),
                        if (widget.busy)
                          SizedBox(
                            width: s * 0.30,
                            height: s * 0.30,
                            child: const CircularProgressIndicator(
                              strokeWidth: 3,
                              color: AppColors.goldLight,
                            ),
                          )
                        else
                          ShaderMask(
                            shaderCallback: (b) => const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [AppColors.goldLight, AppColors.goldMain],
                            ).createShader(b),
                            child: Icon(widget.icon,
                                size: s * 0.34, color: Colors.white),
                          ),
                        // Garis pindai emas naik-turun.
                        Positioned(
                          left: s * 0.10,
                          right: s * 0.10,
                          top: s *
                              0.62 *
                              (0.16 +
                                  0.68 *
                                      (0.5 +
                                          0.5 *
                                              math.sin(t * math.pi * 2 -
                                                  math.pi / 2))),
                          child: Container(
                            height: 2.2,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              gradient: LinearGradient(colors: [
                                AppColors.goldLight.withValues(alpha: 0),
                                AppColors.goldLight.withValues(alpha: 0.95),
                                AppColors.goldLight.withValues(alpha: 0),
                              ]),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppColors.goldMain.withValues(alpha: 0.8),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (widget.onTap == null) return orb;
    return PressableScale(
      pressedScale: 0.94,
      child: InkWell(
        onTap: widget.onTap,
        customBorder: const CircleBorder(),
        child: orb,
      ),
    );
  }
}

class _OrbArcPainter extends CustomPainter {
  final bool reverse;
  const _OrbArcPainter({this.reverse = false});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = reverse ? 1.6 : 2.4
      ..color = (reverse ? const Color(0xFF2DD4BF) : AppColors.goldMain)
          .withValues(alpha: reverse ? 0.55 : 0.9);
    // Tiga busur terpisah.
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(rect.deflate(2), i * math.pi * 2 / 3,
          math.pi * (reverse ? 0.34 : 0.42), false, paint);
    }
    // Titik emas di ujung busur pertama.
    final c = rect.center;
    final r = size.width / 2 - 2;
    canvas.drawCircle(
      Offset(c.dx + r, c.dy),
      reverse ? 2.4 : 3.4,
      Paint()..color = AppColors.goldLight,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbArcPainter oldDelegate) =>
      oldDelegate.reverse != reverse;
}

/// Tombol biometrik gradasi emas shimmer menyapu, label utuh.
class BiometricGoldButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  const BiometricGoldButton({
    super.key,
    required this.icon,
    required this.label,
    this.busy = false,
    this.onPressed,
  });

  @override
  State<BiometricGoldButton> createState() => _BiometricGoldButtonState();
}

class _BiometricGoldButtonState extends State<BiometricGoldButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.stop();
      _c.value = 0.25;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment(-1 + t * 2, -0.4),
                end: Alignment(1 + t * 2, 0.4),
                colors: const [
                  AppColors.goldDark,
                  AppColors.goldMain,
                  AppColors.goldLight,
                  AppColors.goldMain,
                  AppColors.goldDark,
                ],
                stops: const [0, 0.35, 0.5, 0.65, 1],
              ),
              border: Border.all(color: AppColors.goldLight, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.goldMain.withValues(alpha: 0.5),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: AppColors.emeraldDark,
                minimumSize: const Size(0, 54),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
              ),
              onPressed: widget.onPressed,
              icon: widget.busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.2, color: AppColors.emeraldDark))
                  : Icon(widget.icon, size: 24),
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.label,
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
