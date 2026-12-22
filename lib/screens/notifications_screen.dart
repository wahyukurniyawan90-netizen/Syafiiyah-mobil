import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';
import '../core/text_clean.dart';
import '../widgets/genz_premium.dart';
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
                          style: const TextStyle(fontSize: 12, height: 1.55)),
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

  Widget _chips(Map<String, int> opts, String cur, ValueChanged<String> on) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final e in opts.entries) ...[
          PressableScale(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(99),
                onTap: () => on(e.key),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: cur == e.key
                          ? const LinearGradient(
                              colors: [
                                  AppColors.emeraldDeep,
                                  Color(0xFF0B7A5C),
                                ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight)
                          : null,
                      color: cur == e.key ? null : Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color: cur == e.key
                              ? AppColors.goldLight
                              : AppColors.borderLight),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.emeraldDeep
                              .withValues(alpha: cur == e.key ? 0.22 : 0.05),
                          blurRadius: cur == e.key ? 12 : 6,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (cur == e.key) ...[
                        const Icon(Icons.check_rounded,
                            size: 11, color: AppColors.goldLight),
                        const SizedBox(width: 4),
                      ],
                      Text(e.key,
                          style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: cur == e.key
                                  ? Colors.white
                                  : AppColors.textSecondary)),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: cur == e.key
                              ? AppColors.goldLight
                              : AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text('${e.value}',
                            style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                color: cur == e.key
                                    ? AppColors.emeraldDark
                                    : AppColors.emeraldMain)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
        ],
      ]),
    );
  }

  String _groupLabel(DateTime? d, bool agenda) {
    if (d == null) return 'Tanpa tanggal';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == -1) return 'Kemarin';
    if (diff == 1) return 'Besok';
    if (agenda) return diff > 1 ? 'Mendatang' : 'Lampau';
    return diff > 0 ? 'Mendatang' : 'Lebih lama';
  }

  Widget _groupHeader(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 4),
      child: Row(children: [
        Container(
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
                colors: [AppColors.goldDark, AppColors.goldLight]),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        Text(label.toUpperCase(),
            style: const TextStyle(
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
                color: AppColors.emeraldMain)),
        const SizedBox(width: 9),
        Expanded(
          child: Container(
            height: 1.2,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                AppColors.goldMain.withValues(alpha: 0.55),
                AppColors.emeraldLight.withValues(alpha: 0.0),
              ]),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _iconTile(_Kind kind) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: kind.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.goldLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: kind.deep.withValues(alpha: 0.35),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(children: [
        Positioned(
          top: -6,
          left: -5,
          child: Container(
            width: 17,
            height: 17,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.28),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Center(child: Icon(kind.icon, color: Colors.white, size: 15)),
        Positioned(
          right: 3.5,
          bottom: 3.5,
          child: Container(
            width: 3,
            height: 3,
            decoration: const BoxDecoration(
                color: AppColors.goldLight, shape: BoxShape.circle),
          ),
        ),
      ]),
    );
  }

  Widget _kindChip(_Kind kind) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: kind.soft,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: kind.deep.withValues(alpha: 0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(kind.icon, size: 8.5, color: kind.deep),
        const SizedBox(width: 4),
        Text(kind.label,
            style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.w900,
                color: kind.deep,
                letterSpacing: 0.2)),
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
    return GenZEntrance(
      index: index,
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _detail(m, agenda),
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 3.5, 7, 3.5),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white,
                    kind.soft.withValues(alpha: 0.55),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.goldLight.withValues(alpha: 0.75)),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.emeraldDeep.withValues(alpha: 0.11),
                    blurRadius: 9,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: AppColors.goldMain.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 3,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [...kind.gradient, AppColors.goldLight],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(width: 7),
                  if (image.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(image,
                          cacheWidth: 120,
                          cacheHeight: 120,
                          width: 30,
                          height: 30,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _iconTile(kind)),
                    )
                  else
                    _iconTile(kind),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          _kindChip(kind),
                          if (date != null) ...[
                            const SizedBox(width: 5),
                            const Icon(Icons.schedule_rounded,
                                size: 9.5, color: AppColors.goldDark),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                formatDateId(date),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 8.3,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textMuted),
                              ),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 2.5),
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 10.8,
                                height: 1.2,
                                color: AppColors.textPrimary)),
                        if (desc.isNotEmpty || loc.isNotEmpty) ...[
                          const SizedBox(height: 1.5),
                          Text(
                              [
                                if (loc.isNotEmpty) loc,
                                if (desc.isNotEmpty) desc,
                              ].join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 9.5,
                                  color: AppColors.textSecondary,
                                  height: 1.25)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        kind.soft,
                        Colors.white,
                      ], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      shape: BoxShape.circle,
                      border:
                          Border.all(color: kind.deep.withValues(alpha: 0.3)),
                    ),
                    child: Icon(Icons.chevron_right_rounded,
                        size: 12, color: kind.deep),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Map<String, int> _counts(bool agenda) {
    final src = (agenda ? _agenda : _ann)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where(_match)
        .toList();
    if (!agenda) {
      return {
        'Semua': src.length,
        'Berita': src.where((m) => _kindOf(m, false) == _Kind.berita).length,
        'Pengumuman':
            src.where((m) => _kindOf(m, false) == _Kind.pengumuman).length,
      };
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    bool upcoming(Map m) {
      final d = _dateOf(m, true);
      if (d == null) return true;
      return !DateTime(d.year, d.month, d.day).isBefore(today);
    }

    return {
      'Mendatang': src.where(upcoming).length,
      'Lampau': src.where((m) => !upcoming(m)).length,
      'Semua': src.length,
    };
  }

  Widget _emptyState(bool agenda) {
    final title = _query.isNotEmpty
        ? 'Tidak ada hasil'
        : agenda
            ? 'Belum ada agenda ${_filterAgenda.toLowerCase()}'
            : _filterAnn == 'Semua'
                ? 'Belum ada pengumuman terbaru'
                : 'Belum ada ${_filterAnn.toLowerCase()} terbaru';
    return GenZEntrance(
      index: 0,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 168),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              AppColors.emeraldDark,
              AppColors.emeraldDeep,
              Color(0xFF0B7A5C),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.goldLight, width: 1.1),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldDeep.withValues(alpha: 0.18),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(children: [
          Positioned(
            top: -46,
            right: -34,
            child: Container(
              width: 132,
              height: 132,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppColors.goldLight.withValues(alpha: 0.35),
                    width: 1.2),
              ),
            ),
          ),
          Positioned(
            top: -22,
            right: -10,
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
            ),
          ),
          Positioned(
            bottom: -52,
            left: -40,
            child: Container(
              width: 128,
              height: 128,
              decoration: BoxDecoration(
                color: AppColors.goldMain.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: Stack(alignment: Alignment.center, children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color:
                                  AppColors.goldLight.withValues(alpha: 0.45)),
                        ),
                      ),
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.09),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22)),
                        ),
                      ),
                      for (final o in const [
                        Offset(0, -32),
                        Offset(28, 15),
                        Offset(-28, 15),
                      ])
                        Transform.translate(
                          offset: o,
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(colors: [
                                AppColors.goldDark,
                                AppColors.goldLight
                              ]),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      Container(
                        width: 38,
                        height: 34,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.goldDark,
                              AppColors.goldMain,
                              AppColors.goldLight
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.65),
                              width: 1.4),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.goldMain.withValues(alpha: 0.45),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.notifications_none_rounded,
                            size: 19, color: AppColors.emeraldDark),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                          color: Colors.white)),
                  const SizedBox(height: 5),
                  Text(
                    _query.isNotEmpty
                        ? 'Tidak ada kabar untuk "$_query". Coba kata lain.'
                        : 'Kabar sekolah terbaru akan tampil di sini\nbegitu diterbitkan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 9.5,
                        height: 1.35,
                        color: Colors.white.withValues(alpha: 0.78)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      _glassChip(
                          Icons.campaign_rounded, '${_ann.length} Pengumuman'),
                      _glassChip(
                          Icons.event_rounded, '${_agenda.length} Agenda'),
                    ],
                  ),
                ]),
          ),
        ]),
      ),
    );
  }

  Widget _glassChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.55)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 10, color: AppColors.goldLight),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(
                fontSize: 8.8,
                fontWeight: FontWeight.w800,
                color: Colors.white)),
      ]),
    );
  }

  Widget _list(bool agenda) {
    final err = agenda ? _errAgenda : _errAnn;
    final items = _filtered(agenda);
    final children = <Widget>[
      if (err != null)
        const OfflineBanner(
            label: 'Bagian ini gagal dimuat. Tarik ke bawah untuk coba lagi.'),
      _chips(_counts(agenda), agenda ? _filterAgenda : _filterAnn,
          (v) => setState(() => agenda ? _filterAgenda = v : _filterAnn = v)),
      const SizedBox(height: 0),
    ];
    if (items.isEmpty) {
      children.add(const SizedBox(height: 6));
      children.add(_emptyState(agenda));
    } else {
      String? lastGroup;
      for (var i = 0; i < items.length; i++) {
        final g = _groupLabel(_dateOf(items[i], agenda), agenda);
        if (g != lastGroup) {
          children.add(_groupHeader(g));
          lastGroup = g;
        }
        children.add(_card(items[i], agenda, i));
        children.add(const SizedBox(height: 5));
      }
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.emeraldDeep,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppResponsive.pagePadding(context, top: 4, bottom: 20),
        children: children,
      ),
    );
  }

  Widget _header() {
    final total = _ann.length + _agenda.length;
    final berita = _ann
        .whereType<Map>()
        .where(
            (m) => _kindOf(Map<String, dynamic>.from(m), false) == _Kind.berita)
        .length;
    final pengumuman = _ann.length - berita;
    // Header ringkas ~setengah tinggi sebelumnya (perintah Khalisa
    // 2026-12-22): 2 baris saja — judul+ringkasan, lalu cari+tab
    // sejajar. Visual tipis, area sentuh tetap 48dp.
    return LivingGradient(
      colors: const [
        AppColors.emeraldDark,
        AppColors.emeraldDeep,
        Color(0xFF0B7A5C),
      ],
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
      borderColor: AppColors.goldLight.withValues(alpha: 0.65),
      shadowColor: AppColors.emeraldDeep.withValues(alpha: 0.35),
      goldBottomLine: true,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 6, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                if (Navigator.of(context).canPop())
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded,
                        color: Colors.white, size: 18),
                    tooltip: 'Kembali',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 48),
                  ),
                Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.goldDark,
                        AppColors.goldMain,
                        AppColors.goldLight
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(9),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.6)),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.goldMain.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.notifications_active_rounded,
                      color: AppColors.emeraldDark, size: 14),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Notifikasi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.2)),
                      Text(
                        _loading
                            ? 'Memuat kabar sekolah…'
                            : '$total kabar • $pengumuman pengumuman • '
                                '$berita berita • ${_agenda.length} agenda',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 8.5,
                            height: 1.2),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _seeded ? null : _load,
                  icon: const Icon(Icons.refresh_rounded,
                      color: AppColors.goldLight, size: 17),
                  tooltip: 'Muat ulang',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
              ]),
              Row(children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: Center(
                      child: TextField(
                        onChanged: (v) => setState(() => _query = v.trim()),
                        style: const TextStyle(
                            fontSize: 10.5, color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Cari kabar…',
                          hintStyle: const TextStyle(
                              fontSize: 10, color: AppColors.textMuted),
                          prefixIcon: const Icon(Icons.search_rounded,
                              size: 15, color: AppColors.emeraldMain),
                          prefixIconConstraints:
                              const BoxConstraints(minWidth: 32, minHeight: 32),
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 9),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.97),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                                color: AppColors.goldLight, width: 0.9),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                                color: AppColors.goldMain, width: 1.4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                SizedBox(
                  width: 172,
                  height: 48,
                  child: Center(
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldDark.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.4)),
                      ),
                      child: TabBar(
                        controller: _tab,
                        indicator: BoxDecoration(
                          gradient: const LinearGradient(colors: [
                            AppColors.goldDark,
                            AppColors.goldMain,
                            AppColors.goldLight,
                          ]),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        dividerColor: Colors.transparent,
                        labelColor: AppColors.emeraldDark,
                        unselectedLabelColor: Colors.white,
                        labelStyle: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(
                                fontSize: 9.5, fontWeight: FontWeight.w900),
                        labelPadding: EdgeInsets.zero,
                        unselectedLabelStyle: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(
                                fontSize: 9.5, fontWeight: FontWeight.w700),
                        tabs: const [
                          Tab(
                              height: 31,
                              child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.campaign_rounded, size: 12),
                                    SizedBox(width: 3),
                                    Flexible(
                                        child: Text('Pengumuman',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis)),
                                  ])),
                          Tab(
                              height: 31,
                              child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.event_rounded, size: 12),
                                    SizedBox(width: 3),
                                    Flexible(
                                        child: Text('Agenda',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis)),
                                  ])),
                        ],
                      ),
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEDF5F0),
      body: Stack(children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFE3F0E8),
                  Color(0xFFF7FAF7),
                  Color(0xFFFFF8E8),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),
        const Positioned.fill(child: CustomPaint(painter: _DotPainter())),
        ResponsiveContent(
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
                      child: CircularProgressIndicator(
                          color: AppColors.emeraldDeep))
                  : TabBarView(
                      controller: _tab, children: [_list(false), _list(true)]),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Titik geometri sangat samar di latar halaman.
class _DotPainter extends CustomPainter {
  const _DotPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()..color = AppColors.goldMain.withValues(alpha: 0.10);
    final green = Paint()
      ..color = AppColors.emeraldMain.withValues(alpha: 0.07);
    const step = 26.0;
    var row = 0;
    for (var y = 14.0; y < size.height; y += step, row++) {
      for (var x = (row.isEven ? 14.0 : 27.0); x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.4, row.isEven ? green : gold);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
