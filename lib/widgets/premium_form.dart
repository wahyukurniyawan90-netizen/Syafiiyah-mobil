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
    final pal = context.premium;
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
              style: TextStyle(
                  fontSize: AppSizes.formHeaderTitle,
                  fontWeight: FontWeight.w900,
                  color: pal.onSurface)),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(subtitle!,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: AppSizes.formHeaderSubtitle,
                    height: 1.35,
                    color: pal.muted)),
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
    // Warna isian dari InputDecorationTheme agar Mode Gelap ikut
    // (dulu fill/border dikunci terang: form putih di gelap).
    prefixIcon: Icon(icon, size: AppSizes.inputIcon),
    contentPadding: AppSizes.inputPadding,
    suffixIcon: suffixIcon,
    isDense: true,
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
                constraints: const BoxConstraints(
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
                        Icon(icon,
                            size: AppSizes.buttonIcon, color: Colors.white),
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
          foregroundColor: context.premium.muted,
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
                color: context.premium.border,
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

/// Pratinjau foto orang kecil fokus foto (perintah Sandi
/// 2026-12-24): pop-up premium hijau-emas ringkas, di
/// dalamnya foto tampil lingkaran besar berbingkai emas,
/// nama ringkas di bawah lingkaran, tanpa NIS/tombol besar.
/// Tutup lewat X kecil atau ketuk di luar. Foto asli server;
/// kosong/gagal = inisial, tidak mengarang foto.
Future<void> showPersonPhotoPreview(
  BuildContext context, {
  required String name,
  String subtitle = '',
  dynamic photo,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    builder: (_) =>
        PersonPhotoPreviewDialog(name: name, subtitle: subtitle, photo: photo),
  );
}

class PersonPhotoPreviewDialog extends StatelessWidget {
  final String name;
  final String subtitle;
  final dynamic photo;
  const PersonPhotoPreviewDialog({
    super.key,
    required this.name,
    this.subtitle = '',
    this.photo,
  });

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    return parts.take(2).map((e) => e[0].toUpperCase()).join();
  }

  Widget _fallback() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.emeraldSoft, AppColors.goldSoft],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        alignment: Alignment.center,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _initials.isEmpty
              ? const Icon(Icons.person_rounded,
                  color: AppColors.emeraldDark, size: 72)
              : Text(_initials,
                  style: const TextStyle(
                      color: AppColors.emeraldDark,
                      fontSize: 52,
                      height: 1,
                      fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          const Text('Foto belum ada',
              style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textSecondary)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final url = ApiClient.resolveMediaUrl((photo ?? '').toString());
    final screen = MediaQuery.sizeOf(context);
    // Pop-up kecil premium, lingkaran fotonya besar di dalam
    // (Sandi 2026-12-24). Tanpa NIS/tombol besar; nama
    // ringkas di bawah lingkaran.
    final width = (screen.width - 106).clamp(190.0, 214.0);
    final circle = width - 34;
    // Center+Material, bukan Dialog: Dialog Material punya
    // lebar minimum 280dp, terlalu besar untuk foto saja.
    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          width: width,
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.emeraldDark, AppColors.emeraldMain],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.goldLight, width: 1.4),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.38),
                  blurRadius: 24,
                  offset: const Offset(0, 10)),
            ],
          ),
          child: Stack(children: [
            // Cincin hias samar di belakang lingkaran foto.
            Positioned(
              top: -8,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: circle + 14,
                  height: circle + 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: AppColors.goldLight.withValues(alpha: 0.35),
                        width: 1),
                  ),
                ),
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                key: const ValueKey('person-photo-circle'),
                width: circle,
                height: circle,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.goldLight, AppColors.goldMain],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.32),
                        blurRadius: 18,
                        offset: const Offset(0, 7)),
                  ],
                ),
                child: ClipOval(
                  child: url.isEmpty
                      ? _fallback()
                      : CachedNetworkImage(
                          imageUrl: url,
                          memCacheWidth: 640,
                          memCacheHeight: 640,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => _fallback(),
                          errorWidget: (_, __, ___) => _fallback(),
                        ),
                ),
              ),
              const SizedBox(height: 11),
              Text(name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      height: 1.1,
                      fontWeight: FontWeight.w900)),
            ]),
            Positioned(
              top: -6,
              right: -6,
              child: Semantics(
                button: true,
                label: 'Tutup',
                child: GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldDark.withValues(alpha: 0.94),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.goldLight),
                    ),
                    child: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 16),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Kartu premium bersama pengganti Container putih polos
