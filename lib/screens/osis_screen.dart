import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/genz_premium.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';
import 'api_features_screen.dart' show fmtDateId;

/// Menu OSIS — hanya muncul otomatis untuk siswa pengurus OSIS
/// (penanda is_osis/osis_role di /auth/me, lihat RoleMarkers).
/// Siswa bukan OSIS tidak melihat menu ini sama sekali.
///
/// Isi: pengurus/jabatan, seksi bidang, program kerja,
/// agenda/kegiatan, pengumuman OSIS, dokumentasi.
/// Cek live 2026-12-19: GET /osis SUDAH ada (data asli portal
/// OSIS: 9 seksi bidang + koordinator, pengumuman, events,
/// portal_url) dan halaman ini memakainya. Endpoint modul
/// pengurus/program/dokumentasi + penanda is_osis di /auth/me
/// BELUM ada: kebutuhan lengkap API_REQUEST.md butir 11,
/// pratinjau contoh tetap BERLABEL.
class OsisScreen extends StatefulWidget {
  final bool previewSample;
  const OsisScreen({super.key, this.previewSample = false});

  @override
  State<OsisScreen> createState() => _OsisScreenState();
}

class _OsisModule {
  final String key;
  final String label;
  final String desc;
  final IconData icon;
  final List<Color> colors;
  const _OsisModule(this.key, this.label, this.desc, this.icon, this.colors);
}

const _osisModules = <_OsisModule>[
  _OsisModule('members', 'Pengurus', 'jabatan & anggota OSIS',
      Icons.groups_rounded, [Color(0xFF7C3AED), Color(0xFFC084FC)]),
  _OsisModule('programs', 'Program Kerja', 'rencana & progres proker',
      Icons.rocket_launch_rounded, [Color(0xFFBE185D), Color(0xFFF472B6)]),
  _OsisModule('agenda', 'Agenda Kegiatan', 'jadwal kegiatan OSIS',
      Icons.event_rounded, [Color(0xFF0369A1), Color(0xFF38BDF8)]),
  _OsisModule('announcements', 'Pengumuman OSIS', 'info khusus pengurus',
      Icons.campaign_rounded, [Color(0xFFD97706), AppColors.goldMain]),
  _OsisModule('documentation', 'Dokumentasi', 'foto & berkas kegiatan',
      Icons.photo_library_rounded, [Color(0xFF0F766E), Color(0xFF2DD4BF)]),
  _OsisModule('programs', 'Rapat & Proker', 'siapkan kegiatan berikutnya',
      Icons.forum_rounded, [AppColors.emeraldMain, AppColors.emeraldLight]),
];

class _OsisScreenState extends State<OsisScreen> {
  bool _loading = true;
  bool _preview = false;
  String? _waiting;
  List<Map<String, dynamic>> _officers = [];
  List<Map<String, dynamic>> _programs = [];
  List<Map<String, dynamic>> _agenda = [];
  List<Map<String, dynamic>> _announcements = [];
  List<Map<String, dynamic>> _divisions = [];
  String _portalUrl = '';
  String _query = '';

  bool get _connected => _waiting == null && !_preview && !_loading;
  String get _jabatan => ApiClient.instance.osisRoleLabel;

  @override
  void initState() {
    super.initState();
    _preview = widget.previewSample;
    if (_preview) {
      _loading = false;
      _fillSample();
    } else {
      _load();
    }
  }

