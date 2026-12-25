import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/semangat_motivasi.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';
import 'homeroom_parent_contacts_screen.dart';

/// Dashboard Orang Tua / Wali Murid (peran baru 2026-12-18).
///
/// Tersambung API /parent/* (spesifikasi lengkap di API_REQUEST.md
/// bagian 4). Selama API server belum dibuat, layar menampilkan
/// keadaan jujur "menunggu server" + tombol pratinjau contoh
/// berlabel jelas; tidak ada data karangan yang mengaku asli.
/// Satu akun orang tua bisa terhubung ke 1+ anak; pemilih anak di
/// atas. Keamanan hanya-anaknya ditegakkan server (403 bila bukan
/// anaknya), aplikasi tidak pernah meminta data anak lain.
class ParentDashboardScreen extends StatefulWidget {
  /// true hanya untuk pratinjau/screenshot: data contoh berlabel.
  final bool previewSample;
  const ParentDashboardScreen({super.key, this.previewSample = false});

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboardScreen> {
  bool _loading = true;
  bool _sample = false;
  String? _waiting; // pesan jujur bila API /parent/* belum ada
  List<Map<String, dynamic>> _children = [];
  int _childIndex = 0;
  Map<String, dynamic> _summary = {};
  List<dynamic> _schedule = [];
  List<dynamic> _grades = [];
  List<dynamic> _tasks = [];
  List<dynamic> _permissions = [];
  List<dynamic> _announcements = [];
  List<dynamic> _attendance = [];
  List<String> _failedParts = [];
  Map<String, dynamic>? _lastProposal;
  DateTime? _lastProposalAt;
  int _loadGen = 0; // abaikan respons anak lama yang lambat

  Map<String, dynamic> get _child => _children.isEmpty
      ? {}
      : _children[_childIndex.clamp(0, _children.length - 1)];

  @override
  void initState() {
    super.initState();
    if (widget.previewSample) {
      _loadSample();
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _waiting = null;
      _sample = false;
    });
    try {
      final kids = await ApiClient.instance.getParentChildren();
      if (!mounted) return;
      setState(() => _children = kids);
      if (kids.isEmpty) {
        setState(() {
          _loading = false;
          _waiting =
              'Akun ini belum terhubung ke anak mana pun. Minta admin sekolah menghubungkan akun Anda ke data anak.';
        });
        return;
      }
      await _loadChild();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _waiting =
            'Fitur Orang Tua menunggu server sekolah. API /parent/* belum aktif ($e). Begitu server siap, data anak Anda tampil di sini otomatis.';
      });
    }
  }

  Future<void> _loadChild() async {
    final gen = ++_loadGen;
    final nested = _child['student'];
    final id = _child['id'] ??
        _child['student_id'] ??
        _child['child_id'] ??
        (nested is Map ? nested['id'] : null);
    if (id == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _waiting =
              'Data anak dari server belum lengkap (id anak tidak ada). Minta admin sekolah memeriksa tautan akun Anda.';
        });
      }
      return;
    }
    setState(() => _loading = true);
    final failed = <String>[];
    Future<T> safe<T>(String name, Future<T> f, T fallback) async {
      try {
        return await f;
      } catch (_) {
        failed.add(name);
        return fallback;
      }
    }

    final r = await Future.wait<dynamic>([
      safe('ringkasan', ApiClient.instance.getParentChildSummary(id), _summary),
      safe('jadwal', ApiClient.instance.getParentChildSchedule(id), _schedule),
      safe('nilai', ApiClient.instance.getParentChildGrades(id), _grades),
      safe('tugas', ApiClient.instance.getParentChildTasks(id), _tasks),
      safe('izin', ApiClient.instance.getParentChildPermissions(id),
          _permissions),
      safe('pengumuman', ApiClient.instance.getParentAnnouncements(),
          _announcements),
      safe('kehadiran', ApiClient.instance.getParentChildAttendance(id),
          _attendance),
    ]);
    if (!mounted || gen != _loadGen) return;
    setState(() {
      _summary = r[0] as Map<String, dynamic>;
      _schedule = r[1] as List<dynamic>;
      _grades = r[2] as List<dynamic>;
      _tasks = r[3] as List<dynamic>;
      _permissions = r[4] as List<dynamic>;
      _announcements = r[5] as List<dynamic>;
      _attendance = r[6] as List<dynamic>;
      _failedParts = failed;
      _loading = false;
    });
  }

  void _loadSample() {
    setState(() {
      _sample = true;
      _waiting = null;
      _loading = false;
      _children = [
        {
          'id': 1,
          'name': 'Contoh Siswa',
          'class_name': 'TKJ XI',
          'nis': '1001',
          'homeroom_teacher_name': 'Contoh Wali Kelas',
          'homeroom_teacher_phone': '',
        },
        {
          'id': 2,
          'name': 'Contoh Adik',
          'class_name': 'TKJ X',
          'nis': '1002',
          'homeroom_teacher_name': 'Contoh Wali Kelas',
          'homeroom_teacher_phone': '',
        },
      ];
      _summary = {
        'attendance_today': 'hadir',
        'attendance_percent': 96.4,
        'average_grade': 82.5,
        'pending_tasks': 2,
        'pending_permissions': 1,
      };
      _schedule = [
        {
          'subject_name': 'Matematika',
          'start_time': '07:00',
          'end_time': '08:30',
          'teacher_name': 'Guru A'
        },
        {
          'subject_name': 'Bahasa Inggris',
          'start_time': '08:30',
          'end_time': '10:00',
          'teacher_name': 'Guru B'
        },
        {
          'subject_name': 'Pemrograman Dasar',
          'start_time': '10:15',
          'end_time': '11:45',
          'teacher_name': 'Guru C'
        },
      ];
      _grades = [
        {'subject_name': 'Matematika', 'final_grade': 85},
        {'subject_name': 'Bahasa Indonesia', 'final_grade': 88},
        {'subject_name': 'Pemrograman Dasar', 'final_grade': 90},
      ];
      _tasks = [
        {
          'title': 'Latihan soal bab 3',
          'subject_name': 'Matematika',
          'deadline': 'Besok',
          'status': 'belum'
        },
        {
          'title': 'Membuat program kasir sederhana',
          'subject_name': 'Pemrograman',
          'deadline': 'Jumat',
          'status': 'belum'
        },
      ];
      _permissions = [
        {'type': 'sakit', 'date': 'Hari ini', 'status': 'menunggu'},
      ];
      _attendance = [
        {'date': '2026-12-18', 'status': 'hadir'},
        {'date': '2026-12-17', 'status': 'hadir'},
        {'date': '2026-12-16', 'status': 'izin'},
      ];
      _failedParts = [];
      _announcements = [
        {
          'title': 'Pengambilan raport semester',
          'body': 'Orang tua diharap hadir sesuai jadwal kelas masing-masing.'
        },
      ];
    });
  }

  String _s(dynamic v, [String fallback = '-']) {
    final t = stripHtmlInline(v);
    return t.isEmpty ? fallback : t;
  }

  Future<void> _contactHomeroom({required bool whatsapp}) async {
    final phone = _s(
        _summary['homeroom_teacher_phone'] ?? _child['homeroom_teacher_phone'],
        '');
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Nomor wali kelas belum tersedia dari server. Hubungi lewat sekolah dulu.')));
      return;
    }
    var digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.startsWith('0')) digits = '62${digits.substring(1)}';
    digits = digits.replaceAll('+', '');
    final uri = whatsapp
        ? Uri.parse(
            'https://wa.me/$digits?text=${Uri.encodeComponent("Assalamu'alaikum, saya orang tua ${_s(_child['name'])} kelas ${_s(_child['class_name'])}.")}')
        : Uri.parse('tel:+$digits');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak bisa membuka aplikasi tujuan.')));
    }
  }

  Future<void> _requestPermission() async {
    if (_sample) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Ini pratinjau contoh, izin tidak benar-benar terkirim.')));
      return;
    }
    final reason = TextEditingController();
    var type = 'izin';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => PremiumDialog(
          icon: Icons.event_busy_rounded,
          title: 'Ajukan Izin Anak',
          subtitle: 'Izin dikirim ke wali kelas untuk disetujui.',
          primaryLabel: 'Kirim ke Wali Kelas',
          primaryIcon: Icons.send_rounded,
          onPrimary: () => Navigator.pop(ctx, true),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(spacing: 7, children: [
                for (final t in const ['izin', 'sakit'])
                  PremiumFilterChip(
                    label: t == 'izin' ? 'Izin' : 'Sakit',
                    icon: t == 'izin'
                        ? Icons.event_busy_rounded
                        : Icons.sick_rounded,
                    selected: type == t,
                    onTap: () => setLocal(() => type = t),
                  ),
              ]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reason,
              maxLines: 3,
              decoration: premiumFieldDecoration(
                label: 'Alasan',
                icon: Icons.edit_note_rounded,
                hint: 'Contoh: anak demam, istirahat di rumah',
              ),
            ),
          ]),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    if (reason.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Alasan wajib diisi.')));
      return;
    }
    try {
      await ApiClient.instance.createParentPermission(
        _child['id'] ?? _child['student_id'],
        type: type,
        date: DateFormat('yyyy-MM-dd').format(DateTime.now()),
        reason: reason.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Izin terkirim, menunggu persetujuan wali kelas.')));
      _loadChild();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal mengirim izin: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiClient.instance.currentUser ?? {};
    final name = _sample ? 'Contoh Orang Tua' : _s(user['name'], 'Orang Tua');
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _sample ? () async {} : _load,
        color: AppColors.emeraldDeep,
        child: PremiumPageBackground(
            child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _header(name),
            ResponsiveContent(
              child: Padding(
                padding: AppResponsive.pagePadding(context, top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_sample) ...[
                      _banner(
                        Icons.visibility_rounded,
                        'PRATINJAU DATA CONTOH — bukan data anak asli. Data asli tampil setelah API /parent/* aktif di server.',
                        const Color(0xFFFFF7ED),
                        const Color(0xFF9A3412),
                      ),
                      const SizedBox(height: 9),
                    ],
                    _semangat(name),
                    const SizedBox(height: 9),
                    if (_loading)
                      PremiumCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 22),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const CircularProgressIndicator(
                              color: AppColors.emeraldMain),
                          const SizedBox(height: 10),
                          Text('Memuat data anak…',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: AppSizes.fontBody,
                                  fontWeight: FontWeight.w800,
                                  color: context.premium.onSurface)),
                        ]),
                      )
                    else if (_waiting != null) ...[
                      _banner(Icons.hourglass_top_rounded, _waiting!,
                          AppColors.goldSoft, AppColors.goldDark),
                      const SizedBox(height: 10),
                      PremiumPrimaryButton(
                        label: 'Lihat Pratinjau Contoh',
                        icon: Icons.visibility_rounded,
                        onPressed: _loadSample,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _load,
                        style: OutlinedButton.styleFrom(
                            minimumSize:
                                const Size.fromHeight(AppSizes.buttonHeight),
                            padding: AppSizes.buttonPadding,
                            foregroundColor: context.premium.iconFg,
                            side: const BorderSide(color: AppColors.goldMain),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    AppSizes.buttonRadius))),
                        icon: const Icon(Icons.refresh_rounded,
                            size: AppSizes.buttonIcon),
                        label: const Text('Coba Lagi',
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ] else ...[
                      if (_failedParts.isNotEmpty) ...[
                        _banner(
                            Icons.cloud_off_rounded,
                            'Bagian ${_failedParts.join(', ')} gagal dimuat, angka kosong di bagian itu belum tentu data asli. Tarik ke bawah untuk coba lagi.',
                            const Color(0xFFFFF7E6),
                            const Color(0xFF9A3412)),
                        const SizedBox(height: 9),
                      ],
                      _childPicker(),
                      const SizedBox(height: 9),
                      _kpiRow(),
                      const SizedBox(height: 9),
                      _section('Jadwal Anak Hari Ini', Icons.schedule_rounded,
                          _schedule, (m) {
                        final mulai = _s(m['start_time'] ?? m['jam_mulai'], '');
                        final selesai =
                            _s(m['end_time'] ?? m['jam_selesai'], '');
                        final jam = [
                          if (mulai.isNotEmpty) mulai,
                          if (selesai.isNotEmpty) selesai,
                        ].join('–');
                        final guru = _s(m['teacher_name'] ?? m['guru'], '');
                        return _row(
                          _s(m['subject_name'] ?? m['nama_mapel']),
                          [
                            if (jam.isNotEmpty) jam,
                            if (guru.isNotEmpty) guru,
                          ].join(' • '),
                          icon: Icons.menu_book_rounded,
                          color: AppColors.emeraldMain,
                          badge: mulai.isEmpty ? null : mulai,
                        );
                      }),
                      _section(
                          'Nilai Terbaru',
                          Icons.grade_rounded,
                          _grades,
                          (m) => _row(
                                _s(m['subject_name'] ?? m['nama_mapel']),
                                'Nilai terbaru dari server sekolah',
                                icon: Icons.workspace_premium_rounded,
                                color: AppColors.goldDark,
                                badge: '${gradeValueOf(m) ?? '-'}',
                                badgeColor: AppColors.goldDark,
                              )),
                      _section(
                          'Tugas Anak',
                          Icons.assignment_rounded,
                          _tasks,
                          (m) => _row(
                                _s(m['title'] ?? m['judul']),
                                [
                                  _s(m['subject_name'], ''),
                                  'Tenggat ${formatDateId(m['deadline'] ?? m['due_date'])}',
                                ].where((e) => e.isNotEmpty).join(' • '),
                                icon: Icons.assignment_rounded,
                                color: const Color(0xFF0F766E),
                                badge: statusLabelId(m['status'] ?? 'belum'),
                                badgeColor: const Color(0xFF0F766E),
                              )),
                      _section(
                          'Riwayat Kehadiran Anak',
                          Icons.fact_check_rounded,
                          _attendance,
                          (m) => _row(
                                formatDateId(m['date'] ?? m['tanggal'],
                                    withTime: false),
                                'Catatan kehadiran anak di sekolah',
                                icon: Icons.fact_check_rounded,
                                color: AppColors.emeraldMain,
                                badge: statusLabelId(
                                    m['status'] ?? m['keterangan'] ?? '-'),
                              )),
                      _permissionsCard(),
                      _section(
                          'Pengumuman Sekolah',
                          Icons.campaign_rounded,
                          _announcements,
                          (m) => _row(_s(m['title'] ?? m['judul']),
                              _s(m['body'] ?? m['isi'], ''),
                              icon: Icons.campaign_rounded,
                              color: AppColors.goldDark)),
                      _proposalCard(),
                      _contactCard(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        )),
      ),
    );
  }

  Widget _header(String name) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, MediaQuery.of(context).padding.top + 14, 16, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.emeraldDark, AppColors.emeraldMain],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: ResponsiveContent(
        child: Row(children: [
          PersonAvatar(
            name: name,
            photo: PersonAvatar.photoOf(ApiClient.instance.currentUser),
            size: 52,
            fallbackIcon: Icons.family_restroom_rounded,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('ORANG TUA / WALI MURID',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.goldLight,
                          fontSize: AppSizes.fontCaption,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6)),
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: AppSizes.fontStepTitle,
                          fontWeight: FontWeight.w900,
                          height: 1.2)),
                  Text(
                    _children.isEmpty
                        ? 'Pantau belajar anak dari rumah'
                        : 'Memantau ${_children.length} anak terhubung',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: AppSizes.fontCaption),
                  ),
                ]),
          ),
        ]),
      ),
    );
  }

  Widget _semangat(String name) {
    final seed = (ApiClient.instance.currentUser?['id'] ?? name).toString();
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.emeraldDeep, AppColors.emeraldMain]),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.55)),
      ),
      child: Row(children: [
        const Icon(Icons.auto_awesome_rounded,
            color: AppColors.goldLight, size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(SemangatMotivasi.titleFor(SemangatMotivasi.orangTua),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: AppSizes.chipFont,
                        fontWeight: FontWeight.w900)),
                Text(SemangatMotivasi.quoteFor(SemangatMotivasi.orangTua, seed),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: AppSizes.fontCaption,
                        fontStyle: FontStyle.italic,
                        height: 1.25)),
              ]),
        ),
      ]),
    );
  }

  Widget _banner(IconData icon, String text, Color bg, Color fg) {
    final pal = context.premium;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            pal.dark ? pal.softGold : bg,
            pal.dark ? pal.surfaceAlt : bg.withValues(alpha: 0.65),
          ]),
          borderRadius: BorderRadius.circular(18),
          border:
              Border.all(color: AppColors.goldMain.withValues(alpha: 0.55))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PremiumSoftIcon(icon: icon, color: AppColors.goldDark, size: 34),
        const SizedBox(width: 9),
        Expanded(
            child: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(text,
              style: TextStyle(
                  fontSize: AppSizes.chipFont,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: pal.dark ? pal.onSurface : fg)),
        )),
      ]),
    );
  }

  Widget _childPicker() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const PremiumSectionTitle(
          icon: Icons.family_restroom_rounded,
          title: 'Anak Saya',
          subtitle: 'Pilih anak yang ingin dipantau'),
      const SizedBox(height: 8),
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (var i = 0; i < _children.length; i++)
          PremiumFilterChip(
            icon: Icons.school_rounded,
            // Label jujur rapi: nama/kelas kosong tidak tampil
            // '- • TKJ XII', tapi disebut belum ada di server.
            label: [
              _s(_children[i]['name'] ?? _children[i]['student_name'], '')
                      .isEmpty
                  ? 'Nama anak belum ada'
                  : _s(_children[i]['name'] ?? _children[i]['student_name']),
              _s(_children[i]['class_name'], '').isEmpty
                  ? 'kelas belum ada'
                  : _s(_children[i]['class_name']),
            ].join(' • '),
            selected: i == _childIndex,
            onTap: () {
              setState(() => _childIndex = i);
              if (!_sample) _loadChild();
            },
          ),
      ]),
    ]);
  }

  Widget _kpiRow() {
    final today = _s(_summary['attendance_today'] ?? _child['attendance_today'],
        'belum ada data');
    final items = <(IconData, String, String, Color)>[
      (
        Icons.fact_check_rounded,
        today,
        'Hadir Hari Ini',
        AppColors.emeraldMain
      ),
      (
        Icons.percent_rounded,
        '${_s(_summary['attendance_percent'], '-')}%',
        'Kehadiran',
        const Color(0xFF0F766E)
      ),
      (
        Icons.grade_rounded,
        _s(_summary['average_grade']),
        'Rata-rata Nilai',
        AppColors.goldDark
      ),
      (
        Icons.assignment_late_rounded,
        _s(_summary['pending_tasks'], '${_tasks.length}'),
        'Tugas Belum',
        const Color(0xFF7C3AED)
      ),
    ];
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(width: 7),
        Expanded(child: _kpiTile(items[i])),
      ],
    ]);
  }

  /// Ubin KPI orang tua: nilai panjang seperti 'belum ada data'
  /// tampil UTUH mengecil halus (FittedBox), tidak terpotong
  /// ellipsis seperti PremiumKpiTile di kolom sempit.
  Widget _kpiTile((IconData, String, String, Color) item) {
    final pal = context.premium;
    final color = item.$4;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          color.withValues(alpha: pal.dark ? 0.30 : 0.14),
          color.withValues(alpha: pal.dark ? 0.16 : 0.05),
          AppColors.goldMain.withValues(alpha: pal.dark ? 0.10 : 0.06),
        ], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(AppSizes.premiumCardRadius),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        PremiumSoftIcon(icon: item.$1, color: color, size: 34),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(item.$2,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: AppSizes.fontStepTitle,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  color: pal.onSurface)),
        ),
        const SizedBox(height: 2),
        Text(item.$3,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: AppSizes.fontBadge,
                height: 1.2,
                fontWeight: FontWeight.w700,
                color: pal.muted)),
      ]),
    );
  }

  Widget _card(Widget child) => PremiumCard(
        margin: const EdgeInsets.only(bottom: 9),
        child: child,
      );

  Widget _row(String title, String subtitle,
          {IconData icon = Icons.check_rounded,
          Color color = AppColors.emeraldMain,
          String? badge,
          Color? badgeColor}) =>
      PremiumListRow(
        icon: icon,
        iconColor: color,
        title: title,
        subtitle: subtitle,
        badge: badge,
        badgeColor: badgeColor ?? color,
      );

  Widget _section(String title, IconData icon, List<dynamic> items,
      Widget Function(Map<String, dynamic>) rowOf) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              PremiumSectionTitle(icon: icon, title: title),
              const SizedBox(height: 8),
              PremiumEmptyState(
                icon: icon,
                title: 'Belum ada ${title.toLowerCase()}',
                message: 'Data dari server sekolah akan tampil di sini '
                    'begitu tersedia.',
              ),
            ]),
      );
    }
    final shown = items.take(5).toList();
    return _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          PremiumSectionTitle(
              icon: icon,
              title: title,
              subtitle: '${items.length} data dari server sekolah'),
          const SizedBox(height: 4),
          for (var i = 0; i < shown.length; i++) ...[
            if (shown[i] is Map)
              rowOf(Map<String, dynamic>.from(shown[i] as Map)),
            if (i < shown.length - 1)
              Divider(
                  height: 1,
                  indent: 58,
                  color: context.premium.border.withValues(alpha: 0.6)),
          ],
          if (items.length > 5)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                    minimumSize: const Size(AppSizes.buttonHeight, AppSizes.buttonHeight),
                    foregroundColor: context.premium.iconFg),
                onPressed: () => _showAll(title, icon, items, rowOf),
                icon: const Icon(Icons.expand_more_rounded, size: 17),
                label: Text('Lihat semua (${items.length})'),
              ),
            ),
        ]));
  }

  /// Daftar penuh satu bagian (jadwal/izin/dll) dari data yang
  /// sama: lembar bawah bergulir, bukan expand yang tak terlihat.
  void _showAll(String title, IconData icon, List<dynamic> items,
      Widget Function(Map<String, dynamic>) rowOf) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.sheetRadius))),
      builder: (ctx) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            PremiumSheetHeader(
                icon: icon, title: title, subtitle: '${items.length} data'),
            const SizedBox(height: AppSizes.sectionGap),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final raw in items)
                    if (raw is Map) rowOf(Map<String, dynamic>.from(raw)),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.sectionGap),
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

  Widget _permissionsCard() {
    Widget permRow(Map<String, dynamic> m) => _row(
          '${statusLabelId(m['type'] ?? 'izin')} • ${_s(m['date'] ?? m['start_date'])}',
          'Izin anak ke wali kelas',
          icon: Icons.event_busy_rounded,
          color: AppColors.goldDark,
          badge: statusLabelId(m['status'] ?? 'menunggu'),
          badgeColor: AppColors.goldDark,
        );
    return _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            const Expanded(
              child: PremiumSectionTitle(
                  icon: Icons.event_busy_rounded,
                  title: 'Izin / Sakit Anak',
                  subtitle: 'Riwayat izin ke wali kelas'),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emeraldMain,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, AppSizes.buttonHeight),
                  padding: AppSizes.buttonPadding,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppSizes.buttonRadius))),
              onPressed: _requestPermission,
              icon: const Icon(Icons.add_rounded, size: AppSizes.buttonIcon),
              label: const Text('Ajukan',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ]),
          const SizedBox(height: 4),
          if (_permissions.isEmpty)
            const PremiumEmptyState(
              icon: Icons.event_available_rounded,
              title: 'Belum ada riwayat izin',
              message: 'Ketuk Ajukan bila anak perlu izin atau sakit.',
            )
          else ...[
            for (final raw in _permissions.take(5))
              if (raw is Map) permRow(Map<String, dynamic>.from(raw)),
            if (_permissions.length > 5)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                      minimumSize: const Size(AppSizes.buttonHeight, AppSizes.buttonHeight),
                      foregroundColor: context.premium.iconFg),
                  onPressed: () => _showAll('Izin / Sakit Anak',
                      Icons.event_busy_rounded, _permissions, permRow),
                  icon: const Icon(Icons.expand_more_rounded, size: 17),
                  label: Text('Lihat semua (${_permissions.length})'),
                ),
              ),
          ],
        ]));
  }

  /// Orang tua mengusulkan perubahan nomor WA/biodata sendiri;
  /// berlaku setelah wali kelas menyetujui (butir 1 MD). Selama
  /// endpoint belum ada, form jujur menunggu server.

  /// Riwayat usulan dari respons yang sudah dimuat (ringkasan/anak)
  /// bila server mengirimnya; kosong bila belum ada.
  List<Map<String, dynamic>> get _proposalHistory {
    final out = <Map<String, dynamic>>[];
    void addFrom(dynamic v) {
      if (v is List) {
        out.addAll(v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
      } else if (v is Map && v.isNotEmpty) {
        out.add(Map<String, dynamic>.from(v));
      }
    }

    for (final src in [_summary, _child]) {
      for (final k in const [
        'parent_contact_proposals',
        'contact_proposals',
        'proposal_history',
        'proposals',
        'parent_contact_proposal',
        'latest_proposal',
      ]) {
        addFrom(src[k]);
      }
    }
    return out;
  }

  String _proposalText(Map<String, dynamic> m) {
    final parts = <String>[
      if (_s(m['parent_phone'], '').isNotEmpty) 'WA ${_s(m['parent_phone'])}',
      if (_s(m['parent_address'] ?? m['address'], '').isNotEmpty)
        _s(m['parent_address'] ?? m['address']),
      if (_s(m['parent_name'] ?? m['father_name'] ?? m['mother_name'], '')
          .isNotEmpty)
        _s(m['parent_name'] ?? m['father_name'] ?? m['mother_name']),
    ];
    return parts.isEmpty ? 'Usulan perubahan data kontak' : parts.join(' • ');
  }

  Widget _proposalCard() {
    return _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const PremiumSectionTitle(
              icon: Icons.family_restroom_rounded,
              title: 'Data Kontak Saya',
              subtitle: 'Usulan perubahan nomor WA / biodata'),
          const SizedBox(height: 8),
          Text(
              'Nomor WhatsApp atau alamat berubah? Usulkan perubahan di sini, wali kelas yang menyetujui. Nomor Anda hanya untuk wali kelas anak Anda.',
              style: TextStyle(fontSize: AppSizes.fontCaption, color: context.premium.muted)),
          const SizedBox(height: AppSizes.sectionGap),
          const Text('Riwayat Usulan',
              style: TextStyle(fontSize: AppSizes.chipFont, fontWeight: FontWeight.w900)),
          if (_proposalHistory.isNotEmpty)
            for (final m in _proposalHistory.take(5))
              _row(
                  _proposalText(m),
                  _s(m['created_at'] ?? m['submitted_at'], '').isEmpty
                      ? 'Usulan ke wali kelas'
                      : 'Dikirim ${_s(m['created_at'] ?? m['submitted_at']).split('T').first}',
                  icon: Icons.edit_note_rounded,
                  color: const Color(0xFF0F766E),
                  badge: statusLabelId(m['status'] ?? 'menunggu'),
                  badgeColor: const Color(0xFF0F766E))
          else if (_lastProposal != null)
            _row(
                _proposalText(_lastProposal!),
                _lastProposalAt == null
                    ? 'Menunggu persetujuan wali kelas'
                    : 'Dikirim ${DateFormat('d MMM yyyy HH.mm', 'id_ID').format(_lastProposalAt!)}',
                icon: Icons.edit_note_rounded,
                color: const Color(0xFF0F766E),
                badge: 'Menunggu',
                badgeColor: AppColors.goldDark)
          else
            const PremiumEmptyState(
              icon: Icons.contact_phone_rounded,
              title: 'Belum ada riwayat usulan',
              message:
                  'Riwayat usulan belum dikirim server. Usulan yang Anda kirim dari HP ini akan tampil statusnya di sini.',
            ),
          const SizedBox(height: 9),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                final child = Map<String, dynamic>.from(_child);
                child['student_name'] =
                    _s(_child['name'] ?? _child['student_name'], 'Anak');
                child['student_id'] = _child['id'] ?? _child['student_id'];
                final sent = await Navigator.of(context)
                    .push<Map<String, dynamic>>(MaterialPageRoute(
                  builder: (_) => ParentContactFormScreen(
                    student: child,
                    className: _s(_child['class_name'], ''),
                    previewSample: _sample,
                    proposalMode: true,
                  ),
                ));
                if (sent != null && mounted) {
                  setState(() {
                    _lastProposal = sent;
                    _lastProposalAt = DateTime.now();
                  });
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(_sample
                          ? 'Pratinjau: usulan contoh terkirim'
                          : 'Usulan terkirim, menunggu persetujuan wali kelas')));
                  if (!_sample) _loadChild();
                }
              },
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                  padding: AppSizes.buttonPadding,
                  foregroundColor: context.premium.iconFg,
                  side: const BorderSide(color: AppColors.goldMain),
                  shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppSizes.buttonRadius))),
              icon: const Icon(Icons.edit_note_rounded,
                  size: AppSizes.buttonIcon),
              label: const Text('Usul Ubah Nomor WA / Biodata',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ]));
  }

  Widget _contactCard() {
    final teacher = _s(
        _summary['homeroom_teacher_name'] ?? _child['homeroom_teacher_name'],
        'Wali Kelas');
    return _card(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          PremiumSectionTitle(
              icon: Icons.support_agent_rounded,
              title: 'Hubungi Wali Kelas',
              subtitle: teacher),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _contactHomeroom(whatsapp: true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emeraldMain,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.buttonRadius)),
                    minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                    padding: AppSizes.buttonPadding),
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: const Text('WhatsApp',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _contactHomeroom(whatsapp: false),
                style: OutlinedButton.styleFrom(
                    foregroundColor: context.premium.iconFg,
                    side: const BorderSide(color: AppColors.goldMain),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.buttonRadius)),
                    minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                    padding: AppSizes.buttonPadding),
                icon: const Icon(Icons.call_rounded, size: 18),
                label: const Text('Telepon',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ]),
        ]));
  }
}
