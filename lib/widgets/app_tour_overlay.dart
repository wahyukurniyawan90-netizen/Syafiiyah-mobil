import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/app_tour.dart';
import 'mascot_guide.dart';
import 'premium_motion.dart';

/// Tour singkat di atas menu asli: layar digelapkan, menu yang
/// dijelaskan disorot (lubang terang + bingkai emas), kartu premium
/// hijau-emas (OSIS ungu) di atasnya. Tab asli ikut berpindah lewat
/// [onTarget] agar yang dilihat memang halaman menu itu.
class AppTourOverlay extends StatefulWidget {
  final List<TourStep> steps;
  final String roleLabel;
  final ValueChanged<TourTarget> onTarget;
  final VoidCallback onDone;
  final VoidCallback onSkip;
  final Future<void> Function() onSetupNotifications;
  final Future<void> Function() onSetupBiometric;
  final Future<void> Function() onSetupPassword;

  const AppTourOverlay({
    super.key,
    required this.steps,
    required this.roleLabel,
    required this.onTarget,
    required this.onDone,
    required this.onSkip,
    required this.onSetupNotifications,
    required this.onSetupBiometric,
    required this.onSetupPassword,
  });

  @override
  State<AppTourOverlay> createState() => _AppTourOverlayState();
}

class _AppTourOverlayState extends State<AppTourOverlay> {
  int _i = 0;
  bool _busy = false;

