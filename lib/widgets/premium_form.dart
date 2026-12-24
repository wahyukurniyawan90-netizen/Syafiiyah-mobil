import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import 'genz_premium.dart';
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
        width: AppSizes.formHeaderIconBox,
        height: AppSizes.formHeaderIconBox,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.emeraldDeep, AppColors.emeraldLight],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.goldLight, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldDeep.withOpacity(0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: AppSizes.formHeaderIcon),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: AppSizes.formHeaderTitle,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary)),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(subtitle!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: AppSizes.formHeaderSubtitle,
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
    prefixIcon: Icon(icon, size: AppSizes.inputIcon, color: AppColors.emeraldMain),
    contentPadding: AppSizes.inputPadding,
    suffixIcon: suffixIcon,
    isDense: true,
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
      borderSide: const BorderSide(color: AppColors.emeraldDeep, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.inputRadius),
      borderSide: const BorderSide(color: Color(0xFFDC2626)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSizes.inputRadius),
      borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.5),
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
            borderRadius: BorderRadius.circular(AppSizes.buttonRadius),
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
              borderRadius: BorderRadius.circular(AppSizes.buttonRadius),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(
                        // -2: garis tepi 1dp atas+bawah,
                        // total persis AppSizes.buttonHeight.
                        minHeight: AppSizes.buttonHeight - 2),
                child: Padding(
                  padding: AppSizes.buttonPadding,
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
                        Icon(icon, size: AppSizes.buttonIcon, color: Colors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: AppSizes.buttonFont,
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
          minimumSize: const Size(0, AppSizes.cancelButtonHeight),
          foregroundColor: AppColors.textSecondary,
          textStyle: const TextStyle(
              fontSize: AppSizes.cancelButtonFont, fontWeight: FontWeight.w800),
          padding: AppSizes.buttonPadding,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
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
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.dialogRadius)),
        insetPadding: AppSizes.dialogInset,
        titlePadding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        contentPadding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
        actionsPadding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
        title: PremiumFormHeader(icon: icon, title: title, subtitle: subtitle),
        content: SingleChildScrollView(child: child),
        actions: [
          Row(children: [
            if (showCancel) ...[
              PremiumCancelButton(
                  label: cancelLabel,
                  onPressed: loading
                      ? null
                      : (onCancel ?? () => Navigator.pop(context))),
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
        const SizedBox(height: 10),
        PremiumFormHeader(icon: icon, title: title, subtitle: subtitle),
      ]),
    );
  }
}

/// AppBar premium hidup bersama (perintah Sandi 2026-12-19: header
/// kaku gradasi diam dilarang). Semua halaman sub-menu memakai ini:
/// gradasi hijau-emas bergerak + blob/ring/shimmer + tepi bawah
/// melengkung garis emas. OSIS boleh warna ungu khasnya.
PreferredSizeWidget premiumAppBar({
  required String title,
  List<Widget>? actions,
  Widget? leading,
  bool automaticallyImplyLeading = true,
  List<Color>? colors,
}) {
  return AppBar(
    title: Text(title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
            fontWeight: FontWeight.w800, fontSize: AppSizes.appBarTitle)),
    actions: actions,
    leading: leading,
    automaticallyImplyLeading: automaticallyImplyLeading,
    backgroundColor: Colors.transparent,
    foregroundColor: Colors.white,
    elevation: 0,
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(bottom: Radius.circular(AppSizes.appBarRadius)),
    ),
    flexibleSpace: LivingGradient(
      colors: colors ??
          const [
            AppColors.emeraldDark,
            AppColors.emeraldDeep,
            AppColors.emeraldMain,
          ],
      borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppSizes.appBarRadius)),
      shadowColor: AppColors.emeraldDeep.withValues(alpha: 0.35),
      goldBottomLine: true,
      child: const SizedBox.expand(),
    ),
  );
}

/// Avatar foto orang bersama: foto asli dari server (semua kunci
/// umum photo/photo_url/avatar/foto, URL relatif dirapikan),
/// kosong/gagal = inisial nama gradasi emas. Dipakai semua peran
/// agar foto tidak hilang di satu layar saja.
class PersonAvatar extends StatelessWidget {
  final String name;
  final dynamic photo;
  final double size;
  final IconData fallbackIcon;
  const PersonAvatar({
    super.key,
    required this.name,
    this.photo,
    this.size = 44,
    this.fallbackIcon = Icons.person_rounded,
  });

  static String photoOf(Map? m) {
    if (m == null) return '';
    final nested = m['student'] ?? m['teacher'] ?? m['user'];
    return (m['photo_url'] ??
            m['photo'] ??
            m['avatar_url'] ??
            m['profile_photo_url'] ??
            m['avatar'] ??
            m['foto'] ??
            (nested is Map
                ? (nested['photo_url'] ??
                    nested['photo'] ??
                    nested['avatar_url'] ??
                    nested['profile_photo_url'] ??
                    nested['avatar'] ??
                    nested['foto'])
                : null) ??
            '')
        .toString();
  }

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    return parts.take(2).map((e) => e[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final url = ApiClient.resolveMediaUrl((photo ?? '').toString());
    final initials = _initials;
    Widget fallback() => Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                colors: [AppColors.goldLight, AppColors.goldMain]),
          ),
          alignment: Alignment.center,
          child: initials.isEmpty
              ? Icon(fallbackIcon,
                  color: AppColors.emeraldDark, size: size * 0.52)
              : Text(initials,
                  style: TextStyle(
                      color: AppColors.emeraldDark,
                      fontSize: size * 0.36,
                      fontWeight: FontWeight.w900)),
        );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
              color: AppColors.emeraldDeep.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: ClipOval(
        child: url.isEmpty
            ? fallback()
            : CachedNetworkImage(
                imageUrl: url,
                memCacheWidth: (size * 3).round(),
                memCacheHeight: (size * 3).round(),
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback(),
                errorWidget: (_, __, ___) => fallback(),
              ),
      ),
    );
  }
}