/// (Beranda/Profil/Wawasan/Kontak/Notifikasi orang tua, PPL):
/// gradasi hijau-emas tipis, tepi + bayangan lembut, dan warna
/// ikut Mode Gelap. Isi dibungkus DefaultTextStyle adaptif.
class PremiumCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final VoidCallback? onTap;
  const PremiumCard({
    super.key,
    required this.child,
    this.padding = AppSizes.premiumCardPadding,
    this.margin,
    this.radius = AppSizes.premiumCardRadius,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    // Luwes modern (Sandi 2026-12-25: jangan terlalu kaku):
    // sudut besar, aksen emas tipis melengkung di atas, bayangan
    // lembut, dan kartu yang bisa diketuk mengecil halus.
    final body = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        decoration: pal.cardDecoration(radius: radius),
        child: Stack(children: [
          Positioned(
            top: 0,
            left: 18,
            right: 18,
            child: Container(
              height: 2.5,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  AppColors.goldMain.withValues(alpha: 0),
                  AppColors.goldMain.withValues(alpha: pal.dark ? 0.55 : 0.45),
                  AppColors.goldMain.withValues(alpha: 0),
                ]),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
              style: TextStyle(color: pal.onSurface, fontSize: 12),
              child: IconTheme.merge(
                  data: IconThemeData(color: pal.iconFg), child: child),
            ),
          ),
        ]),
      ),
    );
    final card = onTap == null
        ? body
        : PressableScale(
            child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(radius),
                child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(radius),
                    child: body)));
    return margin == null ? card : Padding(padding: margin!, child: card);
  }
}

/// Judul bagian premium: ikon gradasi hijau-emas + judul pekat
/// adaptif + garis emas kecil. Pengganti judul teks polos/pucat.
class PremiumSectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  const PremiumSectionTitle(
      {super.key, required this.icon, required this.title, this.subtitle});
  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    return Row(children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.emeraldDeep, AppColors.emeraldLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.goldLight, width: 1),
        ),
        child: Icon(icon, color: Colors.white, size: 17),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: pal.onSurface)),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: pal.muted)),
            ]),
      ),
    ]);
  }
}

/// Chip saringan premium terbaca terang+gelap (pengganti
/// ChoiceChip pucat): belum terpilih hijau muda/teks hijau tua,
/// terpilih hijau tua (gelap: emas) + teks kontras + centang.
class PremiumFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  const PremiumFilterChip(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.icon});
  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    final fg = selected ? pal.chipSelectedFg : pal.chipFg;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              gradient: selected
                  ? LinearGradient(
                      colors: pal.dark
                          ? const [AppColors.goldLight, AppColors.goldMain]
                          : const [
                              AppColors.emeraldDeep,
                              AppColors.emeraldMain
                            ])
                  : null,
              color: selected ? null : pal.chipBg,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                  color: selected
                      ? AppColors.goldMain
                      : (pal.dark
                          ? AppColors.goldDark
                          : AppColors.emeraldMain.withValues(alpha: 0.5)),
                  width: 1),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (selected || icon != null) ...[
                Icon(selected ? Icons.check_rounded : icon,
                    size: 13, color: fg),
                const SizedBox(width: 4),
              ],
              Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: AppSizes.chipFont,
                          fontWeight: FontWeight.w900,
                          color: fg))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Baris sakelar premium (mis. Mode Gelap): ikon kotak gradasi,
/// judul/keterangan adaptif, Switch tema bersama.
class PremiumSwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const PremiumSwitchRow(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      required this.value,
      required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.goldLight, AppColors.goldMain]),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: AppColors.emeraldDark),
        ),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.6,
                  color: pal.onSurface)),
          Text(subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.4, color: pal.muted)),
        ])),
        Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.emeraldMain),
      ]),
    );
  }
}