  TourStep get _step => widget.steps[_i];
  bool get _last => _i == widget.steps.length - 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onTarget(_step.target);
    });
  }

  void _go(int next) {
    setState(() => _i = next);
    widget.onTarget(widget.steps[next].target);
  }

  Future<void> _setup(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Kotak sorot menu bawah asli (pilihan C: 4 tab + tombol tengah).
  Rect _spotRect(Size size) {
    final navW = size.width > 640 ? 640.0 : size.width;
    final left = (size.width - navW) / 2;
    final bottom = size.height - 12;
    final itemW = (navW - 32 - 68) / 4;
    switch (_step.target) {
      case TourTarget.tengah:
        return Rect.fromCenter(
            center: Offset(size.width / 2, bottom - 72), width: 76, height: 76);
      case TourTarget.jadwal:
        return Rect.fromLTWH(left + 16 + itemW, bottom - 86, itemW, 74);
      case TourTarget.notifikasi:
        return Rect.fromLTWH(
            left + 16 + itemW * 2 + 68, bottom - 86, itemW, 74);
      case TourTarget.profil:
        return Rect.fromLTWH(
            left + 16 + itemW * 3 + 68, bottom - 86, itemW, 74);
      case TourTarget.beranda:
      case TourTarget.menu:
        return Rect.fromLTWH(left + 16, bottom - 86, itemW, 74);
    }
  }

  @override
  Widget build(BuildContext context) {
    final purple = _step.purple;
    final primary = purple ? const Color(0xFF7C3AED) : AppColors.emeraldDeep;
    final accent = purple ? const Color(0xFFEC4899) : AppColors.goldMain;
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      final spot = _spotRect(size);
      return Stack(
        children: [
          // Gelap + lubang sorot di menu asli.
          Positioned.fill(
            child: CustomPaint(painter: _SpotPainter(spot, accent)),
          ),
          // Kartu tour di atas menu bawah, tidak menutup sorotan.
          Positioned(
            left: 14,
            right: 14,
            bottom: 118,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: MotionEntrance(
                  key: ValueKey(_step.id),
                  // Material wajib: chip setup memakai InkWell dan teks
                  // butuh gaya Material; tanpa ini langkah terakhir
                  // error merah "No Material widget found" di HP.
                  child: Material(
                    type: MaterialType.transparency,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: accent, width: 1.4),
                        boxShadow: [
                          BoxShadow(
                            color: primary.withValues(alpha: 0.35),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxHeight: size.height * 0.52),
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  SyafiiyahMascot(size: 64, purple: purple),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _step.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            color: primary,
                                            height: 1.15,
                                          ),
                                        ),
                                        Text(
                                          'Panduan ${widget.roleLabel} • '
                                          '${_i + 1} dari ${widget.steps.length}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!_last)
                                    TextButton(
                                      onPressed: widget.onSkip,
                                      child: const Text('Lewati'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _step.body,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (_step.isSetup) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _setupChip(
                                      Icons.notifications_rounded,
                                      'Izinkan Notifikasi',
                                      () => _setup(widget.onSetupNotifications),
                                      primary,
                                    ),
                                    _setupChip(
                                      Icons.fingerprint_rounded,
                                      'Aktifkan Sidik Jari',
                                      () => _setup(widget.onSetupBiometric),
                                      primary,
                                    ),
                                    _setupChip(
                                      Icons.lock_reset_rounded,
                                      'Ganti Kata Sandi',
                                      () => _setup(widget.onSetupPassword),
                                      primary,
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 12),
                              // Titik kemajuan.
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (var d = 0; d < widget.steps.length; d++)
                                    AnimatedContainer(
                                      duration: AppMotion.fast,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 2),
                                      width: d == _i ? 18 : 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        color: d == _i
                                            ? accent
                                            : AppColors.borderLight,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (_i > 0)
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _go(_i - 1),
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(0, 48),
                                          foregroundColor: primary,
                                          side: BorderSide(color: primary),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14)),
                                        ),
                                        child: const Text('Kembali',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontWeight: FontWeight.w800)),
                                      ),
                                    ),
                                  if (_i > 0) const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: ElevatedButton.icon(
                                      onPressed: _busy
                                          ? null
                                          : () => _last
                                              ? widget.onDone()
                                              : _go(_i + 1),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: primary,
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size(0, 48),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14)),
                                      ),
                                      icon: Icon(
                                          _last
                                              ? Icons.check_rounded
                                              : Icons.arrow_forward_rounded,
                                          size: 19),
                                      label: Text(
                                        _last ? 'Selesai, Mulai!' : 'Lanjut',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w900),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _setupChip(
      IconData icon, String label, VoidCallback onTap, Color primary) {
    return PressableScale(
      child: InkWell(
        onTap: _busy ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.goldMain),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotPainter extends CustomPainter {
  final Rect spot;
  final Color accent;
  const _SpotPainter(this.spot, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    final dim = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(spot, const Radius.circular(22)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
        dim, Paint()..color = const Color(0xFF052E22).withValues(alpha: 0.72));
    canvas.drawRRect(
      RRect.fromRectAndRadius(spot, const Radius.circular(22)),
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotPainter old) =>
      old.spot != spot || old.accent != accent;
}

/// Checklist Mulai Cepat di Beranda: tampil sampai semua selesai,
/// bisa dilipat, ketuk butir membuka menu aslinya + menandai selesai.
class QuickStartChecklist extends StatefulWidget {
  final TourProfile profile;
  final String account;
  final ValueChanged<TourTarget> onTarget;
  const QuickStartChecklist({
    super.key,
    required this.profile,
    required this.account,
    required this.onTarget,
  });

  @override
  State<QuickStartChecklist> createState() => QuickStartChecklistState();
}

class QuickStartChecklistState extends State<QuickStartChecklist> {
  Set<String> _done = {};
  bool _loaded = false;
  bool _collapsed = true;

  List<QuickStartItem> get _items => AppTour.checklistFor(widget.profile);
  bool get _allDone =>
      _items.isNotEmpty && _items.every((e) => _done.contains(e.id));

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final done = await AppTour.checklistDone(widget.account);
    if (mounted) {
      setState(() {
        _done = done;
        _loaded = true;
      });
    }
  }

  Future<void> _tap(QuickStartItem item) async {
    await AppTour.setChecklistDone(widget.account, item.id, true);
    if (!mounted) return;
    setState(() => _done = {..._done, item.id});
    widget.onTarget(item.target);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _allDone) return const SizedBox.shrink();
    final purple = widget.profile.canOsis && widget.profile.role == 'siswa';
    final primary = purple ? const Color(0xFF7C3AED) : AppColors.emeraldDeep;
    final doneCount = _items.where((e) => _done.contains(e.id)).length;
    return Material(
      type: MaterialType.transparency,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            primary,
            purple ? const Color(0xFF5B21B6) : AppColors.emeraldMain,
          ]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: (purple ? const Color(0xFFEC4899) : AppColors.goldMain)
                  .withValues(alpha: 0.8)),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.30),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: () => setState(() => _collapsed = !_collapsed),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SyafiiyahMascot(
                        size: 36,
                        purple: purple,
                        waving: false,
                        animate: false),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mulai Cepat ${widget.profile.roleLabel}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '$doneCount/${_items.length} selesai',
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Icon(
                      _collapsed
                          ? Icons.expand_more_rounded
                          : Icons.expand_less_rounded,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _items.isEmpty ? 1 : doneCount / _items.length,
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: 0.25),
                valueColor: const AlwaysStoppedAnimation(AppColors.goldMain),
              ),
            ),
            if (!_collapsed) ...[
              const SizedBox(height: 6),
              for (final item in _items)
                InkWell(
                  onTap: () => _tap(item),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          _done.contains(item.id)
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: _done.contains(item.id)
                              ? AppColors.goldLight
                              : Colors.white70,
                          size: 21,
                        ),
                        const SizedBox(width: 8),
                        Icon(item.icon, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  decoration: _done.contains(item.id)
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              Text(
                                item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded,
                            color: Colors.white70, size: 18),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
