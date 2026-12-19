import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  bool _loading = true;
  String? _errAnn, _errAgenda;
  List<dynamic> _ann = [], _agenda = [];
  String _query = '';
  String _filterAnn = 'Semua'; // Semua/Berita/Pengumuman
  String _filterAgenda = 'Mendatang'; // Mendatang/Lampau/Semua

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    Future<List<dynamic>> safe(Future<List<dynamic>> f, void Function(String) e) async {
      try {
        return await f;
      } catch (err) {
        e(err.toString());
        return [];
      }
    }

    String? ea, eg;
    final res = await Future.wait([
      safe(ApiClient.instance.getAnnouncements(), (s) => ea = s),
      safe(ApiClient.instance.getAgenda(), (s) => eg = s),
    ]);
    if (!mounted) return;
    setState(() {
      _ann = res[0];
      _agenda = res[1];
      _errAnn = ea;
      _errAgenda = eg;
      _loading = false;
    });
  }

  String _fmtDate(String raw) {
    final d = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (d == null) return raw;
    return DateFormat('EEE, d MMM yyyy • HH.mm', 'id_ID').format(d.toLocal());
  }

  bool _match(Map m) {
    if (_query.isEmpty) return true;
    final hay = '${m['title']} ${m['body']} ${m['isi']} ${m['description']} ${m['excerpt']} ${m['location']}'
        .toLowerCase();
    return hay.contains(_query.toLowerCase());
  }

  List<Map<String, dynamic>> _filtered(bool agenda) {
    final src = agenda ? _agenda : _ann;
    var list = src
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where(_match)
        .toList();
    if (!agenda && _filterAnn != 'Semua') {
      list = list.where((m) {
        final berita = (m['category'] ?? '').toString() == 'berita';
        return _filterAnn == 'Berita' ? berita : !berita;
      }).toList();
    }
    if (agenda && _filterAgenda != 'Semua') {
      final now = DateTime.now();
      list = list.where((m) {
        final d = DateTime.tryParse(
            (m['start_at'] ?? m['date'] ?? '').toString().replaceFirst(' ', 'T'));
        if (d == null) return _filterAgenda == 'Mendatang';
        return _filterAgenda == 'Mendatang'
            ? !d.isBefore(DateTime(now.year, now.month, now.day))
            : d.isBefore(DateTime(now.year, now.month, now.day));
      }).toList();
    }
    return list;
  }

  void _detail(Map<String, dynamic> m, bool agenda) {
    final title = (m['title'] ?? 'Informasi').toString();
    final body = (m['body'] ?? m['isi'] ?? m['description'] ?? m['excerpt'] ?? '')
        .toString();
    final date = (m['published_at'] ?? m['start_at'] ?? m['created_at'] ?? '')
        .toString();
    final loc = (m['location'] ?? '').toString();
    final berita = (m['category'] ?? '').toString() == 'berita';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.goldLight),
        ),
        child: MotionEntrance(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            PremiumSheetHeader(
              icon: agenda
                  ? Icons.event_rounded
                  : berita
                      ? Icons.newspaper_rounded
                      : Icons.campaign_rounded,
              title: title,
              subtitle: [
                agenda ? 'Agenda Sekolah' : berita ? 'Berita' : 'Pengumuman',
                if (date.isNotEmpty) _fmtDate(date),
                if (loc.isNotEmpty) loc,
              ].join(' • '),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: SingleChildScrollView(
                child: Text(body.isEmpty ? 'Tidak ada isi tambahan.' : body,
                    style: const TextStyle(fontSize: 12.5, height: 1.5)),
              ),
            ),
            const SizedBox(height: 14),
            Row(children: [
              PremiumCancelButton(
                  label: 'Tutup', onPressed: () => Navigator.pop(ctx)),
              const SizedBox(width: 8),
              Expanded(
                child: PremiumPrimaryButton(
                  label: 'Bagikan',
                  icon: Icons.share_rounded,
                  onPressed: () => Share.share(
                      '$title\n${date.isNotEmpty ? _fmtDate(date) : ''}'
                      '${loc.isNotEmpty ? ' • $loc' : ''}\n\n$body\n\n— Syafiiyah Mobile'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _chips(List<String> opts, String cur, ValueChanged<String> on) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final o in opts) ...[
          ChoiceChip(
            label: Text(o, style: const TextStyle(fontSize: 11)),
            selected: cur == o,
            onSelected: (_) => on(o),
            selectedColor: AppColors.emeraldDeep,
            labelStyle: TextStyle(
                color: cur == o ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w800),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 6),
        ],
      ]),
    );
  }

  Widget _list(bool agenda) {
    final err = agenda ? _errAgenda : _errAnn;
    final items = _filtered(agenda);
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.emeraldDeep,
      child: ListView(
        padding: AppResponsive.pagePadding(context),
        children: [
          if (err != null)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: const Color(0xFFFFF7E6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.goldLight)),
              child: Row(children: [
                const Icon(Icons.cloud_off_rounded,
                    size: 18, color: Color(0xFFB45309)),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                        'Bagian ini gagal dimuat. Tarik ke bawah untuk coba lagi.',
                        style: const TextStyle(fontSize: 11.5))),
              ]),
            ),
          agenda
              ? _chips(['Mendatang', 'Lampau', 'Semua'], _filterAgenda,
                  (v) => setState(() => _filterAgenda = v))
              : _chips(['Semua', 'Berita', 'Pengumuman'], _filterAnn,
                  (v) => setState(() => _filterAnn = v)),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 56),
              child: Column(children: [
                const Icon(Icons.notifications_off_outlined,
                    size: 52, color: AppColors.textMuted),
                const SizedBox(height: 10),
                Text(
                    _query.isNotEmpty
                        ? 'Tidak ada hasil untuk "$_query".'
                        : agenda
                            ? 'Belum ada agenda $_filterAgenda.'
                            : _filterAnn == 'Semua'
                            ? 'Belum ada pengumuman terbaru.'
                            : 'Belum ada ${_filterAnn.toLowerCase()} terbaru.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary)),
              ]),
            )
          else
            for (final m in items) ...[
              _card(m, agenda),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 84),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> m, bool agenda) {
    final title = (m['title'] ?? 'Informasi').toString();
    final desc =
        (m['excerpt'] ?? m['description'] ?? m['body'] ?? m['isi'] ?? '')
            .toString();
    final date = (m['published_at'] ?? m['start_at'] ?? m['created_at'] ?? '')
        .toString();
    final loc = (m['location'] ?? '').toString();
    final berita = (m['category'] ?? '').toString() == 'berita';
    return PressableScale(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _detail(m, agenda),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [
                          AppColors.emeraldDeep,
                          AppColors.emeraldLight
                        ]),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                          agenda
                              ? Icons.event_rounded
                              : berita
                                  ? Icons.newspaper_rounded
                                  : Icons.campaign_rounded,
                          color: Colors.white,
                          size: 18),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                        child: Text(title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 13))),
                    const Icon(Icons.chevron_right_rounded,
                        size: 18, color: AppColors.textMuted),
                  ]),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(desc,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11.1,
                            color: AppColors.textSecondary,
                            height: 1.4)),
                  ],
                  const SizedBox(height: 7),
                  Text(
                    [
                      if (!agenda) berita ? 'Berita' : 'Pengumuman',
                      if (date.isNotEmpty) _fmtDate(date),
                      if (loc.isNotEmpty) loc
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 9.8,
                        fontWeight: FontWeight.w700,
                        color: AppColors.emeraldMain),
                  ),
                ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi & Pengumuman',
            style: TextStyle(fontWeight: FontWeight.w800)),
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppColors.goldLight,
          labelColor: AppColors.goldLight,
          unselectedLabelColor: Colors.white70,
          tabs: const [Tab(text: 'Pengumuman'), Tab(text: 'Agenda Sekolah')],
        ),
      ),
      body: ResponsiveContent(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: premiumFieldDecoration(
                label: 'Cari pengumuman / agenda',
                hint: 'Ketik judul atau isi…',
                icon: Icons.search_rounded,
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.emeraldDeep))
                : TabBarView(
                    controller: _tab, children: [_list(false), _list(true)]),
          ),
        ]),
      ),
    );
  }
}
