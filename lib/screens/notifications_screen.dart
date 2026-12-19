import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../core/text_clean.dart';
import '../widgets/offline_banner.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';

/// Notifikasi & Pengumuman — premium hijau-emas kompak ala iOS
/// (redesign perintah Sandi 2026-12-19): header gradasi melengkung,
/// pencarian kaca, tab pil, kartu per jenis dengan ikon+warna beda
/// (Berita emas, Pengumuman hijau, Agenda biru-hijau), isi bersih
/// tanpa HTML, tanggal Indonesia, animasi masuk halus.
/// Fungsi tetap: cari, filter, ketuk detail, bagikan, offline.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen(
      {super.key, this.seedAnnouncements, this.seedAgenda});

  /// Hanya pratinjau/tes (data contoh berlabel di pratinjau).
  final List<Map<String, dynamic>>? seedAnnouncements;
  final List<Map<String, dynamic>>? seedAgenda;

  @override
  State<NotificationsScreen> createState() => NotificationsScreenState();
}

enum _Kind { berita, pengumuman, agenda }

extension on _Kind {
  String get label => switch (this) {
        _Kind.berita => 'Berita',
        _Kind.pengumuman => 'Pengumuman',
        _Kind.agenda => 'Agenda',
      };
  IconData get icon => switch (this) {
        _Kind.berita => Icons.newspaper_rounded,
        _Kind.pengumuman => Icons.campaign_rounded,
        _Kind.agenda => Icons.event_rounded,
      };
  List<Color> get gradient => switch (this) {
        _Kind.berita => const [Color(0xFFB45309), Color(0xFFF59E0B)],
        _Kind.pengumuman => const [
            AppColors.emeraldDeep,
            AppColors.emeraldLight
          ],
        _Kind.agenda => const [Color(0xFF0F766E), Color(0xFF2DD4BF)],
      };
  Color get soft => switch (this) {
        _Kind.berita => AppColors.goldSoft,
        _Kind.pengumuman => AppColors.emeraldSoft,
        _Kind.agenda => const Color(0xFFCCFBF1),
      };
  Color get deep => gradient.first;
}

class NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  bool _loading = true;
  String? _errAnn, _errAgenda;
  bool _offline = false;
  DateTime? _savedAt;
  List<dynamic> _ann = [], _agenda = [];
  String _query = '';
  String _filterAnn = 'Semua'; // Semua/Berita/Pengumuman
  String _filterAgenda = 'Mendatang'; // Mendatang/Lampau/Semua

  bool get _seeded =>
      widget.seedAnnouncements != null || widget.seedAgenda != null;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    if (_seeded) {
      _ann = widget.seedAnnouncements ?? [];
      _agenda = widget.seedAgenda ?? [];
      _loading = false;
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  bool _refreshing = false;

  /// Dibuka lagi dari tab: data lama tetap tampil, segarkan di
  /// latar tanpa spinner layar penuh (anti delay 2026-12-20).
  void refreshInBackground() {
    if (_seeded || _loading || _refreshing) return;
    _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (_seeded || _refreshing) return;
    _refreshing = true;
    if (!silent) setState(() => _loading = true);
    Future<List<dynamic>> safe(
        String key, Future<List<dynamic>> f, void Function(String) e) async {
      try {
        final data = await f;
        await OfflineCache.save(key, data);
        return data;
      } catch (err) {
        e(err.toString());
        return OfflineCache.loadList(key);
      }
    }

    String? ea, eg;
    final res = await Future.wait([
      safe('announcements', ApiClient.instance.getAnnouncements(),
          (s) => ea = s),
      safe('agenda', ApiClient.instance.getAgenda(), (s) => eg = s),
    ]);
    final offline = ea != null || eg != null;
    DateTime? saved;
    if (offline) {
      for (final k in ['announcements', 'agenda']) {
        final t = await OfflineCache.savedAt(k);
        if (t != null && (saved == null || t.isBefore(saved))) saved = t;
      }
    }
    _refreshing = false;
    if (!mounted) return;
    setState(() {
      _ann = res[0];
      _agenda = res[1];
      _errAnn = res[0].isEmpty ? ea : null;
      _errAgenda = res[1].isEmpty ? eg : null;
      _offline = offline && (res[0].isNotEmpty || res[1].isNotEmpty);
      _savedAt = saved;
      _loading = false;
    });
  }

  _Kind _kindOf(Map m, bool agenda) {
    if (agenda) return _Kind.agenda;
    final cat = (m['category'] ?? m['kategori'] ?? m['type'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    return (cat == 'berita' || cat == 'news') ? _Kind.berita : _Kind.pengumuman;
  }

  /// Isi rantai body/isi/excerpt/description: yang pertama terisi
  /// (string kosong tidak memblokir field berikutnya).
  String _bodyOf(Map m) {
    for (final k in ['body', 'isi', 'excerpt', 'description', 'content']) {
      final v = stripHtml(m[k]);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  String _imageOf(Map m) => ApiClient.resolveMediaUrl(
      (m['image'] ?? m['photo_url'] ?? m['image_url'] ?? '').toString());

  DateTime? _dateOf(Map m, bool agenda) => dateOfFields(
      m,
      agenda
          ? agendaDateKeys
          : ['published_at', 'created_at', 'start_at', 'date']);

  bool _match(Map m) {
    if (_query.isEmpty) return true;
    final hay = [
      cleanField(m, ['title', 'judul']),
      stripHtmlInline(_bodyOf(m)),
      cleanField(m, ['location', 'tempat']),
    ].join(' ').toLowerCase();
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
      list = list.where((m) => _kindOf(m, false).label == _filterAnn).toList();
    }
    if (agenda && _filterAgenda != 'Semua') {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      list = list.where((m) {
        final d = _dateOf(m, true);
        if (d == null) return _filterAgenda == 'Mendatang';
        final day = DateTime(d.year, d.month, d.day);
        return _filterAgenda == 'Mendatang'
            ? !day.isBefore(today)
            : day.isBefore(today);
      }).toList();
    }
    // Agenda mendatang terdekat dulu; pengumuman/berita terbaru dulu.
    list.sort((a, b) {
      final da = _dateOf(a, agenda);
      final db = _dateOf(b, agenda);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return agenda && _filterAgenda == 'Mendatang'
          ? da.compareTo(db)
          : db.compareTo(da);
    });
    return list;
  }

  void _detail(Map<String, dynamic> m, bool agenda) {
    final kind = _kindOf(m, agenda);
    final title = cleanField(m, ['title', 'judul'], 'Informasi');
    final body = _bodyOf(m);
    final image = _imageOf(m);
    final date = _dateOf(m, agenda);
    final loc = cleanField(m, ['location', 'tempat']);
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
              icon: kind.icon,
              title: title,
              subtitle: [
                kind.label,
                if (date != null) formatDateId(date),
                if (loc.isNotEmpty) loc,
              ].join(' • '),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (image.isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(image,
                              cacheWidth: 720,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink()),
                        ),
                        const SizedBox(height: 10),
                      ],
                      Text(body.isEmpty ? 'Tidak ada isi tambahan.' : body,
                          style: const TextStyle(fontSize: 12.5, height: 1.55)),
                    ]),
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
                      '$title\n${date != null ? formatDateId(date) : ''}'
                      '${loc.isNotEmpty ? ' • $loc' : ''}\n\n$body'
                      '\n\n— Syafiiyah Mobile'),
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
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
                color: cur == o ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w800),
            side: BorderSide(
                color: cur == o ? AppColors.goldLight : AppColors.borderLight),
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 6),
        ],
      ]),
    );
  }

  Widget _kindChip(_Kind kind) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: kind.soft,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: kind.deep.withValues(alpha: 0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(kind.icon, size: 11, color: kind.deep),
        const SizedBox(width: 4),
        Text(kind.label,
            style: TextStyle(
                fontSize: 9.5, fontWeight: FontWeight.w900, color: kind.deep)),
      ]),
    );
  }

  Widget _card(Map<String, dynamic> m, bool agenda, int index) {
    final kind = _kindOf(m, agenda);
    final title = cleanField(m, ['title', 'judul'], 'Informasi');
    final desc = cleanField(m, ['excerpt', 'description', 'body', 'isi']);
    final image = _imageOf(m);
    final date = _dateOf(m, agenda);
    final loc = cleanField(m, ['location', 'tempat']);
    return MotionEntrance(
      fromOffset: Offset(0, 10 + (index % 4) * 3),
      child: PressableScale(
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _detail(m, agenda),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderLight),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.emeraldDeep.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (image.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.network(image,
                          cacheWidth: 156,
                          cacheHeight: 156,
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  gradient:
                                      LinearGradient(colors: kind.gradient),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(kind.icon,
                                    color: Colors.white, size: 20),
                              )),
                    )
                  else
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: kind.gradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.goldLight),
                      ),
                      child: Icon(kind.icon, color: Colors.white, size: 20),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          _kindChip(kind),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              date == null ? '' : formatDateId(date),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMuted),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 5),
                        Text(title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                height: 1.25,
                                color: AppColors.textPrimary)),
                        if (desc.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(desc,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11.1,
                                  color: AppColors.textSecondary,
                                  height: 1.4)),
                        ],
                        if (loc.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Row(children: [
                            const Icon(Icons.place_rounded,
                                size: 13, color: AppColors.emeraldMain),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(loc,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 10.3,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.emeraldMain)),
                            ),
                          ]),
                        ],
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Icon(Icons.chevron_right_rounded,
                        size: 18, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _list(bool agenda) {
    final err = agenda ? _errAgenda : _errAnn;
    final items = _filtered(agenda);
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.emeraldDeep,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppResponsive.pagePadding(context, top: 8, bottom: 28),
        children: [
          if (err != null)
            const OfflineBanner(
                label:
                    'Bagian ini gagal dimuat. Tarik ke bawah untuk coba lagi.'),
          agenda
              ? _chips(['Mendatang', 'Lampau', 'Semua'], _filterAgenda,
                  (v) => setState(() => _filterAgenda = v))
              : _chips(['Semua', 'Berita', 'Pengumuman'], _filterAnn,
                  (v) => setState(() => _filterAnn = v)),
          const SizedBox(height: 9),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 52),
              child: Column(children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [
                      AppColors.emeraldDeep,
                      AppColors.emeraldLight
                    ]),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.notifications_off_outlined,
                      size: 30, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  _query.isNotEmpty
                      ? 'Tidak ada hasil untuk "$_query".'
                      : agenda
                          ? 'Belum ada agenda ${_filterAgenda.toLowerCase()}.'
                          : _filterAnn == 'Semua'
                              ? 'Belum ada pengumuman terbaru.'
                              : 'Belum ada ${_filterAnn.toLowerCase()} terbaru.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
              ]),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              _card(items[i], agenda, i),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  Widget _header() {
    final total = _ann.length + _agenda.length;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.emeraldDark,
            AppColors.emeraldDeep,
            Color(0xFF0B7A5C)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                if (Navigator.of(context).canPop())
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white),
                    tooltip: 'Kembali',
                    visualDensity: VisualDensity.compact,
                  ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.goldLight),
                  ),
                  child: const Icon(Icons.notifications_active_rounded,
                      color: AppColors.goldLight, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Notifikasi & Pengumuman',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900)),
                      Text(
                        _loading
                            ? 'Memuat kabar sekolah…'
                            : '$total kabar • berita, pengumuman & agenda',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _seeded ? null : _load,
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  tooltip: 'Muat ulang',
                ),
              ]),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: 'Cari berita, pengumuman, agenda…',
                  hintStyle: const TextStyle(fontSize: 12),
                  prefixIcon: const Icon(Icons.search_rounded,
                      size: 19, color: AppColors.emeraldMain),
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.96),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                        color: AppColors.goldLight, width: 0.8),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        const BorderSide(color: AppColors.goldMain, width: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.25)),
                ),
                child: TabBar(
                  controller: _tab,
                  indicator: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [AppColors.goldMain, AppColors.goldLight]),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: AppColors.emeraldDark,
                  unselectedLabelColor: Colors.white,
                  labelStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w900),
                  unselectedLabelStyle: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                  tabs: const [
                    Tab(height: 38, text: 'Pengumuman'),
                    Tab(height: 38, text: 'Agenda Sekolah'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ResponsiveContent(
        child: Column(children: [
          _header(),
          if (_offline)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: OfflineBanner(savedAt: _savedAt, onRetry: _load),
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
