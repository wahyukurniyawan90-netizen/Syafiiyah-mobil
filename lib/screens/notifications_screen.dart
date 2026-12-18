import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _failed = false;
  bool _loading = true;
  List<dynamic> _announcements = [];
  List<dynamic> _agendas = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await Future.wait([
        ApiClient.instance.getAnnouncements(),
        ApiClient.instance.getAgenda(),
      ]);
      if (!mounted) return;
      setState(() {
        _failed = false;
        _announcements = res[0];
        _agendas = res[1];
        _loading = false;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _failed = true;
          _loading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi & Pengumuman',
            style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.goldLight,
          labelColor: AppColors.goldLight,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Pengumuman'),
            Tab(text: 'Agenda Sekolah'),
          ],
        ),
      ),
      body: ResponsiveContent(
        child: _failed && !_loading
            ? Center(
                child: TextButton(
                    onPressed: _load,
                    child: const Text(
                        "Gagal memuat informasi. Ketuk untuk mencoba lagi.")))
            : _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.emeraldDeep))
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildList(_announcements, isAgenda: false),
                      _buildList(_agendas, isAgenda: true),
                    ],
                  ),
      ),
    );
  }

  Widget _buildList(List<dynamic> items, {required bool isAgenda}) {
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.emeraldDeep,
      child: items.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(32),
              children: [
                const SizedBox(height: 58),
                const Icon(Icons.notifications_off_outlined,
                    size: 52, color: AppColors.textMuted),
                const SizedBox(height: 10),
                Text(
                  isAgenda
                      ? 'Belum ada agenda sekolah.'
                      : 'Belum ada pengumuman terbaru.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            )
          : ListView.separated(
              padding: AppResponsive.pagePadding(context),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final item = Map<String, dynamic>.from(items[i] as Map);
                final title = (item['title'] ?? 'Informasi').toString();
                final desc =
                    (item['excerpt'] ?? item['description'] ?? '').toString();
                final date = (item['published_at'] ??
                        item['start_at'] ??
                        item['created_at'] ??
                        '')
                    .toString();
                final loc = (item['location'] ?? '').toString();
                final isBerita =
                    (item['category'] ?? '').toString() == 'berita';
                return Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isAgenda
                                ? Icons.event_rounded
                                : isBerita
                                    ? Icons.newspaper_rounded
                                    : Icons.campaign_rounded,
                            color: AppColors.emeraldMain,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          desc,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.1,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 7),
                      Text(
                        [
                          if (!isAgenda) isBerita ? 'Berita' : 'Pengumuman',
                          if (date.isNotEmpty) date,
                          if (loc.isNotEmpty) loc
                        ]
                            .join(' • '),
                        style: const TextStyle(
                          fontSize: 9.8,
                          fontWeight: FontWeight.w700,
                          color: AppColors.emeraldMain,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
