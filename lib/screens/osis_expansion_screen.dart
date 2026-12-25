import 'package:flutter/material.dart';
import '../core/json_value.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/osis_policy.dart';
import '../core/text_clean.dart';
import '../widgets/genz_premium.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';

/// Tulis data modul perluasan OSIS (POST /osis/MODUL).
/// Koordinator menyambungkan callback ini ke metode API
/// generik; [module] memakai nama endpoint:
/// `aspirations` | `activity-proposals` | `attendance` |
/// `letters`. Bila callback belum disambungkan (null) atau
/// server menjawab 404, layar menampilkan jujur
/// "menunggu server" dan TIDAK mengaku data terkirim.
typedef OsisExpansionWriter = Future<void> Function(
    String module, Map<String, dynamic> body);

/// Aksi atas satu item (ubah status aspirasi, setujui/tolak
/// pengajuan): koordinator memetakannya ke endpoint server,
/// mis. PATCH /osis/aspirations/ID {status} atau
/// POST /osis/activity-proposals/ID/approve|reject
/// mengikuti body {'status': 'disetujui'|'ditolak'}.
typedef OsisExpansionAction = Future<void> Function(
    String module, dynamic id, Map<String, dynamic> body);

/// Baca daftar modul perluasan; bawaan
/// [ApiClient.getOsisModule]. Bisa diganti untuk tes/golden.
typedef OsisExpansionLoader = Future<List<Map<String, dynamic>>> Function(
    String module);

const _ungu = Color(0xFF7C3AED);
const _unguTua = Color(0xFF4C1D95);
const _pink = Color(0xFFBE185D);

/// OSIS diperluas (bagian C 2026-12-20): 4 tab ungu Gen Z —
/// Aspirasi, Pengajuan Kegiatan, Absensi OSIS, Surat Izin QR.
/// Hak per jabatan dari [OsisAccess] (osis_policy.dart):
/// inti luas, koordinator kegiatan/absensi seksi, bendahara
/// lihat pengajuan, anggota aspirasi+lihat, pembina lihat
/// saja, bukan OSIS tidak bisa (kecuali siswa biasa kirim
/// aspirasi). Data baca dari getOsisModule; tulis lewat
/// callback opsional [onCreate]/[onAction] yang disambungkan
/// koordinator ke API generik — belum tersambung/404 tampil
/// jujur menunggu server. QR surat HANYA dari
/// qr_payload/validation_url server; belum ada = pratinjau
/// berlabel DRAF tanpa QR palsu yang mengaku resmi.
class OsisExpansionScreen extends StatefulWidget {
  /// Pratinjau data contoh BERLABEL (screenshot/golden).
  final bool previewSample;
  final String previewOsisRole;
  final String previewAppRole;

  /// Tab awal 0 Aspirasi, 1 Pengajuan, 2 Absensi, 3 Surat QR.
  final int initialTab;

  final OsisExpansionWriter? onCreate;
  final OsisExpansionAction? onAction;
  final OsisExpansionLoader? loader;

  /// Hak jabatan eksplisit (tes/golden/koordinator); kosong =
  /// dari akun login / jabatan pratinjau.
  final OsisAccess? accessOverride;

  const OsisExpansionScreen({
    super.key,
    this.previewSample = false,
    this.previewOsisRole = '',
    this.previewAppRole = 'siswa',
    this.initialTab = 0,
    this.onCreate,
    this.onAction,
    this.loader,
    this.accessOverride,
  });

  @override
  State<OsisExpansionScreen> createState() => _OsisExpansionScreenState();
}

class _OsisExpansionScreenState extends State<OsisExpansionScreen> {
  int _tab = 0;
  bool _loading = true;

  /// Daftar per modul endpoint + galat per modul (jujur:
  /// satu modul gagal tidak menjatuhkan yang lain).
  final Map<String, List<Map<String, dynamic>>> _items = {
    'aspirations': [],
    'activity-proposals': [],
    'attendance': [],
    'letters': [],
    'members': [],
  };
  final Map<String, String> _errors = {};

  /// Tanda absensi lokal sebelum disimpan ke server:
  /// kunci id/nama pengurus -> hadir|izin|alfa.
  final Map<String, String> _marks = {};
  final _absDate = TextEditingController();
  final _absActivity = TextEditingController();
  bool _savingAttendance = false;

  bool get _preview => widget.previewSample;

  OsisAccess get _access =>
      widget.accessOverride ??
      (_preview
          ? OsisPolicy.access({
              'is_osis': true,
              if (widget.previewOsisRole.isNotEmpty)
                'osis_role': widget.previewOsisRole,
              if (widget.previewOsisRole == 'pembina') 'is_osis_pembina': true,
            }, widget.previewAppRole)
          : ApiClient.instance.osisAccess);

  /// Siswa biasa non-OSIS: hanya boleh kirim aspirasi.
  bool get _studentOnly =>
      !_access.canView &&
      OsisPolicy.canSubmitAspiration(
          ApiClient.instance.currentUser, ApiClient.instance.currentRole);

