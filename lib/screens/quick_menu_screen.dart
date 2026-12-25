import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/premium_form.dart';
import 'menu_registry.dart';

/// Cari Menu Cepat (dari Profil): daftarnya dari registri satu
/// sumber yang sama dengan Pencarian Cepat di Beranda
/// (menu_registry.dart), jadi semua fitur per peran masuk dan
/// fitur baru cukup didaftarkan satu kali di registri. Di awal
/// hanya tampil beberapa menu penting per peran seperti
/// Pencarian Cepat (keputusan Sandi 2026-12-22) — menu lain
/// baru muncul saat mengetik, yang bukan haknya tidak tampil.
/// Tampilan disamakan dengan Pencarian Cepat Beranda
/// (smart_tools_screen.dart): latar premium, kartu premium,
/// baris premium, adaptif terang/gelap.
class QuickMenuScreen extends StatefulWidget {
  const QuickMenuScreen({super.key, this.accessOverride});

  /// Hak peran eksplisit untuk tes/pratinjau; kosong = akun login.
  final MenuAccess? accessOverride;

  @override
  State<QuickMenuScreen> createState() => _QuickMenuScreenState();
}

class _QuickMenuScreenState extends State<QuickMenuScreen> {
  final _controller = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setQuery(String v) {
    _controller.value = TextEditingValue(
      text: v,
      selection: TextSelection.collapsed(offset: v.length),
    );
    setState(() => _q = v);
  }

  @override
  Widget build(BuildContext context) {
    final access = widget.accessOverride ?? MenuAccess.fromApi();
    final all = MenuRegistry.entriesFor(access)
        // Layar ini sendiri tidak perlu dicari dari sini.
        .where((f) => f.id != 'cari_menu')
        .toList();
    final q = _q.trim();
    final items =
        q.isEmpty ? <MenuFeature>[] : all.where((f) => f.matches(q)).toList();
    final featured = MenuRegistry.featuredFor(access)
        .where((f) => f.id != 'cari_menu')
        .toList();
    final groups = <String, List<MenuFeature>>{};
    for (final f in items) {
      groups.putIfAbsent(f.group, () => []).add(f);
    }
    return Scaffold(
      appBar: premiumAppBar(title: 'Cari Menu Cepat'),
      body: PremiumPageBackground(
        child: ResponsiveContent(
          child: ListView(
            padding: AppResponsive.pagePadding(context, bottom: 32),
            children: [
              TextField(
                controller: _controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (v) => setState(() => _q = v),
                decoration: premiumFieldDecoration(
                  label: 'Cari menu',
                  hint: 'Ketik nama menu/fitur… misalnya jurnal, WA, RPP',
                  icon: Icons.search_rounded,
                  suffixIcon: q.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          color: context.premium.iconFg,
                          onPressed: () => _setQuery(''),
                        ),
                ),
              ),
              if (q.isEmpty) ...[
                const SizedBox(height: 14),
                _featuredSection(all.length, featured),
              ] else ...[
                const SizedBox(height: 10),
                PremiumSectionTitle(
                    icon: Icons.search_rounded,
                    title: '${items.length} hasil untuk "$q"'),
                const SizedBox(height: 7),
              ],
              if (q.isNotEmpty && items.isEmpty)
                const PremiumEmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Menu tidak ditemukan',
                  message: 'Coba kata lain, mis. jurnal, WA, RPP, izin.',
                )
              else
                for (final group in groups.entries) ...[
                  _groupHeader(group.key, group.value.length),
                  PremiumCard(
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      for (var i = 0; i < group.value.length; i++) ...[
                        if (i > 0)
                          Divider(
                              height: 1,
                              indent: 58,
                              color: context.premium.border),
                        _row(group.value[i]),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _groupHeader(String title, int count) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: 2),
        child: Row(children: [
          Expanded(
            child:
                PremiumSectionTitle(icon: Icons.apps_rounded, title: title),
          ),
          Text('$count',
              style: TextStyle(
                  fontSize: AppSizes.fontCaption,
                  fontWeight: FontWeight.w800,
                  color: context.isDark
                      ? AppColors.goldLight
                      : AppColors.goldDark)),
        ]),
      );

  /// Awal pencarian: beberapa menu penting per peran saja
  /// (maksimal 6 kartu ringkas), sisanya ketik baru muncul.
  Widget _featuredSection(int menuCount, List<MenuFeature> featured) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Expanded(
              child: PremiumSectionTitle(
                  icon: Icons.star_rounded,
                  title: 'Menu Penting',
                  subtitle:
                      'Yang paling penting & sering dipakai untuk peranmu.'),
            ),
            Text('$menuCount menu',
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    fontWeight: FontWeight.w800,
                    color: context.isDark
                        ? AppColors.goldLight
                        : AppColors.goldDark)),
          ]),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final f in featured)
                  SizedBox(width: w, child: _featuredCard(f)),
              ],
            );
          }),
          const SizedBox(height: 12),
          Center(
            child: Text(
                'Menu lain? Ketik namanya di atas — semua $menuCount menu '
                'peranmu bisa dipanggil dari sini.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    height: 1.4,
                    color: context.premium.muted)),
          ),
        ],
      );

  Widget _featuredCard(MenuFeature f) => PremiumCard(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
        onTap: () => f.open(context, const MenuActions()),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(children: [
            PremiumSoftIcon(icon: f.icon, size: 36),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: AppSizes.chipFont,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                          color: context.premium.onSurface)),
                  const SizedBox(height: 2),
                  Text(f.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: AppSizes.fontBadge,
                          color: context.premium.muted)),
                ],
              ),
            ),
          ]),
        ),
      );

  Widget _row(MenuFeature f) => PremiumListRow(
        icon: f.icon,
        title: f.title,
        subtitle: f.subtitle,
        onTap: () => f.open(context, const MenuActions()),
      );
}