/// Ikon lembut berwarna untuk baris/ubin isi menu: bukan ikon
/// pucat di atas putih polos. Warna berganti tenang per menu
/// (hijau, emas, teal, ungu muda, biru muda) tetap premium.
class PremiumSoftIcon extends StatelessWidget {
  final IconData icon;
  final Color? color;
  final double size;
  const PremiumSoftIcon(
      {super.key, required this.icon, this.color, this.size = 38});
  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final c = color ?? AppColors.emeraldMain;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          c.withValues(alpha: dark ? 0.34 : 0.16),
          c.withValues(alpha: dark ? 0.20 : 0.08)
        ], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(size * 0.36),
        border: Border.all(
            color: c.withValues(alpha: dark ? 0.55 : 0.30), width: 0.8),
      ),
      child: Icon(icon,
          size: size * 0.5,
          color: dark ? Color.lerp(c, Colors.white, 0.45) : c),
    );
  }
}

/// Baris daftar premium isi menu (pengganti ListTile putih polos):
/// ikon lembut berwarna / avatar, judul pekat 2 baris, keterangan
/// jelas, chip status + chevron, target sentuh >=48dp, PressableScale.
class PremiumListRow extends StatelessWidget {
  final IconData? icon;
  final Color? iconColor;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? badge;
  final Color? badgeColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  const PremiumListRow(
      {super.key,
      this.icon,
      this.iconColor,
      this.leading,
      required this.title,
      this.subtitle,
      this.badge,
      this.badgeColor,
      this.trailing,
      this.onTap});
  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    final bc = badgeColor ?? AppColors.emeraldMain;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(children: [
        leading ??
            PremiumSoftIcon(
                icon: icon ?? Icons.circle_rounded, color: iconColor),
        const SizedBox(width: 10),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
              Text(title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12.6,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: pal.onSurface)),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10.6, height: 1.3, color: pal.muted)),
              ],
            ])),
        if (badge != null && badge!.isNotEmpty) ...[
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 104),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: bc.withValues(alpha: pal.dark ? 0.28 : 0.13),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: bc.withValues(alpha: 0.45), width: 0.8)),
              child: Text(badge!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 9.8,
                      fontWeight: FontWeight.w900,
                      color:
                          pal.dark ? Color.lerp(bc, Colors.white, 0.4) : bc)),
            ),
          ),
        ],
        if (trailing != null) ...[
          const SizedBox(width: 4),
          trailing!
        ] else if (onTap != null) ...[
          const SizedBox(width: 2),
          Icon(Icons.chevron_right_rounded, size: 19, color: pal.muted),
        ],
      ]),
    );
    if (onTap == null)
      return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48), child: row);
    return PressableScale(
        child: Material(
            color: Colors.transparent,
            child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(16),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: row))));
  }
}

/// Keadaan kosong premium isi menu: bukan ikon folder abu + teks
/// polos di ruang kosong besar. Kartu gradasi, ikon lembut besar,
/// judul + keterangan jujur, tombol aksi bila ada alur nyata.
class PremiumEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;
  final Color? color;
  const PremiumEmptyState(
      {super.key,
      required this.icon,
      required this.title,
      this.message,
      this.actionLabel,
      this.actionIcon = Icons.add_rounded,
      this.onAction,
      this.color});
  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    return PremiumCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        PremiumSoftIcon(
            icon: icon, color: color ?? AppColors.goldDark, size: 56),
        const SizedBox(height: 10),
        Text(title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: AppSizes.fontCardTitle,
                fontWeight: FontWeight.w900,
                color: pal.onSurface)),
        if (message != null && message!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(message!,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                    fontSize: AppSizes.fontCaption, height: 1.4, color: pal.muted)),
        ],
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 12),
          PremiumPrimaryButton(
              label: actionLabel!, icon: actionIcon, onPressed: onAction),
        ],
      ]),
    );
  }
}

