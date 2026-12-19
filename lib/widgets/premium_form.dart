import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'premium_motion.dart';

/// Gaya form premium bersama (perintah Sandi 2026-12-18: form polos
/// seperti Ganti Kata Sandi lama tidak boleh ada lagi).
/// Semua form/dialog/bottom sheet WAJIB memakai komponen ini:
/// header ikon gradasi hijau-emas + judul + keterangan, isian
/// berikon dengan label jelas, tombol utama gradasi hijau,
/// tombol batal lembut. Kompak, target sentuh >=48dp, no overflow.
class PremiumFormHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const PremiumFormHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.emeraldDeep, AppColors.emeraldLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.goldLight, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldDeep.withOpacity(0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 23),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary)),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(subtitle!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: AppColors.textSecondary)),
          ],
          const SizedBox(height: 6),
          Container(
            width: 44,
            height: 3,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.goldMain, AppColors.goldLight]),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ]),
      ),
    ]);
  }
}

/// Dekorasi isian premium: ikon hijau, label jelas, sudut lembut.
InputDecoration premiumFieldDecoration({
  required String label,
  required IconData icon,
  String? hint,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: Icon(icon, size: 19, color: AppColors.emeraldMain),
    suffixIcon: suffixIcon,
    isDense: true,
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
  );
}

/// Tombol utama form: gradasi hijau, ikon, label utuh 1 baris.
class PremiumPrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool danger;

  const PremiumPrimaryButton({
    super.key,
    required this.label,
    this.icon = Icons.send_rounded,
    required this.onPressed,
    this.loading = false,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return PressableScale(
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: danger
                  ? const [Color(0xFFB91C1C), Color(0xFFDC2626)]
                  : const [AppColors.emeraldDeep, AppColors.emeraldLight],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: danger ? const Color(0xFFFCA5A5) : AppColors.goldLight,
                width: 1),
            boxShadow: [
              BoxShadow(
                color:
                    (danger ? const Color(0xFFDC2626) : AppColors.emeraldDeep)
                        .withOpacity(0.28),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (loading)
                        const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                      else
                        Icon(icon, size: 19, color: Colors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol batal lembut, target sentuh >=48dp.
class PremiumCancelButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const PremiumCancelButton({
    super.key,
    this.label = 'Batal',
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      pressedScale: 0.94,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 48),
          foregroundColor: AppColors.textSecondary,
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// Kerangka dialog premium: header + isi + batal/simpan sejajar.
class PremiumDialog extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback? onPrimary;
  final bool loading;
  final bool danger;
  final String cancelLabel;
  final bool showCancel;
  final VoidCallback? onCancel;

  const PremiumDialog({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    required this.child,
    required this.primaryLabel,
    this.primaryIcon = Icons.check_rounded,
    required this.onPrimary,
    this.loading = false,
    this.danger = false,
    this.cancelLabel = 'Batal',
    this.showCancel = true,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return MotionEntrance(
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        titlePadding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
        contentPadding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
        actionsPadding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
        title: PremiumFormHeader(icon: icon, title: title, subtitle: subtitle),
        content: SingleChildScrollView(child: child),
        actions: [
          Row(children: [
            if (showCancel) ...[
              PremiumCancelButton(
                  label: cancelLabel,
                  onPressed: loading ? null : (onCancel ?? () => Navigator.pop(context))),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: PremiumPrimaryButton(
                label: primaryLabel,
                icon: primaryIcon,
                onPressed: onPrimary,
                loading: loading,
                danger: danger,
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/// Pegangan + header untuk bottom sheet premium.
class PremiumSheetHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  const PremiumSheetHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return MotionEntrance(
      fromScale: 0.97,
      fromOffset: const Offset(0, 10),
      child: Column(children: [
        Center(
          child: Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
                color: AppColors.borderLight,
                borderRadius: BorderRadius.circular(99)),
          ),
        ),
        const SizedBox(height: 14),
        PremiumFormHeader(icon: icon, title: title, subtitle: subtitle),
      ]),
    );
  }
}
