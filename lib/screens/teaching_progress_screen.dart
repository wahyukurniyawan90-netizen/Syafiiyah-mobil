import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/premium_form.dart';
import 'modul_ajar_screen.dart';
import 'teacher_work_screen.dart';

/// Pantauan Arah Mengajar (ide Sandi 2026-12-23).
/// Modul Ajar = rencana bab, Jurnal = bukti terakhir sampai bab
/// berapa. Guru ingat pembahasan terakhir, ada tugas atau tidak,
/// dan bisa memantau kinerjanya sendiri per mapel-kelas.
class TeachingProgressScreen extends StatefulWidget {
  const TeachingProgressScreen({super.key, this.seedData});

  /// Data contoh untuk tes/screenshot (berlabel di layar).
  final Map<String, dynamic>? seedData;

  @override
  State<TeachingProgressScreen> createState() => _TeachingProgressScreenState();
}

class _TeachingProgressScreenState extends State<TeachingProgressScreen> {
  bool _loading = true;
  String? _error;
  bool _menungguServer = false;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data =
          widget.seedData ?? await ApiClient.instance.getTeachingProgress();
      if (!mounted) return;
      setState(() {
        _summary = data['summary'] is Map
            ? Map<String, dynamic>.from(data['summary'] as Map)
            : {};
        _items = _list(data['items']);
        _menungguServer = false;
        _loading = false;
      });
    } catch (_) {
      // Jalur server belum ter-deploy: tampilkan rencana dari
      // Modul Ajar yang sudah live, jurnal jujur menunggu server.
      try {
        final modul = await ApiClient.instance.getModulAjar();
        if (!mounted) return;
        final modules = _list(modul['modules']);
        final items = <Map<String, dynamic>>[];
        for (final a in _list(modul['assignments'])) {
          final mine = modules
              .where((m) =>
                  _int(m['id_mapel']) == _int(a['id_mapel']) &&
                  _int(m['id_kelas']) == _int(a['id_kelas']))
              .toList();
          items.add({
            'subject_name': a['nama_mapel'],
            'subject_code': a['kode_mapel'],
            'class_name': a['nama_kelas'],
            'planned': mine
                .map((m) => {
                      'title': m['title'],
                      'meeting_count': m['meeting_count'],
                      'status': m['status'],
                    })
                .toList(),
            'planned_meetings':
                mine.fold<int>(0, (s, m) => s + _int(m['meeting_count'])),
            'journal_count': null,
            'last_journal': null,
          });
        }
        setState(() {
          _items = items;
          _summary = {
            'modules_total': modules.length,
            'modules_published':
                modules.where((m) => m['status'] == 'published').length,
          };
          _menungguServer = true;
          _loading = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _error = 'Data pantauan belum bisa dimuat. Coba lagi nanti.';
          _loading = false;
        });
      }
    }
  }

  Map<String, dynamic>? get _terakhir {
    Map<String, dynamic>? best;
    for (final item in _items) {
      final j = item['last_journal'];
      if (j is! Map) continue;
      final cur = Map<String, dynamic>.from(j);
      cur['subject_name'] = item['subject_name'];
      cur['class_name'] = item['class_name'];
      if (best == null || '${cur['date']}'.compareTo('${best['date']}') > 0) {
        best = cur;
      }
    }
    return best;
  }

  String _tanggal(dynamic v) {
    final d = DateTime.tryParse('${v ?? ''}');
    if (d == null) return '${v ?? '-'}';
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    return '${d.day} ${bulan[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Pantauan Arah Mengajar'),
      body: PremiumPageBackground(
        child: _loading
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: _loadingCard('Memuat pantauan arah…'),
                ),
              )
            : _error != null
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(14, 24, 14, 24),
                    children: [
                      _kosong(Icons.cloud_off_rounded, _error!,
                          actionLabel: 'Muat Ulang',
                          actionIcon: Icons.refresh_rounded,
                          onAction: _load),
                    ],
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(13, 9, 13, 20),
                      children: [
                        if (widget.seedData != null) _labelContoh(),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text('Rencana bab • bukti jurnal • tugas',
                              style: TextStyle(
                                  fontSize: AppSizes.fontCaption,
                                  fontWeight: FontWeight.w700,
                                  color: context.premium.muted)),
                        ),
                        _ringkasan(),
                        if (_menungguServer) _bannerMenunggu(),
                        const SizedBox(height: 8),
                        _terakhirCard(),
                        const SizedBox(height: 10),
                        _judulBagian('Per Mapel • Kelas',
                            'Rencana dari Modul Ajar, bukti dari Jurnal.'),
                        const SizedBox(height: 8),
                        if (_items.isEmpty)
                          _kosong(
                              Icons.route_rounded,
                              'Belum ada mapel-kelas yang diampu terbaca. '
                              'Isi Modul Ajar dan Jurnal, arah mengajar '
                              'akan tampil di sini.')
                        else
                          ..._items.map(_itemCard),
                        const SizedBox(height: 4),
                        Row(children: [
                          Expanded(child: _tombol(false)),
                          const SizedBox(width: 8),
                          Expanded(child: _tombol(true)),
                        ]),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _tombol(bool utama) => Builder(builder: (context) {
        final pal = context.premium;
        final label = utama ? 'Isi Jurnal' : 'Modul Ajar';
        return Semantics(
          button: true,
          label: label,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => utama
                      ? const TeacherWorkScreen()
                      : const ModulAjarScreen())),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: utama
                        ? const [
                            AppColors.emeraldDeep,
                            AppColors.emeraldLight
                          ]
                        : [
                            AppColors.goldDark
                                .withValues(alpha: pal.dark ? 0.30 : 0.13),
                            AppColors.goldMain
                                .withValues(alpha: pal.dark ? 0.12 : 0.08),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: utama
                          ? AppColors.goldLight.withValues(alpha: 0.8)
                          : AppColors.goldDark
                              .withValues(alpha: pal.dark ? 0.55 : 0.4)),
                ),
                child: Row(children: [
                  if (utama)
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.goldMain.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.7)),
                      ),
                      child: const Icon(Icons.edit_note_rounded,
                          size: 18, color: AppColors.goldLight),
                    )
                  else
                    const PremiumSoftIcon(
                        icon: Icons.auto_stories_rounded,
                        color: AppColors.goldDark,
                        size: 36),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(label,
                        maxLines: 2,
                        style: TextStyle(
                            fontSize: AppSizes.fontCardTitle,
                            height: 1.25,
                            fontWeight: FontWeight.w900,
                            color: utama ? Colors.white : pal.onSurface)),
                  ),
                ]),
              ),
            ),
          ),
        );
      });

  Widget _judulBagian(String judul, String sub) => PremiumSectionTitle(
        icon: Icons.route_rounded,
        title: judul,
        subtitle: sub,
      );

  BoxDecoration _kartu({bool mint = false}) =>
      context.premium.cardDecoration(radius: 20);

  Widget _labelContoh() => Builder(builder: (context) {
        final pal = context.premium;
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
              color: pal.softGold,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                  color: AppColors.goldMain
                      .withValues(alpha: pal.dark ? 0.7 : 1))),
          child: Text('PRATINJAU DATA CONTOH',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: AppSizes.fontBadge,
                  letterSpacing: .6,
                  fontWeight: FontWeight.w800,
                  color: pal.dark ? AppColors.goldLight : AppColors.goldDark)),
        );
      });

  Widget _bannerMenunggu() => Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(10),
        decoration: _kartu(mint: true),
        child: Row(children: [
          const PremiumSoftIcon(
              icon: Icons.hourglass_top_rounded,
              color: AppColors.goldDark,
              size: 34),
          const SizedBox(width: 9),
          Expanded(
              child: Text(
                  'Rencana Modul Ajar tampil. Bukti jurnal menunggu '
                  'jalur server pantauan dikirim.',
                  style: TextStyle(
                      fontSize: AppSizes.fontBody,
                      height: 1.35,
                      color: context.premium.onSurface))),
        ]),
      );

  Widget _ringkasan() {
    final jurnal = _summary['journals_total'];
    final modul = _int(_summary['modules_total']);
    final siap = _int(_summary['modules_published']);
    final rasioSiap = modul > 0 ? (siap / modul).clamp(0.0, 1.0) : 0.0;
    final rencanaPertemuan = _items.fold<int>(
        0, (total, item) => total + _int(item['planned_meetings']));

    Widget stat(IconData icon, String nilai, String label) => Expanded(
          child: Row(children: [
            Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white24, width: .7),
              ),
              child: Icon(icon, size: 14, color: AppColors.goldLight),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(nilai,
                      maxLines: 1,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: AppSizes.fontTitle,
                          height: 1,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: AppSizes.fontBadge, height: 1.08)),
                ],
              ),
            ),
          ]),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(21),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF04382B),
                AppColors.emeraldDeep,
                Color(0xFF0E6B50)
              ],
              stops: [
                0,
                .55,
                1
              ]),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: AppColors.goldMain, width: .9),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33064E3B), blurRadius: 14, offset: Offset(0, 5))
          ],
        ),
        child: Stack(children: [
          // Hiasan lingkaran samar, tenang, tidak bergerak.
          Positioned(
            right: -34,
            top: -42,
            child: Container(
              width: 118,
              height: 118,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppColors.goldLight.withValues(alpha: 0.15), width: 11),
              ),
            ),
          ),
          Positioned(
            right: 28,
            bottom: -46,
            child: Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 11, 13, 12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFDE68A), AppColors.goldMain]),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.insights_rounded,
                      size: 17, color: AppColors.emeraldDark),
                ),
                const SizedBox(width: 9),
                const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Kinerja Mengajar Saya',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: AppSizes.fontTitle,
                                height: 1.1,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 2),
                        Text('Rencana, jurnal, dan modul siap',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: AppSizes.fontCaption,
                                height: 1.1)),
                      ]),
                ),
              ]),
              const SizedBox(height: 11),
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                // Lingkaran modul siap: angka besar, langsung terbaca.
                SizedBox(
                  width: 74,
                  height: 74,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: rasioSiap,
                        strokeWidth: 6,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        valueColor:
                            const AlwaysStoppedAnimation(AppColors.goldMain),
                      ),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('$siap/$modul',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: AppSizes.fontTitle,
                              height: 1,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      const Text('modul siap',
                          style: TextStyle(
                              color: Colors.white70, fontSize: AppSizes.fontBadge, height: 1)),
                    ]),
                  ]),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(children: [
                    Row(children: [
                      stat(
                          Icons.edit_note_rounded,
                          jurnal == null ? '—' : '${_int(jurnal)}',
                          'jurnal terisi'),
                      const SizedBox(width: 8),
                      stat(Icons.auto_stories_rounded, '$modul', 'modul ajar'),
                    ]),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 9),
                      child: Divider(height: 1, color: Colors.white24),
                    ),
                    Row(children: [
                      stat(Icons.route_rounded, '${_items.length}',
                          'mapel-kelas'),
                      const SizedBox(width: 8),
                      stat(Icons.event_note_rounded, '$rencanaPertemuan',
                          'rencana pertemuan'),
                    ]),
                  ]),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _terakhirCard() {
    final j = _terakhir;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
      decoration: _kartu(mint: true),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                  gradient: LinearGradient(
                      colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
                  shape: BoxShape.circle),
              child: const Icon(Icons.history_rounded,
                  size: 15, color: Colors.white)),
          const SizedBox(width: 7),
          Expanded(
              child: Text('Terakhir Mengajar',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontCardTitle,
                      fontWeight: FontWeight.w900,
                      color: context.premium.onSurface))),
          if (j != null)
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: context.premium.softGold,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: context.premium.border)),
                child: Text(_tanggal(j['date']),
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption,
                        fontWeight: FontWeight.w800,
                        color: context.premium.dark
                            ? AppColors.goldLight
                            : AppColors.goldDark))),
        ]),
        const SizedBox(height: 8),
        if (j == null)
          Text(
              'Belum ada jurnal tercatat. Sesudah mengajar, isi Jurnal '
              'supaya pembahasan terakhir selalu ingat di sini.',
              style: TextStyle(
                  fontSize: AppSizes.fontBody,
                  height: 1.4,
                  color: context.premium.muted))
        else ...[
          Text('${j['subject_name']} • ${j['class_name']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: AppSizes.fontBody,
                  fontWeight: FontWeight.w900,
                  color: context.premium.iconFg)),
          const SizedBox(height: 2),
          Text('Pembahasan: ${j['material']}',
              style: TextStyle(
                  fontSize: AppSizes.fontCardTitle,
                  height: 1.35,
                  color: context.premium.onSurface)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _pil(
                Icons.assignment_rounded,
                '${j['task']}'.trim().isEmpty
                    ? 'Tidak ada tugas'
                    : 'Tugas: ${j['task']}',
                '${j['task']}'.trim().isEmpty
                    ? AppColors.emeraldSoft
                    : AppColors.goldSoft),
            if ('${j['next_material'] ?? ''}'.trim().isNotEmpty)
              _pil(Icons.arrow_forward_rounded,
                  'Berikutnya: ${j['next_material']}', AppColors.emeraldSoft),
          ]),
        ],
      ]),
    );
  }

  Widget _pil(IconData icon, String text, Color bg) =>
      Builder(builder: (context) {
        final pal = context.premium;
        final gold = bg == AppColors.goldSoft;
        final tone = gold
            ? (pal.dark ? AppColors.goldLight : AppColors.goldDark)
            : pal.iconFg;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
              color: gold ? pal.softGold : pal.softGreen,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: pal.border)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 14, color: tone),
            const SizedBox(width: 5),
            Flexible(
                child: Text(text,
                    maxLines: 3,
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: pal.onSurface))),
          ]),
        );
      });

  Widget _itemCard(Map<String, dynamic> item) {
    final planned = _list(item['planned']);
    final plannedMeetings = _int(item['planned_meetings']);
    final journalCount = item['journal_count'];
    final j = item['last_journal'] is Map
        ? Map<String, dynamic>.from(item['last_journal'] as Map)
        : null;
    final persen = (journalCount != null && plannedMeetings > 0)
        ? (_int(journalCount) / plannedMeetings).clamp(0.0, 1.0)
        : null;
    final kode = '${item['subject_code'] ?? ''}'.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: _kartu(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.goldMain, width: .8)),
            child: Text(kode.isEmpty ? '•' : kode,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: AppSizes.fontCaption,
                    fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 9),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('${item['subject_name']}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: AppSizes.fontCardTitle,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                        color: context.premium.onSurface)),
                const SizedBox(height: 3),
                Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: context.premium.softGreen,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: context.premium.border)),
                    child: Text('${item['class_name']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            fontWeight: FontWeight.w800,
                            color: context.premium.iconFg))),
              ])),
          if (persen != null)
            SizedBox(
                width: 42,
                height: 42,
                child: Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(
                      value: persen,
                      strokeWidth: 4,
                      backgroundColor: context.premium.softGreen,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.goldMain)),
                  Text('${(persen * 100).round()}%',
                      style: TextStyle(
                          fontSize: AppSizes.fontCaption,
                          fontWeight: FontWeight.w900,
                          color: context.premium.iconFg)),
                ])),
        ]),
        const SizedBox(height: 8),
        _baris(
            Icons.auto_stories_rounded,
            'Rencana',
            planned.isEmpty
                ? 'Belum ada Modul Ajar'
                : planned.map((p) => '${p['title']}').join(' • ') +
                    (plannedMeetings > 0
                        ? ' ($plannedMeetings pertemuan)'
                        : ''),
            false),
        _baris(
            Icons.edit_note_rounded,
            'Bukti jurnal',
            j == null
                ? (journalCount == null
                    ? 'Menunggu server'
                    : 'Belum ada jurnal')
                : 'Pertemuan ${j['meeting']} • ${_tanggal(j['date'])} • '
                    '${j['material']}',
            false),
        if (j != null)
          _baris(
              Icons.assignment_rounded,
              'Tugas',
              '${j['task']}'.trim().isEmpty
                  ? 'Tidak ada tugas'
                  : '${j['task']}',
              false),
        _baris(
            Icons.arrow_forward_rounded,
            'Berikutnya',
            j != null && '${j['next_material'] ?? ''}'.trim().isNotEmpty
                ? '${j['next_material']}'
                : planned.isNotEmpty
                    ? '${planned.first['title']}'
                    : 'Buat Modul Ajar dulu',
            true),
      ]),
    );
  }

  Widget _baris(IconData icon, String label, String isi, bool akhir) =>
      Builder(builder: (context) {
        final pal = context.premium;
        return IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Column(children: [
              Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                      color: akhir ? pal.softGold : pal.softGreen,
                      shape: BoxShape.circle,
                      border: Border.all(color: pal.border, width: .8)),
                  child: Icon(icon,
                      size: 14,
                      color: akhir
                          ? (pal.dark
                              ? AppColors.goldLight
                              : AppColors.goldDark)
                          : pal.iconFg)),
              if (!akhir)
                Expanded(
                    child: Container(
                        width: 1.4,
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        color: pal.border)),
            ]),
            const SizedBox(width: 8),
            Expanded(
                child: Padding(
              padding: EdgeInsets.only(bottom: akhir ? 1 : 8, top: 0),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.fontBadge,
                            letterSpacing: .7,
                            fontWeight: FontWeight.w900,
                            color: pal.dark
                                ? AppColors.goldLight
                                : AppColors.goldDark)),
                    const SizedBox(height: 1),
                    Text(isi,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            height: 1.35,
                            color: pal.onSurface)),
                  ]),
            )),
          ]),
        );
      });

  Widget _kosong(IconData icon, String text,
          {String? actionLabel,
          IconData actionIcon = Icons.add_rounded,
          VoidCallback? onAction}) =>
      PremiumEmptyState(
        icon: icon,
        title: text.split('.').first.trim().isEmpty
            ? text
            : '${text.split('.').first.trim()}.',
        message: text.contains('.')
            ? text.substring(text.indexOf('.') + 1).trim()
            : null,
        color: AppColors.goldDark,
        actionLabel: actionLabel,
        actionIcon: actionIcon,
        onAction: onAction,
      );

  Widget _loadingCard(String label) => Builder(builder: (context) {
        final pal = context.premium;
        return PremiumCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                  strokeWidth: 3, color: AppColors.emeraldMain),
            ),
            const SizedBox(height: 12),
            Text(label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                    fontSize: AppSizes.fontCardTitle,
                    fontWeight: FontWeight.w900,
                    color: pal.onSurface)),
            const SizedBox(height: 3),
            Text('Sebentar, data asli sedang diambil dari server.',
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    height: 1.35,
                    color: pal.muted)),
          ]),
        );
      });
}
