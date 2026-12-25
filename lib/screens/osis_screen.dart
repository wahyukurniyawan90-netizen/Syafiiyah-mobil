import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/genz_premium.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';
import '../core/osis_officers.dart';
import '../core/osis_policy.dart';
import '../core/text_clean.dart';
import 'api_features_screen.dart' show fmtDateId;
import 'osis_expansion_screen.dart';

/// Menu OSIS — pintu per jabatan (audit 2026-12-20,
/// OsisPolicy): siswa berpenanda OSIS, guru pembina
/// berpenanda (osis_role=pembina/is_osis_pembina, lihat saja),
/// admin berpenanda/admin_sistem. Bukan OSIS tidak melihat
/// menu ini sama sekali, dan layar ini menolak dibuka paksa.
/// Hak tambah mengikuti jabatan: Ketua/Wakil, Sekretaris &
/// Admin tambah agenda/proker/pengumuman/dokumentasi;
/// Koordinator tanpa pengumuman; Bendahara/Anggota
/// dokumentasi saja; Pembina lihat saja.
///
/// Isi: pengurus/jabatan, seksi bidang, program kerja,
/// agenda/kegiatan, pengumuman OSIS, dokumentasi.
/// Cek live 2026-12-19: GET /osis SUDAH ada (12 seksi bidang +
/// koordinator, pengumuman, events, portal_url) TETAPI tidak
/// memuat officers/members; /osis/members ada (401 tanpa token).
/// Tab Pengurus WAJIB menggabung members + koordinator seksi +
/// akun login berpenanda (mergeOsisOfficers) — jangan hanya
/// membaca officers dari GET /osis, itu yang membuat Pengurus
/// (0) padahal data ada (Sandi 2026-12-19 23.08 WIB).
class OsisScreen extends StatefulWidget {
  final bool previewSample;

  /// Pratinjau berlabel per jabatan (screenshot/tes):
  /// osis_role contoh + peran aplikasi contoh, mis.
  /// previewOsisRole 'pembina' + previewAppRole 'guru'.
  final String previewOsisRole;
  final String previewAppRole;
  const OsisScreen({
    super.key,
    this.previewSample = false,
    this.previewOsisRole = '',
    this.previewAppRole = 'siswa',
  });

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
  final List<String> _failedModules = [];
  String _query = '';
  String _divisionQuery = '';
  int _tab = 0; // 0 Beranda, 1 Kegiatan, 2 Pengurus, 3 Seksi

  bool get _connected => _waiting == null && !_preview && !_loading;

  /// Hak jabatan akun ini; pratinjau memakai jabatan contoh
  /// berlabel agar tombol Tambah tampil sesuai haknya.
  OsisAccess get _access => _preview
      ? OsisPolicy.access({
          'is_osis': true,
          if (widget.previewOsisRole.isNotEmpty)
            'osis_role': widget.previewOsisRole,
          if (widget.previewOsisRole == 'pembina') 'is_osis_pembina': true,
        }, widget.previewAppRole)
      : ApiClient.instance.osisAccess;
  String get _jabatan => _access.label;

  @override
  void initState() {
    super.initState();
    _preview = widget.previewSample;
    if (_preview) {
      _loading = false;
      _fillSample();
    } else if (!_access.canView) {
      // Bukan OSIS: jangan muat data apa pun, layar terkunci.
      _loading = false;
    } else {
      _load();
    }
  }

