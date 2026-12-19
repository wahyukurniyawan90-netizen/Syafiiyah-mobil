import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'premium_motion.dart';

/// Tampilan premium Gen Z (perintah Sandi 2026-12-19): modern,
/// full animasi keren, tetap hijau-emas identitas sekolah.
/// Gradasi berlapis, kartu kaca, ornamen bergerak halus
/// (blob/ring/shimmer/sparkle), masuk bertahap spring, progres
/// animasi. Ringan Android: hanya transform/opacity/gradasi,
/// tanpa blur besar, tanpa paket baru. Hormati kurangi-animasi
/// HP (MediaQuery.disableAnimations): semua gerak berhenti.

/// Masuk bertahap: tiap item telat sedikit dari sebelumnya,
/// naik + membesar spring + memudar.
class GenZEntrance extends StatelessWidget {
  final int index;
  final Widget child;
  const GenZEntrance({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return child;
    final delay = (index.clamp(0, 10)) * 55;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 560 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        final start = delay / (560 + delay);
        final local = ((t - start) / (1 - start)).clamp(0.0, 1.0);
        final spring = Curves.easeOutBack.transform(local);
        return Opacity(
          opacity: local,
          child: Transform.translate(
            offset: Offset(0, 22 * (1 - spring)),
            child: Transform.scale(
              scale: 0.94 + 0.06 * spring,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// Hero gradasi hidup: warna bergeser pelan, blob melayang,
/// ring berputar lambat, shimmer menyapu, sparkle berkelip.
class GenZHero extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badge;
  final List<Widget> chips;
  final List<Color> colors;

  const GenZHero({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badge,
    this.chips = const [],
    this.colors = const [
      AppColors.emeraldDark,
      AppColors.emeraldMain,
      Color(0xFF0F766E),
    ],
  });

  @override
  State<GenZHero> createState() => _GenZHeroState();
}

class _GenZHeroState extends State<GenZHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.stop();
      _c.value = 0.35;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final wave = math.sin(t * math.pi * 2);
        return Container(
          constraints: const BoxConstraints(minHeight: 104),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.colors,
              begin: Alignment(-1 + t * 0.9, -1),
              end: Alignment(1, 1 - t * 0.7),
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
                color: AppColors.goldLight.withValues(alpha: 0.65), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: widget.colors[1].withValues(alpha: 0.45),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(children: [
              // Blob melayang.
              Positioned(
                right: -34 + wave * 10,
                top: -44 + math.cos(t * math.pi * 2) * 8,
                child: _blob(128, AppColors.goldMain, 0.34),
              ),
              Positioned(
                left: -46 - wave * 8,
                bottom: -58,
                child: _blob(118, const Color(0xFF2DD4BF), 0.30),
              ),
              // Ring berputar lambat.
              Positioned(
                right: 16,
                bottom: -30,
                child: Transform.rotate(
                  angle: t * math.pi * 2,
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                        width: 9,
                      ),
                    ),
                  ),
                ),
              ),
              // Sparkle berkelip.
              for (final s in const [
                (0.78, 14.0, 13.0),
                (0.62, 44.0, 9.0),
                (0.90, 58.0, 10.0),
              ])
                Positioned(
                  left: MediaQuery.of(context).size.width * s.$1 * 0.82,
                  top: s.$2 + wave * 3,
                  child: Opacity(
                    opacity: 0.45 + 0.45 * (0.5 + 0.5 * wave),
                    child: Icon(Icons.auto_awesome_rounded,
                        color: AppColors.goldLight, size: s.$3),
                  ),
                ),
              // Shimmer menyapu diagonal.
              Positioned.fill(
                child: FractionallySizedBox(
                  alignment: Alignment(-1.6 + t * 3.2, 0),
                  widthFactor: 0.34,
                  child: Transform.rotate(
                    angle: 0.42,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0.16),
                          Colors.white.withValues(alpha: 0),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _glassIcon(wave),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(widget.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16.5,
                                            fontWeight: FontWeight.w900,
                                            height: 1.2)),
                                    const SizedBox(height: 3),
                                    Text(widget.subtitle,
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11,
                                            height: 1.45)),
                                  ]),
                            ),
                            if (widget.badge != null) ...[
                              const SizedBox(width: 8),
                              Flexible(child: _badge(widget.badge!)),
                            ],
                          ]),
                      if (widget.chips.isNotEmpty) ...[
                        const SizedBox(height: 11),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(children: [
                            for (var i = 0; i < widget.chips.length; i++) ...[
                              widget.chips[i],
                              if (i < widget.chips.length - 1)
                                const SizedBox(width: 7),
                            ],
                          ]),
                        ),
                      ],
                    ]),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _blob(double size, Color color, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: 0),
        ]),
      ),
    );
  }

  Widget _glassIcon(double wave) {
    return Transform.translate(
      offset: Offset(0, wave * 2.5),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            Colors.white.withValues(alpha: 0.30),
            Colors.white.withValues(alpha: 0.10),
          ]),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppColors.goldLight, width: 1.3),
          boxShadow: [
            BoxShadow(
              color: AppColors.goldMain.withValues(alpha: 0.45),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Icon(widget.icon, color: AppColors.goldLight, size: 27),
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.goldLight, AppColors.goldMain]),
        borderRadius: BorderRadius.circular(99),
        boxShadow: [
          BoxShadow(
            color: AppColors.goldMain.withValues(alpha: 0.55),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w900,
              color: AppColors.emeraldDark)),
    );
  }
}