/// Ubin angka/KPI premium isi menu: gradasi lembut berwarna,
/// ikon, angka besar pekat, label jelas. Pengganti kotak pastel
/// polos kepsek/admin/wali.
class PremiumKpiTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback? onTap;
  const PremiumKpiTile(
      {super.key,
      required this.icon,
      required this.value,
      required this.label,
      this.color = AppColors.emeraldMain,
      this.onTap});
  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    final tile = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          color.withValues(alpha: pal.dark ? 0.30 : 0.14),
          color.withValues(alpha: pal.dark ? 0.16 : 0.05),
          AppColors.goldMain.withValues(alpha: pal.dark ? 0.10 : 0.06),
        ], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: pal.dark ? 0.22 : 0.10),
              blurRadius: 14,
              spreadRadius: -4,
              offset: const Offset(0, 6))
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        PremiumSoftIcon(icon: icon, color: color, size: 34),
        const SizedBox(height: 6),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 16,
                height: 1.05,
                fontWeight: FontWeight.w900,
                color: pal.onSurface)),
        const SizedBox(height: 2),
        Text(label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 9.8,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: pal.muted)),
      ]),
    );
    if (onTap == null) return tile;
    return PressableScale(
        child: Material(
            color: Colors.transparent,
            child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(20),
                child: tile)));
  }
}

/// Latar halaman isi menu: gradasi mint-krem lembut + blob emas
/// samar, bukan abu/putih datar. Bungkus body Scaffold halaman
/// dalam menu; isi tetap di atasnya.
class PremiumPageBackground extends StatelessWidget {
  final Widget child;
  const PremiumPageBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF0A2018), AppColors.darkBg]
              : const [Color(0xFFEAF5EE), Color(0xFFEFF6F1), Color(0xFFFFF8E8)],
        ),
      ),
      child: Stack(children: [
        Positioned(
            top: -60,
            right: -50,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.goldMain.withValues(alpha: dark ? 0.10 : 0.14),
                    AppColors.goldMain.withValues(alpha: 0),
                  ])),
            )),
        Positioned(
            bottom: -80,
            left: -60,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.emeraldLight
                        .withValues(alpha: dark ? 0.12 : 0.12),
                    AppColors.emeraldLight.withValues(alpha: 0),
                  ])),
            )),
        child,
      ]),
    );
  }
}

/// Dropdown premium hidup bersama (Sandi 2026-12-25: dropdown
/// pilih data kaku tidak hidup hampir di semua form).
/// Pengganti PremiumDropdownField di SEMUA form: ketuk membuka
/// lembar pilihan bawah tenang rapi (judul ringkas, cari bila pilihan
/// banyak, daftar berkelompok garis tipis, terpilih tint lembut + centang),
/// bukan menu abu kaku bawaan. API sengaja sama (value/items/
/// onChanged/decoration/validator) agar semua form ikut berubah.
class PremiumDropdownField<T> extends StatefulWidget {
  final T? value;
  final List<DropdownMenuItem<T>>? items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration? decoration;
  final FormFieldValidator<T>? validator;
  final bool isExpanded;
  final TextStyle? style;
  final Widget? hint;
  final Color? accent;
  final DropdownButtonBuilder? selectedItemBuilder;
  const PremiumDropdownField({
    super.key,
    this.value,
    this.items,
    this.onChanged,
    this.decoration,
    this.validator,
    this.isExpanded = true,
    this.style,
    this.hint,
    this.accent,
    this.selectedItemBuilder,
  });
  @override
  State<PremiumDropdownField<T>> createState() =>
      _PremiumDropdownFieldState<T>();
}

class _PremiumDropdownFieldState<T> extends State<PremiumDropdownField<T>> {
  bool _open = false;

  String _labelOf(DropdownMenuItem<T> item) {
    final child = item.child;
    if (child is Text && (child.data ?? '').trim().isNotEmpty) {
      return child.data!.trim();
    }
    return '${item.value ?? ''}';
  }

  IconData get _icon {
    final p = widget.decoration?.prefixIcon;
    if (p is Icon && p.icon != null) return p.icon!;
    return Icons.list_alt_rounded;
  }

  String get _title {
    final label = widget.decoration?.labelText?.trim() ?? '';
    return label.isEmpty ? 'Pilih data' : label.replaceAll('*', '').trim();
  }

