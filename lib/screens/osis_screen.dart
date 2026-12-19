import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/genz_premium.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';
import '../core/text_clean.dart';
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
  String _divisionQuery = '';
  int _tab = 0; // 0 Beranda, 1 Kegiatan, 2 Pengurus, 3 Seksi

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
    _divisions = [
      {
        'name': 'Keagamaan',
        'description':
            'Pembinaan iman, takwa, kajian kitab dan hari besar Islam.',
        'coordinator_name': 'Contoh: Dina Amelia'
      },
      {
        'name': 'Kedisiplinan',
        'description': 'Penegakan tata tertib dan ketertiban upacara.',
        'coordinator_name': ''
      },
      {
        'name': 'Olahraga & Kesehatan',
        'description': 'Class meeting, senam dan UKS.',
        'coordinator_name': 'Contoh: Bima Aditya'
      },
      {
        'name': 'Seni & Kreativitas',
        'description': 'Mading, pentas seni dan lomba karya.',
        'coordinator_name': ''
      },
      {
        'name': 'Humas & Dokumentasi',
        'description': 'Publikasi kegiatan dan dokumentasi foto.',
        'coordinator_name': 'Contoh: Salsa Aulia'
      },
      {
        'name': 'Kebersihan & Lingkungan',
        'description': 'Jumat bersih dan penghijauan sekolah.',
        'coordinator_name': ''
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
      final v = stripHtmlInline(m[k]);
      if (v.isNotEmpty) return v;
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

  // ===== Rombak total 2026-12-19 (perintah Sandi: OSIS terlalu
  // kaku, monoton, membingungkan). Alur baru 4 tab yang jelas:
  // Beranda (sorotan terdekat) -> Kegiatan -> Pengurus -> Seksi.
  // Tidak ada lagi grid modul seragam + daftar panjang campur.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F3FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF4C1D95),
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF4C1D95),
                Color(0xFF7C3AED),
                Color(0xFFBE185D),
              ],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            border: Border(
                bottom: BorderSide(color: AppColors.goldMain, width: 1.4)),
          ),
        ),
        title: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.flag_rounded, color: AppColors.goldLight, size: 19),
          SizedBox(width: 7),
          Text('OSIS',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: Colors.white)),
        ]),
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
              GenZEntrance(index: 0, child: _heroRingkas()),
              const SizedBox(height: 10),
              if (_waiting != null && !_preview) ...[
                _bannerWaiting(),
                const SizedBox(height: 10),
              ],
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 36),
                  child: Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFF7C3AED))),
                )
              else ...[
                _tabBar(),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 320),
                  switchInCurve: Curves.easeOutCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position:
                          Tween(begin: const Offset(0.04, 0), end: Offset.zero)
                              .animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_tab),
                    child: switch (_tab) {
                      1 => _tabKegiatan(),
                      2 => _tabPengurus(),
                      3 => _tabSeksi(),
                      _ => _tabBeranda(),
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroRingkas() {
    final status = _preview
        ? 'PRATINJAU CONTOH'
        : _loading
            ? 'MEMUAT'
            : _waiting != null
                ? 'MENUNGGU SERVER'
                : 'TERHUBUNG';
    // Hero HIDUP (cek perintah Sandi 2026-12-19 header kaku):
    // LivingGradient ungu Gen Z — gradasi bergerak, blob/ring/
    // shimmer/sparkle, ikon melayang, badge berdenyut.
    return LivingGradient(
      colors: const [
        Color(0xFF4C1D95),
        Color(0xFF7C3AED),
        Color(0xFFBE185D),
      ],
      borderRadius: BorderRadius.circular(24),
      shadowColor: const Color(0x667C3AED),
      blobColor2: const Color(0xFFF472B6),
      builder: (context, wave) => Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Transform.translate(
              offset: Offset(0, wave * 2.5),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                      color: AppColors.goldLight.withValues(alpha: 0.8)),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.goldMain.withValues(alpha: 0.50),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(Icons.flag_rounded,
                    color: AppColors.goldLight, size: 24),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_jabatan.isEmpty ? 'OSIS Sekolah' : 'Halo, $_jabatan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900)),
                    const Text('Satu tempat buat kegiatan OSIS kamu.',
                        style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ]),
            ),
            Transform.scale(
              scale: 1 + 0.035 * wave,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.goldMain, AppColors.goldLight]),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.goldMain.withValues(alpha: 0.55),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(status,
                    style: const TextStyle(
                        color: Color(0xFF451A03),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900)),
              ),
            ),
          ]),
          const SizedBox(height: 9),
          Row(children: [
            _statMini(1, Icons.category_rounded, '${_divisions.length}',
                'seksi bidang', () => setState(() => _tab = 3)),
            const SizedBox(width: 8),
            _statMini(2, Icons.event_rounded, '${_agenda.length}', 'agenda',
                () => setState(() => _tab = 1)),
            const SizedBox(width: 8),
            _statMini(3, Icons.campaign_rounded, '${_announcements.length}',
                'pengumuman', () => setState(() => _tab = 1)),
          ]),
        ]),
      ),
    );
  }

  Widget _statMini(int index, IconData icon, String value, String label,
      VoidCallback onTap) {
    return Expanded(
      child: GenZEntrance(
        index: index,
        child: PressableScale(
          child: Material(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
                child: Column(children: [
                  Icon(icon, color: AppColors.goldLight, size: 17),
                  const SizedBox(height: 3),
                  Text(value,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          height: 1)),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 9.5)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBar() {
    const tabs = [
      (Icons.home_rounded, 'Beranda'),
      (Icons.celebration_rounded, 'Kegiatan'),
      (Icons.groups_rounded, 'Pengurus'),
      (Icons.category_rounded, 'Seksi'),
    ];
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE9E2FF)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(children: [
        for (var i = 0; i < tabs.length; i++)
          Expanded(
            child: PressableScale(
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => setState(() => _tab = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      gradient: _tab == i
                          ? const LinearGradient(colors: [
                              Color(0xFF7C3AED),
                              Color(0xFFBE185D),
                            ])
                          : null,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(children: [
                      Icon(tabs[i].$1,
                          size: 19,
                          color: _tab == i
                              ? Colors.white
                              : const Color(0xFF7C3AED)),
                      const SizedBox(height: 2),
                      Text(tabs[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: _tab == i
                                  ? Colors.white
                                  : AppColors.textSecondary)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _judulBagian(IconData icon, String title, {VoidCallback? onAll}) {
    return Row(children: [
      Expanded(child: GenZSectionTitle(icon: icon, title: title)),
      if (onAll != null)
        TextButton(
          onPressed: onAll,
          child: const Text('Lihat semua',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF7C3AED))),
        ),
    ]);
  }

  Widget _tabBeranda() {
    final nextAgenda = _agenda.isEmpty ? null : _agenda.first;
    final latestNews = _announcements.isEmpty ? null : _announcements.first;
    final running = _programs.isEmpty ? null : _programs.first;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Mau ngapain hari ini?',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _aksiCepat(_osisModules[2], 'Lihat agenda')),
        const SizedBox(width: 8),
        Expanded(child: _aksiCepat(_osisModules[3], 'Baca info')),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: _aksiCepat(_osisModules[1], 'Progres proker')),
        const SizedBox(width: 8),
        Expanded(child: _aksiCepat(_osisModules[4], 'Foto kegiatan')),
      ]),
      const SizedBox(height: 16),
      _judulBagian(Icons.event_rounded, 'Agenda Terdekat',
          onAll: () => setState(() => _tab = 1)),
      const SizedBox(height: 8),
      if (nextAgenda == null)
        _emptyCard('Belum ada agenda dari server. '
            'Agenda OSIS berikutnya tampil di sini.')
      else
        _agendaSorotan(nextAgenda),
      const SizedBox(height: 16),
      _judulBagian(Icons.campaign_rounded, 'Pengumuman Terbaru',
          onAll: () => setState(() => _tab = 1)),
      const SizedBox(height: 8),
      if (latestNews == null)
        _emptyCard('Belum ada pengumuman OSIS dari server.')
      else
        _simpleCard(latestNews, Icons.campaign_rounded,
            const [Color(0xFFD97706), AppColors.goldMain]),
      if (running != null) ...[
        const SizedBox(height: 16),
        _judulBagian(Icons.rocket_launch_rounded, 'Program Berjalan',
            onAll: () => setState(() => _tab = 1)),
        const SizedBox(height: 8),
        _programCard(running),
      ],
      if (_portalUrl.isNotEmpty) ...[
        const SizedBox(height: 14),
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
                    child: Text('Portal OSIS di website sekolah',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w900)),
                  ),
                  Icon(Icons.arrow_forward_rounded,
                      color: Color(0xFF7C3AED), size: 19),
                ]),
              ),
            ),
          ),
        ),
      ],
    ]);
  }

  Widget _aksiCepat(_OsisModule m, String hint) {
    return PressableScale(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openModule(m),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: m.colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: m.colors.first.withValues(alpha: 0.38),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(m.icon, color: Colors.white, size: 24),
              const SizedBox(height: 8),
              Text(m.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900)),
              Text(hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _agendaSorotan(Map<String, dynamic> a) {
    final raw = (a['date'] ?? a['start_date'] ?? '').toString();
    final dt = DateTime.tryParse(raw);
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MEI',
      'JUN',
      'JUL',
      'AGU',
      'SEP',
      'OKT',
      'NOV',
      'DES',
    ];
    return GenZCard(
      accent: const Color(0xFF0369A1),
      child: Row(children: [
        Container(
          width: 54,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF0369A1), Color(0xFF38BDF8)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(children: [
            Text(dt == null ? '—' : '${dt.day}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    height: 1)),
            Text(dt == null ? '' : months[dt.month - 1],
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900)),
          ]),
        ),
        const SizedBox(width: 11),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_s(a, ['title', 'name'], 'Agenda OSIS'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
            if (_s(a, ['description'], '').isNotEmpty)
              Text(_s(a, ['description']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: AppColors.textSecondary)),
            Text(fmtDateId(raw),
                style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0369A1))),
          ]),
        ),
      ]),
    );
  }

  Widget _tabKegiatan() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _judulBagian(Icons.event_rounded, 'Agenda Kegiatan'),
      const SizedBox(height: 8),
      if (_agenda.isEmpty)
        _emptyCard('Belum ada agenda kegiatan dari server.')
      else
        for (var i = 0; i < _agenda.length; i++) ...[
          GenZEntrance(index: i + 1, child: _agendaSorotan(_agenda[i])),
          const SizedBox(height: 8),
        ],
      const SizedBox(height: 8),
      _judulBagian(Icons.rocket_launch_rounded, 'Program Kerja'),
      const SizedBox(height: 8),
      if (_programs.isEmpty)
        _emptyCard('Belum ada program kerja dari server. '
            'Program OSIS tampil di sini setelah dibuat pengurus.')
      else
        for (var i = 0; i < _programs.length; i++) ...[
          GenZEntrance(index: i + 1, child: _programCard(_programs[i])),
          const SizedBox(height: 8),
        ],
      const SizedBox(height: 8),
      _judulBagian(Icons.campaign_rounded, 'Pengumuman OSIS'),
      const SizedBox(height: 8),
      if (_announcements.isEmpty)
        _emptyCard('Belum ada pengumuman OSIS dari server.')
      else
        for (var i = 0; i < _announcements.length; i++) ...[
          GenZEntrance(
              index: i + 1,
              child: _simpleCard(_announcements[i], Icons.campaign_rounded,
                  const [Color(0xFFD97706), AppColors.goldMain])),
          const SizedBox(height: 8),
        ],
      const SizedBox(height: 4),
      PremiumPrimaryButton(
        label: 'Dokumentasi Kegiatan',
        icon: Icons.photo_library_rounded,
        onPressed: () => _openModule(_osisModules[4]),
      ),
    ]);
  }

  Widget _tabPengurus() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _judulBagian(
          Icons.groups_rounded, 'Pengurus OSIS (${_filteredOfficers.length})'),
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
            ? 'Daftar pengurus per jabatan belum dikeluarkan server. '
                'Koordinator tiap seksi bisa dilihat di tab Seksi.'
            : 'Tidak ada pengurus yang cocok dengan pencarian.')
      else
        for (var i = 0; i < _filteredOfficers.length; i++) ...[
          GenZEntrance(
              index: i + 1, child: _officerCard(_filteredOfficers[i], i)),
          const SizedBox(height: 8),
        ],
    ]);
  }

  IconData _divisionIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('agama') || n.contains('rohan')) {
      return Icons.mosque_rounded;
    }
    if (n.contains('disiplin') || n.contains('tata')) {
      return Icons.verified_user_rounded;
    }
    if (n.contains('olahraga') || n.contains('sehat')) {
      return Icons.sports_soccer_rounded;
    }
    if (n.contains('seni') || n.contains('kreatif')) {
      return Icons.palette_rounded;
    }
    if (n.contains('humas') || n.contains('dokumentasi')) {
      return Icons.campaign_rounded;
    }
    if (n.contains('bersih') || n.contains('lingkungan')) {
      return Icons.eco_rounded;
    }
    if (n.contains('akademik') || n.contains('ilmu')) {
      return Icons.menu_book_rounded;
    }
    if (n.contains('keamanan')) return Icons.shield_rounded;
    return Icons.category_rounded;
  }

  Widget _tabSeksi() {
    final q = _divisionQuery.trim().toLowerCase();
    final divisions = q.isEmpty
        ? _divisions
        : _divisions
            .where((d) => '${d['name']} ${d['coordinator_name'] ?? ''}'
                .toLowerCase()
                .contains(q))
            .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _judulBagian(
          Icons.category_rounded, 'Seksi Bidang (${divisions.length})'),
      const SizedBox(height: 4),
      const Text('Ketuk seksi untuk lihat tugas & koordinatornya.',
          style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      const SizedBox(height: 8),
      if (_divisions.isNotEmpty) ...[
        TextField(
          onChanged: (v) => setState(() => _divisionQuery = v),
          decoration: premiumFieldDecoration(
            label: 'Cari seksi bidang',
            icon: Icons.search_rounded,
            hint: 'mis. keagamaan, olahraga',
          ),
        ),
        const SizedBox(height: 10),
      ],
      if (divisions.isEmpty)
        _emptyCard(_divisions.isEmpty
            ? 'Seksi bidang belum dikeluarkan server.'
            : 'Tidak ada seksi yang cocok dengan pencarian.')
      else
        LayoutBuilder(builder: (context, c) {
          final tileW = (c.maxWidth - 8) / 2;
          return Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < divisions.length; i++)
              SizedBox(
                width: tileW,
                child: GenZEntrance(
                    index: i + 1, child: _divisionTile(divisions[i], i)),
              ),
          ]);
        }),
    ]);
  }

  Widget _divisionTile(Map<String, dynamic> d, int i) {
    final grad = _avatarGradients[i % _avatarGradients.length];
    final coordinator = _s(d, ['coordinator_name'], '');
    return PressableScale(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showDivision(d, grad),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: grad.first.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                  color: grad.first.withValues(alpha: 0.14),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: grad),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: grad.first.withValues(alpha: 0.45),
                      blurRadius: 9,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(_divisionIcon(_s(d, ['name'])),
                    color: Colors.white, size: 21),
              ),
              const SizedBox(height: 8),
              Text(_s(d, ['name'], 'Seksi Bidang'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              _pill(
                  coordinator.isEmpty ? 'Koordinator belum diisi' : coordinator,
                  grad),
            ]),
          ),
        ),
      ),
    );
  }

  void _showDivision(Map<String, dynamic> d, List<Color> grad) {
    final coordinator = _s(d, ['coordinator_name'], '');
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
              icon: _divisionIcon(_s(d, ['name'])),
              title: _s(d, ['name'], 'Seksi Bidang'),
              subtitle: coordinator.isEmpty
                  ? 'Koordinator belum diisi server.'
                  : 'Koordinator: $coordinator',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                  _s(
                      d,
                      ['description'],
                      'Tugas seksi ini belum '
                      'dijelaskan server.'),
                  style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.textSecondary)),
            ),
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
      final v = stripHtmlInline(it[k]);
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
      final v = stripHtmlInline(it[k]);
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