  bool get _canEnter => _preview || _access.canView || _studentOnly;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 3);
    final now = DateTime.now();
    _absDate.text = '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    if (_preview) {
      _loading = false;
      _fillSample();
    } else if (_canEnter) {
      _load();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _absDate.dispose();
    _absActivity.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetch(String module) =>
      widget.loader != null
          ? widget.loader!(module)
          : ApiClient.instance.getOsisModule(module);

  Future<void> _load() async {
    setState(() => _loading = _items.values.every((v) => v.isEmpty));
    // Siswa biasa hanya memuat aspirasinya sendiri (server
    // menyaring); modul lain tidak diminta sama sekali.
    final modules = _studentOnly
        ? const ['aspirations']
        : const [
            'aspirations',
            'activity-proposals',
            'attendance',
            'letters',
            'members',
          ];
    await Future.wait(modules.map((m) async {
      try {
        _items[m] = await _fetch(m);
        _errors.remove(m);
      } catch (e) {
        _errors[m] = _waitingText(m, e);
      }
    }));
    if (!mounted) return;
    setState(() => _loading = false);
  }

  String _moduleLabel(String module) => switch (module) {
        'aspirations' => 'Aspirasi',
        'activity-proposals' => 'Pengajuan Kegiatan',
        'attendance' => 'Absensi OSIS',
        'letters' => 'Surat Izin QR',
        'members' => 'daftar pengurus',
        _ => module,
      };

  /// Pesan jujur menunggu server: 404 = endpoint belum ada,
  /// galat lain ditampilkan apa adanya.
  String _waitingText(String module, Object e) {
    final code = e is ApiException ? e.statusCode : 0;
    if (code == 404) {
      return 'Menunggu server: modul ${_moduleLabel(module)} '
          'belum tersedia di server (404). Data asli tampil di '
          'sini setelah server membuatnya.';
    }
    final msg = e is ApiException ? e.message : '$e';
    return 'Modul ${_moduleLabel(module)} belum bisa dimuat: '
        '$msg Tarik ke bawah untuk coba lagi.';
  }

  void _fillSample() {
    _items['aspirations'] = [
      {
        'id': 1,
        'title': 'Contoh: Tambah rak sepatu di musala',
        'category': 'Fasilitas',
        'body': 'Sepatu sering berserakan saat salat berjamaah.',
        'sender_name': 'Contoh: Siswa TKJ X',
        'status': 'diproses',
        'created_at': '2026-12-19',
      },
      {
        'id': 2,
        'title': 'Contoh: Lomba kebersihan antarkelas',
        'category': 'Kegiatan',
        'body': 'Diadakan tiap akhir bulan, hadiah piala bergilir.',
        'sender_name': 'Contoh: Anggota OSIS',
        'status': 'baru',
        'created_at': '2026-12-20',
      },
    ];
    _items['activity-proposals'] = [
      {
        'id': 1,
        'title': 'Contoh: Bakti Sosial Ramadan',
        'date': '2027-03-10',
        'location': 'Balai desa sekitar sekolah',
        'budget': 1500000,
        'reason': 'Melatih kepedulian dan kerja sama pengurus.',
        'proposer_name': 'Contoh: Koordinator Keagamaan',
        'status': 'menunggu',
      },
      {
        'id': 2,
        'title': 'Contoh: Class Meeting Semester',
        'date': '2026-12-27',
        'location': 'Lapangan sekolah',
        'budget': 750000,
        'reason': 'Lomba antarkelas akhir semester.',
        'proposer_name': 'Contoh: Koordinator Olahraga',
        'status': 'disetujui',
      },
    ];
    _items['attendance'] = [
      {
        'id': 1,
        'date': '2026-12-19',
        'activity_title': 'Contoh: Rapat Pengurus OSIS',
        'present_count': 12,
        'izin_count': 1,
        'alfa_count': 1,
      },
    ];
    _items['letters'] = [
      {
        'id': 1,
        'title': 'Contoh: Izin Kegiatan Bakti Sosial',
        'activity_name': 'Bakti Sosial Ramadan',
        'date': '2027-03-10',
        'location': 'Balai desa sekitar sekolah',
        'recipient': 'Kepala Sekolah',
        'status': 'terbit',
        'qr_payload': 'CONTOH-PRATINJAU-BUKAN-SURAT-RESMI',
        'signed_by_name': 'Contoh: Nadia Prameswari',
        'signed_at': '2026-12-20 09:30:00',
      },
      {
        'id': 2,
        'title': 'Contoh: Izin Lomba di Luar Sekolah',
        'activity_name': 'Lomba Kebersihan Kabupaten',
        'date': '2027-01-15',
        'location': 'Pendopo kabupaten',
        'recipient': 'Kepala Sekolah',
        'status': 'draf',
      },
    ];
    _items['members'] = [
      {'id': 1, 'name': 'Contoh: Nadia Prameswari', 'osis_role': 'Ketua OSIS'},
      {'id': 2, 'name': 'Contoh: Rizki Ramadhan', 'osis_role': 'Wakil Ketua'},
      {'id': 3, 'name': 'Contoh: Salsa Aulia', 'osis_role': 'Sekretaris'},
      {'id': 4, 'name': 'Contoh: Dina Amelia', 'osis_role': 'Sie Kerohanian'},
      {'id': 5, 'name': 'Contoh: Bima Aditya', 'osis_role': 'Sie Olahraga'},
    ];
  }

  String _s(Map<String, dynamic> m, List<String> keys, [String fb = '']) =>
      cleanField(m, keys, fb);

  /// Status dinormalisasi ke kata Indonesia baku.
  String _statusOf(Map<String, dynamic> m) {
    final raw = _s(m, ['status', 'state', 'approval_status']).toLowerCase();
    if (raw.contains('setuju') || raw.contains('approved')) return 'disetujui';
    if (raw.contains('tolak') || raw.contains('reject')) return 'ditolak';
    if (raw.contains('proses') || raw.contains('progress')) return 'diproses';
    if (raw.contains('selesai') || raw.contains('done')) return 'selesai';
    if (raw.contains('baca') || raw.contains('read')) return 'dibaca';
    if (raw.contains('terbit') || raw.contains('issued')) return 'terbit';
    if (raw.contains('draf') || raw.contains('draft')) return 'draf';
    if (raw.contains('tunggu') || raw.contains('pending')) return 'menunggu';
    if (raw.contains('baru') || raw.contains('new')) return 'baru';
    return raw.isEmpty ? 'menunggu' : raw;
  }

  Color _statusColor(String s) {
    final dark = context.isDark;
    return switch (s) {
      'disetujui' || 'selesai' || 'terbit' =>
        dark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
      'ditolak' => dark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C),
      'diproses' || 'dibaca' => dark ? const Color(0xFFC4B5FD) : _ungu,
      'draf' => context.premium.muted,
      _ => dark ? const Color(0xFFFCD34D) : const Color(0xFFB45309),
    };
  }

  String _rupiah(dynamic v) {
    final n = v is num
        ? v.round()
        : int.tryParse('${v ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    if (n <= 0) return '';
    final digits = '$n';
    final buf = StringBuffer('Rp');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Jalur tulis bersama: pratinjau tidak menembak server,
  /// callback belum tersambung / 404 = jujur menunggu server
  /// (data TIDAK mengaku terkirim), galat lain apa adanya.
  /// Mengembalikan true hanya bila server benar menerima.
  Future<bool> _write(String module, Map<String, dynamic> body,
      {dynamic actionId, bool isAction = false}) async {
    if (_preview) {
      _snack('Pratinjau contoh: tidak dikirim ke server.');
      return false;
    }
    final cb = isAction ? widget.onAction : widget.onCreate;
    if (cb == null) {
      _snack('Menunggu server: kirim ${_moduleLabel(module)} '
          'belum tersambung. Isianmu belum terkirim.');
      return false;
    }
    try {
      if (isAction) {
        await widget.onAction!(module, actionId, body);
      } else {
        await widget.onCreate!(module, body);
      }
      return true;
    } catch (e) {
      final code = e is ApiException ? e.statusCode : 0;
      if (code == 404) {
        _snack('Menunggu server: modul ${_moduleLabel(module)} '
            'belum tersedia di server (404). Belum terkirim.');
      } else {
        _snack(e is ApiException ? e.message : 'Gagal mengirim: $e');
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_canEnter) return _locked();
    return Scaffold(
      backgroundColor:
          context.isDark ? AppColors.darkBg : const Color(0xFFF6F3FF),
      appBar: premiumAppBar(
        title: 'OSIS Lanjutan',
        colors: const [_unguTua, _ungu, _pink],
      ),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _preview ? () async {} : _load,
          color: _ungu,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context, bottom: 90),
            children: [
              if (_preview) ...[
                _banner(
                  Icons.visibility_rounded,
                  'PRATINJAU DATA CONTOH — bukan data asli server. '
                  'Jabatan contoh: ${_access.label}.',
                ),
                const SizedBox(height: 10),
              ],
              GenZEntrance(index: 0, child: _hero()),
              const SizedBox(height: 10),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.only(top: 36),
                  child: Center(child: CircularProgressIndicator(color: _ungu)),
                )
              else ...[
                if (!_studentOnly) ...[
                  _tabBar(),
                  const SizedBox(height: 12),
                ],
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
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
                    key: ValueKey(_studentOnly ? 0 : _tab),
                    child: switch (_studentOnly ? 0 : _tab) {
                      1 => _tabPengajuan(),
                      2 => _tabAbsensi(),
                      3 => _tabSurat(),
                      _ => _tabAspirasi(),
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

  Widget _locked() {
    return Scaffold(
      backgroundColor:
          context.isDark ? AppColors.darkBg : const Color(0xFFF6F3FF),
      appBar: premiumAppBar(
        title: 'OSIS Lanjutan',
        colors: const [_unguTua, _ungu, _pink],
      ),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context),
          children: [
            GenZCard(
              accent: _ungu,
              child: Column(children: [
                const Icon(Icons.lock_rounded, color: _ungu, size: 34),
                const SizedBox(height: 10),
                const Text('Khusus pengurus, pembina & siswa',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(
                  'Aspirasi, pengajuan kegiatan, absensi, dan surat '
                  'izin QR hanya untuk pengurus OSIS, guru pembina, '
                  'admin OSIS, dan siswa yang mengirim aspirasi. '
                  'Akun ini tidak termasuk, jadi data tidak '
                  'ditampilkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      color: context.premium.muted),
                ),
                const SizedBox(height: 14),
                _PurpleButton(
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

  Widget _hero() {
    final title = _studentOnly
        ? 'Aspirasi untuk OSIS'
        : 'Halo, ${_access.label.isEmpty ? 'Pengurus OSIS' : _access.label}';
    final sub = _studentOnly
        ? 'Sampaikan ide & masukanmu, pengurus OSIS yang menindaklanjuti.'
        : _access.expansionRightsSummary;
    return LivingGradient(
      colors: const [_unguTua, _ungu, _pink],
      borderRadius: BorderRadius.circular(24),
      shadowColor: const Color(0x667C3AED),
      blobColor2: const Color(0xFFF472B6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(15),
              border:
                  Border.all(color: AppColors.goldLight.withValues(alpha: 0.8)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.goldMain.withValues(alpha: 0.50),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: AppColors.goldLight, size: 24),
          ),
          const SizedBox(width: 11),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900)),
              Text(sub,
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 11, height: 1.35)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _tabBar() {
    const tabs = [
      (Icons.forum_rounded, 'Aspirasi'),
      (Icons.rocket_launch_rounded, 'Pengajuan'),
      (Icons.fact_check_rounded, 'Absensi'),
      (Icons.qr_code_2_rounded, 'Surat QR'),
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
                ? _ungu.withValues(alpha: 0.55)
                : const Color(0xFFE9E2FF)),
        boxShadow: [
          BoxShadow(
            color: _ungu.withValues(alpha: 0.10),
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
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    constraints: const BoxConstraints(minHeight: 52),
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                    decoration: BoxDecoration(
                      gradient: _tab == i
                          ? const LinearGradient(colors: [_ungu, _pink])
                          : null,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(tabs[i].$1,
                              size: 19,
                              color: _tab == i ? Colors.white : _ungu),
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

  Widget _banner(IconData icon, String text) {
    return GenZCard(
      accent: AppColors.goldMain,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: AppColors.goldDark, size: 19),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 11.5, height: 1.4, color: context.premium.muted)),
        ),
      ]),
    );
  }

  Widget _moduleError(String module) {
    final err = _errors[module];
    if (err == null || _preview) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _banner(Icons.cloud_off_rounded, err),
    );
  }

  Widget _empty(String text) {
    return GenZCard(
      accent: _ungu,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.inbox_rounded, color: _ungu, size: 20),
        const SizedBox(width: 9),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 11.5,
                  height: 1.45,
                  color: context.premium.muted)),
        ),
      ]),
    );
  }

  Widget _statusChip(String status) {
    final c = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: context.isDark ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: c.withValues(alpha: 0.45)),
      ),
      child: Text(status.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: c)),
    );
  }

  Widget _metaRow(IconData icon, String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 14, color: _ungu),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 11, height: 1.4, color: context.premium.muted)),
        ),
      ]),
    );
  }

  Widget _cardTitle(String title, String status) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Text(title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: context.premium.onSurface)),
      ),
      const SizedBox(width: 8),
      Flexible(child: _statusChip(status)),
    ]);
  }

  // ---------- Tab Aspirasi ----------
  Widget _tabAspirasi() {
    final items = _items['aspirations']!;
    final canSend = _studentOnly || _access.canSubmitAspiration;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _moduleError('aspirations'),
      if (canSend) ...[
        _PurpleButton(
          label: 'Kirim Aspirasi',
          icon: Icons.send_rounded,
          onPressed: _formAspirasi,
        ),
        const SizedBox(height: 12),
      ] else ...[
        _banner(Icons.visibility_rounded,
            'Pembina lihat saja: aspirasi ditindaklanjuti pengurus inti.'),
        const SizedBox(height: 12),
      ],
      GenZSectionTitle(
          icon: Icons.forum_rounded,
          title: _studentOnly ? 'Aspirasi Saya' : 'Aspirasi Masuk'),
      const SizedBox(height: 8),
      if (items.isEmpty)
        _empty(_errors.containsKey('aspirations')
            ? 'Daftar aspirasi belum bisa ditampilkan dari server.'
            : 'Belum ada aspirasi. Aspirasi yang terkirim tampil '
                'di sini beserta status tindak lanjutnya.')
      else
        for (var i = 0; i < items.length; i++) ...[
          GenZEntrance(index: i + 1, child: _aspirasiCard(items[i])),
          const SizedBox(height: 8),
        ],
    ]);
  }

  Widget _aspirasiCard(Map<String, dynamic> a) {
    final status = _statusOf(a);
    final sender = dedupeRepeatedName(_s(
        a, ['sender_name', 'student_name', 'name', 'pengirim', 'author_name']));
    final anon = jsonBool(a['is_anonymous']) || jsonBool(a['anonymous']);
    final date = formatDateId(
        dateOfFields(a, ['created_at', 'date', 'tanggal', 'submitted_at']),
        withTime: false);
    return GenZCard(
      accent: _ungu,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _cardTitle(aspirationTitleOf(a), status),
        if (materialParagraphs(a['body'] ?? a['isi'] ??
                a['description'] ?? a['content'] ?? a['message'])
            .isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
                materialParagraphs(a['body'] ?? a['isi'] ??
                        a['description'] ?? a['content'] ?? a['message'])
                    .join('\n\n'),
                style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: context.premium.muted)),
          ),
        _metaRow(Icons.category_rounded,
            'Kategori: ${categoryLabelId(_s(a, ['category', 'kategori']))}'),
        _metaRow(Icons.person_rounded, anon ? 'Pengirim anonim' : sender),
        _metaRow(Icons.calendar_month_rounded, date),
        if (_s(a, ['response', 'tanggapan', 'reply', 'admin_note']).isNotEmpty)
          _metaRow(
              Icons.reply_rounded,
              'Tanggapan OSIS: ${_s(a, [
                    'response',
                    'tanggapan',
                    'reply',
                    'admin_note'
                  ])}'),
        if (_access.canManageAspirations) ...[
          const SizedBox(height: 10),
          const Text('Ubah status tindak lanjut:',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final s in const ['dibaca', 'diproses', 'selesai', 'ditolak'])
              if (s != status)
                _MiniAction(
                  label: s[0].toUpperCase() + s.substring(1),
                  icon: s == 'selesai'
                      ? Icons.check_circle_rounded
                      : s == 'ditolak'
                          ? Icons.cancel_rounded
                          : Icons.autorenew_rounded,
                  color: _statusColor(s),
                  onTap: () async {
                    final ok = await _write('aspirations', {'status': s},
                        actionId: a['id'], isAction: true);
                    if (ok) {
                      _snack('Status aspirasi menjadi $s.');
                      await _load();
                    }
                  },
                ),
          ]),
        ],
      ]),
    );
  }

  // ---------- Tab Pengajuan Kegiatan ----------
  Widget _tabPengajuan() {
    final items = _items['activity-proposals']!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _moduleError('activity-proposals'),
      if (_access.canSubmitProposal) ...[
        _PurpleButton(
          label: 'Ajukan Kegiatan',
          icon: Icons.rocket_launch_rounded,
          onPressed: _formPengajuan,
        ),
        const SizedBox(height: 12),
      ] else ...[
        _banner(
            Icons.visibility_rounded,
            _access.jabatan == OsisJabatan.bendahara
                ? 'Bendahara melihat pengajuan & anggarannya; '
                    'persetujuan oleh Ketua/Wakil/Sekretaris/Admin.'
                : 'Lihat saja: pengajuan dibuat pengurus inti & '
                    'koordinator, disetujui Ketua/Wakil/Sekretaris/Admin.'),
        const SizedBox(height: 12),
      ],
      const GenZSectionTitle(
          icon: Icons.rocket_launch_rounded, title: 'Pengajuan Kegiatan'),
      const SizedBox(height: 8),
      if (items.isEmpty)
        _empty(_errors.containsKey('activity-proposals')
            ? 'Daftar pengajuan belum bisa ditampilkan dari server.'
            : 'Belum ada pengajuan kegiatan. Pengajuan tampil di '
                'sini dengan status menunggu/disetujui/ditolak.')
      else
        for (var i = 0; i < items.length; i++) ...[
          GenZEntrance(index: i + 1, child: _pengajuanCard(items[i])),
          const SizedBox(height: 8),
        ],
    ]);
  }

  Widget _pengajuanCard(Map<String, dynamic> p) {
    final status = _statusOf(p);
    final date = formatDateId(
        dateOfFields(p, ['date', 'tanggal', 'activity_date', 'start_date']),
        withTime: false);
    final budget = _rupiah(p['budget'] ?? p['anggaran'] ?? p['budget_amount']);
    return GenZCard(
      accent: _pink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _cardTitle(
            _s(p, ['title', 'judul', 'name', 'activity_name'],
                'Pengajuan tanpa judul'),
            status),
        _metaRow(Icons.calendar_month_rounded, date),
        _metaRow(Icons.place_rounded,
            _s(p, ['location', 'tempat', 'venue', 'place'])),
        _metaRow(
            Icons.payments_rounded, budget.isEmpty ? '' : 'Anggaran $budget'),
        _metaRow(
            Icons.person_rounded,
            dedupeRepeatedName(_s(p, [
              'proposer_name',
              'pengaju',
              'submitted_by_name',
              'creator_name',
              'name',
              'student_name'
            ]))),
        if (_s(p, ['reason', 'alasan', 'description', 'keterangan']).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
                materialParagraphs(p['reason'] ?? p['alasan'] ??
                        p['description'] ?? p['keterangan'])
                    .join('\n\n'),
                style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: context.premium.muted)),
          ),
        if (_s(p, ['approver_name', 'approved_by_name', 'reviewer_name'])
            .isNotEmpty)
          _metaRow(
              Icons.verified_rounded,
              'Diputuskan oleh ${dedupeRepeatedName(_s(p, [
                    'approver_name',
                    'approved_by_name',
                    'reviewer_name'
                  ]))}'),
        if (_access.canApproveProposals && status == 'menunggu') ...[
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: _MiniAction(
                label: 'Setujui',
                icon: Icons.check_circle_rounded,
                color: const Color(0xFF047857),
                filled: true,
                onTap: () => _decideProposal(p, 'disetujui'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MiniAction(
                label: 'Tolak',
                icon: Icons.cancel_rounded,
                color: const Color(0xFFB91C1C),
                onTap: () => _decideProposal(p, 'ditolak'),
              ),
            ),
          ]),
        ],
      ]),
    );
  }

  Future<void> _decideProposal(Map<String, dynamic> p, String status) async {
    final ok = await _write('activity-proposals', {'status': status},
        actionId: p['id'], isAction: true);
    if (ok) {
      _snack('Pengajuan $status.');
      await _load();
    }
  }

  // ---------- Tab Absensi OSIS ----------
  String _memberKey(Map<String, dynamic> m) =>
      '${m['id'] ?? m['member_id'] ?? m['user_id'] ?? _s(m, ['name', 'nama'])}';

  Widget _tabAbsensi() {
    final members = _items['members']!;
    final records = _items['attendance']!;
    final canManage = _access.canManageAttendance;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _moduleError('attendance'),
      _moduleError('members'),
      const GenZSectionTitle(
          icon: Icons.fact_check_rounded, title: 'Absensi Pengurus'),
      const SizedBox(height: 8),
      if (!canManage)
        _banner(Icons.visibility_rounded,
            'Lihat saja: absensi ditandai pengurus inti & koordinator seksi.')
      else
        GenZCard(
          accent: _ungu,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Tandai kehadiran kegiatan',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            TextField(
              controller: _absActivity,
              textInputAction: TextInputAction.next,
              decoration: _purpleField(dark: context.isDark, 
                label: 'Nama kegiatan',
                icon: Icons.celebration_rounded,
                hint: 'mis. Rapat Pengurus OSIS',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _absDate,
              readOnly: true,
              onTap: () => _pickDate(_absDate),
              decoration: _purpleField(dark: context.isDark, 
                label: 'Tanggal (ketuk untuk memilih)',
                icon: Icons.calendar_month_rounded,
                suffixIcon:
                    const Icon(Icons.edit_calendar_rounded, color: _ungu),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tanda di bawah belum terkirim sampai tombol Simpan '
              'berhasil diterima server.',
              style: TextStyle(
                  fontSize: 10.5, height: 1.4, color: context.premium.muted),
            ),
          ]),
        ),
      const SizedBox(height: 12),
      if (members.isEmpty)
        _empty(_errors.containsKey('members')
            ? 'Daftar pengurus belum bisa dimuat, absensi belum '
                'bisa ditandai.'
            : 'Daftar pengurus dari server masih kosong, absensi '
                'belum bisa ditandai.')
      else
        for (var i = 0; i < members.length; i++) ...[
          GenZEntrance(index: i + 1, child: _memberRow(members[i], canManage)),
          const SizedBox(height: 8),
        ],
      if (canManage && members.isNotEmpty) ...[
        const SizedBox(height: 4),
        _PurpleButton(
          label: 'Simpan Absensi',
          icon: Icons.save_rounded,
          loading: _savingAttendance,
          onPressed: _savingAttendance ? null : _saveAttendance,
        ),
        const SizedBox(height: 16),
      ],
      const GenZSectionTitle(
          icon: Icons.history_rounded, title: 'Riwayat Absensi'),
      const SizedBox(height: 8),
      if (records.isEmpty)
        _empty(_errors.containsKey('attendance')
            ? 'Riwayat absensi belum bisa ditampilkan dari server.'
            : 'Belum ada riwayat absensi dari server.')
      else
        for (var i = 0; i < records.length; i++) ...[
          GenZEntrance(index: i + 1, child: _attendanceCard(records[i])),
          const SizedBox(height: 8),
        ],
    ]);
  }

  Widget _memberRow(Map<String, dynamic> m, bool canManage) {
    final key = _memberKey(m);
    final mark = _marks[key] ?? '';
    // Status tersimpan dari server bila anggota membawa status.
    final saved = _s(m, ['attendance_status', 'status']).toLowerCase();
    return GenZCard(
      accent: _ungu,
      padding: const EdgeInsets.all(10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: _ungu.withValues(alpha: 0.14),
            child: Text(
              _initials(_s(m, ['name', 'nama', 'student_name'], '?')),
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w900, color: _ungu),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(dedupeRepeatedName(_s(m, ['name', 'nama', 'student_name'], 'Pengurus')),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w900)),
              Text(
                  _s(m, ['osis_role', 'position', 'jabatan', 'role'],
                      'Pengurus OSIS'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10.5, color: context.premium.muted)),
            ]),
          ),
          if (!canManage && saved.isNotEmpty) _statusChip(saved),
        ]),
        if (canManage) ...[
          const SizedBox(height: 9),
          Row(children: [
            for (final (value, label, icon, color) in const [
              ('hadir', 'Hadir', Icons.check_circle_rounded, Color(0xFF047857)),
              ('izin', 'Izin', Icons.schedule_rounded, Color(0xFFB45309)),
              ('alfa', 'Alfa', Icons.cancel_rounded, Color(0xFFB91C1C)),
            ]) ...[
              Expanded(
                child: _MarkButton(
                  label: label,
                  icon: icon,
                  color: color,
                  selected: mark == value,
                  onTap: () => setState(() => _marks[key] = value),
                ),
              ),
              if (value != 'alfa') const SizedBox(width: 6),
            ],
          ]),
        ],
      ]),
    );
  }

  String _initials(String name) {
    final parts = name.replaceAll('Contoh:', '').trim().split(' ')
      ..removeWhere((w) => w.isEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((w) => w[0].toUpperCase()).join();
  }

  Widget _attendanceCard(Map<String, dynamic> r) {
    final date = formatDateId(
        dateOfFields(r, ['date', 'tanggal', 'activity_date', 'created_at']),
        withTime: false);
    int count(List<String> keys) {
      for (final k in keys) {
        final v = r[k];
        if (v is num) return v.round();
        final parsed = int.tryParse('${v ?? ''}');
        if (parsed != null) return parsed;
      }
      // Hitung dari records bersarang bila server mengirimnya.
      final nested = r['records'] ?? r['details'] ?? r['items'];
      if (nested is List) {
        return nested.where((e) {
          if (e is! Map) return false;
          final s = '${e['status'] ?? ''}'.toLowerCase();
          return keys.any((k) => s.contains(k.split('_').first));
        }).length;
      }
      return -1;
    }

    final hadir = count(['present_count', 'hadir_count', 'hadir']);
    final izin = count(['izin_count', 'permission_count', 'izin']);
    final alfa = count(['alfa_count', 'absent_count', 'alfa', 'alpha']);
    final summary = [
      if (hadir >= 0) 'Hadir $hadir',
      if (izin >= 0) 'Izin $izin',
      if (alfa >= 0) 'Alfa $alfa',
    ].join(' • ');
    return GenZCard(
      accent: _ungu,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            _s(r, ['activity_title', 'title', 'kegiatan', 'name'],
                'Absensi OSIS'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
        _metaRow(Icons.calendar_month_rounded, date),
        _metaRow(Icons.groups_rounded, summary),
      ]),
    );
  }

  Future<void> _saveAttendance() async {
    final members = _items['members']!;
    final unmarked =
        members.where((m) => !_marks.containsKey(_memberKey(m))).length;
    if (_absActivity.text.trim().isEmpty) {
      _snack('Isi nama kegiatan dulu.');
      return;
    }
    if (unmarked > 0) {
      _snack('Masih ada $unmarked pengurus belum ditandai '
          'hadir/izin/alfa.');
      return;
    }
    setState(() => _savingAttendance = true);
    final ok = await _write('attendance', {
      'date': _absDate.text.trim(),
      'activity_title': _absActivity.text.trim(),
      'title': _absActivity.text.trim(),
      'records': [
        for (final m in members)
          {
            'member_id': m['id'] ?? m['member_id'] ?? m['user_id'],
            'name': _s(m, ['name', 'nama', 'student_name']),
            'status': _marks[_memberKey(m)],
          },
      ],
    });
    if (!mounted) return;
    setState(() => _savingAttendance = false);
    if (ok) {
      _snack('Absensi tersimpan di server.');
      setState(() => _marks.clear());
      await _load();
    }
  }

  // ---------- Tab Surat Izin QR ----------
  Widget _tabSurat() {
    final items = _items['letters']!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _moduleError('letters'),
      if (_access.canCreateLetters) ...[
        _PurpleButton(
          label: 'Buat Surat Izin Kegiatan',
          icon: Icons.mark_email_read_rounded,
          onPressed: _formSurat,
        ),
        const SizedBox(height: 12),
      ] else ...[
        _banner(
            Icons.visibility_rounded,
            'Lihat saja: surat izin dibuat Ketua/Wakil/Sekretaris/Admin. '
            'QR resmi hanya terbit dari server.'),
        const SizedBox(height: 12),
      ],
      const GenZSectionTitle(
          icon: Icons.qr_code_2_rounded, title: 'Surat Izin Kegiatan'),
      const SizedBox(height: 8),
      if (items.isEmpty)
        _empty(_errors.containsKey('letters')
            ? 'Daftar surat belum bisa ditampilkan dari server.'
            : 'Belum ada surat izin dari server. Surat terbit '
                'tampil di sini beserta QR validasi resminya.')
      else
        for (var i = 0; i < items.length; i++) ...[
          GenZEntrance(index: i + 1, child: _suratCard(items[i])),
          const SizedBox(height: 8),
        ],
    ]);
  }

  Widget _suratCard(Map<String, dynamic> l) {
    final status = _statusOf(l);
    // QR resmi HANYA dari server: validation_url didahulukan,
    // lalu qr_payload. Tidak ada keduanya = DRAF, tanpa QR
    // palsu yang mengaku resmi.
    final qrData = _s(l, ['validation_url', 'qr_payload', 'qr_data', 'qr']);
    // QR = tanda tangan elektronik Ketua OSIS: hanya tampil
    // bila server menerbitkannya SESUDAH persetujuan ketua
    // (status terbit/disetujui). QR berstatus menunggu/draf/
    // ditolak tidak ditampilkan dan tidak mengaku resmi.
    final signed = qrData.isNotEmpty &&
        (status == 'terbit' || status == 'disetujui');
    final signerName = dedupeRepeatedName(_s(l, [
      'signed_by_name',
      'chair_name',
      'ketua_name',
      'ketua_osis_name',
      'approved_by_name',
      'approver_name',
      'signer_name',
    ]));
    final signedAt = formatDateId(dateOfFields(l, [
      'signed_at',
      'approved_at',
      'chair_approved_at',
      'issued_at',
    ]));
    final date = formatDateId(
        dateOfFields(l, ['date', 'tanggal', 'activity_date', 'issued_at']),
        withTime: false);
    return GenZCard(
      accent: _pink,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _cardTitle(
            _s(l, ['title', 'perihal', 'subject', 'name'],
                'Surat izin kegiatan'),
            signed ? status : (status == 'ditolak' ? status : 'draf')),
        _metaRow(Icons.celebration_rounded,
            _s(l, ['activity_name', 'kegiatan', 'activity'])),
        _metaRow(Icons.calendar_month_rounded, date),
        _metaRow(Icons.place_rounded, _s(l, ['location', 'tempat', 'venue'])),
        _metaRow(Icons.mail_rounded,
            _s(l, ['recipient', 'tujuan', 'kepada', 'addressed_to'])),
        _metaRow(Icons.badge_rounded,
            _s(l, ['letter_number', 'nomor_surat', 'number', 'code'])),
        const SizedBox(height: 12),
        Center(
          child: signed
              ? Column(children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _ungu.withValues(alpha: 0.35)),
                    ),
                    child: QrImageView(
                      data: qrData,
                      size: 148,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square, color: _unguTua),
                      dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: _unguTua),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.verified_rounded, size: 15, color: _ungu),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Ditandatangani secara elektronik '
                        'oleh Ketua OSIS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: _ungu),
                      ),
                    ),
                  ]),
                  if (signerName.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(signerName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: _unguTua)),
                  ],
                  if (signedAt.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('Disetujui $signedAt',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 10.5,
                            color: context.premium.muted)),
                  ],
                  const SizedBox(height: 5),
                  Text(
                    'Pindai QR untuk memeriksa keabsahan surat. '
                    'Tidak perlu tanda tangan manual.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 10.5,
                        height: 1.35,
                        color: context.premium.muted),
                  ),
                ])
              : Container(
                  constraints: const BoxConstraints(minHeight: 148),
                  width: 220,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _ungu.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: _ungu.withValues(alpha: 0.40), width: 1.4),
                  ),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.qr_code_2_rounded, size: 40, color: _ungu),
                        SizedBox(height: 8),
                        Text('DRAF — BELUM RESMI',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: _pink)),
                        SizedBox(height: 4),
                        Text(
                          'Belum ditandatangani. QR resmi tampil '
                          'sesudah Ketua OSIS menyetujui dan server '
                          'menerbitkannya.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 10.5,
                              height: 1.4,
                              color: context.premium.muted),
                        ),
                      ]),
                ),
        ),
        if (!signed && status != 'ditolak' && _access.canCreateLetters) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final id = l['id'] ?? l['letter_id'];
                if (id == null) {
                  _snack('Surat ini belum punya nomor dari server.');
                  return;
                }
                final ok = await _write(
                    'letters',
                    {'status': 'disetujui', 'action': 'approve'},
                    actionId: id,
                    isAction: true);
                if (ok) {
                  _snack('Surat disetujui. QR resmi tampil sesudah '
                      'server menerbitkannya.');
                  _load();
                }
              },
              icon: const Icon(Icons.verified_rounded, size: 18),
              label: const Text('Setujui & Terbitkan QR',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _ungu,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  // ---------- Form premium ungu (sheet) ----------
  Future<void> _pickDate(TextEditingController c) async {
    final initial = parseServerDate(c.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      locale: const Locale('id', 'ID'),
      helpText: 'Pilih tanggal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx)
              .colorScheme
              .copyWith(primary: _ungu, onPrimary: Colors.white),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked != null) {
      c.text = '${picked.year.toString().padLeft(4, '0')}-'
          '${picked.month.toString().padLeft(2, '0')}-'
          '${picked.day.toString().padLeft(2, '0')}';
    }
  }

  /// Sheet form ungu bersama: header gradasi hidup, isian
  /// premium ungu, tombol gradasi ungu-pink + batal.
  /// [onSubmit] mengembalikan true bila server menerima
  /// (sheet ditutup); false = sheet tetap terbuka agar isian
  /// tidak hilang (mis. menunggu server).
  Future<void> _showForm({
    required IconData icon,
    required String title,
    required String subtitle,
    required String submitLabel,
    required List<Widget> fields,
    required Future<bool> Function() onSubmit,
  }) async {
    var busy = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.premium.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 14,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
            ),
            child: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                            color: const Color(0xFFE9E2FF),
                            borderRadius: BorderRadius.circular(99)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    LivingGradient(
                      colors: const [_unguTua, _ungu, _pink],
                      borderRadius: BorderRadius.circular(20),
                      shadowColor: const Color(0x667C3AED),
                      blobColor2: const Color(0xFFF472B6),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: AppColors.goldLight
                                      .withValues(alpha: 0.8)),
                            ),
                            child: Icon(icon,
                                color: AppColors.goldLight, size: 22),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w900)),
                                  Text(subtitle,
                                      style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                          height: 1.35)),
                                ]),
                          ),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...fields,
                    const SizedBox(height: 16),
                    Row(children: [
                      PremiumCancelButton(
                        onPressed: busy ? null : () => Navigator.pop(ctx),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _PurpleButton(
                          label: submitLabel,
                          icon: Icons.send_rounded,
                          loading: busy,
                          onPressed: busy
                              ? null
                              : () async {
                                  setSheet(() => busy = true);
                                  final ok = await onSubmit();
                                  if (!ctx.mounted) return;
                                  setSheet(() => busy = false);
                                  if (ok) Navigator.pop(ctx);
                                },
                        ),
                      ),
                    ]),
                  ]),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _formAspirasi() async {
    final title = TextEditingController();
    final body = TextEditingController();
    var category = 'Umum';
    var anonymous = false;
    await _showForm(
      icon: Icons.forum_rounded,
      title: 'Kirim Aspirasi',
      subtitle: 'Ide & masukanmu untuk OSIS sekolah.',
      submitLabel: 'Kirim Aspirasi',
      fields: [
        TextField(
          controller: title,
          textInputAction: TextInputAction.next,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Judul aspirasi',
            icon: Icons.title_rounded,
            hint: 'mis. Tambah rak sepatu di musala',
          ),
        ),
        const SizedBox(height: 10),
        StatefulBuilder(
          builder: (ctx, setLocal) => Column(children: [
            DropdownButtonFormField<String>(
              value: category,
              isExpanded: true,
              decoration:
                  _purpleField(dark: context.isDark, label: 'Kategori', icon: Icons.category_rounded),
              items: const [
                'Umum',
                'Kegiatan',
                'Fasilitas',
                'Kedisiplinan',
                'Kebersihan',
                'Lainnya',
              ]
                  .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(c,
                          maxLines: 1, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) => setLocal(() => category = v ?? 'Umum'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Kirim sebagai anonim',
                  style:
                      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
              subtitle: const Text('Nama pengirim tidak ditampilkan.',
                  style: TextStyle(fontSize: 11)),
              value: anonymous,
              activeColor: _ungu,
              onChanged: (v) => setLocal(() => anonymous = v),
            ),
          ]),
        ),
        TextField(
          controller: body,
          minLines: 3,
          maxLines: 5,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Isi aspirasi',
            icon: Icons.edit_note_rounded,
            hint: 'Jelaskan idemu dengan singkat & jelas',
          ),
        ),
      ],
      onSubmit: () async {
        if (title.text.trim().isEmpty || body.text.trim().isEmpty) {
          _snack('Judul dan isi aspirasi wajib diisi.');
          return false;
        }
        final ok = await _write('aspirations', {
          'title': title.text.trim(),
          'category': category,
          'body': body.text.trim(),
          'is_anonymous': anonymous,
        });
        if (ok) {
          _snack('Aspirasi terkirim. Terima kasih!');
          await _load();
        }
        return ok;
      },
    );
  }

  Future<void> _formPengajuan() async {
    final title = TextEditingController();
    final date = TextEditingController();
    final location = TextEditingController();
    final budget = TextEditingController();
    final reason = TextEditingController();
    await _showForm(
      icon: Icons.rocket_launch_rounded,
      title: 'Ajukan Kegiatan',
      subtitle: 'Disetujui Ketua/Wakil/Sekretaris/Admin.',
      submitLabel: 'Kirim Pengajuan',
      fields: [
        TextField(
          controller: title,
          textInputAction: TextInputAction.next,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Judul kegiatan',
            icon: Icons.celebration_rounded,
            hint: 'mis. Bakti Sosial Ramadan',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: date,
          readOnly: true,
          onTap: () => _pickDate(date),
          decoration: _purpleField(dark: context.isDark, 
            label: 'Tanggal kegiatan (ketuk untuk memilih)',
            icon: Icons.calendar_month_rounded,
            suffixIcon: const Icon(Icons.edit_calendar_rounded, color: _ungu),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: location,
          textInputAction: TextInputAction.next,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Tempat',
            icon: Icons.place_rounded,
            hint: 'mis. Aula sekolah',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: budget,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Anggaran (Rp, angka saja)',
            icon: Icons.payments_rounded,
            hint: 'mis. 1500000',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: reason,
          minLines: 3,
          maxLines: 5,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Alasan & gambaran kegiatan',
            icon: Icons.edit_note_rounded,
            hint: 'Kenapa kegiatan ini perlu diadakan?',
          ),
        ),
      ],
      onSubmit: () async {
        if (title.text.trim().isEmpty || reason.text.trim().isEmpty) {
          _snack('Judul dan alasan kegiatan wajib diisi.');
          return false;
        }
        final amount =
            int.tryParse(budget.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
        final ok = await _write('activity-proposals', {
          'title': title.text.trim(),
          if (date.text.trim().isNotEmpty) 'date': date.text.trim(),
          'location': location.text.trim(),
          'budget': amount,
          'reason': reason.text.trim(),
        });
        if (ok) {
          _snack('Pengajuan terkirim, menunggu persetujuan.');
          await _load();
        }
        return ok;
      },
    );
  }

  Future<void> _formSurat() async {
    final title = TextEditingController();
    final activity = TextEditingController();
    final date = TextEditingController();
    final location = TextEditingController();
    final recipient = TextEditingController(text: 'Kepala Sekolah');
    final note = TextEditingController();
    await _showForm(
      icon: Icons.mark_email_read_rounded,
      title: 'Buat Surat Izin Kegiatan',
      subtitle: 'QR resmi diterbitkan server, bukan dibuat aplikasi.',
      submitLabel: 'Buat Surat',
      fields: [
        TextField(
          controller: title,
          textInputAction: TextInputAction.next,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Perihal surat',
            icon: Icons.title_rounded,
            hint: 'mis. Izin Kegiatan Bakti Sosial',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: activity,
          textInputAction: TextInputAction.next,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Nama kegiatan',
            icon: Icons.celebration_rounded,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: date,
          readOnly: true,
          onTap: () => _pickDate(date),
          decoration: _purpleField(dark: context.isDark, 
            label: 'Tanggal kegiatan (ketuk untuk memilih)',
            icon: Icons.calendar_month_rounded,
            suffixIcon: const Icon(Icons.edit_calendar_rounded, color: _ungu),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: location,
          textInputAction: TextInputAction.next,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Tempat',
            icon: Icons.place_rounded,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: recipient,
          textInputAction: TextInputAction.next,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Tujuan surat',
            icon: Icons.mail_rounded,
            hint: 'mis. Kepala Sekolah',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: note,
          minLines: 2,
          maxLines: 4,
          decoration: _purpleField(dark: context.isDark, 
            label: 'Catatan (boleh kosong)',
            icon: Icons.edit_note_rounded,
          ),
        ),
      ],
      onSubmit: () async {
        if (title.text.trim().isEmpty || activity.text.trim().isEmpty) {
          _snack('Perihal dan nama kegiatan wajib diisi.');
          return false;
        }
        final ok = await _write('letters', {
          'title': title.text.trim(),
          'activity_name': activity.text.trim(),
          if (date.text.trim().isNotEmpty) 'date': date.text.trim(),
          'location': location.text.trim(),
          'recipient': recipient.text.trim(),
          'note': note.text.trim(),
        });
        if (ok) {
          _snack('Surat dibuat; QR resmi tampil dari server.');
          await _load();
        }
        return ok;
      },
    );
  }
}

/// Dekorasi isian premium ungu OSIS (senada premium_form,
/// warna khas OSIS ungu Gen Z): ikon ungu, label jelas,
/// tepi ungu saat fokus, sudut lembut.
InputDecoration _purpleField({
  required String label,
  required IconData icon,
  String? hint,
  Widget? suffixIcon,
  bool dark = false,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon:
        Icon(icon, size: 19, color: dark ? const Color(0xFFC4B5FD) : _ungu),
    suffixIcon: suffixIcon,
    isDense: true,
    filled: true,
    fillColor: dark ? const Color(0xFF241640) : const Color(0xFFFAF7FF),
    border: border(dark ? const Color(0xFF4C2E85) : const Color(0xFFE9E2FF)),
    enabledBorder:
        border(dark ? const Color(0xFF4C2E85) : const Color(0xFFE9E2FF)),
    focusedBorder: border(dark ? const Color(0xFFC4B5FD) : _ungu, 1.5),
    labelStyle: TextStyle(
        color: dark ? AppColors.darkMuted : AppColors.textSecondary),
    floatingLabelStyle: TextStyle(
        color: dark ? const Color(0xFFC4B5FD) : _ungu,
        fontWeight: FontWeight.w800),
  );
}

/// Tombol utama gradasi ungu-pink OSIS: label utuh 1 baris,
/// target sentuh >= 52dp, ditekan mengecil spring.
class _PurpleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;
  const _PurpleButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return PressableScale(
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [_ungu, _pink],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.goldLight, width: 1),
            boxShadow: [
              BoxShadow(
                color: _ungu.withValues(alpha: 0.32),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (loading)
                        const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                      else
                        Icon(icon, size: 19, color: Colors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol aksi kecil (status aspirasi, setujui/tolak):
/// target sentuh >= 48dp, label 1 baris ellipsis.
class _MiniAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool filled;
  final VoidCallback onTap;
  const _MiniAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      child: Material(
        color: filled ? color : color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.55)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 17, color: filled ? Colors.white : color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: filled ? Colors.white : color)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Tombol tanda absensi Hadir/Izin/Alfa: terpilih terisi
/// warna, target sentuh >= 48dp.
class _MarkButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _MarkButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      child: Material(
        color: selected ? color : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: color.withValues(alpha: selected ? 1 : 0.45),
                  width: selected ? 1.6 : 1),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 16, color: selected ? Colors.white : color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color: selected ? Colors.white : color)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