  Future<void> _pick(FormFieldState<T> field) async {
    final items = widget.items ?? const [];
    if (items.isEmpty || widget.onChanged == null) return;
    setState(() => _open = true);
    final accent = widget.accent ?? AppColors.emeraldMain;
    final picked = await showModalBottomSheet<T>(
      context: context,
      // Navigator utama: lembar pilihan wajib tampil di atas
      // sheet form induk (Titip KBM), jangan tertutup di belakangnya
      // (tes Vivo 2026-12-25: pemilih pengganti tidak membuka).
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PremiumDropdownSheet<T>(
        title: _title,
        icon: _icon,
        accent: accent,
        items: items,
        selected: widget.value,
        labelOf: _labelOf,
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (picked != null || items.any((e) => e.value == null)) {
      // Nilai null yang memang dipilih (pilihan kosong) dibedakan
      // dari tutup lembar: lembar mengembalikan sentinel lewat
      // onChanged hanya bila baris diketuk, jadi di sini cukup
      // teruskan hasil bukan-null.
      if (picked != null) {
        field.didChange(picked);
        widget.onChanged?.call(picked);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    final accent = widget.accent ?? AppColors.emeraldMain;
    final items = widget.items ?? <DropdownMenuItem<T>>[];
    DropdownMenuItem<T>? selected;
    for (final e in items) {
      if (e.value == widget.value) selected = e;
    }
    final enabled = widget.onChanged != null && items.isNotEmpty;
    return FormField<T>(
      initialValue: widget.value,
      validator: widget.validator,
      builder: (field) {
        final error = field.errorText;
        final dec = widget.decoration ?? const InputDecoration();
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              PressableScale(
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                    onTap: enabled ? () => _pick(field) : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      constraints: const BoxConstraints(minHeight: 50),
                      padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
                      decoration: BoxDecoration(
                        color: pal.surface,
                        borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                        border: Border.all(
                            color: error != null
                                ? Colors.red.shade400
                                : (_open ? accent : pal.border),
                            width: _open ? 1.2 : 1),
                      ),
                      child: Row(children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: pal.dark ? 0.20 : 0.10),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(_icon, size: 16, color: accent),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if ((dec.labelText ?? '').trim().isNotEmpty)
                                  Text(dec.labelText!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: AppSizes.fontSmall,
                                          fontWeight: FontWeight.w600,
                                          color: pal.muted)),
                                Text(
                                    selected == null
                                        ? (dec.hintText ?? 'Ketuk untuk memilih')
                                        : _labelOf(selected),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: AppSizes.inputFont,
                                        height: 1.25,
                                        fontWeight: FontWeight.w700,
                                        color: selected == null
                                            ? pal.muted
                                            : pal.onSurface)),
                              ]),
                        ),
                        AnimatedRotation(
                          turns: _open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 220),
                          child: Icon(Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: enabled ? pal.muted : pal.muted),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Text(error,
                      style: TextStyle(
                          fontSize: AppSizes.fontCaption, color: Colors.red.shade400)),
                )
              else if ((dec.helperText ?? '').trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Text(dec.helperText!,
                      style: TextStyle(fontSize: AppSizes.fontSmall, color: pal.muted)),
                ),
            ]);
      },
    );
  }
}

class _PremiumDropdownSheet<T> extends StatefulWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final List<DropdownMenuItem<T>> items;
  final T? selected;
  final String Function(DropdownMenuItem<T>) labelOf;
  const _PremiumDropdownSheet({
    required this.title,
    required this.icon,
    required this.accent,
    required this.items,
    required this.selected,
    required this.labelOf,
  });
  @override
  State<_PremiumDropdownSheet<T>> createState() =>
      _PremiumDropdownSheetState<T>();
}