/// Chip kaca di atas hero.
class GenZGlassChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const GenZGlassChip({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 30),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.38)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: AppColors.goldLight, size: 14),
        const SizedBox(width: 5),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w900)),
      ]),
    );
  }
}

/// Kartu kaca terang: gradasi tipis + tepi emas halus + bayangan
/// berwarna lembut.
class GenZCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color accent;
  const GenZCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.accent = AppColors.emeraldMain,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.96),
            accent.withValues(alpha: 0.07),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.20)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.13),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Ubin modul Gen Z: ikon gradasi warna-warni bercahaya, ubin
/// gradasi tipis, ditekan mengecil spring.
class GenZModuleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String desc;
  final List<Color> colors;
  final VoidCallback onTap;
  final int index;

  const GenZModuleTile({
    super.key,
    required this.icon,
    required this.label,
    required this.desc,
    required this.colors,
    required this.onTap,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GenZEntrance(
      index: index,
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              constraints: const BoxConstraints(minHeight: 98),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white,
                    colors.last.withValues(alpha: 0.14),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.first.withValues(alpha: 0.26)),
                boxShadow: [
                  BoxShadow(
                    color: colors.first.withValues(alpha: 0.18),
                    blurRadius: 13,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: colors,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: colors.first.withValues(alpha: 0.50),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(icon, color: Colors.white, size: 20),
                    ),
                    const SizedBox(height: 7),
                    Text(label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                            height: 1.25)),
                    const SizedBox(height: 2),
                    Text(desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.textSecondary,
                            height: 1.3)),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Progres animasi gradasi emerald -> emas -> teal bercahaya.
class GenZProgress extends StatelessWidget {
  final double percent; // 0-100
  const GenZProgress({super.key, required this.percent});

  @override
  Widget build(BuildContext context) {
    final target = (percent / 100).clamp(0.0, 1.0);
    final reduced = AppMotion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: reduced ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        return Container(
          height: 9,
          decoration: BoxDecoration(
            color: AppColors.emeraldSoft,
            borderRadius: BorderRadius.circular(99),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: t == 0 ? 0.001 : t,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [
                  AppColors.emeraldMain,
                  AppColors.emeraldLight,
                  AppColors.goldMain,
                ]),
                borderRadius: BorderRadius.circular(99),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.emeraldLight.withValues(alpha: 0.55),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Titik LIVE berdenyut.
class GenZPulseDot extends StatefulWidget {
  final Color color;
  const GenZPulseDot({super.key, this.color = AppColors.emeraldLight});

  @override
  State<GenZPulseDot> createState() => _GenZPulseDotState();
}

class _GenZPulseDotState extends State<GenZPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.25 + t * 0.5),
                blurRadius: 4 + t * 7,
                spreadRadius: t * 2.5,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Judul bagian dengan ikon gradasi.
class GenZSectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  const GenZSectionTitle({super.key, required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldMain.withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 16),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary)),
      ),
    ]);
  }
}