  void _fillSample() {
    _officers = [
      {
        'name': 'Contoh: Nadia Prameswari',
        'osis_role': 'Ketua OSIS',
        'class_name': 'TKJ XI',
        // Foto contoh pratinjau (logo sekolah); data asli foto
        // siswa dari photo_url server.
        'photo_url': 'assets/images/logo-smk-salafiyah.png'
      },
      {
        'name': 'Contoh: Rizki Ramadhan',
        'osis_role': 'Wakil Ketua',
        'class_name': 'TKJ XI',
        'photo_url': 'assets/images/logo-pondok-al-fadly.png'
      },
      {
        'name': 'Contoh: Salsa Aulia',
        'osis_role': 'Sekretaris',
        'class_name': 'TKJ X',
        'photo_url': 'assets/images/logo-smk-salafiyah.png'
      },
      {
        'name': 'Contoh: Fajar Nugroho',
        'osis_role': 'Bendahara',
        'class_name': 'TKJ XII'
      },
      {
        'name': 'Contoh: Dina Amelia',
        'osis_role': 'Sie Kerohanian',
        'class_name': 'TKJ X',
        'photo_url': 'assets/images/logo-pondok-al-fadly.png'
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
        'coordinator_name': 'Contoh: Raka Pratama',
        'coordinator_photo_url': 'assets/images/logo-smk-salafiyah.png'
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
    // Pratinjau memakai jalur gabung yang sama dengan data asli:
    // pengurus inti + koordinator seksi, dedupe per nama.
    _officers = mergeOsisOfficers(members: _officers, divisions: _divisions);
  }

  List<Map<String, dynamic>> _listOf(dynamic raw) => raw is List
      ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  Future<void> _load() async {
    setState(() {
      // Segarkan di latar bila data sudah tampil, jangan kembali
      // ke spinner kosong.
      _loading = _officers.isEmpty &&
          _programs.isEmpty &&
          _agenda.isEmpty &&
          _announcements.isEmpty;
      _waiting = null;
      _preview = false;
      _failedModules.clear();
    });
    try {
      // Dashboard dan modul dimuat bersamaan, bukan berurutan.
      final dashFuture = ApiClient.instance.getOsisDashboard();
      // Modul internal (login OSIS): members/programs/agenda/
      // announcements. Satu modul gagal tidak menjatuhkan yang
      // lain; pengurus tetap tampil dari koordinator seksi +
      // akun login bila members belum mengeluarkan data.
      Future<List<Map<String, dynamic>>> module(
          String key, String label) async {
        try {
          return await ApiClient.instance.getOsisModule(key);
        } catch (_) {
          // Dicatat: banner sebagian gagal + badge bukan
          // TERHUBUNG penuh.
          _failedModules.add(label);
          return [];
        }
      }

      final both = await Future.wait<dynamic>([
        dashFuture,
        Future.wait([
          module('members', 'pengurus'),
          module('programs', 'program kerja'),
          module('agenda', 'agenda'),
          module('announcements', 'pengumuman'),
        ]),
      ]);
      final dash = both[0] as Map<String, dynamic>;
      final results = both[1] as List<List<Map<String, dynamic>>>;
      if (!mounted) return;
      final divisions = _listOf(dash['divisions']);
      final dashAnnouncements = _listOf(dash['announcements']);
      setState(() {
        _divisions = divisions;
        _officers = mergeOsisOfficers(
          members: [
            ..._listOf(dash['officers'] ?? dash['members']),
            ...results[0],
          ],
          divisions: divisions,
          currentUser: ApiClient.instance.currentUser,
          currentJabatan: _jabatan,
        );
        _programs =
            results[1].isNotEmpty ? results[1] : _listOf(dash['programs']);
        _agenda = results[2].isNotEmpty
            ? results[2]
            : _listOf(dash['agenda'] ?? dash['events']);
        _announcements = results[3].isNotEmpty ? results[3] : dashAnnouncements;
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

  DateTime? _agendaDate(Map<String, dynamic> a) =>
      dateOfFields(a, [...agendaDateKeys, 'published_at', 'created_at']);

  /// Agenda: mendatang terdekat dulu (termasuk multi-hari yang
  /// sedang berlangsung), lampau sesudahnya terbaru dulu.
  List<Map<String, dynamic>> get _sortedAgenda {
    final upcoming = upcomingAgenda(_agenda);
    String keyOf(Map<String, dynamic> a) =>
        '${a['id'] ?? ''}|${_s(a, ['title', 'name'], '')}|'
        '${_agendaDate(a)?.toIso8601String() ?? ''}';
    final upcomingKeys = upcoming.map(keyOf).toSet();
    final past = _agenda.where((a) => !upcomingKeys.contains(keyOf(a))).toList()
      ..sort((a, b) {
        final da = _agendaDate(a);
        final db = _agendaDate(b);
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
    return [...upcoming, ...past];
  }

  List<Map<String, dynamic>> get _sortedAnnouncements {
    final list = [..._announcements]..sort((a, b) {
        final da =
            dateOfFields(a, ['published_at', 'created_at', 'date', 'start_at']);
        final db =
            dateOfFields(b, ['published_at', 'created_at', 'date', 'start_at']);
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return db.compareTo(da);
      });
    return list;
  }

  /// Program yang benar-benar berjalan (status), bukan asal pertama.
  List<Map<String, dynamic>> get _runningPrograms => _programs.where((p) {
        final s = _s(p, ['status'], '').toLowerCase();
        return s.contains('jalan') ||
            s.contains('aktif') ||
            s.contains('ongoing') ||
            s.contains('progress') ||
            s.contains('berlangsung');
      }).toList();

  String _coordinatorName(Map<String, dynamic> d) {
    final direct = _s(d, ['coordinator_name'], '');
    if (direct.isNotEmpty) return dedupeRepeatedName(direct);
    final nested = d['coordinator'];
    if (nested is Map) {
      return dedupeRepeatedName(_s(Map<String, dynamic>.from(nested),
          ['name', 'full_name', 'student_name', 'nama'], ''));
    }
    return '';
  }

  String _coordinatorPhoto(Map<String, dynamic> d) {
    final direct = _s(
        d,
        [
          'coordinator_photo_url',
          'coordinator_avatar_url',
          'coordinator_foto_url',
          'coordinator_image_url',
          'coordinator_photo',
          'coordinator_avatar',
          'coordinator_foto',
        ],
        '');
    if (direct.isNotEmpty) return direct;
    final nested = d['coordinator'];
    if (nested is Map) {
      return osisOfficerPhoto(Map<String, dynamic>.from(nested));
    }
    return '';
  }

  Future<void> _openPortal() async {
    final url = ApiClient.resolveMediaUrl(_portalUrl);
    var ok = false;
    try {
      ok =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Portal OSIS tidak bisa dibuka.')));
    }
  }

  List<Map<String, dynamic>> get _filteredOfficers {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _officers;
    return _officers.where((o) {
      final hay = [
        o['name'],
        o['osis_role'],
        o['position'],
        o['class_name'],
        o['division']
      ].map((e) => (e ?? '').toString().toLowerCase()).join(' ');
      return hay.contains(q);
    }).toList();
  }

  // ===== Rombak total 2026-12-19 (perintah Sandi: OSIS terlalu
  // kaku, monoton, membingungkan). Alur baru 4 tab yang jelas:
  // Beranda (sorotan terdekat) -> Kegiatan -> Pengurus -> Seksi.
  // Tidak ada lagi grid modul seragam + daftar panjang campur.
  @override
  Widget build(BuildContext context) {
    if (!_preview && !_access.canView) return _lockedScreen(context);
    return Scaffold(
      backgroundColor:
          context.isDark ? AppColors.darkBg : const Color(0xFFF6F3FF),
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
              if (_failedModules.isNotEmpty && !_preview && !_loading) ...[
                GenZCard(
                  accent: AppColors.goldMain,
                  child: Row(children: [
                    const Icon(Icons.cloud_off_rounded,
                        color: AppColors.goldDark, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sebagian modul gagal dimuat: '
                        '${_failedModules.join(', ')}. Data lain tetap '
                        'asli; tarik ke bawah untuk coba lagi.',
                        style: TextStyle(
                            fontSize: 11.5,
                            height: 1.4,
                            color: context.premium.muted),
                      ),
                    ),
                  ]),
                ),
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

  /// Penjaga layar: dibuka paksa akun bukan OSIS (siswa biasa,
  /// guru bukan pembina, admin tanpa penanda, orang tua/PPL)
  /// ditolak jujur, tanpa data OSIS apa pun.
  Widget _lockedScreen(BuildContext context) {
    return Scaffold(
      backgroundColor:
          context.isDark ? AppColors.darkBg : const Color(0xFFF6F3FF),
      appBar: premiumAppBar(
        title: 'OSIS',
        colors: const [
          Color(0xFF4C1D95),
          Color(0xFF7C3AED),
          Color(0xFFDB2777),
        ],
      ),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context),
          children: [
            GenZCard(
              accent: const Color(0xFF7C3AED),
              child: Column(children: [
                const Icon(Icons.lock_rounded,
                    color: Color(0xFF7C3AED), size: 34),
                const SizedBox(height: 10),
                const Text('Menu OSIS khusus pengurus & pembina',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(
                  'Menu ini hanya untuk siswa pengurus OSIS, guru '
                  'pembina OSIS, dan admin OSIS yang ditunjuk di '
                  'server. Akun ini belum berpenanda OSIS, jadi '
                  'data OSIS tidak ditampilkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      color: context.premium.muted),
                ),
                const SizedBox(height: 14),
                PremiumPrimaryButton(
                  label: 'Kembali',
                  icon: Icons.arrow_back_rounded,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ]),
            ),
          ],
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
                : _failedModules.isNotEmpty
                    ? 'SEBAGIAN TERHUBUNG'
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
                    const SizedBox(height: 6),
                    // Badge jabatan + hak ringkas (audit per
                    // jabatan): jelas siapa dan boleh apa.
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.75)),
                      ),
                      child: Text(
                        _jabatan.isEmpty
                            ? _access.rightsSummary
                            : '$_jabatan • ${_access.rightsSummary}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            height: 1.35,
                            fontWeight: FontWeight.w800),
                      ),
                    ),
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
        gradient: LinearGradient(colors: [
          context.premium.surface,
          context.premium.dark
              ? const Color(0xFF241640)
              : const Color(0xFFF5F0FF),
        ]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: context.premium.dark
                ? const Color(0xFF7C3AED).withValues(alpha: 0.55)
                : const Color(0xFFE9E2FF)),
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
                                  : context.premium.muted)),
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
    final upcoming = upcomingAgenda(_agenda);
    final nextAgenda = upcoming.isEmpty ? null : upcoming.first;
    final sortedNews = _sortedAnnouncements;
    final latestNews = sortedNews.isEmpty ? null : sortedNews.first;
    final runningList = _runningPrograms;
    final running = runningList.isEmpty ? null : runningList.first;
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
      const SizedBox(height: 8),
      // Pintu OSIS diperluas (bagian C): aspirasi, pengajuan
      // kegiatan, absensi pengurus, surat izin QR.
      PressableScale(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => OsisExpansionScreen(
                  previewSample: _preview,
                  previewOsisRole: widget.previewOsisRole,
                  previewAppRole: widget.previewAppRole,
                  onCreate: _preview
                      ? null
                      : (m, b) =>
                          ApiClient.instance.createOsisExpansionItem(m, b),
                  onAction: _preview
                      ? null
                      : (m, id, b) =>
                          ApiClient.instance.actOsisExpansionItem(m, id, b),
                ),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4C1D95), Color(0xFF7C3AED), Color(0xFFBE185D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: AppColors.goldLight.withValues(alpha: 0.7)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.38),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: AppColors.goldLight, size: 26),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('OSIS Lanjutan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w900)),
                        Text(
                            'Aspirasi • Pengajuan Kegiatan • Absensi • Surat QR',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                TextStyle(color: Colors.white70, fontSize: 10.5)),
                      ]),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded,
                    color: Colors.white, size: 20),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(height: 16),
      _judulBagian(Icons.event_rounded, 'Agenda Terdekat',
          onAll: () => setState(() => _tab = 1)),
      const SizedBox(height: 8),
      if (nextAgenda == null)
        _emptyCard(_agenda.isEmpty
            ? 'Belum ada agenda dari server. '
                'Agenda OSIS berikutnya tampil di sini.'
            : 'Belum ada agenda mendatang. Agenda lampau ada di '
                'tab Kegiatan.')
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
              onTap: _openPortal,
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
    final dt = _agendaDate(a);
    final end = dateOfFields(a, agendaEndKeys);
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
            if (cleanField(a, ['description', 'body', 'isi', 'excerpt'])
                .isNotEmpty)
              Text(cleanField(a, ['description', 'body', 'isi', 'excerpt']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: context.premium.muted)),
            Text(
                dt == null
                    ? ''
                    : end != null &&
                            DateTime(end.year, end.month, end.day)
                                .isAfter(DateTime(dt.year, dt.month, dt.day))
                        ? '${formatDateId(dt)} – ${formatDateId(end)}'
                        : formatDateId(dt),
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
        for (var i = 0; i < _sortedAgenda.length; i++) ...[
          GenZEntrance(index: i + 1, child: _agendaSorotan(_sortedAgenda[i])),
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
        for (var i = 0; i < _sortedAnnouncements.length; i++) ...[
          GenZEntrance(
              index: i + 1,
              child: _simpleCard(
                  _sortedAnnouncements[i],
                  Icons.campaign_rounded,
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

  // Bagan struktur organisasi (perintah Sandi 2026-12-19
  // 23.12 WIB: jangan daftar biasa, buat bentuk struktur
  // yang keren modern): Ketua di atas -> Wakil ->
  // Sekretaris & Bendahara sejajar -> pengurus lain ->
  // koordinator seksi, garis penghubung beranimasi ungu
  // Gen Z. Jabatan inti yang belum diisi server tampil
  // sebagai slot kosong jujur, bukan nama karangan.
  Widget _tabPengurus() {
    final searching = _query.trim().isNotEmpty;
    List<Map<String, dynamic>> tier(int r) => _filteredOfficers
        .where((o) => osisOfficerRank(_s(o, ['osis_role'], '')) == r)
        .toList();
    final ketua = tier(0);
    final wakil = tier(1);
    final sekretaris = tier(2);
    final bendahara = tier(3);
    final lain = tier(4);
    final koordinator = tier(5);
    var step = 0;
    Widget masuk(Widget w) => GenZEntrance(index: ++step, child: w);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _judulBagian(Icons.account_tree_rounded,
          'Struktur OSIS (${_filteredOfficers.length})'),
      const SizedBox(height: 4),
      Text(
          'Bagan pengurus dari Ketua sampai koordinator seksi. '
          'Ketuk kartu untuk detailnya.',
          style: TextStyle(fontSize: 11, color: context.premium.muted)),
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
        const SizedBox(height: 10),
      ],
      if (_filteredOfficers.isEmpty)
        _emptyCard(_officers.isEmpty
            ? 'Belum ada pengurus yang dikeluarkan server. '
                'Koordinator seksi dan jabatan akunmu tampil di '
                'bagan ini begitu datanya terisi di server.'
            : 'Tidak ada pengurus yang cocok dengan pencarian.')
      else ...[
        _orgLevelLabel('PENGURUS INTI'),
        const SizedBox(height: 8),
        // Tingkat 1: Ketua, paling besar di tengah.
        if (ketua.isNotEmpty)
          for (final o in ketua) ...[
            masuk(Center(child: _orgNode(o, ketua: true))),
            const _FlowConnector(),
          ]
        else if (!searching) ...[
          masuk(Center(child: _orgEmptySlot('Ketua OSIS'))),
          const _FlowConnector(),
        ],
        // Tingkat 2: Wakil Ketua.
        if (wakil.isNotEmpty)
          for (final o in wakil) ...[
            masuk(Center(child: _orgNode(o))),
            const _FlowConnector(),
          ]
        else if (!searching) ...[
          masuk(Center(child: _orgEmptySlot('Wakil Ketua'))),
          const _FlowConnector(),
        ],
        // Tingkat 3: Sekretaris & Bendahara sejajar, disambung
        // garis bus horizontal dari tengah.
        if (sekretaris.isNotEmpty || bendahara.isNotEmpty || !searching) ...[
          const _BusConnector(),
          masuk(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: sekretaris.isNotEmpty
                    ? _orgNode(sekretaris.first, compact: true)
                    : _orgEmptySlot('Sekretaris', compact: true)),
            const SizedBox(width: 10),
            Expanded(
                child: bendahara.isNotEmpty
                    ? _orgNode(bendahara.first, compact: true)
                    : _orgEmptySlot('Bendahara', compact: true)),
          ])),
          // Sekretaris/bendahara tambahan (mis. wakilnya) di
          // bawahnya, tetap sejajar dua kolom.
          if (sekretaris.length > 1 || bendahara.length > 1) ...[
            const SizedBox(height: 8),
            _orgGrid([...sekretaris.skip(1), ...bendahara.skip(1)], masuk),
          ],
        ],
        // Tingkat 4: pengurus lain (sie/bidang dari members).
        if (lain.isNotEmpty) ...[
          const _FlowConnector(),
          _orgLevelLabel('PENGURUS BIDANG'),
          const SizedBox(height: 8),
          _orgGrid(lain, masuk),
        ],
        // Tingkat 5: koordinator tiap seksi bidang.
        if (koordinator.isNotEmpty) ...[
          const _FlowConnector(),
          _orgLevelLabel('KOORDINATOR SEKSI'),
          const SizedBox(height: 8),
          _orgGrid(koordinator, masuk),
        ],
      ],
    ]);
  }

  Widget _orgLevelLabel(String text) {
    return Row(children: [
      const Expanded(child: _OrgLine()),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF7C3AED), Color(0xFFBE185D)]),
          borderRadius: BorderRadius.circular(99),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w900)),
      ),
      const Expanded(child: _OrgLine()),
    ]);
  }

  Widget _orgGrid(
      List<Map<String, dynamic>> items, Widget Function(Widget) masuk) {
    return LayoutBuilder(builder: (context, c) {
      final w = (c.maxWidth - 10) / 2;
      return Wrap(spacing: 10, runSpacing: 10, children: [
        for (final o in items)
          SizedBox(width: w, child: masuk(_orgNode(o, compact: true))),
      ]);
    });
  }

  Widget _orgEmptySlot(String jabatan, {bool compact = false}) {
    return Container(
      width: compact ? null : 250,
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFF7C3AED).withValues(alpha: 0.4), width: 1.2),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.person_add_alt_1_rounded,
            color: Color(0xFF7C3AED), size: 20),
        const SizedBox(height: 4),
        Text(jabatan,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: Color(0xFF4C1D95))),
        Text('belum diisi server',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9.5, color: context.premium.muted)),
      ]),
    );
  }

  void _showOfficer(Map<String, dynamic> o) {
    final name = dedupeRepeatedName(_s(o, ['name', 'full_name'], 'Pengurus OSIS'));
    final jabatan = _s(o, ['osis_role', 'position', 'jabatan'], 'Pengurus');
    final kelas = _s(o, ['class_name'], '');
    final division = _s(o, ['division'], '');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.premium.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _officerAvatar(o,
                size: 72,
                grad: const [Color(0xFF7C3AED), Color(0xFFBE185D)],
                ketua: osisOfficerRank(jabatan) == 0),
            const SizedBox(height: 10),
            PremiumSheetHeader(
              icon: osisOfficerRank(jabatan) == 0
                  ? Icons.emoji_events_rounded
                  : Icons.groups_rounded,
              title: name,
              subtitle: jabatan,
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                  [
                    if (kelas.isNotEmpty) 'Kelas: $kelas',
                    if (division.isNotEmpty) 'Seksi bidang: $division',
                    'Bagian dari struktur pengurus OSIS sekolah.',
                  ].join('\n'),
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: context.premium.muted)),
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
            .where((d) =>
                '${d['name']} ${_coordinatorName(d)} ${d['description'] ?? ''}'
                    .toLowerCase()
                    .contains(q))
            .toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _judulBagian(
          Icons.category_rounded, 'Seksi Bidang (${divisions.length})'),
      const SizedBox(height: 4),
      Text('Ketuk seksi untuk lihat tugas & koordinatornya.',
          style: TextStyle(fontSize: 11, color: context.premium.muted)),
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
    final coordinator = _coordinatorName(d);
    final coordinatorPhoto = _coordinatorPhoto(d);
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
              gradient: LinearGradient(colors: [
                context.premium.surface,
                context.premium.dark
                    ? const Color(0xFF241640)
                    : const Color(0xFFF5F0FF),
              ]),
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
              Row(children: [
                if (coordinator.isNotEmpty) ...[
                  PersonAvatar(
                      name: coordinator, photo: coordinatorPhoto, size: 24),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: _pill(
                      coordinator.isEmpty
                          ? 'Koordinator belum diisi'
                          : coordinator,
                      grad),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  void _showDivision(Map<String, dynamic> d, List<Color> grad) {
    final coordinator = _coordinatorName(d);
    final coordinatorPhoto = _coordinatorPhoto(d);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.premium.surface,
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
            if (coordinator.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(children: [
                PersonAvatar(
                    name: coordinator, photo: coordinatorPhoto, size: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(coordinator,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w900)),
                        Text('Koordinator seksi',
                            style: TextStyle(
                                fontSize: 11, color: context.premium.muted)),
                      ]),
                ),
              ]),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                  _s(
                      d,
                      ['description'],
                      'Tugas seksi ini belum '
                      'dijelaskan server.'),
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: context.premium.muted)),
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
        Row(children: [
          Icon(Icons.cloud_off_rounded, color: AppColors.goldDark, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text('Menunggu sambungan server',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(_waiting!,
            style: TextStyle(
                fontSize: 11.5, height: 1.45, color: context.premium.muted)),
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
          style: TextStyle(
              fontSize: 11.5, height: 1.45, color: context.premium.muted)),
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

  // Foto pengurus di bagan struktur (Sandi 2026-12-19 23.15 WIB:
  // foto kok tidak tampil). photo_url server (relatif dirapikan
  // resolveMediaUrl) tampil lingkaran; belum ada/gagal dimuat =
  // inisial nama di gradasi, jangan lingkaran kosong/ikon saja.
  Widget _officerAvatar(Map<String, dynamic> o,
      {required double size, required List<Color> grad, bool ketua = false}) {
    final name = dedupeRepeatedName(_s(o, ['name', 'full_name'], 'Pengurus OSIS'));
    final initials = name
        .replaceFirst('Contoh: ', '')
        .split(' ')
        .where((e) => e.isNotEmpty)
        .take(2)
        .map((e) => e[0].toUpperCase())
        .join();
    Widget fallback() => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: grad),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(initials.isEmpty ? 'O' : initials,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.34,
                  fontWeight: FontWeight.w900)),
        );
    final raw = _s(o, ['photo_url'], '');
    final Widget isi;
    if (raw.startsWith('assets/')) {
      // Hanya foto contoh pratinjau berlabel.
      isi = Image.asset(raw,
          width: size,
          height: size,
          cacheWidth: (size * 3).round(),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback());
    } else if (ApiClient.resolveMediaUrl(raw).isNotEmpty) {
      isi = CachedNetworkImage(
        imageUrl: ApiClient.resolveMediaUrl(raw),
        width: size,
        height: size,
        memCacheWidth: (size * 3).round(),
        memCacheHeight: (size * 3).round(),
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback(),
        errorWidget: (_, __, ___) => fallback(),
      );
    } else {
      isi = fallback();
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: ketua ? AppColors.goldLight : Colors.white, width: 2.4),
        boxShadow: [
          BoxShadow(
            color: grad.first.withValues(alpha: 0.55),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipOval(child: isi),
    );
  }

  // Kartu simpul bagan struktur: Ketua paling besar gradasi
  // ungu-pink bermahkota emas, pengurus inti putih berbingkai
  // ungu, koordinator berikon seksinya. Ketuk = detail.
  Widget _orgNode(Map<String, dynamic> o,
      {bool ketua = false, bool compact = false}) {
    final name = dedupeRepeatedName(_s(o, ['name', 'full_name'], 'Pengurus OSIS'));
    final jabatan = _s(o, ['osis_role', 'position', 'jabatan'], 'Pengurus');
    final rank = osisOfficerRank(jabatan);
    final grad = switch (rank) {
      0 => const [Color(0xFF4C1D95), Color(0xFFBE185D)],
      1 => const [Color(0xFF7C3AED), Color(0xFFC084FC)],
      2 => const [Color(0xFF0369A1), Color(0xFF38BDF8)],
      3 => const [Color(0xFFD97706), AppColors.goldMain],
      5 => _avatarGradients[
          _s(o, ['division'], jabatan).length % _avatarGradients.length],
      _ => const [Color(0xFFBE185D), Color(0xFFF472B6)],
    };
    final avatarSize = ketua ? 56.0 : (compact ? 42.0 : 48.0);
    final kelas = _s(o, ['class_name'], '');
    final division = _s(o, ['division'], '');
    return PressableScale(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _showOfficer(o),
          child: Container(
            width: compact ? null : (ketua ? 286 : 258),
            constraints: BoxConstraints(minHeight: ketua ? 118 : 96),
            padding: EdgeInsets.fromLTRB(12, ketua ? 16 : 12, 12, 12),
            decoration: BoxDecoration(
              gradient: ketua
                  ? const LinearGradient(
                      colors: [
                        Color(0xFF4C1D95),
                        Color(0xFF7C3AED),
                        Color(0xFFBE185D),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : LinearGradient(
                      colors: context.isDark
                          ? const [Color(0xFF241640), Color(0xFF1B1033)]
                          : const [Colors.white, Color(0xFFF5F0FF)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: ketua
                      ? AppColors.goldMain
                      : grad.first.withValues(alpha: 0.45),
                  width: ketua ? 1.6 : 1.2),
              boxShadow: [
                BoxShadow(
                  color: grad.first.withValues(alpha: ketua ? 0.5 : 0.22),
                  blurRadius: ketua ? 18 : 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [
                _officerAvatar(o, size: avatarSize, grad: grad, ketua: ketua),
                if (ketua)
                  const Positioned(
                    top: -13,
                    right: -13,
                    child: Icon(Icons.emoji_events_rounded,
                        color: AppColors.goldLight, size: 26),
                  ),
                // Ikon seksi jadi lencana kecil di foto koordinator,
                // bukan menggantikan foto/inisialnya.
                if (rank == 5)
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: grad),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.8),
                      ),
                      child: Icon(
                          _divisionIcon(division.isEmpty ? jabatan : division),
                          color: Colors.white,
                          size: 12),
                    ),
                  ),
              ]),
              const SizedBox(height: 7),
              Text(name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: ketua ? 14.5 : 12,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                      color: ketua ? Colors.white : context.premium.onSurface)),
              const SizedBox(height: 5),
              Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 5,
                  runSpacing: 4,
                  children: [
                    _pill(
                        jabatan,
                        ketua
                            ? const [AppColors.goldDark, AppColors.goldMain]
                            : grad),
                    if (kelas.isNotEmpty)
                      _pill(kelas, const [
                        AppColors.emeraldMain,
                        AppColors.emeraldLight
                      ]),
                  ]),
            ]),
          ),
        ),
      ),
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
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface)),
          ),
          const SizedBox(width: 8),
          _pill(statusLabelId(_s(p, ['status'], 'rencana')),
              const [Color(0xFFBE185D), Color(0xFFF472B6)]),
        ]),
        if (_s(p, ['description'], '').isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(_s(p, ['description']),
              style: TextStyle(
                  fontSize: 11, height: 1.4, color: context.premium.muted)),
        ],
        if (progress != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: Text('Progres',
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: context.premium.muted)),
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
    final date = fmtDateId(it['published_at'] ??
        it['created_at'] ??
        it['date'] ??
        it['start_date'] ??
        it['start_at']);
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
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface)),
            if (cleanField(it, ['body', 'isi', 'excerpt', 'description'])
                .isNotEmpty)
              Text(cleanField(it, ['body', 'isi', 'excerpt', 'description']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11,
                      height: 1.4,
                      color: context.premium.muted)),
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
    // Pratinjau contoh: modul dibuka dengan data contoh
    // berlabel agar hak tombol Tambah per jabatan terlihat;
    // simpan tidak menembak server (lihat _OsisModuleScreen).
    if (_preview) {
      final sample = switch (m.key) {
        'members' => _officers,
        'programs' => _programs,
        'agenda' => _agenda,
        'announcements' => _announcements,
        _ => <Map<String, dynamic>>[],
      };
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => _OsisModuleScreen(
                module: m, prefetched: sample, access: _access, preview: true)),
      );
      return;
    }
    // Dokumentasi selalu dibuka ke layar modulnya (endpoint
    // dimuat di sana), bukan sheet "belum dibuat".
    if (m.key == 'documentation' && !_preview) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => _OsisModuleScreen(module: m, access: _access)),
      );
      return;
    }
    if (!_connected) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.premium.surface,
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
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: context.premium.muted)),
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
    // Data modul yang sudah termuat (members/programs/agenda/
    // announcements + gabungan pengurus) dibuka langsung;
    // dokumentasi dimuat endpoint-nya di layar modul.
    final prefetched = switch (m.key) {
      'members' => _officers,
      'programs' => _programs,
      'agenda' => _agenda,
      'announcements' => _announcements,
      _ => null,
    };
    if (prefetched == null) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.premium.surface,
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
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: context.premium.muted)),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (_portalUrl.isNotEmpty)
                  PremiumPrimaryButton(
                    label: 'Buka Portal OSIS',
                    icon: Icons.open_in_new_rounded,
                    onPressed: _openPortal,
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
          builder: (_) => _OsisModuleScreen(
              module: m, prefetched: prefetched, access: _access)),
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

  /// Hak jabatan akun yang membuka modul ini; tombol Tambah
  /// hanya tampil bila jabatan berhak atas modul ini.
  final OsisAccess access;
  final bool preview;
  const _OsisModuleScreen(
      {required this.module,
      this.prefetched,
      required this.access,
      this.preview = false});

  @override
  State<_OsisModuleScreen> createState() => _OsisModuleScreenState();
}