  void _fillSample() {
    _officers = [
      {
        'name': 'Contoh: Nadia Prameswari',
        'osis_role': 'Ketua OSIS',
        'class_name': 'TKJ XI'
      },
      {
        'name': 'Contoh: Rizki Ramadhan',
        'osis_role': 'Wakil Ketua',
        'class_name': 'TKJ XI'
      },
      {
        'name': 'Contoh: Salsa Aulia',
        'osis_role': 'Sekretaris',
        'class_name': 'TKJ X'
      },
      {
        'name': 'Contoh: Fajar Nugroho',
        'osis_role': 'Bendahara',
        'class_name': 'TKJ XII'
      },
      {
        'name': 'Contoh: Dina Amelia',
        'osis_role': 'Sie Kerohanian',
        'class_name': 'TKJ X'
      },
      {
        'name': 'Contoh: Bima Aditya',
        'osis_role': 'Sie Olahraga',
        'class_name': 'TKJ XI'
      },
    ];
    _programs = [
      {
        'title': 'Contoh: Class Meeting Semester',
        'status': 'berjalan',
        'progress_percent': 65,
        'description': 'Lomba antarkelas akhir semester.'
      },
      {
        'title': 'Contoh: Jumat Bersih & Sehat',
        'status': 'berjalan',
        'progress_percent': 40,
        'description': 'Kerja bakti dan senam bersama.'
      },
      {
        'title': 'Contoh: Mading Digital Sekolah',
        'status': 'rencana',
        'progress_percent': 10,
        'description': 'Majalah dinding versi digital.'
      },
    ];
    _agenda = [
      {
        'title': 'Contoh: Rapat Pengurus OSIS',
        'date': '2026-12-22',
        'description': 'Aula sekolah, 15.30 WIB'
      },
      {
        'title': 'Contoh: Persiapan Class Meeting',
        'date': '2026-12-27',
        'description': 'Lapangan sekolah'
      },
    ];
    _announcements = [
      {
        'title': 'Contoh: Pengurus wajib hadir rapat Senin',
        'description': 'Bawa catatan program kerja masing-masing sie.',
        'date': '2026-12-19'
      },
    ];
  }

