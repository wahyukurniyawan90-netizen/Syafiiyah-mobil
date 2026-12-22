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
      body: ResponsiveContent(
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
                        color: AppColors.emeraldDeep,
                        onPressed: () => _setQuery(''),
                      ),
              ),
            ),
            if (q.isEmpty) ...[
              const SizedBox(height: 14),
              _featuredSection(all.length, featured),
            ] else ...[
              const SizedBox(height: 10),
              Text('${items.length} hasil untuk "$q"',
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emeraldDeep)),
              const SizedBox(height: 7),
            ],
            if (q.isNotEmpty && items.isEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: const Text(
                    'Menu tidak ditemukan. Coba kata lain, mis. jurnal, WA, RPP, izin.',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary)),
              )
            else
              for (final group in groups.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 5, top: 2),
                  child: Row(children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [
                          AppColors.emeraldDeep,
                          AppColors.emeraldLight
                        ]),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                            color:
                                AppColors.goldMain.withValues(alpha: 0.6)),
                      ),
                      child: const Icon(Icons.apps_rounded,
                          color: Colors.white, size: 13),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(group.key,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: AppColors.emeraldDeep)),
                    ),
                    Text('${group.value.length}',
                        style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.goldDark)),
                  ]),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFFFFF),
                        Color(0xFFF0F9F4),
                        Color(0xFFFFF8E1)
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: AppColors.goldMain.withValues(alpha: 0.45)),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x14053D2E),
                          blurRadius: 10,
                          offset: Offset(0, 3)),
                    ],
                  ),
                  child: Column(children: [
                    for (var i = 0; i < group.value.length; i++) ...[
                      if (i > 0)
                        const Divider(
                            height: 1,
                            indent: 52,
                            color: AppColors.borderLight),
                      _row(group.value[i]),
                    ],
                  ]),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }

  /// Awal pencarian: beberapa menu penting per peran saja
  /// (maksimal 6 kartu ringkas), sisanya ketik baru muncul.
  Widget _featuredSection(int menuCount, List<MenuFeature> featured) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [
                  AppColors.emeraldDeep,
                  AppColors.emeraldLight
                ]),
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                    color: AppColors.goldMain.withValues(alpha: 0.6)),
              ),
              child: const Icon(Icons.star_rounded,
                  color: Color(0xFFFFD54F), size: 14),
            ),
            const SizedBox(width: 7),
            const Expanded(
              child: Text('Menu Penting',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emeraldDeep)),
            ),
            Text('$menuCount menu',
                style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.goldDark)),
          ]),
          const SizedBox(height: 4),
          const Text('Yang paling penting & sering dipakai untuk peranmu.',
              style:
                  TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: featured.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              mainAxisExtent: 66,
            ),
            itemBuilder: (_, i) => _featuredCard(featured[i]),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
                'Menu lain? Ketik namanya di atas — semua $menuCount menu '
                'peranmu bisa dipanggil dari sini.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: AppColors.textSecondary)),
          ),
        ],
      );

  Widget _featuredCard(MenuFeature f) => InkWell(
        onTap: () => f.open(context, const MenuActions()),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFFFF), Color(0xFFF0F9F4), Color(0xFFFFF8E1)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: AppColors.goldMain.withValues(alpha: 0.5)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x12053D2E),
                  blurRadius: 8,
                  offset: Offset(0, 3)),
            ],
          ),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                    color: AppColors.goldMain.withValues(alpha: 0.55)),
              ),
              child: Icon(f.icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emeraldDeep)),
                  const SizedBox(height: 2),
                  Text(f.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 9.6, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ]),
        ),
      );

  Widget _row(MenuFeature f) => InkWell(
        onTap: () => f.open(context, const MenuActions()),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                    color: AppColors.goldMain.withValues(alpha: 0.55)),
              ),
              child: Icon(f.icon, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                  Text(f.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 10.4, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 18, color: AppColors.textSecondary),
          ]),
        ),
      );
}