class _OsisModuleScreenState extends State<_OsisModuleScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  String _query = '';

  bool get _canCreate => widget.access.canCreate(widget.module.key);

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
    if (widget.preview) return;
    // Refresh SELALU memuat ulang endpoint modul (termasuk
    // program kerja), bukan hanya GET /osis. Pengurus digabung
    // ulang mergeOsisOfficers (members modul + koordinator
    // seksi dashboard + akun login).
    if (_items.isEmpty) setState(() => _loading = true);
    List<Map<String, dynamic>> listOf(dynamic raw) => raw is List
        ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : [];
    List<Map<String, dynamic>>? moduleItems;
    Object? moduleError;
    // Pengurus selalu butuh dashboard (koordinator seksi):
    // muat bersamaan dengan modul, bukan berurutan.
    final dashFuture = widget.module.key == 'members'
        ? ApiClient.instance
            .getOsisDashboard()
            .then<Map<String, dynamic>?>((v) => v)
            .catchError((_) => null)
        : null;
    try {
      moduleItems = await ApiClient.instance.getOsisModule(widget.module.key);
    } catch (e) {
      moduleError = e;
    }
    Map<String, dynamic>? dash;
    if (dashFuture != null) {
      dash = await dashFuture;
    } else if (moduleItems == null || moduleItems.isEmpty) {
      try {
        dash = await ApiClient.instance.getOsisDashboard();
      } catch (_) {
        dash = null;
      }
    }
    if (!mounted) return;
    List<Map<String, dynamic>>? next;
    if (widget.module.key == 'members') {
      next = mergeOsisOfficers(
        members: [
          ...listOf(dash?['officers'] ?? dash?['members']),
          ...?moduleItems,
        ],
        divisions: listOf(dash?['divisions']),
        currentUser: ApiClient.instance.currentUser,
        currentJabatan: ApiClient.instance.osisRoleLabel,
      );
    } else if (moduleItems != null && moduleItems.isNotEmpty) {
      next = moduleItems;
    } else if (dash != null) {
      final fromDash = switch (widget.module.key) {
        'programs' => listOf(dash['programs']),
        'agenda' => listOf(dash['agenda'] ?? dash['events']),
        'announcements' => listOf(dash['announcements']),
        'documentation' => listOf(dash['documentation']),
        _ => <Map<String, dynamic>>[],
      };
      if (fromDash.isNotEmpty) next = fromDash;
    }
    setState(() {
      if (next != null && next.isNotEmpty) _items = next;
      if (moduleItems != null && moduleItems.isEmpty && next == null) {
        _items = [];
      }
      _error = moduleError == null
          ? null
          : (_items.isEmpty
              ? moduleError.toString()
              : 'Muat ulang gagal, data sebelumnya tetap tampil.');
      _loading = false;
    });
  }

  String _title(Map<String, dynamic> it) {
    for (final k in ['title', 'name', 'osis_role', 'status', 'date']) {
      final v = stripHtmlInline(it[k]);
      if (v.isNotEmpty) {
        return k == 'status' ? statusLabelId(v) : dedupeRepeatedName(v);
      }
    }
    return widget.module.label;
  }

  String _subtitle(Map<String, dynamic> it) {
    final parts = <String>[];
    final body = cleanField(it, ['body', 'isi', 'excerpt', 'description']);
    for (final k in [
      'osis_role',
      'coordinator_name',
      'class_name',
      'date',
      'published_at',
      'status',
    ]) {
      final v = stripHtmlInline(it[k]);
      if (v.isNotEmpty) {
        parts.add(k == 'date' || k == 'published_at'
            ? fmtDateId(v)
            : k == 'coordinator_name'
                ? 'Koordinator: ${dedupeRepeatedName(v)}'
                : k == 'status'
                    ? statusLabelId(v)
                    : v);
      }
    }
    if (body.isNotEmpty) parts.add(body);
    return parts.join(' • ');
  }

  Future<void> _createForm() async {
    if (!_canCreate) return;
    if (widget.preview) {
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: context.premium.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              PremiumSheetHeader(
                icon: widget.module.icon,
                title: 'Tambah ${widget.module.label}',
                subtitle: 'PRATINJAU DATA CONTOH — jabatan '
                    '${widget.access.label} berhak menambah '
                    '${widget.module.label.toLowerCase()}; form asli '
                    'tersimpan ke server OSIS.',
              ),
              const SizedBox(height: 14),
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
      backgroundColor: context.premium.surface,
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
                        readOnly: true,
                        onTap: () async {
                          final initial =
                              parseServerDate(date.text) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: ctx,
                            locale: const Locale('id', 'ID'),
                            helpText: 'Pilih tanggal kegiatan',
                            cancelText: 'Batal',
                            confirmText: 'Pilih',
                            initialDate: initial,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setLocal(() => date.text =
                                '${picked.year.toString().padLeft(4, '0')}-'
                                '${picked.month.toString().padLeft(2, '0')}-'
                                '${picked.day.toString().padLeft(2, '0')}');
                          }
                        },
                        decoration: premiumFieldDecoration(
                            label: 'Tanggal kegiatan (ketuk untuk memilih)',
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
      backgroundColor:
          context.isDark ? AppColors.darkBg : const Color(0xFFF3F0FF),
      appBar: premiumAppBar(
        title: widget.module.label,
        colors: const [
          Color(0xFF4C1D95),
          Color(0xFF7C3AED),
          Color(0xFFDB2777),
        ],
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
              if (!_canCreate &&
                  const ['programs', 'agenda', 'announcements', 'documentation']
                      .contains(widget.module.key)) ...[
                GenZCard(
                  accent: const Color(0xFF7C3AED),
                  child: Row(children: [
                    const Icon(Icons.lock_rounded,
                        color: Color(0xFF7C3AED), size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${widget.access.label}: '
                        '${widget.access.rightsSummary}. '
                        'Tambah ${widget.module.label.toLowerCase()} '
                        'bukan hak jabatan ini.',
                        style: TextStyle(
                            fontSize: 11.5,
                            height: 1.4,
                            color: context.premium.muted),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
              ],
              if (_error != null && _items.isNotEmpty) ...[
                GenZCard(
                  accent: AppColors.goldMain,
                  child: Text(_error!, style: const TextStyle(fontSize: 11.5)),
                ),
                const SizedBox(height: 10),
              ],
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 36),
                  child: Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFF7C3AED))),
                )
              else if (_error != null && _items.isEmpty)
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
                      style: TextStyle(
                          fontSize: 11.5,
                          height: 1.45,
                          color: context.premium.muted)),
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
                                          style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                              color: context.premium.onSurface)),
                                      if (_subtitle(items[i]).isNotEmpty)
                                        Text(_subtitle(items[i]),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 10.5,
                                                color: context.premium.muted,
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
    // Anggota/pengurus TIDAK dibuka ke browser (photo_url orang
    // bukan berkas dokumentasi) — tampil detail di aplikasi.
    // Hanya dokumentasi yang berkasnya dibuka keluar.
    if (widget.module.key == 'documentation') {
      final url = ApiClient.resolveMediaUrl(
          (it['file_url'] ?? it['url'] ?? it['photo_url'] ?? '').toString());
      if (url.isNotEmpty) {
        var ok = false;
        try {
          ok = await launchUrl(Uri.parse(url),
              mode: LaunchMode.externalApplication);
        } catch (_) {
          ok = false;
        }
        if (!ok && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Berkas dokumentasi tidak bisa dibuka.')));
        }
        return;
      }
    }
    if (!mounted) return;
    final body = cleanField(it, ['body', 'isi', 'excerpt', 'description']);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.premium.surface,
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
            if (widget.module.key == 'members') ...[
              const SizedBox(height: 12),
              PersonAvatar(
                name: _title(it),
                photo: osisOfficerPhoto(it),
                size: 72,
              ),
            ],
            if (body.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(body,
                    style: const TextStyle(fontSize: 12.5, height: 1.5)),
              ),
            ],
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