  List<Map<String, dynamic>> _listOf(dynamic raw) => raw is List
      ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _waiting = null;
      _preview = false;
    });
    try {
      final dash = await ApiClient.instance.getOsisDashboard();
      if (!mounted) return;
      setState(() {
        _officers = _listOf(dash['officers'] ?? dash['members']);
        _programs = _listOf(dash['programs']);
        _agenda = _listOf(dash['agenda'] ?? dash['events']);
        _announcements = _listOf(dash['announcements']);
        _divisions = _listOf(dash['divisions']);
        _portalUrl = (dash['portal_url'] ?? '').toString();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _waiting = 'Data OSIS dari server belum bisa dimuat. '
            'Periksa koneksi lalu coba lagi; data asli OSIS '
            '(seksi bidang, pengumuman, agenda) tampil di sini '
            'setelah terhubung.';
      });
    }
  }

  void _showPreview() {
    setState(() {
      _preview = true;
      _fillSample();
    });
  }

  String _s(Map<String, dynamic> m, List<String> keys, [String fb = '-']) {
    for (final k in keys) {
      final v = (m[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return fb;
  }

  List<Map<String, dynamic>> get _filteredOfficers {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _officers;
    return _officers.where((o) {
      final hay = [o['name'], o['osis_role'], o['position'], o['class_name']]
          .map((e) => (e ?? '').toString().toLowerCase())
          .join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F0FF),
      appBar: AppBar(
        title: const Text('OSIS',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
      ),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _preview ? () async {} : _load,
          color: const Color(0xFF7C3AED),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context, bottom: 90),
            children: [
              if (_preview) _bannerPreview(),
              GenZEntrance(
                index: 0,
                child: GenZHero(
                  icon: Icons.flag_rounded,
                  title: 'OSIS Sekolah',
                  subtitle: _jabatan.isEmpty
                      ? 'Ruang pengurus OSIS: program kerja, agenda, '
                          'pengumuman, dan dokumentasi kegiatan.'
                      : 'Kamu $_jabatan. Kelola program kerja, agenda, '
                          'pengumuman, dan dokumentasi OSIS di sini.',
                  badge: _preview
                      ? 'PRATINJAU CONTOH'
                      : _loading
                          ? 'MEMUAT'
                          : _waiting != null
                              ? 'MENUNGGU SERVER'
                              : 'TERHUBUNG',
                  colors: const [
                    Color(0xFF4C1D95),
                    Color(0xFF7C3AED),
                    Color(0xFFBE185D),
                  ],
                  chips: [
                    GenZGlassChip(
                        icon: Icons.groups_rounded,
                        label: _divisions.isNotEmpty
                            ? '${_divisions.length} seksi bidang'
                            : '${_officers.length} pengurus'),
                    GenZGlassChip(
                        icon: Icons.campaign_rounded,
                        label: '${_announcements.length} pengumuman'),
                    GenZGlassChip(
                        icon: Icons.event_rounded,
                        label: '${_agenda.length} agenda'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (_waiting != null && !_preview) _bannerWaiting(),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 36),
                  child: Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFF7C3AED))),
                )
              else ...[
                const GenZSectionTitle(
                    icon: Icons.apps_rounded, title: 'Modul OSIS'),
                const SizedBox(height: 8),
                _moduleGrid(),
                if (_portalUrl.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  PressableScale(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        onTap: () => launchUrl(Uri.parse(_portalUrl),
                            mode: LaunchMode.externalApplication),
                        borderRadius: BorderRadius.circular(20),
                        child: GenZCard(
                          accent: const Color(0xFF7C3AED),
                          child: const Row(children: [
                            Icon(Icons.open_in_new_rounded,
                                color: Color(0xFF7C3AED), size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                  'Buka Portal OSIS (struktur pengurus, '
                                  'program, aspirasi & dokumentasi)',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textPrimary,
                                      height: 1.4)),
                            ),
                            Icon(Icons.arrow_forward_rounded,
                                color: Color(0xFF7C3AED), size: 19),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ],
                if (_divisions.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  GenZSectionTitle(
                      icon: Icons.category_rounded,
                      title: 'Seksi Bidang OSIS (${_divisions.length})'),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _divisions.length; i++) ...[
                    GenZEntrance(
                        index: i + 2, child: _divisionCard(_divisions[i])),
                    const SizedBox(height: 8),
                  ],
                ],
                const SizedBox(height: 14),
                GenZSectionTitle(
                    icon: Icons.groups_rounded,
                    title: 'Pengurus OSIS (${_filteredOfficers.length})'),
                const SizedBox(height: 8),
                if (_officers.isNotEmpty) ...[
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: premiumFieldDecoration(
                      label: 'Cari pengurus',
                      icon: Icons.search_rounded,
                      hint: 'nama, jabatan, kelas',
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_filteredOfficers.isEmpty)
                  _emptyCard(_officers.isEmpty
                      ? 'Daftar pengurus per jabatan belum dikeluarkan '
                          'API OSIS (butir 11). Koordinator tiap seksi '
                          'bidang tampil di bagian Seksi Bidang di atas; '
                          'struktur lengkap ada di Portal OSIS.'
                      : 'Tidak ada pengurus yang cocok dengan pencarian.')
                else
                  for (var i = 0; i < _filteredOfficers.length; i++) ...[
                    GenZEntrance(
                        index: i + 2,
                        child: _officerCard(_filteredOfficers[i], i)),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 6),
                const GenZSectionTitle(
                    icon: Icons.rocket_launch_rounded, title: 'Program Kerja'),
                const SizedBox(height: 8),
                if (_programs.isEmpty)
                  _emptyCard('Belum ada program kerja dari server.')
                else
                  for (var i = 0; i < _programs.length; i++) ...[
                    GenZEntrance(
                        index: i + 2, child: _programCard(_programs[i])),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 6),
                const GenZSectionTitle(
                    icon: Icons.event_rounded, title: 'Agenda Kegiatan'),
                const SizedBox(height: 8),
                if (_agenda.isEmpty)
                  _emptyCard('Belum ada agenda kegiatan dari server.')
                else
                  for (var i = 0; i < _agenda.length; i++) ...[
                    GenZEntrance(
                        index: i + 2,
                        child: _simpleCard(_agenda[i], Icons.event_rounded,
                            const [Color(0xFF0369A1), Color(0xFF38BDF8)])),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 6),
                const GenZSectionTitle(
                    icon: Icons.campaign_rounded, title: 'Pengumuman OSIS'),
                const SizedBox(height: 8),
                if (_announcements.isEmpty)
                  _emptyCard('Belum ada pengumuman OSIS dari server.')
                else
                  for (var i = 0; i < _announcements.length; i++) ...[
                    GenZEntrance(
                        index: i + 2,
                        child: _simpleCard(
                            _announcements[i],
                            Icons.campaign_rounded,
                            const [Color(0xFFD97706), AppColors.goldMain])),
                    const SizedBox(height: 8),
                  ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _bannerPreview() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.goldSoft, Color(0xFFFFF1F2)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldMain),
      ),
      child: Row(children: [
        const Icon(Icons.visibility_rounded,
            color: AppColors.goldDark, size: 20),
        const SizedBox(width: 9),
        const Expanded(
          child: Text(
            'PRATINJAU DATA CONTOH — bukan data asli. '
            'Begini tampilan menu OSIS setelah tersambung server.',
            style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: AppColors.goldDark,
                height: 1.4),
          ),
        ),
        TextButton(
          onPressed: _load,
          child: const Text('Tutup', style: TextStyle(fontSize: 12)),
        ),
      ]),
    );
  }

  Widget _bannerWaiting() {
    return GenZCard(
      accent: AppColors.goldMain,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.cloud_off_rounded, color: AppColors.goldDark, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text('Menunggu sambungan server',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(_waiting!,
            style: const TextStyle(
                fontSize: 11.5, height: 1.45, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          PremiumPrimaryButton(
            label: 'Coba Lagi',
            icon: Icons.refresh_rounded,
            onPressed: _load,
          ),
          PremiumPrimaryButton(
            label: 'Lihat Pratinjau Contoh',
            icon: Icons.visibility_rounded,
            onPressed: _showPreview,
          ),
        ]),
      ]),
    );
  }

  Widget _moduleGrid() {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 330 ? 3 : 3;
      final tileW = (c.maxWidth - (cols - 1) * 8) / cols;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < _osisModules.length; i++)
            SizedBox(
              width: tileW,
              child: GenZModuleTile(
                icon: _osisModules[i].icon,
                label: _osisModules[i].label,
                desc: _osisModules[i].desc,
                colors: _osisModules[i].colors,
                index: i + 1,
                onTap: () => _openModule(_osisModules[i]),
              ),
            ),
        ],
      );
    });
  }

  Widget _emptyCard(String text) {
    return GenZCard(
      accent: const Color(0xFF7C3AED),
      child: Text(text,
          style: const TextStyle(
              fontSize: 11.5, height: 1.45, color: AppColors.textSecondary)),
    );
  }

  static const _avatarGradients = <List<Color>>[
    [Color(0xFF7C3AED), Color(0xFFC084FC)],
    [Color(0xFFBE185D), Color(0xFFF472B6)],
    [Color(0xFF0369A1), Color(0xFF38BDF8)],
    [Color(0xFFD97706), AppColors.goldMain],
    [Color(0xFF0F766E), Color(0xFF2DD4BF)],
    [AppColors.emeraldMain, AppColors.emeraldLight],
  ];

  Widget _officerCard(Map<String, dynamic> o, int i) {
    final name = _s(o, ['name', 'full_name'], 'Pengurus OSIS');
    final jabatan = _s(o, ['osis_role', 'position', 'jabatan'], 'Pengurus');
    final initials = name
        .replaceFirst('Contoh: ', '')
        .split(' ')
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();
    final grad = _avatarGradients[i % _avatarGradients.length];
    return GenZCard(
      accent: grad.first,
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: grad),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: grad.first.withValues(alpha: 0.45),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(initials.isEmpty ? 'O' : initials,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w900)),
        ),
        const SizedBox(width: 11),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 3),
            Wrap(spacing: 6, runSpacing: 4, children: [
              _pill(jabatan, grad),
              if (_s(o, ['class_name'], '').isNotEmpty)
                _pill(_s(o, ['class_name']),
                    const [AppColors.emeraldMain, AppColors.emeraldLight]),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _pill(String text, List<Color> grad) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: grad),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900)),
    );
  }

  Color _hexColor(dynamic raw, Color fallback) {
    final hex = (raw ?? '').toString().replaceAll('#', '').trim();
    if (hex.length == 6) {
      final v = int.tryParse(hex, radix: 16);
      if (v != null) return Color(0xFF000000 | v);
    }
    return fallback;
  }

  Widget _divisionCard(Map<String, dynamic> d) {
    final color = _hexColor(d['color'], const Color(0xFF7C3AED));
    final coordinator = _s(d, ['coordinator_name'], '');
    return GenZCard(
      accent: color,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            gradient:
                LinearGradient(colors: [color, color.withValues(alpha: 0.65)]),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.45),
                blurRadius: 9,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child:
              const Icon(Icons.category_rounded, color: Colors.white, size: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(d, ['name'], 'Seksi Bidang'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary)),
            if (_s(d, ['description'], '').isNotEmpty)
              Text(_s(d, ['description']),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            _pill(
                coordinator.isEmpty
                    ? 'Koordinator belum diisi'
                    : 'Koordinator: $coordinator',
                [color, color.withValues(alpha: 0.75)]),
          ]),
        ),
      ]),
    );
  }

  Widget _programCard(Map<String, dynamic> p) {
    final progress = p['progress_percent'] is num
        ? (p['progress_percent'] as num).toDouble()
        : double.tryParse('${p['progress_percent']}');
    return GenZCard(
      accent: const Color(0xFFBE185D),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(_s(p, ['title', 'name'], 'Program kerja'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary)),
          ),
          const SizedBox(width: 8),
          _pill(_s(p, ['status'], 'rencana'),
              const [Color(0xFFBE185D), Color(0xFFF472B6)]),
        ]),
        if (_s(p, ['description'], '').isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(_s(p, ['description']),
              style: const TextStyle(
                  fontSize: 11, height: 1.4, color: AppColors.textSecondary)),
        ],
        if (progress != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            const Expanded(
              child: Text('Progres',
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary)),
            ),
            Text('${progress.round()}%',
                style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFBE185D))),
          ]),
          const SizedBox(height: 4),
          GenZProgress(percent: progress),
        ],
      ]),
    );
  }

  Widget _simpleCard(Map<String, dynamic> it, IconData icon, List<Color> grad) {
    final date = fmtDateId(it['date'] ??
        it['start_date'] ??
        it['published_at'] ??
        it['created_at']);
    return GenZCard(
      accent: grad.first,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: grad),
            borderRadius: BorderRadius.circular(13),
            boxShadow: [
              BoxShadow(
                color: grad.first.withValues(alpha: 0.45),
                blurRadius: 9,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(it, ['title', 'name'], 'Kegiatan OSIS'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary)),
            if (_s(it, ['description', 'content'], '').isNotEmpty)
              Text(_s(it, ['description', 'content']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: AppColors.textSecondary)),
            if (date != '-' && date.isNotEmpty)
              Text(date,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: grad.first)),
          ]),
        ),
      ]),
    );
  }

  void _openModule(_OsisModule m) {
    if (!_connected) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              PremiumSheetHeader(
                icon: m.icon,
                title: m.label,
                subtitle: _preview
                    ? 'Pratinjau contoh — data asli tampil setelah '
                        'mobile API OSIS tersambung.'
                    : 'Modul ini menunggu mobile API OSIS dibuat di '
                        'server (API_REQUEST.md butir 11).',
              ),
              const SizedBox(height: 14),
              Text(_moduleExplain(m.key),
                  style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              PremiumPrimaryButton(
                label: 'Mengerti',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.pop(ctx),
              ),
            ]),
          ),
        ),
      );
      return;
    }
    // Endpoint modul /osis/<modul> belum ada (HTML portal);
    // modul yang datanya sudah ada di GET /osis dibuka dari
    // data asli itu, sisanya jujur menunggu server + portal.
    final prefetched = switch (m.key) {
      'members' => _officers.isNotEmpty ? _officers : _divisions,
      'agenda' => _agenda,
      'announcements' => _announcements,
      _ => null,
    };
    if (prefetched == null) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              PremiumSheetHeader(
                icon: m.icon,
                title: m.label,
                subtitle: 'Endpoint modul ini belum dibuat di '
                    'server (API_REQUEST.md butir 11).',
              ),
              const SizedBox(height: 14),
              Text(_moduleExplain(m.key),
                  style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (_portalUrl.isNotEmpty)
                  PremiumPrimaryButton(
                    label: 'Buka Portal OSIS',
                    icon: Icons.open_in_new_rounded,
                    onPressed: () => launchUrl(Uri.parse(_portalUrl),
                        mode: LaunchMode.externalApplication),
                  ),
                PremiumPrimaryButton(
                  label: 'Mengerti',
                  icon: Icons.check_rounded,
                  onPressed: () => Navigator.pop(ctx),
                ),
              ]),
            ]),
          ),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => _OsisModuleScreen(module: m, prefetched: prefetched)),
    );
  }

  String _moduleExplain(String key) {
    switch (key) {
      case 'members':
        return 'Daftar pengurus OSIS beserta jabatan dan kelasnya. '
            'Pengurus ditunjuk admin/pembina OSIS di server.';
      case 'programs':
        return 'Program kerja OSIS: rencana, status, dan progres '
            'tiap kegiatan. Pengurus bisa menambah program baru.';
      case 'agenda':
        return 'Agenda kegiatan OSIS: rapat, persiapan acara, dan '
            'kegiatan sekolah yang dikelola OSIS.';
      case 'announcements':
        return 'Pengumuman khusus pengurus OSIS, terpisah dari '
            'pengumuman sekolah umum.';
      case 'documentation':
        return 'Dokumentasi foto dan berkas kegiatan OSIS, '
            'diunggah pengurus dari aplikasi.';
      default:
        return '';
    }
  }
}