class _PremiumDropdownSheetState<T> extends State<_PremiumDropdownSheet<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    final q = _q.trim().toLowerCase();
    final shown = widget.items
        .where((e) => q.isEmpty || widget.labelOf(e).toLowerCase().contains(q))
        .toList();
    final maxH = MediaQuery.sizeOf(context).height * 0.78;
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: maxH),
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(AppSizes.sheetRadius),
          border: Border.all(color: pal.border),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: pal.dark ? 0.35 : 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: pal.border,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.fontTitle,
                            fontWeight: FontWeight.w800,
                            color: pal.onSurface)),
                    const SizedBox(height: 1),
                    Text('${widget.items.length} pilihan',
                        style: TextStyle(fontSize: AppSizes.fontCaption, color: pal.muted)),
                  ]),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, size: 19, color: pal.muted),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ]),
          if (widget.items.length > 6) ...[
            const SizedBox(height: 10),
            TextField(
              onChanged: (v) => setState(() => _q = v),
              style: const TextStyle(fontSize: AppSizes.inputFont),
              decoration: InputDecoration(
                hintText: 'Cari pilihan…',
                hintStyle: const TextStyle(fontSize: AppSizes.fontBody),
                prefixIcon: const Icon(Icons.search_rounded, size: 19),
                isDense: true,
                filled: true,
                fillColor: pal.surface,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: pal.border)),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: pal.border)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: widget.accent, width: 1.2)),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Flexible(
            child: shown.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 22),
                    child: Text('Tidak ditemukan, coba kata lain.',
                        style: TextStyle(fontSize: AppSizes.fontBody)))
                : ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    itemCount: shown.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final item = shown[i];
                      final isSel = item.value == widget.selected;
                      final label = widget.labelOf(item);
                      // Tiap pilihan kotak sendiri, tidak menyambung
                      // (perintah Sandi): tepi tipis tenang, jarak
                      // antar kotak jelas, terpilih tint lembut.
                      return Material(
                        color: isSel
                            ? widget.accent
                                .withValues(alpha: pal.dark ? 0.18 : 0.08)
                            : (pal.dark
                                ? Colors.white.withValues(alpha: 0.03)
                                : const Color(0xFFFAFCFA)),
                        borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                          onTap: () => Navigator.of(ctx).pop(item.value),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 52),
                            padding:
                                const EdgeInsets.fromLTRB(14, 10, 12, 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                              border: Border.all(
                                  color: isSel
                                      ? widget.accent
                                          .withValues(alpha: 0.55)
                                      : pal.border,
                                  width: isSel ? 1.2 : 1),
                            ),
                            child: Row(children: [
                              Expanded(
                                child: Text(label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: AppSizes.inputFont,
                                        height: 1.3,
                                        fontWeight: isSel
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isSel
                                            ? widget.accent
                                            : pal.onSurface)),
                              ),
                              if (isSel) ...[
                                const SizedBox(width: 8),
                                Icon(Icons.check_rounded,
                                    size: 18, color: widget.accent),
                              ],
                            ]),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}

/// Tema kompak premium untuk pemilih tanggal/jam: hijau-emas
/// adaptif terang/gelap (OSIS boleh accent ungu khasnya), sudut
/// dialog AppSizes, tombol Batal/Pilih jelas target sentuh 48.
/// Locale 'id' TIDAK dipasang: MaterialApp (main.dart) belum
/// mendaftarkan supportedLocales, jadi teks Indonesia dipasang
/// lewat helpText/cancelText/confirmText agar tidak assertion.
ThemeData _premiumPickerTheme(BuildContext context, Color? accent) {
  final base = Theme.of(context);
  final pal = context.premium;
  final primary = accent ??
      (pal.dark ? AppColors.goldMain : AppColors.emeraldDeep);
  final onPrimary = pal.dark && accent == null
      ? AppColors.emeraldDark
      : Colors.white;
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppSizes.pickerRadius),
    side: BorderSide(
        color: pal.dark ? AppColors.goldDark : AppColors.goldLight,
        width: 1),
  );
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: AppColors.goldMain,
      surface: pal.surface,
      onSurface: pal.onSurface,
    ),
    dialogTheme: DialogTheme(
      backgroundColor: pal.surface,
      elevation: 0,
      shape: shape,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: pal.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: shape,
      headerBackgroundColor:
          accent ?? (pal.dark ? AppColors.darkCardAlt : AppColors.emeraldDeep),
      headerForegroundColor: Colors.white,
      headerHelpStyle: const TextStyle(
          fontSize: AppSizes.fontCaption,
          fontWeight: FontWeight.w800,
          color: AppColors.goldLight),
      headerHeadlineStyle: const TextStyle(
          fontSize: AppSizes.fontTitle,
          fontWeight: FontWeight.w900,
          color: Colors.white),
      weekdayStyle: TextStyle(
          fontSize: AppSizes.fontCaption,
          fontWeight: FontWeight.w800,
          color: pal.muted),
      dayStyle: const TextStyle(
          fontSize: AppSizes.fontBody, fontWeight: FontWeight.w700),
      yearStyle: const TextStyle(
          fontSize: AppSizes.fontBody, fontWeight: FontWeight.w700),
      todayForegroundColor: WidgetStateProperty.all(primary),
      todayBorder: BorderSide(color: AppColors.goldMain, width: 1.2),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: pal.surface,
      elevation: 0,
      shape: shape,
      hourMinuteColor: pal.chipBg,
      hourMinuteTextColor: pal.onSurface,
      dayPeriodColor: pal.chipBg,
      dayPeriodTextColor: pal.onSurface,
      dialBackgroundColor: pal.surfaceAlt,
      dialHandColor: primary,
      dialTextColor: pal.onSurface,
      entryModeIconColor: primary,
      helpTextStyle: TextStyle(
          fontSize: AppSizes.fontCaption,
          fontWeight: FontWeight.w800,
          color: pal.muted),
      hourMinuteTextStyle: const TextStyle(
          fontSize: 30, fontWeight: FontWeight.w900),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(64, 48),
        padding: AppSizes.buttonPadding,
        textStyle: const TextStyle(
            fontSize: AppSizes.buttonFont, fontWeight: FontWeight.w900),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.buttonRadius)),
      ),
    ),
  );
}

