import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/ppl_certificate.dart';
import '../core/role_markers.dart';
import '../core/text_clean.dart';
import '../widgets/genz_premium.dart';
import '../widgets/premium_form.dart';
import '../widgets/ppl_certificate_preview.dart';
import '../widgets/premium_motion.dart';
import 'api_features_screen.dart' show fmtDateId;

/// Hub Peserta PPL — sinkronisasi dashboard PPL website sekolah
/// ke aplikasi. Alur: peserta PPL terhubung ke guru pembimbing
/// (ditunjuk admin) dan kepala sekolah sebagai pemantau.
///
/// - Peserta: jadwal, absensi, jurnal mingguan, RPP/tugas/materi,
///   laporan/dokumentasi, bimbingan, penilaian, sertifikat.
/// - Guru pembimbing: peserta bimbingannya, jurnal/RPP/laporan,
///   beri bimbingan/catatan + penilaian.
/// - Kepala sekolah: pantau semua peserta, pembimbing, progres,
///   penilaian/sertifikat.
/// - Admin: kelola peserta + tunjuk guru pembimbing.
/// - Siswa/orang tua: info peserta aktif (tanpa data pribadi).
///
/// Mobile API PPL BELUM ada per cek 2026-12-19 (semua rute /ppl*
/// membalas HTML portal). Selama belum ada, halaman jujur
/// "menunggu server" + pratinjau contoh BERLABEL; begitu API
/// butir 10 API_REQUEST.md dibuat, halaman langsung memakai data
/// asli tanpa update aplikasi.
/// Kolom tanggal premium: ketuk membuka date picker bertema
/// hijau-emas, nilai tersimpan yyyy-MM-dd di [controller].
Widget pplDateField(
    TextEditingController controller, String label, IconData icon) {
  return StatefulBuilder(
    builder: (ctx, setLocal) => InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        final initial =
            DateTime.tryParse(controller.text.trim()) ?? DateTime.now();
        final picked = await showPremiumDatePicker(
          context: ctx,
          helpText: 'Pilih tanggal',
          initialDate: initial,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
        if (picked == null) return;
        setLocal(() {
          controller.text =
              '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
        });
      },
      child: InputDecorator(
        decoration: premiumFieldDecoration(label: label, icon: icon),
        child: Text(
          controller.text.trim().isEmpty
              ? 'Ketuk untuk memilih tanggal'
              : fmtDateId(controller.text.trim()),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: AppSizes.buttonFont, fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
}

class PplScreen extends StatefulWidget {
  /// Hanya untuk pratinjau/screenshot: data contoh berlabel jelas.
  final bool previewSample;

  /// Pratinjau: langsung buka checklist sertifikat terkunci.
  final bool previewCertificate;
  const PplScreen(
      {super.key, this.previewSample = false, this.previewCertificate = false});

  @override
  State<PplScreen> createState() => _PplScreenState();
}

class _Module {
  final String key;
  final String label;
  final String desc;
  final IconData icon;
  final List<Color> colors;
  Color get color => colors.first;
  const _Module(this.key, this.label, this.desc, this.icon, this.colors);
}

const _modules = <_Module>[
  _Module('schedule', 'Jadwal', 'jadwal mengajar PPL',
      Icons.calendar_month_rounded, [Color(0xFF0B5D47), Color(0xFF34D399)]),
  _Module('attendance', 'Absensi', 'kehadiran peserta',
      Icons.fact_check_rounded, [Color(0xFF0369A1), Color(0xFF38BDF8)]),
  _Module('journals', 'Jurnal Mingguan', 'kegiatan tiap minggu',
      Icons.edit_note_rounded, [Color(0xFF7C3AED), Color(0xFFC084FC)]),
  _Module('documents', 'RPP & Materi', 'RPP, tugas, materi ajar',
      Icons.menu_book_rounded, [Color(0xFFB45309), Color(0xFFFBBF24)]),
  _Module('reports', 'Laporan', 'laporan & dokumentasi',
      Icons.folder_open_rounded, [Color(0xFF0F766E), Color(0xFF2DD4BF)]),
  _Module('tasks', 'Tugas PPL', 'tugas dari guru pamong',
      Icons.assignment_rounded, [Color(0xFF1D4ED8), Color(0xFF60A5FA)]),
  _Module('guidance', 'Bimbingan', 'catatan guru pembimbing',
      Icons.support_agent_rounded, [Color(0xFFBE185D), Color(0xFFF472B6)]),
  _Module('assessment', 'Penilaian', 'nilai dari pembimbing',
      Icons.star_rounded, [Color(0xFFD97706), AppColors.goldMain]),
  _Module('certificate', 'Sertifikat', 'terkunci persetujuan',
      Icons.workspace_premium_rounded, [Color(0xFF92400E), Color(0xFFF59E0B)]),
];

class _PplScreenState extends State<PplScreen> {
  bool _loading = true;
  bool _preview = false;
  String? _waiting; // pesan jujur menunggu server
  String? _loadError; // error lain: pesan asli server
  List<Map<String, dynamic>> _participants = [];
  String _query = '';
  String _statusFilter = 'semua';

  String get _role => ApiClient.instance.currentRole;
  Map<String, dynamic> get _user =>
      ApiClient.instance.currentUser ?? <String, dynamic>{};
  bool get _isParticipant => _role == 'ppl';
  bool get _isAdmin => _role == 'admin';
  bool get _isPrincipal =>
      _role == 'kepala_sekolah' ||
      (_user['school_role'] ?? '').toString() == 'kepala_sekolah';
  bool get _isTeacher =>
      _role == 'guru' || _role == 'wali_kelas' || _role == 'teacher';
  bool get _isMentor => _isTeacher && RoleMarkers.isPplMentor(_user);

  /// Siswa/orang tua/peran lain: hanya info peserta aktif,
  /// modul pribadi PPL disembunyikan.
  bool get _isPublicViewer =>
      !_preview && !_isParticipant && !_isTeacher && !_isPrincipal && !_isAdmin;
  bool get _connected =>
      _waiting == null && _loadError == null && !_preview && !_loading;

  Set<String> get _myIds => {
        '${_user['id'] ?? ''}',
        '${_user['user_id'] ?? ''}',
        '${_user['teacher_id'] ?? ''}',
        if (_user['teacher'] is Map) '${(_user['teacher'] as Map)['id'] ?? ''}',
      }..removeWhere((e) => e.isEmpty || e == 'null');

  /// Pamong peserta INI saja: mentor_teacher_id == id guru login.
  /// Guru biasa/pamong peserta lain tidak berhak aksi apa pun.
  bool _isMentorOf(Map<String, dynamic> p) {
    if (_preview) return true;
    if (!_isTeacher) return false;
    for (final k in [
      'mentor_teacher_id',
      'mentor_id',
      'supervisor_id',
      'guru_pamong_id',
      'pembimbing_id',
    ]) {
      final v = '${p[k] ?? ''}'.trim();
      if (v.isNotEmpty && v != 'null' && _myIds.contains(v)) return true;
    }
    return false;
  }

  bool _canGuide(Map<String, dynamic> p) => _isMentorOf(p);
  bool _canAssess(Map<String, dynamic> p) => _isMentorOf(p) || _isPrincipal;

  String get _modeTitle {
    if (_isParticipant) return 'PPL Saya';
    if (_isAdmin) return 'Kelola Peserta PPL';
    if (_isPrincipal) return 'Pantau Peserta PPL';
    if (_isMentor) return 'Guru Pamong PPL';
    if (_isTeacher) return 'Peserta PPL Bimbingan Saya';
    return 'Peserta PPL di Sekolah';
  }

  String get _modeDesc {
    if (_isParticipant) {
      return 'Jadwal, absensi, jurnal, RPP, laporan, bimbingan, '
          'penilaian, dan sertifikatmu dalam satu tempat.';
    }
    if (_isAdmin) {
      return 'Kelola peserta PPL dan tunjuk guru pembimbingnya.';
    }
    if (_isPrincipal) {
      return 'Pantau semua peserta, pembimbing, progres, '
          'penilaian, dan sertifikat.';
    }
    if (_isMentor) {
      final n = RoleMarkers.pplMenteeCount(_user);
      return 'Anda guru pamong${n > 0 ? ' untuk $n peserta PPL' : ''}: '
          'jurnal, RPP, laporan, bimbingan, dan penilaian.';
    }
    if (_isTeacher) {
      return 'Peserta yang kamu bimbing: jurnal, RPP, laporan, '
          'bimbingan, dan penilaian.';
    }
    return 'Mahasiswa PPL yang sedang praktik mengajar di sekolah.';
  }

  @override
  void initState() {
    super.initState();
    _preview = widget.previewSample;
    if (_preview) {
      _loading = false;
      _participants = _sampleParticipants();
      if (widget.previewCertificate) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _participants.isNotEmpty) {
            _certificateSheet(_participants.first);
          }
        });
      }
    } else {
      _load();
    }
  }

  List<Map<String, dynamic>> _sampleParticipants() => [
        {
          'id': 1,
          'name': 'Contoh: Siti Rahmawati',
          'university': 'Universitas Contoh',
          'major': 'Pendidikan Matematika',
          'mentor_teacher_name': 'Guru Pembimbing Contoh',
          'subject_name': 'Matematika',
          'class_name': 'TKJ XI',
          'schedule_text': 'Senin & Rabu 07.00–11.30',
          'start_date': '2026-12-01',
          'end_date': '2027-02-28',
          'status': 'aktif',
          'progress_percent': 45,
          'journals_completed': false,
          'report_completed': false,
          'assessment_completed': false,
          'certificate_status': 'locked',
          'final_score': 92,
          'certificate_number': 'SERT/PPL/2027/CONTOH-001',
          'verification_code': 'CONTOH-PRATINJAU',
          'principal_name': 'Nama Kepala Sekolah',
        },
        {
          'id': 2,
          'name': 'Contoh: Ahmad Fauzi',
          'university': 'Institut Contoh',
          'major': 'Pendidikan Bahasa Inggris',
          'mentor_teacher_name': 'Guru Pembimbing Contoh',
          'subject_name': 'Bahasa Inggris',
          'class_name': 'TKJ X',
          'schedule_text': 'Selasa & Kamis 07.00–11.30',
          'start_date': '2026-12-01',
          'end_date': '2027-02-28',
          'status': 'aktif',
          'progress_percent': 30,
        },
      ];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _waiting = null;
      _loadError = null;
      _preview = false;
    });
    bool isWaiting(Object e) =>
        e is ApiException &&
        (e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 200);
    try {
      var participants = <Map<String, dynamic>>[];
      Map<String, dynamic> dash = {};
      try {
        dash = await ApiClient.instance.getPplDashboard();
      } catch (e) {
        // Dashboard gagal: coba daftar peserta langsung dulu.
        participants = await ApiClient.instance.getPplParticipants();
        if (participants.isEmpty) rethrow;
      }
      if (participants.isEmpty) {
        for (final k in ['participants', 'items', 'data', 'results']) {
          if (dash[k] is List) {
            participants = (dash[k] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
            break;
          }
        }
        if (participants.isEmpty && dash['participant'] is Map) {
          participants = [Map<String, dynamic>.from(dash['participant'])];
        }
        if (participants.isEmpty) {
          // Fallback daftar peserta bila dashboard kosong.
          try {
            participants = await ApiClient.instance.getPplParticipants();
          } catch (_) {
            // Dashboard berhasil tapi kosong = jujur kosong.
          }
        }
      }
      // Gabung progress dari dashboard ke tiap peserta.
      final progressRaw = dash['progress'] ?? dash['progresses'];
      Map<String, dynamic> progressOf(Map<String, dynamic> p) {
        if (p['progress'] is Map) {
          return Map<String, dynamic>.from(p['progress'] as Map);
        }
        if (progressRaw is List) {
          for (final raw in progressRaw.whereType<Map>()) {
            final m = Map<String, dynamic>.from(raw);
            if ('${m['participant_id'] ?? m['id']}' == '${p['id']}') return m;
          }
        }
        if (progressRaw is Map && participants.length == 1) {
          return Map<String, dynamic>.from(progressRaw);
        }
        return const {};
      }

      participants = [
        for (final p in participants)
          {
            ...progressOf(p),
            ...p,
            if (p['progress_percent'] == null &&
                progressOf(p)['percent'] != null)
              'progress_percent': progressOf(p)['percent'],
            if (p['progress_percent'] == null &&
                progressOf(p)['progress_percent'] != null)
              'progress_percent': progressOf(p)['progress_percent'],
          },
      ];
      if (!mounted) return;
      setState(() {
        _participants = participants;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (isWaiting(e)) {
          _waiting = 'Dashboard PPL di website sekolah sudah ada, tetapi '
              'sambungan ke aplikasi (mobile API) belum dibuat di '
              'server. Begitu Antigravity menyambungkannya '
              '(API_REQUEST.md butir 10), halaman ini langsung '
              'menampilkan data asli PPL dari website.';
        } else {
          _loadError = e is ApiException ? e.message : '$e';
        }
      });
    }
  }

  void _showPreview() {
    setState(() {
      _preview = true;
      _participants = _sampleParticipants();
    });
  }

  static String _statusNorm(dynamic raw) {
    final st = (raw ?? '').toString().trim().toLowerCase();
    if (st == 'completed' || st == 'selesai' || st == 'done') return 'selesai';
    if (st == 'active' || st == 'aktif' || st == 'ongoing') return 'aktif';
    return st;
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    return _participants.where((p) {
      final status = _statusNorm(p['status']);
      // Siswa/orang tua: peserta aktif saja.
      if (_isPublicViewer && status != 'aktif') return false;
      if (_statusFilter != 'semua' && status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final hay = [
        p['name'],
        p['university'],
        p['major'],
        p['mentor_teacher_name'],
        p['subject_name'],
        p['class_name'],
      ].map((e) => (e ?? '').toString().toLowerCase()).join(' ');
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Peserta PPL'),
      floatingActionButton: _isAdmin && _connected
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.emeraldDeep,
              foregroundColor: Colors.white,
              onPressed: () => _participantForm(),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 19),
              label: const Text('Tambah Peserta',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppSizes.fontBody)),
            )
          : null,
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _preview ? () async {} : _load,
          color: AppColors.emeraldDeep,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context, bottom: 90),
            children: [
              if (_preview) _previewBanner(),
              GenZEntrance(index: 0, child: _header()),
              const SizedBox(height: 10),
              if (_isMentor) ...[
                GenZEntrance(index: 1, child: _mentorBanner()),
                const SizedBox(height: 10),
              ],
              if (_waiting != null && !_preview) _waitingBanner(),
              if (_loadError != null && !_preview) _loadErrorBanner(),
              if (_loading)
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(
                        color: AppColors.emeraldMain),
                    const SizedBox(height: 10),
                    Text('Memuat data PPL…',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            fontWeight: FontWeight.w800,
                            color: context.premium.onSurface)),
                  ]),
                )
              else ...[
                if (!_isPublicViewer) ...[
                  GenZEntrance(index: 2, child: _flowCard()),
                  const SizedBox(height: 12),
                  const GenZSectionTitle(
                      icon: Icons.apps_rounded, title: 'Modul PPL'),
                  const SizedBox(height: 8),
                  _moduleGrid(),
                  const SizedBox(height: 14),
                ],
                GenZSectionTitle(
                    icon: Icons.groups_rounded,
                    title: _isParticipant
                        ? 'Data PPL Saya'
                        : _isMentor
                            ? 'Peserta Bimbingan Saya (${_filtered.length})'
                            : 'Daftar Peserta (${_filtered.length})'),
                const SizedBox(height: 7),
                if (_participants.isNotEmpty) ...[
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: premiumFieldDecoration(
                      label: 'Cari peserta',
                      icon: Icons.search_rounded,
                      hint: 'nama, kampus, pembimbing, mapel, kelas',
                    ),
                  ),
                  if (!_isPublicViewer) ...[
                    const SizedBox(height: 7),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: [
                        for (final o in const [
                          ('semua', 'Semua', Icons.list_alt_rounded),
                          ('aktif', 'Aktif', Icons.play_circle_rounded),
                          ('selesai', 'Selesai', Icons.check_circle_rounded),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: PremiumFilterChip(
                              label: o.$2,
                              icon: o.$3,
                              selected: _statusFilter == o.$1,
                              onTap: () => setState(() => _statusFilter = o.$1),
                            ),
                          ),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
                if (_filtered.isEmpty)
                  _emptyCard(_participants.isEmpty
                      ? (_waiting != null && !_preview
                          ? 'Belum ada data peserta dari server. '
                              'Daftar peserta akan tampil di sini '
                              'setelah mobile API PPL dibuat.'
                          : 'Belum ada peserta PPL dari server.')
                      : 'Tidak ada peserta yang cocok dengan '
                          'pencarian/filter.')
                else
                  for (var i = 0; i < _filtered.length; i++) ...[
                    GenZEntrance(
                        index: i + 3, child: _participantCard(_filtered[i])),
                    const SizedBox(height: 9),
                  ],
              ],
            ],
          ),
        ),
      )),
    );
  }

  Widget _header() {
    final status = _preview
        ? 'PRATINJAU CONTOH'
        : _loading
            ? 'MEMUAT'
            : _waiting != null
                ? 'MENUNGGU SERVER'
                : _loadError != null
                    ? 'GAGAL DIMUAT'
                    : 'TERHUBUNG';
    final aktif =
        _participants.where((p) => _statusNorm(p['status']) == 'aktif').length;
    return GenZHero(
      icon: Icons.school_rounded,
      title: _modeTitle,
      subtitle: _modeDesc,
      badge: status,
      chips: [
        GenZGlassChip(
            icon: Icons.groups_rounded,
            label: '${_participants.length} peserta'),
        GenZGlassChip(icon: Icons.bolt_rounded, label: '$aktif aktif'),
        const GenZGlassChip(icon: Icons.apps_rounded, label: '9 modul'),
        if (_isMentor)
          const GenZGlassChip(
              icon: Icons.support_agent_rounded, label: 'Guru Pamong'),
      ],
    );
  }

  /// Banner penunjukan guru pamong (in-app). Push penunjukan
  /// dikirim server saat admin menunjuk (butir 10 MD); banner
  /// ini hanya tampil bila field penanda pamong ada di akun.
  Widget _mentorBanner() {
    final count = RoleMarkers.pplMenteeCount(_user);
    final pending = RoleMarkers.pplPendingCount(_user);
    final isNew = RoleMarkers.isNewPplMentor(_user);
    return GenZCard(
      accent: AppColors.goldMain,
      child: Row(children: [
        Container(
          width: 44,
          height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.goldLight, AppColors.goldMain]),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: AppColors.goldMain.withValues(alpha: 0.5),
                blurRadius: 11,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.workspace_premium_rounded,
              color: AppColors.emeraldDark, size: 24),
        ),
        const SizedBox(width: 11),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                child: Text(
                    isNew
                        ? 'Anda ditunjuk sebagai Guru Pamong'
                        : 'Anda Guru Pamong PPL',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: AppSizes.buttonFont,
                        fontWeight: FontWeight.w900,
                        color: context.premium.onSurface)),
              ),
              const SizedBox(width: 7),
              const GenZPulseDot(color: AppColors.goldMain),
            ]),
            const SizedBox(height: 2),
            Text(
              count > 0
                  ? '$count peserta bimbingan Anda'
                      '${pending > 0 ? ' • $pending menunggu bimbingan/penilaian' : ''}. '
                      'Ketuk peserta untuk memberi bimbingan & penilaian.'
                  : 'Peserta bimbingan Anda tampil di daftar bawah. '
                      'Ketuk peserta untuk bimbingan & penilaian.',
              style: TextStyle(
                  fontSize: AppSizes.fontCaption, height: 1.4, color: context.premium.muted),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _previewBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: [context.premium.softGold, context.premium.softGreen]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldMain),
      ),
      child: Row(children: [
        const Icon(Icons.visibility_rounded,
            color: AppColors.goldDark, size: 20),
        const SizedBox(width: 9),
        const Expanded(
          child: Text(
            'PRATINJAU DATA CONTOH — bukan data asli. '
            'Begini tampilan halaman PPL setelah tersambung server.',
            style: TextStyle(
                fontSize: AppSizes.chipFont,
                fontWeight: FontWeight.w800,
                color: AppColors.goldDark,
                height: 1.4),
          ),
        ),
        TextButton(
          onPressed: _load,
          child: const Text('Tutup', style: TextStyle(fontSize: AppSizes.fontBody)),
        ),
      ]),
    );
  }

  Widget _waitingBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GenZCard(
        accent: AppColors.goldMain,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.cloud_off_rounded, color: AppColors.goldDark, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text('Menunggu sambungan server',
                  style: TextStyle(
                      fontSize: AppSizes.buttonFont,
                      fontWeight: FontWeight.w900,
                      color: context.premium.onSurface)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(_waiting!,
              style: TextStyle(
                  fontSize: AppSizes.chipFont, height: 1.45, color: context.premium.muted)),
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
      ),
    );
  }

  Widget _loadErrorBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GenZCard(
        accent: const Color(0xFFB91C1C),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.cloud_off_rounded, color: Color(0xFFB91C1C), size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text('Data PPL gagal dimuat',
                  style: TextStyle(
                      fontSize: AppSizes.buttonFont,
                      fontWeight: FontWeight.w900,
                      color: context.premium.onSurface)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(_loadError!,
              style: TextStyle(
                  fontSize: AppSizes.chipFont, height: 1.45, color: context.premium.muted)),
          const SizedBox(height: 10),
          PremiumPrimaryButton(
            label: 'Coba Lagi',
            icon: Icons.refresh_rounded,
            onPressed: _load,
          ),
        ]),
      ),
    );
  }

  Widget _flowCard() {
    const steps = [
      (
        Icons.person_rounded,
        'Peserta PPL',
        'jadwal, absensi, jurnal, RPP, laporan',
        [Color(0xFF7C3AED), Color(0xFFC084FC)]
      ),
      (
        Icons.support_agent_rounded,
        'Guru Pamong',
        'membimbing & menilai peserta',
        [Color(0xFFBE185D), Color(0xFFF472B6)]
      ),
      (
        Icons.monitor_heart_rounded,
        'Kepala Sekolah',
        'memantau semua progres',
        [Color(0xFF0369A1), Color(0xFF38BDF8)]
      ),
      (
        Icons.workspace_premium_rounded,
        'Sertifikat',
        'pamong setuju + kepsek sahkan',
        [Color(0xFFD97706), AppColors.goldMain]
      ),
    ];
    return GenZCard(
      accent: AppColors.emeraldMain,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.route_rounded, color: AppColors.emeraldMain, size: 18),
          SizedBox(width: 7),
          Expanded(
            child: Text('Alur PPL di aplikasi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: AppSizes.fontCardTitle,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface)),
          ),
          GenZPulseDot(),
        ]),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                GenZEntrance(
                  index: i + 1,
                  child: Container(
                    width: 128,
                    constraints: const BoxConstraints(minHeight: 104),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          context.premium.surface,
                          steps[i]
                              .$4
                              .last
                              .withValues(alpha: context.isDark ? 0.30 : 0.16),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: steps[i].$4.first.withValues(alpha: 0.30)),
                      boxShadow: [
                        BoxShadow(
                          color: steps[i].$4.first.withValues(alpha: 0.18),
                          blurRadius: 11,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: steps[i].$4),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      steps[i].$4.first.withValues(alpha: 0.5),
                                  blurRadius: 9,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Icon(steps[i].$1,
                                color: Colors.white, size: 19),
                          ),
                          const SizedBox(height: 7),
                          Text(steps[i].$2,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppSizes.chipFont,
                                  fontWeight: FontWeight.w900,
                                  color: context.premium.onSurface,
                                  height: 1.25)),
                          const SizedBox(height: 2),
                          Text(steps[i].$3,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppSizes.fontBadge,
                                  color: context.premium.muted,
                                  height: 1.3)),
                        ]),
                  ),
                ),
                if (i < steps.length - 1)
                  const Padding(
                    padding: EdgeInsets.only(top: 42, left: 3, right: 3),
                    child: Icon(Icons.arrow_forward_rounded,
                        size: 17, color: AppColors.goldMain),
                  ),
              ],
            ],
          ),
        ),
      ]),
    );
  }

  Widget _moduleGrid() {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 560 ? 4 : (c.maxWidth >= 330 ? 4 : 3);
      final tileW = (c.maxWidth - (cols - 1) * 8) / cols;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < _modules.length; i++)
            SizedBox(
              width: tileW,
              child: GenZModuleTile(
                icon: _modules[i].icon,
                label: _modules[i].label,
                desc: _modules[i].desc,
                colors: _modules[i].colors,
                index: i + 1,
                onTap: () => _openModule(_modules[i]),
              ),
            ),
        ],
      );
    });
  }

  Widget _emptyCard(String text) {
    return PremiumEmptyState(
      icon: Icons.groups_rounded,
      title: 'Belum ada peserta',
      message: text,
    );
  }

  String _s(Map<String, dynamic> p, List<String> keys, [String fb = '-']) {
    for (final k in keys) {
      final v = (p[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return fb;
  }

  Widget _participantCard(Map<String, dynamic> p) {
    final name =
        dedupeRepeatedName(_s(p, ['name', 'full_name'], 'Peserta PPL'));
    final rawStatus = _s(p, ['status'], '');
    final status = _statusNorm(rawStatus);
    final done = status == 'selesai';
    // Status apa adanya: completed=selesai, aktif=Aktif,
    // status lain tampil seperti dari server.
    final statusLabel = rawStatus.isEmpty
        ? 'Status belum ada'
        : done
            ? 'Selesai'
            : status == 'aktif'
                ? 'Aktif'
                : statusLabelId(rawStatus);
    final progressRaw =
        p['progress_percent'] ?? p['progress_percentage'] ?? p['progress'];
    final progress = progressRaw is num
        ? progressRaw.toDouble()
        : double.tryParse('${progressRaw ?? ''}');
    return PressableScale(
      child: Container(
        padding: const EdgeInsets.all(1.4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [
            AppColors.emeraldMain,
            AppColors.goldMain,
            Color(0xFF2DD4BF),
          ]),
          borderRadius: BorderRadius.circular(23),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldMain.withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Material(
          color: context.premium.surface,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            onTap: () => _participantDetail(p),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: context.premium.cardGradient,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PersonAvatar(
                              name: name.replaceFirst('Contoh: ', ''),
                              photo: PersonAvatar.photoOf(p),
                              size: 44),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: AppSizes.buttonFont,
                                          fontWeight: FontWeight.w900,
                                          color: context.premium.onSurface)),
                                  Text(
                                      [
                                        _s(p, ['university', 'campus'], '')
                                                .isEmpty
                                            ? 'Kampus belum ada di server'
                                            : _s(p, ['university', 'campus']),
                                        if ((p['major'] ?? '')
                                            .toString()
                                            .trim()
                                            .isNotEmpty)
                                          '${p['major']}',
                                      ].join(' • '),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: AppSizes.fontCaption,
                                          color: context.premium.muted,
                                          height: 1.35)),
                                ]),
                          ),
                          Flexible(
                            child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  colors: done
                                      ? const [
                                          AppColors.goldLight,
                                          AppColors.goldMain
                                        ]
                                      : const [
                                          AppColors.emeraldMain,
                                          AppColors.emeraldLight
                                        ]),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              if (!done) ...[
                                const GenZPulseDot(color: Colors.white),
                                const SizedBox(width: 5),
                              ],
                              Flexible(
                                child: Text(statusLabel,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: AppSizes.fontSmall,
                                        fontWeight: FontWeight.w900,
                                        color: done
                                            ? AppColors.emeraldDark
                                            : Colors.white)),
                              ),
                            ]),
                            ),
                          ),
                        ]),
                    const SizedBox(height: 9),
                    _infoRow(Icons.support_agent_rounded, 'Pembimbing',
                        _s(p, ['mentor_teacher_name', 'mentor_name'])),
                    _infoRow(
                        Icons.menu_book_rounded,
                        'Mapel / Kelas',
                        '${_s(p, ['subject_name'])} / ${_s(p, [
                              'class_name'
                            ])}'),
                    _infoRow(Icons.schedule_rounded, 'Jadwal',
                        _s(p, ['schedule_text', 'schedule'])),
                    _infoRow(Icons.date_range_rounded, 'Masa PPL',
                        '${fmtDateId(p['start_date'])} – ${fmtDateId(p['end_date'])}'),
                    if (progress != null && !_isPublicViewer) ...[
                      const SizedBox(height: 7),
                      Row(children: [
                        Expanded(
                          child: Text('Progres PPL',
                              style: TextStyle(
                                  fontSize: AppSizes.fontCaption,
                                  fontWeight: FontWeight.w800,
                                  color: context.premium.muted)),
                        ),
                        Text('${progress.round()}%',
                            style: const TextStyle(
                                fontSize: AppSizes.fontCaption,
                                fontWeight: FontWeight.w900,
                                color: AppColors.emeraldDeep)),
                      ]),
                      const SizedBox(height: 4),
                      GenZProgress(percent: progress),
                    ],
                  ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PremiumSoftIcon(icon: icon, size: 26),
        const SizedBox(width: 7),
        SizedBox(
          width: 82,
          child: Text(label,
              style: TextStyle(
                  fontSize: AppSizes.fontCaption,
                  fontWeight: FontWeight.w800,
                  color: context.premium.muted)),
        ),
        Expanded(
          child: Text(value,
              style: TextStyle(
                  fontSize: AppSizes.fontCaption,
                  fontWeight: FontWeight.w700,
                  color: context.premium.onSurface,
                  height: 1.35)),
        ),
      ]),
    );
  }

  /// Peserta milik akun peserta PPL yang login.
  Map<String, dynamic>? get _ownParticipant {
    for (final p in _participants) {
      final ids = {
        '${p['id'] ?? ''}',
        '${p['user_id'] ?? ''}',
        '${p['participant_id'] ?? ''}',
      };
      if (ids.intersection(_myIds).isNotEmpty) return p;
    }
    return _participants.length == 1 ? _participants.first : null;
  }

  /// Kandidat peserta untuk modul grid: pamong hanya peserta
  /// bimbingannya, kepsek/admin semua, peserta hanya dirinya.
  List<Map<String, dynamic>> get _moduleCandidates {
    if (_isParticipant) {
      final own = _ownParticipant;
      return own == null ? [] : [own];
    }
    if (_isTeacher && !_isPrincipal) {
      return _participants.where(_isMentorOf).toList();
    }
    return _participants;
  }

  void _openModule(_Module m, {Map<String, dynamic>? participant}) {
    if (_isPublicViewer) return; // modul pribadi disembunyikan
    // Grid tanpa peserta: pilih peserta dulu, BUKAN peserta pertama.
    if (participant == null && !_isParticipant) {
      final candidates = _moduleCandidates;
      if (candidates.isEmpty) {
        _snack(_isTeacher && !_isPrincipal
            ? 'Anda bukan guru pamong peserta mana pun, jadi modul peserta tidak bisa dibuka.'
            : 'Belum ada peserta PPL dari server.');
        return;
      }
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: context.premium.surface,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (ctx) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumSheetHeader(
                    icon: m.icon,
                    title: '${m.label} — Pilih Peserta',
                    subtitle: _isTeacher && !_isPrincipal
                        ? 'Hanya peserta bimbingan Anda.'
                        : 'Pilih peserta yang modulnya dibuka.',
                  ),
                  const SizedBox(height: 12),
                  for (final p in candidates) ...[
                    PremiumCard(
                      padding: const EdgeInsets.all(2),
                      child: PremiumListRow(
                        leading: PersonAvatar(
                            name: _s(p, ['name'], 'Peserta'),
                            photo: PersonAvatar.photoOf(p),
                            size: 40),
                        title: _s(p, ['name'], 'Peserta PPL'),
                        subtitle: '${_s(p, ['university'])} • ${_s(p, [
                              'class_name'
                            ])}',
                        badge: m.label,
                        badgeColor: m.color,
                        onTap: () {
                          Navigator.pop(ctx);
                          _openModule(m, participant: p);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ]),
          ),
        ),
      );
      return;
    }
    final target = participant ?? _ownParticipant;
    if (m.key == 'certificate') {
      _certificateSheet(target);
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
                        'mobile API PPL tersambung.'
                    : 'Modul ini menunggu mobile API PPL dibuat di '
                        'server (API_REQUEST.md butir 10).',
              ),
              const SizedBox(height: 14),
              Text(
                _moduleExplain(m.key),
                style: TextStyle(
                    fontSize: AppSizes.fontBody, height: 1.5, color: context.premium.muted),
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
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _PplModuleScreen(
          module: m,
          participant: target,
          isParticipant: _isParticipant,
          // Aksi pamong hanya pamong peserta itu.
          canGuide: target != null && _canGuide(target),
          canAssess: target != null && _canAssess(target),
        ),
      ),
    );
  }

  String _moduleExplain(String key) {
    switch (key) {
      case 'schedule':
        return 'Jadwal mengajar peserta PPL dari dashboard website: '
            'hari, jam, mapel, dan kelas. Peserta dan pembimbing '
            'melihat jadwal yang sama.';
      case 'attendance':
        return 'Absensi peserta PPL. Peserta check-in dari aplikasi, '
            'guru pembimbing dan kepala sekolah memantau kehadiran.';
      case 'journals':
        return 'Jurnal mingguan peserta: kegiatan, refleksi, dan '
            'kendala tiap minggu. Guru pembimbing membaca dan '
            'memberi catatan bimbingan.';
      case 'documents':
        return 'RPP, tugas, dan materi ajar peserta PPL. Peserta '
            'mengunggah, pembimbing memeriksa.';
      case 'reports':
        return 'Laporan akhir dan dokumentasi kegiatan PPL '
            '(foto/berkas) untuk pembimbing dan kepala sekolah.';
      case 'tasks':
        return 'Tugas PPL diatur guru pamong untuk peserta '
            'bimbingannya: judul, keterangan, tenggat. Peserta '
            'mengumpulkan, pamong melihat pengumpulan dan '
            'memberi nilai tugas.';
      case 'guidance':
        return 'Catatan bimbingan dari guru pembimbing untuk peserta, '
            'tersimpan per peserta.';
      case 'assessment':
        return 'Penilaian peserta oleh guru pembimbing/kepala '
            'sekolah: skor dan catatan.';
      case 'certificate':
        return 'Sertifikat terkunci sampai masa PPL selesai, '
            'jurnal + laporan lengkap, guru pamong menilai dan '
            'menyetujui kelulusan, lalu kepala sekolah '
            'mengesahkan — atau mendelegasikan pengesahan ke '
            'pamong/admin bila sibuk (bypass resmi tercatat, '
            'bukan diam-diam). Sertifikat memakai tanda tangan '
            'basah kepala sekolah + QR validasi website. Baru '
            'sesudah disahkan bisa dicetak.';
      default:
        return '';
    }
  }

  /// Checklist syarat sertifikat: terkunci sampai pamong
  /// menyetujui + kepsek mengesahkan (perintah Sandi).
  Widget _certificateChecklist(PplCertificateGate gate) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(
            gate.unlocked
                ? Icons.workspace_premium_rounded
                : Icons.lock_rounded,
            size: 20,
            color: gate.unlocked ? AppColors.emeraldDeep : AppColors.goldDark),
        const SizedBox(width: 8),
        Expanded(
          child: Text(gate.statusLabel,
              style: TextStyle(
                  fontSize: AppSizes.buttonFont,
                  fontWeight: FontWeight.w900,
                  color: context.premium.onSurface)),
        ),
        Text('${gate.doneCount}/${gate.requirements.length}',
            style: const TextStyle(
                fontSize: AppSizes.chipFont,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDeep)),
      ]),
      const SizedBox(height: 6),
      GenZProgress(
          percent: gate.requirements.isEmpty
              ? 0
              : gate.doneCount * 100 / gate.requirements.length),
      const SizedBox(height: 10),
      for (final r in gate.requirements)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: r.done
                        ? const [AppColors.emeraldMain, AppColors.emeraldLight]
                        : const [Color(0xFFE5E7EB), Color(0xFFD1D5DB)]),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                  r.done ? Icons.check_rounded : Icons.hourglass_empty_rounded,
                  size: 16,
                  color: r.done ? Colors.white : context.premium.muted),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.label,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            fontWeight: FontWeight.w900,
                            color: r.done
                                ? context.premium.onSurface
                                : context.premium.muted)),
                    Text(r.hint,
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            height: 1.35,
                            color: context.premium.muted)),
                  ]),
            ),
            Text(r.done ? 'Selesai' : 'Belum',
                style: TextStyle(
                    fontSize: AppSizes.fontSmall,
                    fontWeight: FontWeight.w900,
                    color:
                        r.done ? AppColors.emeraldDeep : AppColors.goldDark)),
          ]),
        ),
    ]);
  }

  void _certificateSheet(Map<String, dynamic>? participant) {
    final gate = PplCertificateGate.from(participant);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.premium.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PremiumSheetHeader(
                  icon: Icons.workspace_premium_rounded,
                  title: 'Sertifikat PPL',
                  subtitle: participant == null
                      ? 'Terbuka setelah guru pamong menyetujui '
                          'dan kepala sekolah mengesahkan.'
                      : '${_s(participant, ['name'])} — terbuka '
                          'setelah guru pamong menyetujui dan '
                          'kepala sekolah mengesahkan.',
                ),
                const SizedBox(height: 14),
                if (_preview)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('PRATINJAU DATA CONTOH — bukan data asli.',
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            fontWeight: FontWeight.w900,
                            color: AppColors.goldDark)),
                  ),
                if (participant != null) ...[
                  PplCertificatePreview(
                    participant: participant,
                    gate: gate,
                    preview: _preview,
                  ),
                  const SizedBox(height: 12),
                ],
                _certificateChecklist(gate),
                if (gate.bypassPending || gate.delegationActive) ...[
                  const SizedBox(height: 4),
                  Text(
                    gate.bypassPending
                        ? 'Pengajuan bypass pengesahan menunggu '
                            'keputusan kepala sekolah.'
                            '${gate.bypassReason.isNotEmpty ? ' Alasan: ${gate.bypassReason}' : ''}'
                        : 'Delegasi pengesahan aktif'
                            '${gate.delegatedToName.isNotEmpty ? ' ke ${gate.delegatedToName}' : ''}. '
                            'Pengesahan atas delegasi tertulis di '
                            'sertifikat dan tercatat audit.',
                    style: const TextStyle(
                        fontSize: AppSizes.fontCaption,
                        height: 1.45,
                        fontWeight: FontWeight.w700,
                        color: AppColors.goldDark),
                  ),
                ],
                const SizedBox(height: 8),
                PremiumPrimaryButton(
                  label: gate.unlocked
                      ? 'Cetak / Unduh Sertifikat'
                      : 'Sertifikat Terkunci',
                  icon:
                      gate.unlocked ? Icons.print_rounded : Icons.lock_rounded,
                  onPressed: gate.unlocked && gate.certificateUrl.isNotEmpty
                      ? () => launchUrl(
                          Uri.parse(
                              ApiClient.resolveMediaUrl(gate.certificateUrl)),
                          mode: LaunchMode.externalApplication)
                      : null,
                ),
                if (!gate.unlocked)
                  Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                        'Tombol cetak aktif otomatis setelah semua '
                        'syarat di atas selesai.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption, color: context.premium.muted)),
                  ),
              ]),
        ),
      ),
    );
  }

  Future<void> _certificateApprovalForm(Map<String, dynamic> p,
      {required bool asPrincipal}) async {
    if (!asPrincipal && !_canGuide(p)) {
      _snack('Hanya guru pamong peserta ini yang bisa menyetujui kelulusan.');
      return;
    }
    if (asPrincipal && !_isPrincipal) {
      _snack('Hanya kepala sekolah yang bisa mengesahkan sertifikat.');
      return;
    }
    final note = TextEditingController();
    final ok = await _formSheet(
      icon: Icons.workspace_premium_rounded,
      title: asPrincipal
          ? 'Sahkan Sertifikat ${_s(p, ['name'])}'
          : 'Setujui Kelulusan ${_s(p, ['name'])}',
      subtitle: asPrincipal
          ? 'Sesudah disahkan, peserta bisa mencetak sertifikat.'
          : 'Sesudah Anda setujui, sertifikat menunggu '
              'pengesahan kepala sekolah.',
      fields: [
        TextField(
            controller: note,
            minLines: 2,
            maxLines: 4,
            decoration: premiumFieldDecoration(
                label: 'Catatan persetujuan', icon: Icons.edit_note_rounded)),
      ],
      primaryLabel: asPrincipal ? 'Sahkan Sertifikat' : 'Setujui Kelulusan',
      validate: () => null,
      submit: () => asPrincipal
          ? ApiClient.instance
              .approvePplCertificateAsPrincipal(p['id'], note: note.text.trim())
          : ApiClient.instance
              .approvePplCertificateAsMentor(p['id'], note: note.text.trim()),
    );
    if (ok) {
      _snack(asPrincipal
          ? 'Sertifikat disahkan. Peserta bisa mencetaknya.'
          : 'Kelulusan disetujui. Menunggu pengesahan kepala sekolah.');
      _load();
    }
  }

  /// Apakah akun ini penerima delegasi pengesahan peserta [p].
  bool _isDelegateFor(Map<String, dynamic> p) {
    final gate = PplCertificateGate.from(p);
    if (!gate.delegationActive) return false;
    final delegatedTo =
        (p['principal_delegated_to'] ?? p['certificate_delegated_to'] ?? '')
            .toString()
            .trim();
    final myIds = [
      _user['id'],
      _user['user_id'],
      _user['teacher_id'],
      (_user['teacher'] is Map ? (_user['teacher'] as Map)['id'] : null),
    ].map((e) => (e ?? '').toString().trim()).where((e) => e.isNotEmpty);
    if (delegatedTo.isNotEmpty && myIds.contains(delegatedTo)) return true;
    final myName = (_user['name'] ?? '').toString().trim().toLowerCase();
    return gate.delegatedToName.isNotEmpty &&
        myName.isNotEmpty &&
        gate.delegatedToName.trim().toLowerCase() == myName;
  }

  /// Pamong mengajukan bypass pengesahan (kepsek sibuk).
  /// Alasan wajib; tercatat audit + notifikasi ke kepsek.
  /// Pengajuan saja tidak membuka sertifikat.
  Future<void> _bypassRequestForm(Map<String, dynamic> p) async {
    if (!_canGuide(p) && !_preview) {
      _snack('Hanya guru pamong peserta ini yang bisa mengajukan bypass.');
      return;
    }
    final reason = TextEditingController();
    final waiting = !_connected;
    final ok = await _formSheet(
      icon: Icons.alt_route_rounded,
      title: 'Ajukan Bypass Pengesahan',
      subtitle: waiting
          ? 'Form siap; pengiriman menunggu API PPL server '
              '(API_REQUEST.md butir 10).'
          : 'Untuk ${_s(p, ['name'])}. Kepala sekolah menerima '
              'notifikasi dan memutuskan: menyetujui delegasi '
              'atau menolak. Semua tercatat audit log.',
      fields: [
        TextField(
            controller: reason,
            minLines: 3,
            maxLines: 5,
            decoration: premiumFieldDecoration(
                label: 'Alasan bypass *',
                icon: Icons.edit_note_rounded,
                hint: 'contoh: kepala sekolah dinas luar kota')),
      ],
      primaryLabel: waiting ? 'Menunggu Server' : 'Kirim Pengajuan',
      validate: () =>
          reason.text.trim().isEmpty ? 'Alasan bypass wajib diisi.' : null,
      submit: () async {
        if (waiting) {
          throw 'API bypass sertifikat PPL belum dibuat server '
              '(API_REQUEST.md butir 10). Pengajuan belum terkirim.';
        }
        await ApiClient.instance
            .requestPplCertificateBypass(p['id'], reason: reason.text.trim());
      },
    );
    if (ok) {
      _snack('Bypass diajukan. Menunggu keputusan kepala sekolah.');
      _load();
    }
  }

  /// Kepsek mendelegasikan pengesahan ke pamong/admin.
  Future<void> _delegateForm(Map<String, dynamic> p) async {
    final delegateId =
        TextEditingController(text: (p['mentor_teacher_id'] ?? '').toString());
    final note = TextEditingController();
    final waiting = !_connected;
    final ok = await _formSheet(
      icon: Icons.how_to_reg_rounded,
      title: 'Delegasikan Pengesahan',
      subtitle: waiting
          ? 'Form siap; pengiriman menunggu API PPL server '
              '(API_REQUEST.md butir 10).'
          : 'Penerima delegasi mengesahkan sertifikat '
              '${_s(p, ['name'])} atas nama Anda. Tertulis di '
              'sertifikat + tercatat audit log.',
      fields: [
        TextField(
            controller: delegateId,
            keyboardType: TextInputType.number,
            decoration: premiumFieldDecoration(
                label: 'ID guru pamong / admin penerima *',
                icon: Icons.person_rounded,
                hint: 'ID pengguna dari data guru/admin')),
        const SizedBox(height: 10),
        TextField(
            controller: note,
            minLines: 2,
            maxLines: 4,
            decoration: premiumFieldDecoration(
                label: 'Catatan delegasi', icon: Icons.edit_note_rounded)),
      ],
      primaryLabel: waiting ? 'Menunggu Server' : 'Berikan Delegasi',
      validate: () => int.tryParse(delegateId.text.trim()) == null
          ? 'ID penerima delegasi wajib angka.'
          : null,
      submit: () async {
        if (waiting) {
          throw 'API delegasi sertifikat PPL belum dibuat server '
              '(API_REQUEST.md butir 10). Delegasi belum terkirim.';
        }
        await ApiClient.instance.delegatePplCertificateApproval(
            participantId: p['id'],
            delegateUserId: int.parse(delegateId.text.trim()),
            note: note.text.trim());
      },
    );
    if (ok) {
      _snack('Delegasi diberikan. Penerima menerima notifikasi.');
      _load();
    }
  }

  /// Kepsek menyetujui/menolak pengajuan bypass pamong.
  Future<void> _bypassDecisionForm(Map<String, dynamic> p,
      {required bool approve}) async {
    final note = TextEditingController();
    final gate = PplCertificateGate.from(p);
    final waiting = !_connected;
    final ok = await _formSheet(
      icon: approve ? Icons.verified_rounded : Icons.block_rounded,
      title: approve ? 'Setujui Bypass Pengesahan' : 'Tolak Bypass',
      subtitle: waiting
          ? 'Form siap; pengiriman menunggu API PPL server '
              '(API_REQUEST.md butir 10).'
          : approve
              ? 'Guru pamong diberi delegasi mengesahkan '
                  'sertifikat ${_s(p, ['name'])} atas nama Anda.'
                  '${gate.bypassReason.isNotEmpty ? ' Alasan pamong: ${gate.bypassReason}' : ''}'
              : 'Pengajuan bypass ditolak; sertifikat tetap '
                  'menunggu pengesahan Anda langsung.',
      fields: [
        TextField(
            controller: note,
            minLines: 2,
            maxLines: 4,
            decoration: premiumFieldDecoration(
                label: 'Catatan keputusan', icon: Icons.edit_note_rounded)),
      ],
      primaryLabel: waiting
          ? 'Menunggu Server'
          : approve
              ? 'Setujui + Beri Delegasi'
              : 'Tolak Bypass',
      validate: () => null,
      submit: () async {
        if (waiting) {
          throw 'API bypass sertifikat PPL belum dibuat server '
              '(API_REQUEST.md butir 10). Keputusan belum terkirim.';
        }
        await ApiClient.instance.decidePplCertificateBypass(p['id'],
            approve: approve, note: note.text.trim());
      },
    );
    if (ok) {
      _snack(approve
          ? 'Bypass disetujui. Pamong bisa mengesahkan atas delegasi.'
          : 'Bypass ditolak.');
      _load();
    }
  }

  /// Kepala sekolah mencabut delegasi pengesahan aktif.
  Future<void> _revokeDelegation(Map<String, dynamic> p) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: Icons.block_rounded,
        title: 'Cabut Delegasi Pengesahan?',
        subtitle: 'Delegasi pengesahan sertifikat ${_s(p, [
              'name'
            ])} dicabut. Penerima delegasi tidak bisa lagi mengesahkan atas nama Anda.',
        primaryLabel: 'Ya, Cabut',
        primaryIcon: Icons.block_rounded,
        danger: true,
        onPrimary: () => Navigator.pop(ctx, true),
        child: const SizedBox.shrink(),
      ),
    );
    if (yes != true) return;
    try {
      await ApiClient.instance
          .revokePplCertificateDelegation(participantId: p['id']);
      _snack('Delegasi pengesahan dicabut.');
      _load();
    } catch (e) {
      _snack(e.toString());
    }
  }

  /// Penerima delegasi mengesahkan atas nama kepala sekolah.
  Future<void> _delegatedApprovalForm(Map<String, dynamic> p) async {
    final note = TextEditingController();
    final waiting = !_connected;
    final ok = await _formSheet(
      icon: Icons.workspace_premium_rounded,
      title: 'Sahkan atas Delegasi Kepsek',
      subtitle: waiting
          ? 'Form siap; pengiriman menunggu API PPL server '
              '(API_REQUEST.md butir 10).'
          : 'Sertifikat ${_s(p, ['name'])} disahkan atas '
              'delegasi Kepala Sekolah oleh Anda. Tertulis di '
              'sertifikat, tercatat audit, kepsek menerima '
              'notifikasi.',
      fields: [
        TextField(
            controller: note,
            minLines: 2,
            maxLines: 4,
            decoration: premiumFieldDecoration(
                label: 'Catatan pengesahan', icon: Icons.edit_note_rounded)),
      ],
      primaryLabel: waiting ? 'Menunggu Server' : 'Sahkan atas Delegasi',
      validate: () => null,
      submit: () async {
        if (waiting) {
          throw 'API delegasi sertifikat PPL belum dibuat server '
              '(API_REQUEST.md butir 10). Pengesahan belum terkirim.';
        }
        await ApiClient.instance
            .approvePplCertificateAsDelegate(p['id'], note: note.text.trim());
      },
    );
    if (ok) {
      _snack('Sertifikat disahkan atas delegasi. Peserta bisa mencetak.');
      _load();
    }
  }

  void _participantDetail(Map<String, dynamic> p) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.premium.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PremiumSheetHeader(
                  icon: Icons.school_rounded,
                  title: _s(p, ['name'], 'Peserta PPL'),
                  subtitle: '${_s(p, ['university'])} • ${_s(p, ['major'])}',
                ),
                const SizedBox(height: 14),
                _infoRow(Icons.support_agent_rounded, 'Pembimbing',
                    _s(p, ['mentor_teacher_name', 'mentor_name'])),
                _infoRow(Icons.menu_book_rounded, 'Mapel / Kelas',
                    '${_s(p, ['subject_name'])} / ${_s(p, ['class_name'])}'),
                _infoRow(Icons.schedule_rounded, 'Jadwal',
                    _s(p, ['schedule_text', 'schedule'])),
                _infoRow(Icons.date_range_rounded, 'Masa PPL',
                    '${fmtDateId(p['start_date'])} – ${fmtDateId(p['end_date'])}'),
                if (!_isPublicViewer &&
                    (_isParticipant ||
                        _isPrincipal ||
                        _isAdmin ||
                        _isMentorOf(p))) ...[
                  const SizedBox(height: 12),
                  Text('Lihat modul peserta ini',
                      style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          fontWeight: FontWeight.w900,
                          color: context.premium.onSurface)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 7, runSpacing: 7, children: [
                    for (final m in _modules)
                      PremiumFilterChip(
                        icon: m.icon,
                        label: m.label,
                        selected: false,
                        onTap: () {
                          Navigator.pop(ctx);
                          _openModule(m, participant: p);
                        },
                      ),
                  ]),
                  const SizedBox(height: 14),
                  _certificateChecklist(PplCertificateGate.from(p)),
                ],
                if ((_canGuide(p) || _preview) && !_isPublicViewer) ...[
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    PremiumPrimaryButton(
                      label: 'Beri Tugas PPL',
                      icon: Icons.assignment_rounded,
                      onPressed: () {
                        Navigator.pop(ctx);
                        _taskForm(p);
                      },
                    ),
                    if (_preview) ...[
                      PremiumPrimaryButton(
                        label: 'Ajukan Bypass Pengesahan',
                        icon: Icons.alt_route_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _bypassRequestForm(p);
                        },
                      ),
                      PremiumPrimaryButton(
                        label: 'Delegasikan Pengesahan',
                        icon: Icons.how_to_reg_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _delegateForm(p);
                        },
                      ),
                    ],
                  ]),
                ],
                if (_connected && (_isTeacher || _isPrincipal || _isAdmin)) ...[
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (_canGuide(p) &&
                        !PplCertificateGate.from(p).mentorApproved)
                      PremiumPrimaryButton(
                        label: 'Setujui Sertifikat / Kelulusan',
                        icon: Icons.verified_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _certificateApprovalForm(p, asPrincipal: false);
                        },
                      ),
                    if (_isPrincipal &&
                        PplCertificateGate.from(p).mentorApproved &&
                        !PplCertificateGate.from(p).principalApproved)
                      PremiumPrimaryButton(
                        label: 'Sahkan Sertifikat',
                        icon: Icons.workspace_premium_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _certificateApprovalForm(p, asPrincipal: true);
                        },
                      ),
                    if (_isPrincipal &&
                        PplCertificateGate.from(p).mentorApproved &&
                        !PplCertificateGate.from(p).principalApproved)
                      PremiumPrimaryButton(
                        label: 'Delegasikan Pengesahan',
                        icon: Icons.how_to_reg_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _delegateForm(p);
                        },
                      ),
                    if (_isPrincipal &&
                        PplCertificateGate.from(p).delegationActive &&
                        !PplCertificateGate.from(p).principalApproved)
                      PremiumPrimaryButton(
                        label: 'Cabut Delegasi Pengesahan',
                        icon: Icons.block_rounded,
                        danger: true,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _revokeDelegation(p);
                        },
                      ),
                    if (_isPrincipal &&
                        PplCertificateGate.from(p).bypassPending) ...[
                      PremiumPrimaryButton(
                        label: 'Setujui Bypass',
                        icon: Icons.verified_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _bypassDecisionForm(p, approve: true);
                        },
                      ),
                      PremiumPrimaryButton(
                        label: 'Tolak Bypass',
                        icon: Icons.block_rounded,
                        danger: true,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _bypassDecisionForm(p, approve: false);
                        },
                      ),
                    ],
                    if (_canGuide(p) &&
                        PplCertificateGate.from(p).mentorApproved &&
                        !PplCertificateGate.from(p).principalApproved &&
                        !PplCertificateGate.from(p).delegationActive &&
                        !PplCertificateGate.from(p).bypassPending)
                      PremiumPrimaryButton(
                        label: 'Ajukan Bypass Pengesahan',
                        icon: Icons.alt_route_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _bypassRequestForm(p);
                        },
                      ),
                    // Penerima delegasi termasuk admin.
                    if (PplCertificateGate.from(p).mentorApproved &&
                        !PplCertificateGate.from(p).principalApproved &&
                        _isDelegateFor(p))
                      PremiumPrimaryButton(
                        label: 'Sahkan atas Delegasi Kepsek',
                        icon: Icons.workspace_premium_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _delegatedApprovalForm(p);
                        },
                      ),
                    if (_canGuide(p))
                      PremiumPrimaryButton(
                        label: 'Beri Bimbingan',
                        icon: Icons.support_agent_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _guidanceForm(p);
                        },
                      ),
                    if (_canAssess(p))
                      PremiumPrimaryButton(
                        label: 'Beri Penilaian',
                        icon: Icons.star_rounded,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _assessmentForm(p);
                        },
                      ),
                  ]),
                ],
                if (_connected && _isAdmin) ...[
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    PremiumPrimaryButton(
                      label: 'Edit Peserta',
                      icon: Icons.edit_rounded,
                      onPressed: () {
                        Navigator.pop(ctx);
                        _participantForm(existing: p);
                      },
                    ),
                    PremiumPrimaryButton(
                      label: 'Hapus',
                      icon: Icons.delete_rounded,
                      danger: true,
                      onPressed: () {
                        Navigator.pop(ctx);
                        _deleteParticipant(p);
                      },
                    ),
                  ]),
                ],
              ]),
        ),
      ),
    );
  }

  /// Guru pamong memberi/mengatur tugas untuk peserta
  /// bimbingannya. Bila server belum tersambung (pratinjau),
  /// form tetap tampil premium dan jujur menunggu server.
  Future<void> _taskForm(Map<String, dynamic> p) async {
    if (!_canGuide(p) && !_preview) {
      _snack('Hanya guru pamong peserta ini yang bisa memberi tugas.');
      return;
    }
    final title = TextEditingController();
    final desc = TextEditingController();
    final deadline = TextEditingController();
    final waiting = !_connected;
    final ok = await _formSheet(
      icon: Icons.assignment_rounded,
      title: 'Beri Tugas PPL',
      subtitle: waiting
          ? 'Untuk ${_s(p, ['name'])}. Form siap; pengiriman '
              'menunggu API tugas PPL dibuat server '
              '(API_REQUEST.md butir 10).'
          : 'Untuk ${_s(p, ['name'])}, peserta bimbingan Anda. '
              'Peserta menerima notifikasi tugas baru.',
      fields: [
        TextField(
            controller: title,
            decoration: premiumFieldDecoration(
                label: 'Judul tugas *', icon: Icons.title_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: desc,
            minLines: 3,
            maxLines: 5,
            decoration: premiumFieldDecoration(
                label: 'Keterangan tugas', icon: Icons.notes_rounded)),
        const SizedBox(height: 10),
        pplDateField(deadline, 'Tenggat tugas', Icons.event_rounded),
      ],
      primaryLabel: waiting ? 'Menunggu Server' : 'Kirim Tugas',
      validate: () =>
          title.text.trim().isEmpty ? 'Judul tugas wajib diisi.' : null,
      submit: () async {
        if (waiting) {
          throw 'API tugas PPL belum dibuat server '
              '(API_REQUEST.md butir 10). Tugas belum terkirim.';
        }
        await ApiClient.instance.createPplTask(p['id'],
            title: title.text.trim(),
            description: desc.text.trim(),
            deadline: deadline.text.trim());
      },
    );
    if (ok) _snack('Tugas PPL terkirim ke peserta.');
  }

  Future<void> _guidanceForm(Map<String, dynamic> p) async {
    if (!_canGuide(p)) {
      _snack('Hanya guru pamong peserta ini yang bisa memberi bimbingan.');
      return;
    }
    final topic = TextEditingController();
    final note = TextEditingController();
    final ok = await _formSheet(
      icon: Icons.support_agent_rounded,
      title: 'Bimbingan untuk ${_s(p, ['name'])}',
      subtitle: 'Catatan ini tampil di modul Bimbingan peserta.',
      fields: [
        TextField(
            controller: topic,
            decoration: premiumFieldDecoration(
                label: 'Topik', icon: Icons.topic_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: note,
            minLines: 3,
            maxLines: 5,
            decoration: premiumFieldDecoration(
                label: 'Catatan bimbingan *', icon: Icons.edit_note_rounded)),
      ],
      primaryLabel: 'Kirim Bimbingan',
      validate: () =>
          note.text.trim().isEmpty ? 'Catatan bimbingan wajib diisi.' : null,
      submit: () => ApiClient.instance.createPplGuidance(p['id'],
          note: note.text.trim(), topic: topic.text.trim()),
    );
    if (ok) _snack('Bimbingan terkirim.');
  }

  Future<void> _assessmentForm(Map<String, dynamic> p) async {
    if (!_canAssess(p)) {
      _snack(
          'Hanya guru pamong peserta ini / kepala sekolah yang bisa menilai.');
      return;
    }
    final score = TextEditingController();
    final note = TextEditingController();
    final ok = await _formSheet(
      icon: Icons.star_rounded,
      title: 'Penilaian ${_s(p, ['name'])}',
      subtitle: 'Skor 0–100, tampil di modul Penilaian peserta.',
      fields: [
        TextField(
            controller: score,
            keyboardType: TextInputType.number,
            decoration: premiumFieldDecoration(
                label: 'Skor (0–100) *', icon: Icons.star_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: note,
            minLines: 2,
            maxLines: 4,
            decoration: premiumFieldDecoration(
                label: 'Catatan penilaian', icon: Icons.edit_note_rounded)),
      ],
      primaryLabel: 'Simpan Penilaian',
      validate: () {
        final v = num.tryParse(score.text.trim());
        if (v == null || v < 0 || v > 100) return 'Skor harus 0–100.';
        return null;
      },
      submit: () => ApiClient.instance.createPplAssessment(p['id'],
          score: num.parse(score.text.trim()), note: note.text.trim()),
    );
    if (ok) _snack('Penilaian tersimpan.');
  }

  Future<void> _participantForm({Map<String, dynamic>? existing}) async {
    // Daftar guru untuk dipilih namanya (bukan ketik ID angka).
    var teachers = <Map<String, dynamic>>[];
    try {
      teachers = (await ApiClient.instance.getAdminList('/admin/teachers'))
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => e['id'] != null)
          .toList();
    } catch (_) {}
    if (!mounted) return;
    final name = TextEditingController(text: existing?['name']?.toString());
    final university =
        TextEditingController(text: existing?['university']?.toString());
    final major = TextEditingController(text: existing?['major']?.toString());
    final mentorId =
        TextEditingController(text: existing?['mentor_teacher_id']?.toString());
    final subject =
        TextEditingController(text: existing?['subject_name']?.toString());
    final className =
        TextEditingController(text: existing?['class_name']?.toString());
    final schedule =
        TextEditingController(text: existing?['schedule_text']?.toString());
    final start =
        TextEditingController(text: existing?['start_date']?.toString());
    final end = TextEditingController(text: existing?['end_date']?.toString());
    var status = (existing?['status'] ?? 'aktif').toString();
    final ok = await _formSheet(
      icon: Icons.person_add_alt_1_rounded,
      title: existing == null ? 'Tambah Peserta PPL' : 'Edit Peserta PPL',
      subtitle: 'Pilih guru pembimbing dari daftar nama guru.',
      fields: [
        TextField(
            controller: name,
            decoration: premiumFieldDecoration(
                label: 'Nama peserta *', icon: Icons.person_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: university,
            decoration: premiumFieldDecoration(
                label: 'Kampus / universitas *',
                icon: Icons.account_balance_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: major,
            decoration: premiumFieldDecoration(
                label: 'Jurusan / prodi', icon: Icons.school_rounded)),
        const SizedBox(height: 10),
        if (teachers.isNotEmpty)
          StatefulBuilder(
            builder: (ctx, setLocal) => PremiumDropdownField<String>(
              value: teachers
                      .any((e) => e['id'].toString() == mentorId.text.trim())
                  ? mentorId.text.trim()
                  : null,
              isExpanded: true,
              decoration: premiumFieldDecoration(
                  label: 'Guru pembimbing / pamong *',
                  icon: Icons.support_agent_rounded),
              items: [
                for (final g in teachers)
                  DropdownMenuItem(
                    value: g['id'].toString(),
                    child: Text(
                        _s(g, ['name', 'nama', 'nama_guru'], 'Guru ${g['id']}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) => setLocal(() => mentorId.text = v ?? ''),
            ),
          )
        else
          TextField(
              controller: mentorId,
              keyboardType: TextInputType.number,
              decoration: premiumFieldDecoration(
                  label: 'ID guru pembimbing *',
                  icon: Icons.support_agent_rounded,
                  hint: 'daftar guru belum termuat, isi ID dari Data Guru')),
        const SizedBox(height: 10),
        TextField(
            controller: subject,
            decoration: premiumFieldDecoration(
                label: 'Mata pelajaran', icon: Icons.menu_book_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: className,
            decoration: premiumFieldDecoration(
                label: 'Kelas', icon: Icons.groups_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: schedule,
            decoration: premiumFieldDecoration(
                label: 'Jadwal', icon: Icons.schedule_rounded)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: pplDateField(start, 'Mulai PPL', Icons.date_range_rounded),
          ),
          const SizedBox(width: 8),
          Expanded(
            child:
                pplDateField(end, 'Selesai PPL', Icons.event_available_rounded),
          ),
        ]),
        const SizedBox(height: 10),
        StatefulBuilder(
          builder: (ctx, setLocal) => PremiumDropdownField<String>(
            value: status == 'selesai' ? 'selesai' : 'aktif',
            isExpanded: true,
            decoration: premiumFieldDecoration(
                label: 'Status', icon: Icons.flag_rounded),
            items: const [
              DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
              DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
            ],
            onChanged: (v) => setLocal(() => status = v ?? 'aktif'),
          ),
        ),
      ],
      primaryLabel: 'Simpan Peserta',
      validate: () {
        if (name.text.trim().isEmpty) return 'Nama wajib diisi.';
        if (university.text.trim().isEmpty) return 'Kampus wajib diisi.';
        if (int.tryParse(mentorId.text.trim()) == null) {
          return 'Guru pembimbing wajib dipilih.';
        }
        return null;
      },
      submit: () async {
        final newMentorId = int.parse(mentorId.text.trim());
        final saved = await ApiClient.instance.saveAdminPplParticipant({
          'name': name.text.trim(),
          'university': university.text.trim(),
          'major': major.text.trim(),
          'mentor_teacher_id': newMentorId,
          'subject_name': subject.text.trim(),
          'class_name': className.text.trim(),
          'schedule_text': schedule.text.trim(),
          'start_date': start.text.trim(),
          'end_date': end.text.trim(),
          'status': status,
        }, id: existing?['id']);
        // Penunjukan pamong disambungkan sungguhan sesudah simpan
        // bila peserta baru / pamong berubah (notifikasi penunjukan
        // + menu Guru Pamong otomatis dari server).
        final participantId =
            saved['id'] ?? saved['participant_id'] ?? existing?['id'];
        final mentorChanged = existing == null ||
            '${existing['mentor_teacher_id'] ?? ''}' != '$newMentorId';
        if (mentorChanged && participantId != null) {
          try {
            await ApiClient.instance
                .assignPplMentor(participantId, mentorTeacherId: newMentorId);
          } catch (e) {
            throw 'Peserta tersimpan, tetapi penunjukan guru pamong '
                'gagal: $e. Simpan ulang untuk mencoba lagi.';
          }
        }
      },
    );
    if (ok) {
      _snack('Peserta PPL tersimpan.');
      _load();
    }
  }

  Future<void> _deleteParticipant(Map<String, dynamic> p) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: Icons.delete_rounded,
        title: 'Hapus peserta ini?',
        subtitle: _s(p, ['name']),
        primaryLabel: 'Hapus',
        primaryIcon: Icons.delete_rounded,
        danger: true,
        onPrimary: () => Navigator.pop(ctx, true),
        child: const Text('Data peserta PPL ini dihapus dari server. '
            'Jurnal/laporan terkait ikut terpengaruh sesuai aturan server.'),
      ),
    );
    if (yes != true) return;
    try {
      await ApiClient.instance.deleteAdminPplParticipant(p['id']);
      _snack('Peserta dihapus.');
      _load();
    } catch (e) {
      _snack(e.toString());
    }
  }

  Future<bool> _formSheet({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> fields,
    required String primaryLabel,
    required String? Function() validate,
    required Future<void> Function() submit,
  }) async {
    var busy = false;
    String? error;
    final result = await showModalBottomSheet<bool>(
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
                      icon: icon, title: title, subtitle: subtitle),
                  const SizedBox(height: 14),
                  ...fields,
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!,
                        style: const TextStyle(
                            fontSize: AppSizes.chipFont,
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
                        label: primaryLabel,
                        loading: busy,
                        onPressed: busy
                            ? null
                            : () async {
                                final v = validate();
                                if (v != null) {
                                  setLocal(() => error = v);
                                  return;
                                }
                                setLocal(() {
                                  busy = true;
                                  error = null;
                                });
                                try {
                                  await submit();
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
    return result == true;
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

/// Daftar isi satu modul PPL dari server (data asli).
class _PplModuleScreen extends StatefulWidget {
  final _Module module;
  final Map<String, dynamic>? participant;
  final bool isParticipant;
  final bool canGuide;
  final bool canAssess;
  const _PplModuleScreen({
    required this.module,
    required this.participant,
    required this.isParticipant,
    required this.canGuide,
    this.canAssess = false,
  });

  @override
  State<_PplModuleScreen> createState() => _PplModuleScreenState();
}

class _PplModuleScreenState extends State<_PplModuleScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  String _query = '';
  bool _checkingIn = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await ApiClient.instance.getPplModule(widget.module.key,
          participantId: widget.participant?['id']);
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
    for (final k in [
      'title',
      'week_label',
      'subject_name',
      'name',
      'topic',
      'status',
      'date'
    ]) {
      final v = stripHtmlInline(it[k]);
      if (v.isNotEmpty) return k == 'status' ? statusLabelId(v) : v;
    }
    return widget.module.label;
  }

  String _subtitle(Map<String, dynamic> it) {
    final parts = <String>[];
    for (final k in [
      'date',
      'day',
      'start_time',
      'class_name',
      'category',
      'event',
      'activities',
      'note',
      'description',
      'score',
      'status'
    ]) {
      final v = stripHtmlInline(it[k]);
      if (v.isEmpty) continue;
      if (k == 'score') {
        parts.add('Nilai $v');
      } else if (k == 'date') {
        final f = fmtDateId(v);
        parts.add(f == '-' ? v : f);
      } else if (k == 'status' || k == 'category' || k == 'event') {
        parts.add(fieldValueId(k, v));
      } else {
        parts.add(v);
      }
    }
    return parts.join(' • ');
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
      appBar: premiumAppBar(
          title: widget.participant == null
              ? widget.module.label
              : '${widget.module.label} — ${widget.participant!['name'] ?? ''}'),
      floatingActionButton: _fab(),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context, bottom: 90),
            children: [
              _moduleHero(items.length),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: premiumFieldDecoration(
                    label: 'Cari ${widget.module.label.toLowerCase()}',
                    icon: Icons.search_rounded),
              ),
              const SizedBox(height: 10),
              if (widget.module.key == 'certificate' && !_loading) ...[
                _certificateGateCard(),
                const SizedBox(height: 10),
              ],
              if (_loading)
                PremiumCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(
                        color: AppColors.emeraldMain),
                    const SizedBox(height: 10),
                    Text('Memuat data PPL…',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: AppSizes.fontBody,
                            fontWeight: FontWeight.w800,
                            color: context.premium.onSurface)),
                  ]),
                )
              else if (_error != null)
                PremiumEmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Belum bisa memuat',
                  message: _error!,
                  color: const Color(0xFFDC2626),
                  actionLabel: 'Muat Ulang',
                  actionIcon: Icons.refresh_rounded,
                  onAction: _load,
                )
              else if (items.isEmpty)
                PremiumEmptyState(
                  icon: widget.module.icon,
                  title: _query.trim().isEmpty
                      ? 'Belum ada ${widget.module.label.toLowerCase()}'
                      : 'Tidak ada yang cocok',
                  message: _query.trim().isEmpty
                      ? _emptyHint()
                      : 'Coba kata pencarian lain.',
                  color: widget.module.color,
                )
              else
                for (final it in items) ...[
                  PremiumCard(
                    padding: const EdgeInsets.all(2),
                    child: PremiumListRow(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient:
                              LinearGradient(colors: widget.module.colors),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color:
                                  AppColors.goldLight.withValues(alpha: 0.8)),
                        ),
                        child: Icon(widget.module.icon,
                            color: Colors.white, size: 20),
                      ),
                      title: _title(it),
                      subtitle: _subtitle(it),
                      badge: (it['score'] ?? it['final_score']) != null
                          ? 'Nilai ${it['score'] ?? it['final_score']}'
                          : (it['status'] ?? '').toString().isNotEmpty
                              ? statusLabelId('${it['status']}')
                              : null,
                      badgeColor: widget.module.color,
                      onTap: () => _openItem(it),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          ),
        ),
      )),
    );
  }

  /// Kepala isi modul: ikon warna modul, keterangan jujur,
  /// dan ubin angka (total data + status/nilai bila ada).
  Widget _moduleHero(int shown) {
    final m = widget.module;
    final scored = _items
        .map((e) => num.tryParse('${e['score'] ?? e['final_score'] ?? ''}'))
        .whereType<num>()
        .toList();
    final avg =
        scored.isEmpty ? null : scored.reduce((a, b) => a + b) / scored.length;
    final hadir = _items.where((e) {
      final st = '${e['status'] ?? ''}'.toLowerCase();
      return st == 'hadir' || st == 'present' || st == 'h';
    }).length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      PremiumCard(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: m.colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.goldLight),
              boxShadow: [
                BoxShadow(
                    color: m.color.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 5))
              ],
            ),
            child: Icon(m.icon, color: Colors.white, size: 23),
          ),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontTitle,
                      fontWeight: FontWeight.w900,
                      color: context.premium.onSurface)),
              Text(
                  widget.participant == null
                      ? m.desc
                      : '${m.desc} • ${widget.participant!['name'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontCaption,
                      height: 1.35,
                      color: context.premium.muted)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 8),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: PremiumKpiTile(
                icon: m.icon,
                value: '${_items.length}',
                label: 'Total ${m.label.toLowerCase()}',
                color: m.color)),
        const SizedBox(width: 8),
        Expanded(
            child: PremiumKpiTile(
                icon: Icons.search_rounded,
                value: '$shown',
                label: 'Tampil di daftar',
                color: const Color(0xFF0F766E))),
        const SizedBox(width: 8),
        Expanded(
            child: PremiumKpiTile(
                icon: m.key == 'attendance'
                    ? Icons.check_circle_rounded
                    : Icons.stars_rounded,
                value: m.key == 'attendance'
                    ? '$hadir'
                    : avg == null
                        ? '-'
                        : avg.toStringAsFixed(0),
                label: m.key == 'attendance'
                    ? 'Kehadiran tercatat'
                    : 'Rata-rata nilai',
                color: AppColors.goldDark)),
      ]),
    ]);
  }

  String _emptyHint() {
    switch (widget.module.key) {
      case 'attendance':
        return widget.isParticipant
            ? 'Belum ada catatan kehadiran dari server. Ketuk tombol Check-in Absensi di bawah saat tiba di sekolah.'
            : 'Belum ada catatan kehadiran peserta dari server.';
      case 'assessment':
        return 'Belum ada penilaian dari guru pembimbing. Nilai tampil di sini sesudah pembimbing menilai.';
      case 'journals':
        return widget.isParticipant
            ? 'Belum ada jurnal mingguan. Ketuk Tulis Jurnal untuk mengirim kegiatan minggu ini.'
            : 'Belum ada jurnal mingguan peserta dari server.';
      case 'tasks':
        return 'Belum ada tugas PPL dari guru pamong.';
      case 'guidance':
        return 'Belum ada catatan bimbingan dari guru pembimbing.';
      case 'schedule':
        return 'Belum ada jadwal mengajar PPL dari server.';
      default:
        return 'Belum ada data ${widget.module.label.toLowerCase()} dari server.';
    }
  }

  /// Gerbang sertifikat di modul: checklist syarat + tombol
  /// cetak hanya aktif sesudah pamong setuju + kepsek sahkan.
  Widget _certificateGateCard() {
    final gate = PplCertificateGate.from(
        widget.participant, _items.isNotEmpty ? _items.first : null);
    return PremiumCard(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(
              gate.unlocked
                  ? Icons.workspace_premium_rounded
                  : Icons.lock_rounded,
              size: 20,
              color:
                  gate.unlocked ? AppColors.emeraldDeep : AppColors.goldDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(gate.statusLabel,
                style: TextStyle(
                    fontSize: AppSizes.buttonFont,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface)),
          ),
          Text('${gate.doneCount}/${gate.requirements.length}',
              style: const TextStyle(
                  fontSize: AppSizes.chipFont,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emeraldDeep)),
        ]),
        const SizedBox(height: 10),
        for (final r in gate.requirements)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(children: [
              Icon(
                  r.done
                      ? Icons.check_circle_rounded
                      : Icons.hourglass_empty_rounded,
                  size: 18,
                  color:
                      r.done ? AppColors.emeraldMain : context.premium.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(r.label,
                    style: TextStyle(
                        fontSize: AppSizes.chipFont,
                        fontWeight: FontWeight.w800,
                        color: r.done
                            ? context.premium.onSurface
                            : context.premium.muted)),
              ),
              Text(r.done ? 'Selesai' : 'Belum',
                  style: TextStyle(
                      fontSize: AppSizes.fontSmall,
                      fontWeight: FontWeight.w900,
                      color:
                          r.done ? AppColors.emeraldDeep : AppColors.goldDark)),
            ]),
          ),
        if (widget.participant != null) ...[
          const SizedBox(height: 8),
          PplCertificatePreview(participant: widget.participant!, gate: gate),
          const SizedBox(height: 8),
          Text(gate.endorsementLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: AppSizes.fontCaption,
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldDark)),
        ],
        const SizedBox(height: 4),
        PremiumPrimaryButton(
          label: gate.unlocked
              ? 'Cetak / Unduh Sertifikat'
              : 'Sertifikat Terkunci',
          icon: gate.unlocked ? Icons.print_rounded : Icons.lock_rounded,
          onPressed: gate.unlocked && gate.certificateUrl.isNotEmpty
              ? () => launchUrl(
                  Uri.parse(ApiClient.resolveMediaUrl(gate.certificateUrl)),
                  mode: LaunchMode.externalApplication)
              : null,
        ),
      ]),
    );
  }

  Widget? _fab() {
    if (widget.module.key == 'tasks' &&
        widget.canGuide &&
        widget.participant != null) {
      return FloatingActionButton.extended(
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        onPressed: _mentorTaskForm,
        icon: const Icon(Icons.assignment_rounded, size: 19),
        label: const Text('Beri Tugas PPL',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppSizes.fontBody)),
      );
    }
    if (!widget.isParticipant) return null;
    switch (widget.module.key) {
      case 'attendance':
        return FloatingActionButton.extended(
          backgroundColor: AppColors.emeraldDeep,
          foregroundColor: Colors.white,
          // Kunci ketuk ganda check-in.
          onPressed: _checkingIn
              ? null
              : () async {
                  setState(() => _checkingIn = true);
                  try {
                    await ApiClient.instance.pplCheckIn();
                    _snack('Absensi tercatat.');
                    _load();
                  } catch (e) {
                    _snack(e.toString());
                  } finally {
                    if (mounted) setState(() => _checkingIn = false);
                  }
                },
          icon: _checkingIn
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.4, color: Colors.white))
              : const Icon(Icons.fact_check_rounded, size: 19),
          label: Text(_checkingIn ? 'Memproses…' : 'Check-in Absensi',
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: AppSizes.fontBody)),
        );
      case 'journals':
        return FloatingActionButton.extended(
          backgroundColor: AppColors.emeraldDeep,
          foregroundColor: Colors.white,
          onPressed: _journalForm,
          icon: const Icon(Icons.edit_note_rounded, size: 19),
          label: const Text('Tulis Jurnal',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppSizes.fontBody)),
        );
      case 'documents':
      case 'reports':
        return FloatingActionButton.extended(
          backgroundColor: AppColors.emeraldDeep,
          foregroundColor: Colors.white,
          onPressed: _uploadForm,
          icon: const Icon(Icons.upload_file_rounded, size: 19),
          label: const Text('Unggah',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: AppSizes.fontBody)),
        );
      default:
        return null;
    }
  }

  static const _fieldLabels = {
    'id': 'ID',
    'title': 'Judul',
    'name': 'Nama',
    'week_label': 'Minggu',
    'date': 'Tanggal',
    'day': 'Hari',
    'start_time': 'Jam mulai',
    'end_time': 'Jam selesai',
    'subject_name': 'Mata pelajaran',
    'class_name': 'Kelas',
    'teacher_name': 'Guru',
    'mentor_teacher_name': 'Guru pamong',
    'activities': 'Kegiatan',
    'reflection': 'Refleksi',
    'obstacles': 'Kendala',
    'description': 'Keterangan',
    'note': 'Catatan',
    'topic': 'Topik',
    'type': 'Jenis',
    'status': 'Status',
    'score': 'Nilai',
    'final_score': 'Nilai akhir',
    'deadline': 'Tenggat',
    'submitted_at': 'Dikumpulkan',
    'graded_at': 'Dinilai',
    'created_at': 'Dibuat',
    'updated_at': 'Diperbarui',
    'file_name': 'Nama berkas',
    'certificate_number': 'Nomor sertifikat',
    'verification_code': 'Kode validasi',
    'certificate_status': 'Status sertifikat',
    'mentor_approved_at': 'Disetujui pamong',
    'principal_approved_at': 'Disahkan kepsek',
  };

  String _fieldLabel(String key) => _fieldLabels[key] ?? fieldLabelId(key);

  /// Ikon per jenis field detail modul (bukan ikon modul yang
  /// sama untuk semua baris tabel generik).
  IconData _fieldIcon(String key) {
    final k = key.toLowerCase();
    if (k.contains('date') || k.endsWith('_at') || k == 'day') {
      return Icons.event_rounded;
    }
    if (k.contains('time') || k.contains('jam')) {
      return Icons.schedule_rounded;
    }
    if (k.contains('score') || k.contains('nilai')) {
      return Icons.star_rounded;
    }
    if (k.contains('status')) return Icons.verified_rounded;
    if (k.contains('file') || k.contains('document')) {
      return Icons.description_rounded;
    }
    if (k.contains('teacher') || k.contains('mentor')) {
      return Icons.support_agent_rounded;
    }
    if (k.contains('class')) return Icons.groups_rounded;
    if (k.contains('subject')) return Icons.menu_book_rounded;
    if (k.contains('certificate') || k.contains('verification')) {
      return Icons.workspace_premium_rounded;
    }
    if (k.contains('deadline')) return Icons.timer_rounded;
    if (k.contains('title') || k.contains('name') || k.contains('topic')) {
      return Icons.title_rounded;
    }
    return widget.module.icon;
  }

  String _fieldValue(String key, dynamic v) {
    if (v is List) {
      return v.map((e) => _fieldValue(key, e)).join(', ');
    }
    if (v is Map) {
      return v.entries
          .where((e) => !isHiddenRawField('${e.key}'))
          .map((e) =>
              '${_fieldLabel('${e.key}')}: ${_fieldValue('${e.key}', e.value)}')
          .join('\n');
    }
    if (v is bool) return v ? 'Ya' : 'Tidak';
    final text = stripHtml(v);
    if (key.contains('date') || key.endsWith('_at')) {
      final formatted = fmtDateId(text);
      return formatted == '-' ? text : formatted;
    }
    // Status/kategori/jenis/event/peran diterjemahkan
    // (pending=Menunggu, acc=Disetujui, event=Kegiatan).
    return fieldValueId(key, text);
  }

  void _openItem(Map<String, dynamic> it) {
    final certLocked = widget.module.key == 'certificate' &&
        !PplCertificateGate.from(widget.participant, it).unlocked;
    // Rantai URL berkas semua bentuk server; sertifikat terkunci
    // tidak membuka berkas/kode/tanda tangan apa pun.
    var fileUrl = '';
    for (final k in [
      'file_url',
      'submission_file_url',
      'document_url',
      'attachment_url',
      'certificate_url',
    ]) {
      final v = (it[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') {
        fileUrl = v;
        break;
      }
    }
    final url = certLocked ? '' : ApiClient.resolveMediaUrl(fileUrl);
    const hiddenWhenLocked = {
      'certificate_url',
      'verification_code',
      'verification_url',
      'qr_payload',
      'signature_url',
      'principal_signature_url',
      'certificate_number',
    };
    final taskStatus = (it['status'] ?? '').toString().toLowerCase();
    final taskSubmitted =
        const {'submitted', 'terkumpul', 'dikumpulkan'}.contains(taskStatus) ||
            (it['submitted_at'] ?? '').toString().isNotEmpty ||
            (it['submission_file_url'] ?? '').toString().isNotEmpty;
    final taskGraded = const {'graded', 'dinilai', 'completed', 'selesai'}
            .contains(taskStatus) ||
        it['score'] != null ||
        it['graded_at'] != null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.premium.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PremiumSheetHeader(icon: widget.module.icon, title: _title(it)),
                const SizedBox(height: 12),
                if (certLocked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                        'Sertifikat masih terkunci: nomor, kode validasi, QR, dan tanda tangan belum ditampilkan sampai pamong menyetujui + kepsek mengesahkan.',
                        style: TextStyle(
                            fontSize: AppSizes.chipFont,
                            height: 1.45,
                            fontWeight: FontWeight.w700,
                            color: context.isDark
                                ? AppColors.goldLight
                                : AppColors.goldDark)),
                  ),
                Builder(builder: (context) {
                  final rows = it.entries
                      .where((e) =>
                          e.value != null &&
                          e.value.toString().trim().isNotEmpty &&
                          !isHiddenRawField(e.key) &&
                          !e.key.contains('token') &&
                          !e.key.contains('password') &&
                          !(certLocked && hiddenWhenLocked.contains(e.key)))
                      .toList();
                  if (rows.isEmpty) {
                    return const PremiumEmptyState(
                      icon: Icons.info_outline_rounded,
                      title: 'Detail belum ada',
                      message:
                          'Server belum mengirim rincian item ini.',
                    );
                  }
                  return PremiumCard(
                    padding: const EdgeInsets.all(11),
                    child: Column(children: [
                      for (var ri = 0; ri < rows.length; ri++) ...[
                        if (ri > 0)
                          Divider(
                              height: 13,
                              indent: 34,
                              color: context.premium.border),
                        Builder(builder: (context) {
                          final e = rows[ri];
                          return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                PremiumSoftIcon(
                                    icon: _fieldIcon(e.key),
                                    color: widget.module.color,
                                    size: 26),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: Text(_fieldLabel(e.key),
                                      style: TextStyle(
                                          fontSize: AppSizes.fontCaption,
                                          fontWeight: FontWeight.w800,
                                          color: context.premium.muted)),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 3,
                                  child: Text(_fieldValue(e.key, e.value),
                                      style: TextStyle(
                                          fontSize: AppSizes.chipFont,
                                          fontWeight: FontWeight.w700,
                                          color: context.premium.onSurface,
                                          height: 1.4)),
                                ),
                              ]);
                        }),
                      ],
                    ]),
                  );
                }),
                // Tombol tugas sesuai status: kumpul hanya sebelum
                // terkumpul, nilai hanya sesudah terkumpul & belum dinilai.
                if (widget.module.key == 'tasks' &&
                    widget.isParticipant &&
                    !taskSubmitted &&
                    !taskGraded) ...[
                  const SizedBox(height: 10),
                  PremiumPrimaryButton(
                    label: 'Kumpulkan Tugas',
                    icon: Icons.upload_file_rounded,
                    onPressed: () {
                      Navigator.pop(ctx);
                      _submitTaskForm(it);
                    },
                  ),
                ],
                if (widget.module.key == 'tasks' &&
                    widget.isParticipant &&
                    taskSubmitted &&
                    !taskGraded)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                        'Tugas sudah dikumpulkan, menunggu nilai guru pamong.',
                        style: TextStyle(
                            fontSize: AppSizes.chipFont,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emeraldDeep)),
                  ),
                if (widget.module.key == 'tasks' &&
                    widget.canGuide &&
                    widget.participant != null &&
                    taskSubmitted &&
                    !taskGraded) ...[
                  const SizedBox(height: 10),
                  PremiumPrimaryButton(
                    label: 'Nilai Pengumpulan',
                    icon: Icons.star_rounded,
                    onPressed: () {
                      Navigator.pop(ctx);
                      _gradeTaskForm(it);
                    },
                  ),
                ],
                if (widget.module.key == 'tasks' && taskGraded)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text('Tugas sudah dinilai.',
                        style: TextStyle(
                            fontSize: AppSizes.chipFont,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emeraldDeep)),
                  ),
                if (url.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  PremiumPrimaryButton(
                    label: 'Buka Berkas',
                    icon: Icons.open_in_new_rounded,
                    onPressed: () => launchUrl(Uri.parse(url),
                        mode: LaunchMode.externalApplication),
                  ),
                ],
              ]),
        ),
      ),
    );
  }

  Future<void> _mentorTaskForm() async {
    final title = TextEditingController();
    final desc = TextEditingController();
    final deadline = TextEditingController();
    final ok = await _sheet(
      icon: Icons.assignment_rounded,
      title: 'Beri Tugas PPL',
      subtitle: 'Untuk ${widget.participant!['name'] ?? 'peserta bimbingan'}.',
      fields: [
        TextField(
            controller: title,
            decoration: premiumFieldDecoration(
                label: 'Judul tugas *', icon: Icons.title_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: desc,
            minLines: 3,
            maxLines: 5,
            decoration: premiumFieldDecoration(
                label: 'Keterangan tugas', icon: Icons.notes_rounded)),
        const SizedBox(height: 10),
        pplDateField(deadline, 'Tenggat tugas', Icons.event_rounded),
      ],
      primaryLabel: 'Kirim Tugas',
      validate: () =>
          title.text.trim().isEmpty ? 'Judul tugas wajib diisi.' : null,
      submit: () => ApiClient.instance.createPplTask(widget.participant!['id'],
          title: title.text.trim(),
          description: desc.text.trim(),
          deadline: deadline.text.trim()),
    );
    if (ok) {
      _snack('Tugas PPL terkirim ke peserta.');
      _load();
    }
  }

  Future<void> _submitTaskForm(Map<String, dynamic> task) async {
    final note = TextEditingController();
    List<int>? bytes;
    String? fileName;
    final ok = await _sheet(
      icon: Icons.upload_file_rounded,
      title: 'Kumpulkan Tugas',
      subtitle: _title(task),
      fields: [
        StatefulBuilder(
          builder: (ctx, setLocal) => Column(children: [
            TextField(
                controller: note,
                minLines: 2,
                maxLines: 4,
                decoration: premiumFieldDecoration(
                    label: 'Catatan pengumpulan', icon: Icons.notes_rounded)),
            const SizedBox(height: 10),
            // Kotak unggah premium: seluruh kotak bisa diketuk,
            // nama berkas terpilih jelas, sentuh >=48.
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                onTap: () async {
                  final picked = await ImagePicker()
                      .pickImage(source: ImageSource.gallery);
                  if (picked == null) return;
                  bytes = await picked.readAsBytes();
                  setLocal(() => fileName = picked.name);
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: fileName == null
                        ? context.premium.softGold
                        : context.premium.softGreen,
                    borderRadius:
                        BorderRadius.circular(AppSizes.inputRadius),
                    border: Border.all(
                        color: fileName == null
                            ? AppColors.goldMain
                            : AppColors.emeraldMain),
                  ),
                  child: Row(children: [
                    PremiumSoftIcon(
                        icon: fileName == null
                            ? Icons.upload_file_rounded
                            : Icons.check_circle_rounded,
                        color: fileName == null
                            ? AppColors.goldDark
                            : AppColors.emeraldMain,
                        size: 36),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                                fileName == null
                                    ? 'Pilih Berkas *'
                                    : 'Berkas terpilih',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: AppSizes.fontBody,
                                    fontWeight: FontWeight.w900,
                                    color: context.premium.onSurface)),
                            Text(
                                fileName ??
                                    'Ketuk untuk memilih foto/berkas dari galeri',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: AppSizes.fontCaption,
                                    color: context.premium.muted)),
                          ]),
                    ),
                    Icon(Icons.photo_library_rounded,
                        size: 19, color: context.premium.iconFg),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ],
      primaryLabel: 'Kumpulkan',
      validate: () =>
          bytes == null ? 'Berkas pengumpulan wajib dipilih.' : null,
      submit: () => ApiClient.instance.submitPplTask(task['id'],
          note: note.text.trim(), fileBytes: bytes, fileName: fileName),
    );
    if (ok) {
      _snack('Tugas terkumpul. Guru pamong menerima notifikasi.');
      _load();
    }
  }

  Future<void> _gradeTaskForm(Map<String, dynamic> task) async {
    final score = TextEditingController();
    final note = TextEditingController();
    final ok = await _sheet(
      icon: Icons.star_rounded,
      title: 'Nilai Pengumpulan',
      subtitle: _title(task),
      fields: [
        TextField(
            controller: score,
            keyboardType: TextInputType.number,
            decoration: premiumFieldDecoration(
                label: 'Nilai tugas (0-100) *', icon: Icons.star_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: note,
            minLines: 2,
            maxLines: 4,
            decoration: premiumFieldDecoration(
                label: 'Catatan nilai', icon: Icons.edit_note_rounded)),
      ],
      primaryLabel: 'Simpan Nilai Tugas',
      validate: () {
        final v = num.tryParse(score.text.trim());
        if (v == null || v < 0 || v > 100) return 'Nilai harus 0-100.';
        return null;
      },
      submit: () => ApiClient.instance.gradePplTask(
          widget.participant!['id'], task['id'],
          score: num.parse(score.text.trim()), note: note.text.trim()),
    );
    if (ok) {
      _snack('Nilai tugas tersimpan.');
      _load();
    }
  }

  Future<void> _journalForm() async {
    final week = TextEditingController();
    final activities = TextEditingController();
    final reflection = TextEditingController();
    final obstacles = TextEditingController();
    final ok = await _sheet(
      icon: Icons.edit_note_rounded,
      title: 'Jurnal Mingguan',
      subtitle: 'Dibaca guru pembimbingmu.',
      fields: [
        TextField(
            controller: week,
            decoration: premiumFieldDecoration(
                label: 'Minggu ke- / label minggu *',
                icon: Icons.calendar_month_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: activities,
            minLines: 3,
            maxLines: 5,
            decoration: premiumFieldDecoration(
                label: 'Kegiatan minggu ini *', icon: Icons.edit_note_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: reflection,
            minLines: 2,
            maxLines: 4,
            decoration: premiumFieldDecoration(
                label: 'Refleksi', icon: Icons.psychology_rounded)),
        const SizedBox(height: 10),
        TextField(
            controller: obstacles,
            minLines: 2,
            maxLines: 4,
            decoration: premiumFieldDecoration(
                label: 'Kendala', icon: Icons.report_problem_rounded)),
      ],
      primaryLabel: 'Kirim Jurnal',
      validate: () => week.text.trim().isEmpty || activities.text.trim().isEmpty
          ? 'Label minggu dan kegiatan wajib diisi.'
          : null,
      submit: () => ApiClient.instance.createPplJournal(
        weekLabel: week.text.trim(),
        activities: activities.text.trim(),
        reflection: reflection.text.trim(),
        obstacles: obstacles.text.trim(),
      ),
    );
    if (ok) {
      _snack('Jurnal terkirim.');
      _load();
    }
  }

  Future<void> _uploadForm() async {
    final title = TextEditingController();
    final desc = TextEditingController();
    var type = widget.module.key == 'reports' ? 'laporan' : 'rpp';
    List<int>? bytes;
    String? fileName;
    final ok = await _sheet(
      icon: Icons.upload_file_rounded,
      title: 'Unggah ${widget.module.label}',
      subtitle: 'Foto dokumentasi bisa dilampirkan dari galeri/kamera.',
      fields: [
        StatefulBuilder(
          builder: (ctx, setLocal) => Column(children: [
            PremiumDropdownField<String>(
              value: type,
              isExpanded: true,
              decoration: premiumFieldDecoration(
                  label: 'Jenis', icon: Icons.category_rounded),
              items: const [
                DropdownMenuItem(value: 'rpp', child: Text('RPP')),
                DropdownMenuItem(value: 'tugas', child: Text('Tugas')),
                DropdownMenuItem(value: 'materi', child: Text('Materi')),
                DropdownMenuItem(value: 'laporan', child: Text('Laporan')),
                DropdownMenuItem(
                    value: 'dokumentasi', child: Text('Dokumentasi')),
              ],
              onChanged: (v) => setLocal(() => type = v ?? type),
            ),
            const SizedBox(height: 10),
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
                    label: 'Keterangan', icon: Icons.notes_rounded)),
            const SizedBox(height: 10),
            // Kotak unggah premium: seluruh kotak bisa diketuk,
            // nama berkas terpilih jelas, sentuh >=48.
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSizes.inputRadius),
                onTap: () async {
                  final picked = await ImagePicker()
                      .pickImage(source: ImageSource.gallery);
                  if (picked == null) return;
                  bytes = await picked.readAsBytes();
                  setLocal(() => fileName = picked.name);
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: fileName == null
                        ? context.premium.softGold
                        : context.premium.softGreen,
                    borderRadius:
                        BorderRadius.circular(AppSizes.inputRadius),
                    border: Border.all(
                        color: fileName == null
                            ? AppColors.goldMain
                            : AppColors.emeraldMain),
                  ),
                  child: Row(children: [
                    PremiumSoftIcon(
                        icon: fileName == null
                            ? Icons.upload_file_rounded
                            : Icons.check_circle_rounded,
                        color: fileName == null
                            ? AppColors.goldDark
                            : AppColors.emeraldMain,
                        size: 36),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                                fileName == null
                                    ? 'Pilih Berkas *'
                                    : 'Berkas terpilih',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: AppSizes.fontBody,
                                    fontWeight: FontWeight.w900,
                                    color: context.premium.onSurface)),
                            Text(
                                fileName ??
                                    'Ketuk untuk memilih foto/berkas dari galeri',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: AppSizes.fontCaption,
                                    color: context.premium.muted)),
                          ]),
                    ),
                    Icon(Icons.photo_library_rounded,
                        size: 19, color: context.premium.iconFg),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ],
      primaryLabel: 'Unggah',
      validate: () => title.text.trim().isEmpty
          ? 'Judul wajib diisi.'
          : bytes == null
              ? 'Berkas wajib dipilih sebelum unggah.'
              : null,
      submit: () => ApiClient.instance.uploadPplDocument(
        type: type,
        title: title.text.trim(),
        description: desc.text.trim(),
        fileBytes: bytes,
        fileName: fileName,
      ),
    );
    if (ok) {
      _snack('Unggahan terkirim.');
      _load();
    }
  }

  Future<bool> _sheet({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> fields,
    required String primaryLabel,
    required String? Function() validate,
    required Future<void> Function() submit,
  }) async {
    var busy = false;
    String? error;
    final result = await showModalBottomSheet<bool>(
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
                      icon: icon, title: title, subtitle: subtitle),
                  const SizedBox(height: 14),
                  ...fields,
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!,
                        style: const TextStyle(
                            fontSize: AppSizes.chipFont,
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
                        label: primaryLabel,
                        loading: busy,
                        onPressed: busy
                            ? null
                            : () async {
                                final v = validate();
                                if (v != null) {
                                  setLocal(() => error = v);
                                  return;
                                }
                                setLocal(() {
                                  busy = true;
                                  error = null;
                                });
                                try {
                                  await submit();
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
    return result == true;
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