/// Garis mendatar tipis gradasi ungu untuk label tingkat bagan.
class _OrgLine extends StatelessWidget {
  const _OrgLine();
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 2,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          const Color(0xFF7C3AED).withValues(alpha: 0.05),
          const Color(0xFF7C3AED).withValues(alpha: 0.55),
          const Color(0xFFBE185D).withValues(alpha: 0.55),
        ]),
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}

/// Garis penghubung tegak antar tingkat bagan: gradasi ungu
/// dengan titik emas mengalir turun (animasi ringan, berhenti
/// bila HP kurangi-animasi).
class _FlowConnector extends StatefulWidget {
  const _FlowConnector();
  @override
  State<_FlowConnector> createState() => _FlowConnectorState();
}

class _FlowConnectorState extends State<_FlowConnector>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return SizedBox(
      height: 30,
      child: Center(
        child: SizedBox(
          width: 14,
          child: Stack(alignment: Alignment.topCenter, children: [
            Container(
              width: 3,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C3AED), Color(0xFFBE185D)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            if (!reduce)
              AnimatedBuilder(
                animation: _c,
                builder: (context, _) => Positioned(
                  top: _c.value * 21,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: AppColors.goldLight,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.6),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.goldMain.withValues(alpha: 0.8),
                          blurRadius: 7,
                        ),
                      ],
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

/// Garis bus: dari tengah turun lalu menyebar ke dua kartu
/// sejajar (Sekretaris & Bendahara).
class _BusConnector extends StatelessWidget {
  const _BusConnector();
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: LayoutBuilder(builder: (context, c) {
        final quarter = c.maxWidth / 4;
        return Stack(children: [
          // Tegak dari tengah.
          Positioned(
            left: c.maxWidth / 2 - 1.5,
            top: 0,
            child: Container(
              width: 3,
              height: 12,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFBE185D), Color(0xFF7C3AED)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          // Mendatar penghubung dua kartu.
          Positioned(
            left: quarter,
            right: quarter,
            top: 11,
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [
                  Color(0xFF0369A1),
                  Color(0xFF7C3AED),
                  Color(0xFFD97706)
                ]),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          // Turun ke tiap kartu + titik emas di ujung.
          for (final x in [quarter - 1.5, c.maxWidth - quarter - 1.5])
            Positioned(
              left: x,
              top: 11,
              child: Container(
                width: 3,
                height: 13,
                color: const Color(0xFF7C3AED),
              ),
            ),
          for (final x in [quarter - 4.5, c.maxWidth - quarter - 4.5])
            Positioned(
              left: x,
              top: 15,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: AppColors.goldLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.6),
                ),
              ),
            ),
        ]);
      }),
    );
  }
}