/// Pemilih tanggal premium Indonesia bersama. Semua halaman
/// WAJIB lewat sini, jangan showDatePicker langsung.
Future<DateTime?> showPremiumDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String helpText = 'Pilih tanggal',
  Color? accent,
}) {
  // initialDate di luar rentang = assertion picker; rapikan.
  var initial = initialDate;
  if (initial.isBefore(firstDate)) initial = firstDate;
  if (initial.isAfter(lastDate)) initial = lastDate;
  return showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: firstDate,
    lastDate: lastDate,
    helpText: helpText,
    cancelText: 'Batal',
    confirmText: 'Pilih',
    builder: (ctx, child) => Theme(
      data: _premiumPickerTheme(ctx, accent),
      child: child ?? const SizedBox.shrink(),
    ),
  );
}

/// Pemilih jam premium Indonesia bersama, format 24 jam.
Future<TimeOfDay?> showPremiumTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  String helpText = 'Pilih jam',
  Color? accent,
}) {
  return showTimePicker(
    context: context,
    initialTime: initialTime,
    helpText: helpText,
    cancelText: 'Batal',
    confirmText: 'Pilih',
    hourLabelText: 'Jam',
    minuteLabelText: 'Menit',
    builder: (ctx, child) => Theme(
      data: _premiumPickerTheme(ctx, accent),
      child: MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

/// Keadaan memuat premium bersama: bukan spinner sendirian di
/// ruang kosong. Kartu premium adaptif + lingkaran spinner
/// hijau-emas + teks kecil jelas. [compact] untuk di dalam
/// kartu/daftar yang sudah berbingkai.
class PremiumLoading extends StatelessWidget {
  final String message;
  final String? subtitle;
  final bool compact;
  const PremiumLoading({
    super.key,
    this.message = 'Memuat…',
    this.subtitle,
    this.compact = false,
  });
  @override
  Widget build(BuildContext context) {
    final pal = context.premium;
    final isi = Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: AppSizes.loadingIconBox,
        height: AppSizes.loadingIconBox,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [
            AppColors.emeraldMain.withValues(alpha: pal.dark ? 0.34 : 0.16),
            AppColors.goldMain.withValues(alpha: pal.dark ? 0.22 : 0.12),
          ], begin: Alignment.topLeft, end: Alignment.bottomRight),
          border: Border.all(
              color: AppColors.goldMain.withValues(alpha: 0.55), width: 1),
        ),
        alignment: Alignment.center,
        child: SizedBox(
          width: AppSizes.loadingSpinner,
          height: AppSizes.loadingSpinner,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: pal.dark ? AppColors.goldLight : AppColors.emeraldMain,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontCardTitle,
                      fontWeight: FontWeight.w900,
                      color: pal.onSurface)),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption,
                        height: 1.35,
                        color: pal.muted)),
              ],
            ]),
      ),
    ]);
    return Semantics(
      liveRegion: true,
      label: message,
      child: compact
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              child: Center(child: isi))
          : PremiumCard(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Center(child: isi),
            ),
    );
  }
}