/// Isi satu modul OSIS dari server (data asli).
class _OsisModuleScreen extends StatefulWidget {
  final _OsisModule module;
  final List<Map<String, dynamic>>? prefetched;
  const _OsisModuleScreen({required this.module, this.prefetched});

  @override
  State<_OsisModuleScreen> createState() => _OsisModuleScreenState();
}

class _OsisModuleScreenState extends State<_OsisModuleScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  String _query = '';

  bool get _canCreate => [
        'programs',
        'agenda',
        'announcements',
        'documentation'
      ].contains(widget.module.key);

  @override
  void initState() {
    super.initState();
    if (widget.prefetched != null) {
      _items = widget.prefetched!;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    if (widget.prefetched != null) {
      // Muat ulang data asli dari GET /osis.
      try {
        final dash = await ApiClient.instance.getOsisDashboard();
        if (!mounted) return;
        List<Map<String, dynamic>> listOf(dynamic raw) => raw is List
            ? raw
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : [];
        setState(() {
          _items = switch (widget.module.key) {
            'members' => listOf(dash['officers'] ?? dash['members']).isNotEmpty
                ? listOf(dash['officers'] ?? dash['members'])
                : listOf(dash['divisions']),
            'agenda' => listOf(dash['agenda'] ?? dash['events']),
            'announcements' => listOf(dash['announcements']),
            _ => _items,
          };
          _loading = false;
          _error = null;
        });
      } catch (e) {
        if (mounted) setState(() => _error = e.toString());
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ApiClient.instance.getOsisModule(widget.module.key);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _title(Map<String, dynamic> it) {
    for (final k in ['title', 'name', 'osis_role', 'status', 'date']) {
      final v = (it[k] ?? '').toString().trim();
      if (v.isNotEmpty) return v;
    }
    return widget.module.label;
  }

  String _subtitle(Map<String, dynamic> it) {
    final parts = <String>[];
    for (final k in [
      'osis_role',
      'coordinator_name',
      'class_name',
      'date',
      'published_at',
      'status',
      'description',
      'content',
    ]) {
      final v = (it[k] ?? '').toString().trim();
      if (v.isNotEmpty) {
        parts.add(k == 'date' || k == 'published_at'
            ? fmtDateId(v)
            : k == 'coordinator_name'
                ? 'Koordinator: $v'
                : v);
      }
    }
    return parts.join(' • ');
  }

  Future<void> _createForm() async {
    final title = TextEditingController();
    final desc = TextEditingController();
    final date = TextEditingController();
    List<int>? fileBytes;
    String? fileName;
    var busy = false;
    String? error;
    final isDoc = widget.module.key == 'documentation';
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                18, 14, 18, 20 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PremiumSheetHeader(
                    icon: widget.module.icon,
                    title: 'Tambah ${widget.module.label}',
                    subtitle: 'Tersimpan di server OSIS sekolah.',
                  ),
                  const SizedBox(height: 14),
                  TextField(
                      controller: title,
                      decoration: premiumFieldDecoration(
                          label: 'Judul *', icon: Icons.title_rounded)),
                  const SizedBox(height: 10),
                  TextField(
                      controller: desc,
                      minLines: 2,
                      maxLines: 4,
                      decoration: premiumFieldDecoration(
                          label: 'Keterangan', icon: Icons.edit_note_rounded)),
                  if (widget.module.key == 'agenda') ...[
                    const SizedBox(height: 10),
                    TextField(
                        controller: date,
                        decoration: premiumFieldDecoration(
                            label: 'Tanggal (YYYY-MM-DD)',
                            icon: Icons.date_range_rounded)),
                  ],
                  if (isDoc) ...[
                    const SizedBox(height: 10),
                    PremiumPrimaryButton(
                      label: fileName == null
                          ? 'Pilih Foto Dokumentasi'
                          : 'Foto: $fileName',
                      icon: Icons.photo_library_rounded,
                      onPressed: () async {
                        final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery, imageQuality: 85);
                        if (picked == null) return;
                        final bytes = await picked.readAsBytes();
                        setLocal(() {
                          fileBytes = bytes;
                          fileName = picked.name;
                        });
                      },
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!,
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB91C1C))),
                  ],
                  const SizedBox(height: 16),
                  Row(children: [
                    PremiumCancelButton(
                        onPressed:
                            busy ? null : () => Navigator.pop(ctx, false)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: PremiumPrimaryButton(
                        label: 'Simpan',
                        loading: busy,
                        onPressed: busy
                            ? null
                            : () async {
                                if (title.text.trim().isEmpty) {
                                  setLocal(() => error = 'Judul wajib diisi.');
                                  return;
                                }
                                setLocal(() {
                                  busy = true;
                                  error = null;
                                });
                                try {
                                  if (isDoc) {
                                    await ApiClient.instance
                                        .uploadOsisDocumentation(
                                      title: title.text.trim(),
                                      description: desc.text.trim(),
                                      fileBytes: fileBytes,
                                      fileName: fileName,
                                    );
                                  } else {
                                    await ApiClient.instance.createOsisItem(
                                      widget.module.key,
                                      title: title.text.trim(),
                                      description: desc.text.trim(),
                                      date: date.text.trim(),
                                    );
                                  }
                                  if (ctx.mounted) Navigator.pop(ctx, true);
                                } catch (e) {
                                  setLocal(() {
                                    busy = false;
                                    error = e.toString();
                                  });
                                }
                              },
                      ),
                    ),
                  ]),
                ]),
          ),
        ),
      ),
    );
    if (ok == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Tersimpan di server OSIS.')));
      }
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final items = q.isEmpty
        ? _items
        : _items
            .where((it) =>
                '${_title(it)} ${_subtitle(it)}'.toLowerCase().contains(q))
            .toList();
    return Scaffold(
      backgroundColor: const Color(0xFFF3F0FF),
      appBar: AppBar(
        title: Text(widget.module.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
      ),
      floatingActionButton: _canCreate
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              onPressed: _createForm,
              icon: const Icon(Icons.add_rounded, size: 19),
              label: const Text('Tambah',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
            )
          : null,
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: const Color(0xFF7C3AED),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context, bottom: 90),
            children: [
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: premiumFieldDecoration(
                    label: 'Cari ${widget.module.label.toLowerCase()}',
                    icon: Icons.search_rounded),
              ),
              const SizedBox(height: 10),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 36),
                  child: Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFF7C3AED))),
                )
              else if (_error != null)
                GenZCard(
                  accent: AppColors.goldMain,
                  child: Column(children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    PremiumPrimaryButton(
                        label: 'Muat Ulang',
                        icon: Icons.refresh_rounded,
                        onPressed: _load),
                  ]),
                )
              else if (items.isEmpty)
                GenZCard(
                  accent: const Color(0xFF7C3AED),
                  child: Text(
                      'Belum ada data ${widget.module.label.toLowerCase()} '
                      'dari server.',
                      style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.45,
                          color: AppColors.textSecondary)),
                )
              else
                for (var i = 0; i < items.length; i++) ...[
                  GenZEntrance(
                    index: i + 1,
                    child: PressableScale(
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _openItem(items[i]),
                          child: GenZCard(
                            accent: widget.module.colors.first,
                            child: Row(children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                      colors: widget.module.colors),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(widget.module.icon,
                                    color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(_title(items[i]),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.textPrimary)),
                                      if (_subtitle(items[i]).isNotEmpty)
                                        Text(_subtitle(items[i]),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 10.5,
                                                color: AppColors.textSecondary,
                                                height: 1.35)),
                                    ]),
                              ),
                              const Icon(Icons.chevron_right_rounded, size: 18),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openItem(Map<String, dynamic> it) async {
    final url = ApiClient.resolveMediaUrl(
        (it['file_url'] ?? it['photo_url'] ?? it['url'] ?? '').toString());
    if (url.isNotEmpty) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            PremiumSheetHeader(
              icon: widget.module.icon,
              title: _title(it),
              subtitle: _subtitle(it),
            ),
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: 'Tutup',
              icon: Icons.check_rounded,
              onPressed: () => Navigator.pop(ctx),
            ),
          ]),
        ),
      ),
    );
  }
}
