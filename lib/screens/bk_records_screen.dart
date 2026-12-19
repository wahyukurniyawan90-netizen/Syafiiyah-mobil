import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/phone_number.dart';
import '../core/text_clean.dart';
import '../widgets/genz_premium.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';
import 'api_features_screen.dart' show fmtDateId;

/// Rekam Siswa Bermasalah / BK — sesuai form kertas Sandi
/// (2026-12-19): A Identitas, B Permasalahan, C Faktor
/// Penyebab, D Tindakan, E Hasil Tindak Lanjut, F Rencana
/// Layanan, G Evaluasi, H Tanda Tangan guru BK/wali kelas/
/// orang tua. Dokumentasi & penanganan secara bijaksana.
///
/// SENSITIF: hanya guru BK, wali kelas, kepala sekolah,
/// admin (BkPolicy + server wajib 403 peran lain). Siswa dan
/// orang tua tidak melihat catatan ini. API: API_REQUEST.md
/// butir 23. Selama server belum siap: jujur menunggu server,
/// data TIDAK disimpan sebagai draf di HP (sensitif).

/// Tema BK selaras aplikasi + HIDUP modern (perintah Sandi
/// 2026-12-19: form BK temanya beda, lalu headernya kaku tidak
/// ada animasi tidak modern): header LivingGradient hijau-emas
/// resmi — gradasi bergerak, blob/ring/shimmer/sparkle, ikon
/// melayang, badge berdenyut, isi masuk bertahap. Kartu putih
/// bingkai emas, chip hijau terpilih bertepi emas. Dilarang
/// kembali ke header gradasi diam / AppBar polos.
class _BkHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String? badge;
  final List<Widget> chips;
  const _BkHeader(
      {required this.title,
      required this.subtitle,
      required this.icon,
      this.badge,
      this.chips = const []});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return LivingGradient(
      colors: const [
        AppColors.emeraldDark,
        AppColors.emeraldDeep,
        AppColors.emeraldMain,
        Color(0xFF0F766E),
      ],
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      shadowColor: const Color(0x40064E3B),
      goldBottomLine: true,
      builder: (context, wave) => Padding(
        padding: EdgeInsets.fromLTRB(14, top + 10, 14, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (Navigator.canPop(context))
              GenZEntrance(
                index: 0,
                child: PressableScale(
                  child: Material(
                    color: Colors.white.withValues(alpha: 0.14),
                    shape: const CircleBorder(
                        side: BorderSide(color: AppColors.goldLight)),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.pop(context),
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(Icons.arrow_back_rounded,
                            color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(width: 10),
            GenZEntrance(
              index: 1,
              child: Transform.translate(
                offset: Offset(0, wave * 2.5),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [
                      AppColors.emeraldMain,
                      AppColors.emeraldLight,
                    ]),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.goldLight, width: 1.3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.goldMain.withValues(alpha: 0.50),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: AppColors.goldLight, size: 24),
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: GenZEntrance(
                index: 2,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              height: 1.2)),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 11,
                              height: 1.35)),
                    ]),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              GenZEntrance(
                index: 3,
                child: Transform.scale(
                  scale: 1 + 0.035 * wave,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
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
                    child: Text(badge!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: AppColors.emeraldDark,
                            fontSize: 9,
                            fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
            ],
          ]),
          if (chips.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 7, runSpacing: 7, children: [
              for (var i = 0; i < chips.length; i++)
                GenZEntrance(index: 4 + i, child: chips[i]),
            ]),
          ],
        ]),
      ),
    );
  }
}

class _BkCard extends StatelessWidget {
  final Widget child;
  const _BkCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dark
              ? const [Color(0xFF0E2A20), Color(0xFF0A2018)]
              : const [Colors.white, Color(0xFFFFFBEB)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
            color: dark
                ? AppColors.goldDark.withValues(alpha: 0.7)
                : AppColors.goldLight),
        boxShadow: [
          BoxShadow(
            color: AppColors.emeraldDeep.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Dekorasi isian BK: putih, tepi emas halus, fokus emas —
/// senada kolom cari Notifikasi.
InputDecoration _bkFieldDecoration(BuildContext context,
    {required String label, required IconData icon, String? hint}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final base = premiumFieldDecoration(label: label, icon: icon, hint: hint);
  return base.copyWith(
    fillColor: dark ? const Color(0xFF0A2018) : Colors.white,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide:
          BorderSide(color: dark ? AppColors.goldDark : AppColors.goldLight),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.goldMain, width: 1.6),
    ),
  );
}

class BkRecordsScreen extends StatefulWidget {
  final bool previewSample;
  const BkRecordsScreen({super.key, this.previewSample = false});

  @override
  State<BkRecordsScreen> createState() => _BkRecordsScreenState();
}

const bkProblemTypes = [
  'Disiplin',
  'Akademik',
  'Perilaku',
  'Bullying',
  'Kesehatan',
  'Masalah Sosial',
  'Lainnya',
];
const bkFactors = [
  'Keluarga',
  'Teman Sebaya',
  'Lingkungan Sekolah',
  'Akademik',
  'Ekonomi',
  'Psikologis',
  'Lainnya',
];
const bkActions = [
  'Teguran Lisan',
  'Konseling Individu',
  'Konseling Kelompok',
  'Pemanggilan Orang Tua',
  'Home Visit',
  'Mediasi',
  'Rujukan ke Ahli',
  'Lainnya',
];
const bkEvaluations = [
  'Sangat Baik',
  'Baik',
  'Cukup',
  'Belum Ada Perubahan',
];
const bkStatuses = ['Baru', 'Ditangani', 'Tindak Lanjut', 'Selesai'];

List<Map<String, dynamic>> bkSampleRecords() => [
      {
        'id': 'contoh-1',
        'student_name': 'Contoh: Ahmad Fauzi',
        'class_name': 'TKJ XI',
        'gender': 'Laki-laki',
        'incident_date': '2026-12-18',
        'problem_types': ['Disiplin'],
        'description': 'Contoh: terlambat masuk kelas tiga kali '
            'dalam seminggu.',
        'status': 'Ditangani',
        'evaluation': 'Baik',
      },
      {
        'id': 'contoh-2',
        'student_name': 'Contoh: Siti Rahma',
        'class_name': 'TKJ X',
        'gender': 'Perempuan',
        'incident_date': '2026-12-17',
        'problem_types': ['Akademik', 'Masalah Sosial'],
        'description': 'Contoh: nilai menurun dan mulai menarik '
            'diri dari teman sekelas.',
        'status': 'Tindak Lanjut',
        'evaluation': 'Cukup',
      },
    ];

class _BkRecordsScreenState extends State<BkRecordsScreen> {
  bool _loading = true;
  bool _preview = false;
  String? _waiting;
  String? _loadError;
  List<Map<String, dynamic>> _records = [];
  String _query = '';
  String _status = 'Semua';

  bool get _allowed => _preview || ApiClient.instance.canAccessBk;

  @override
  void initState() {
    super.initState();
    _preview = widget.previewSample;
    if (_preview) {
      _loading = false;
      _records = bkSampleRecords();
    } else if (_allowed) {
      _load();
    } else {
      _loading = false;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _waiting = null;
      _loadError = null;
      _preview = false;
    });
    try {
      final items = await ApiClient.instance.getBkRecords();
      if (!mounted) return;
      setState(() {
        _records = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      // Bedakan menunggu server (404/405/portal HTML 200) vs
      // error lain: pesan asli server + coba lagi.
      final waiting = e is ApiException &&
          (e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 200);
      setState(() {
        _loading = false;
        if (waiting) {
          _waiting = 'Server BK belum siap (API_REQUEST.md butir 23). '
              'Catatan asli tampil di sini setelah Antigravity '
              'membuat endpoint-nya. Data sensitif tidak disimpan '
              'di HP.';
        } else {
          _loadError = e is ApiException ? e.message : '$e';
        }
      });
    }
  }

  String _s(Map<String, dynamic> m, List<String> keys, [String fb = '']) {
    for (final k in keys) {
      final v = stripHtmlInline(m[k]);
      if (v.isNotEmpty) return v;
    }
    return fb;
  }

  List<String> _types(Map<String, dynamic> m) {
    final raw = m['problem_types'] ?? m['problem_type'];
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    final s = stripHtmlInline(raw);
    return s.isEmpty ? [] : [s];
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    return _records.where((r) {
      final st = _s(r, ['status'], 'Baru');
      if (_status != 'Semua' && st != _status) return false;
      if (q.isEmpty) return true;
      final hay = [
        r['student_name'],
        r['class_name'],
        r['description'],
        _types(r).join(' '),
      ].map((e) => (e ?? '').toString().toLowerCase()).join(' ');
      return hay.contains(q);
    }).toList();
  }

  int _count(String status) =>
      _records.where((r) => _s(r, ['status'], 'Baru') == status).length;

  Future<void> _openForm() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => BkRecordFormScreen(previewSample: _preview)),
    );
    if (saved == true && !_preview) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!_allowed) {
      return Scaffold(
        backgroundColor: AppColors.surfaceBg,
        body: Column(children: [
          const _BkHeader(
            title: 'Rekam Siswa Bermasalah',
            subtitle: 'BK • Dokumentasi & penanganan secara bijaksana',
            icon: Icons.favorite_rounded,
            badge: 'RAHASIA',
          ),
          Expanded(
              child: ResponsiveContent(
            child: Padding(
              padding: AppResponsive.pagePadding(context),
              child: _BkCard(
                child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lock_rounded,
                          color: AppColors.goldDark, size: 30),
                      SizedBox(height: 8),
                      Text('Khusus Guru BK, Wali Kelas, Kepala Sekolah & Admin',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w900)),
                      SizedBox(height: 6),
                      Text(
                          'Catatan BK bersifat rahasia demi kebaikan siswa. '
                          'Akun Anda tidak berhak membuka halaman ini.',
                          style: TextStyle(
                              fontSize: 11.5,
                              height: 1.45,
                              color: AppColors.textSecondary)),
                    ]),
              ),
            ),
          )),
        ]),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      floatingActionButton: PressableScale(
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.goldMain, AppColors.goldLight]),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: AppColors.emeraldDeep, width: 1),
            boxShadow: [
              BoxShadow(
                  color: AppColors.goldMain.withValues(alpha: 0.45),
                  blurRadius: 16,
                  offset: const Offset(0, 7)),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(99),
            child: InkWell(
              borderRadius: BorderRadius.circular(99),
              onTap: _openForm,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.note_add_rounded,
                      size: 19, color: AppColors.emeraldDark),
                  SizedBox(width: 8),
                  Text('Catat Siswa',
                      style: TextStyle(
                          color: AppColors.emeraldDark,
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5)),
                ]),
              ),
            ),
          ),
        ),
      ),
      body: Column(children: [
        _BkHeader(
          title: 'Rekam Siswa Bermasalah',
          subtitle: _preview
              ? 'BK • Dampingi dengan bijaksana, rahasia dan terarah'
              : 'BK • Anda masuk sebagai '
                  '${ApiClient.instance.bkRoleLabel}',
          icon: Icons.favorite_rounded,
          badge: _preview
              ? 'PRATINJAU'
              : _waiting != null
                  ? 'MENUNGGU SERVER'
                  : _loadError != null
                      ? 'GAGAL DIMUAT'
                      : 'RAHASIA',
          // Chip hitungan 0 disembunyikan saat gagal muat:
          // 0 di sini bukan data asli.
          chips: (_waiting != null || _loadError != null)
              ? const []
              : [
                  GenZGlassChip(
                      icon: Icons.folder_shared_rounded,
                      label: '${_records.length} catatan'),
                  GenZGlassChip(
                      icon: Icons.handshake_rounded,
                      label: '${_count('Ditangani')} ditangani'),
                  GenZGlassChip(
                      icon: Icons.track_changes_rounded,
                      label: '${_count('Tindak Lanjut')} tindak lanjut'),
                ],
        ),
        Expanded(
            child: ResponsiveContent(
          child: RefreshIndicator(
            onRefresh: _preview ? () async {} : _load,
            color: AppColors.emeraldDeep,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppResponsive.pagePadding(context, bottom: 96),
              children: [
                if (_preview)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [AppColors.goldSoft, Color(0xFFFFF1F2)]),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.goldMain),
                    ),
                    child: const Row(children: [
                      Icon(Icons.visibility_rounded,
                          color: AppColors.goldDark, size: 20),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'PRATINJAU DATA CONTOH — bukan data asli. '
                          'Nama siswa di sini contoh.',
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.goldDark,
                              height: 1.4),
                        ),
                      ),
                    ]),
                  ),
                if (_waiting != null && !_preview)
                  _BkCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(children: [
                            Icon(Icons.cloud_off_rounded,
                                color: AppColors.goldDark, size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text('Menunggu server BK',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900)),
                            ),
                          ]),
                          const SizedBox(height: 6),
                          Text(_waiting!,
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  height: 1.45,
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: 10),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            PremiumPrimaryButton(
                                label: 'Coba Lagi',
                                icon: Icons.refresh_rounded,
                                onPressed: _load),
                            PremiumPrimaryButton(
                              label: 'Lihat Pratinjau Contoh',
                              icon: Icons.visibility_rounded,
                              onPressed: () => setState(() {
                                _preview = true;
                                _records = bkSampleRecords();
                              }),
                            ),
                          ]),
                        ]),
                  ),
                if (_loadError != null && !_preview)
                  _BkCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(children: [
                            Icon(Icons.cloud_off_rounded,
                                color: Color(0xFFB91C1C), size: 20),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text('Catatan BK gagal dimuat',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900)),
                            ),
                          ]),
                          const SizedBox(height: 6),
                          Text(_loadError!,
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  height: 1.45,
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: 10),
                          PremiumPrimaryButton(
                              label: 'Coba Lagi',
                              icon: Icons.refresh_rounded,
                              onPressed: _load),
                        ]),
                  ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.only(top: 36),
                    child: Center(
                        child: CircularProgressIndicator(
                            color: AppColors.emeraldDeep)),
                  )
                else if (_waiting == null && _loadError == null) ...[
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: _bkFieldDecoration(
                      context,
                      label: 'Cari siswa',
                      icon: Icons.search_rounded,
                      hint: 'nama, kelas, jenis masalah',
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final st in ['Semua', ...bkStatuses])
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(
                            label:
                                Text(st, style: const TextStyle(fontSize: 11)),
                            selected: _status == st,
                            selectedColor: AppColors.emeraldDeep,
                            backgroundColor: Colors.white,
                            side: BorderSide(
                                color: _status == st
                                    ? AppColors.goldMain
                                    : AppColors.borderLight),
                            labelStyle: TextStyle(
                                color: _status == st
                                    ? Colors.white
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w800),
                            onSelected: (_) => setState(() => _status = st),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  if (_filtered.isEmpty)
                    _BkCard(
                      child: Text(
                          _records.isEmpty
                              ? 'Belum ada catatan BK. Ketuk Catat Siswa '
                                  'untuk membuat rekam pertama.'
                              : 'Tidak ada catatan yang cocok.',
                          style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.45,
                              color: AppColors.textSecondary)),
                    )
                  else
                    for (var i = 0; i < _filtered.length; i++) ...[
                      GenZEntrance(
                          index: i + 1, child: _recordCard(_filtered[i])),
                      const SizedBox(height: 8),
                    ],
                ],
              ],
            ),
          ),
        )),
      ]),
    );
  }

  Color _statusColor(String st) => switch (st) {
        'Selesai' => AppColors.emeraldLight,
        'Ditangani' => AppColors.emeraldMain,
        'Tindak Lanjut' => AppColors.goldDark,
        _ => AppColors.goldMain,
      };

  Widget _recordCard(Map<String, dynamic> r) {
    final name = _s(r, ['student_name', 'name'], 'Siswa');
    final status = _s(r, ['status'], 'Baru');
    final date = fmtDateId(r['incident_date'] ?? r['created_at']);
    return PressableScale(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            final changed = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      BkRecordDetailScreen(record: r, previewSample: _preview)),
            );
            if (changed == true && !_preview && mounted) _load();
          },
          child: _BkCard(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [
                      AppColors.emeraldDeep,
                      AppColors.emeraldLight,
                    ]),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.goldLight, width: 1.2),
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: AppColors.goldLight, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w900)),
                        Text(
                            [
                              _s(r, ['class_name']),
                              if (date != '-') date,
                            ].where((e) => e.isNotEmpty).join(' • '),
                            style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary)),
                      ]),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusColor(status),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.goldLight),
                  ),
                  child: Text(status,
                      style: TextStyle(
                          color: status == 'Baru'
                              ? AppColors.emeraldDark
                              : Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900)),
                ),
              ]),
              if (_types(r).isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 5, children: [
                  for (final t in _types(r))
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: AppColors.goldLight),
                      ),
                      child: Text(t,
                          style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.emeraldDeep)),
                    ),
                ]),
              ],
              if (_s(r, ['description']).isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(_s(r, ['description']),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: AppColors.textSecondary)),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Form A–H persis form kertas, premium hijau-emas.
class BkRecordFormScreen extends StatefulWidget {
  final bool previewSample;

  /// Catatan yang diubah (mode Ubah dari detail); null = baru.
  final Map<String, dynamic>? existing;
  const BkRecordFormScreen(
      {super.key, this.previewSample = false, this.existing});

  @override
  State<BkRecordFormScreen> createState() => _BkRecordFormScreenState();
}

class _BkRecordFormScreenState extends State<BkRecordFormScreen> {
  final _name = TextEditingController();
  final _className = TextEditingController();
  final _birth = TextEditingController();
  final _parentName = TextEditingController();
  final _parentPhone = TextEditingController();
  final _address = TextEditingController();
  final _time = TextEditingController();
  final _place = TextEditingController();
  final _reporter = TextEditingController();
  final _description = TextEditingController();
  final _factorOther = TextEditingController();
  final _actionOther = TextEditingController();
  final _actionNote = TextEditingController();
  final _followUpResult = TextEditingController();
  final _nextService = TextEditingController();
  final _evalNote = TextEditingController();
  final _bkName = TextEditingController();
  final _homeroomName = TextEditingController();
  final _parentSignName = TextEditingController();

  // Gender WAJIB dipilih eksplisit, tidak ada bawaan diam-diam.
  String _gender = '';
  dynamic _studentId;
  List<Map<String, dynamic>> _studentOptions = [];
  bool _studentsLoading = false;
  bool _studentsFailed = false;
  DateTime _incidentDate = DateTime.now();
  DateTime _signDate = DateTime.now();
  final Set<String> _types = {};
  final Set<String> _factors = {};
  final Set<String> _actions = {};
  String _evaluation = '';
  String _status = 'Baru';
  bool _signBk = false;
  bool _signHomeroom = false;
  bool _signParent = false;
  bool _saving = false;
  String? _error;

  String _v(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = stripHtmlInline(m[k]);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _studentId = ex['student_id'];
      _name.text = _v(ex, ['student_name', 'name']);
      _className.text = _v(ex, ['class_name', 'nama_kelas']);
      final g = _v(ex, ['gender', 'jenis_kelamin']).toLowerCase();
      _gender = g.startsWith('p') || g == 'female'
          ? 'Perempuan'
          : g.startsWith('l') || g == 'male'
              ? 'Laki-laki'
              : '';
      _birth.text = _v(ex, ['birth_place_date', 'tempat_tanggal_lahir']);
      _parentName.text = _v(ex, ['parent_name', 'guardian_name']);
      _parentPhone.text =
          PhoneNumber.format(_v(ex, ['parent_phone', 'guardian_phone']));
      _address.text = _v(ex, ['address', 'parent_address']);
      _time.text = _v(ex, ['incident_time']);
      _place.text = _v(ex, ['incident_place', 'place']);
      _reporter.text = _v(ex, ['reporter_name', 'reporter']);
      _description.text = _v(ex, ['description']);
      _factorOther.text = _v(ex, ['causal_factor_other', 'factor_other']);
      _actionOther.text = _v(ex, ['action_other']);
      _actionNote.text = _v(ex, ['action_note']);
      _followUpResult.text = _v(ex, ['follow_up_result']);
      _nextService.text = _v(ex, ['next_service_plan', 'next_service']);
      _evalNote.text = _v(ex, ['evaluation_note']);
      _evaluation = _v(ex, ['evaluation']);
      _status = _v(ex, ['status']).isEmpty ? 'Baru' : _v(ex, ['status']);
      Set<String> setOf(dynamic raw) => raw is List
          ? raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet()
          : {if (stripHtmlInline(raw).isNotEmpty) stripHtmlInline(raw)};
      _types.addAll(setOf(ex['problem_types'] ?? ex['problem_type']));
      _factors.addAll(setOf(ex['causal_factors'] ?? ex['factors']));
      _actions.addAll(setOf(ex['actions_taken'] ?? ex['actions']));
      final sig = ex['signatures'] is Map
          ? Map<String, dynamic>.from(ex['signatures'] as Map)
          : ex;
      _bkName.text = _v(sig, ['bk_teacher_name', 'bk_name']);
      _homeroomName.text = _v(sig, ['homeroom_teacher_name', 'homeroom_name']);
      _parentSignName.text = _v(sig, ['parent_name', 'parent_sign_name']);
      bool signed(List<String> keys) => keys
          .any((k) => sig[k] == true || sig[k] == 1 || '${sig[k]}' == 'true');
      _signBk = signed(['bk_signed', 'bk_teacher_signed']);
      _signHomeroom = signed(['homeroom_signed', 'homeroom_teacher_signed']);
      _signParent = signed(['parent_signed']);
      _incidentDate =
          DateTime.tryParse('${ex['incident_date'] ?? ''}') ?? _incidentDate;
      _signDate = DateTime.tryParse('${sig['signed_date'] ?? ''}') ?? _signDate;
    } else if (widget.previewSample) {
      _name.text = 'Contoh: Ahmad Fauzi';
      _className.text = 'TKJ XI';
      _gender = 'Laki-laki';
      _parentName.text = 'Contoh: Bapak Fauzi';
      _place.text = 'Gerbang sekolah';
      _reporter.text = 'Guru piket';
      _description.text =
          'Contoh: terlambat masuk kelas tiga kali dalam seminggu.';
      _types.add('Disiplin');
      _factors.add('Keluarga');
      _actions.addAll(['Teguran Lisan', 'Konseling Individu']);
      _evaluation = 'Baik';
      _status = 'Ditangani';
    }
    if (!widget.previewSample) _loadStudents();
  }

  /// Pemilih siswa dari server bila tersedia; gagal = isi manual
  /// tetap jalan (jujur, bukan form mati).
  Future<void> _loadStudents() async {
    setState(() => _studentsLoading = true);
    try {
      final rows = await ApiClient.instance.getBkStudents();
      if (!mounted) return;
      setState(() {
        _studentOptions = rows;
        _studentsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _studentsLoading = false;
        _studentsFailed = true;
      });
    }
  }

  void _pickStudent(dynamic id) {
    final match =
        _studentOptions.where((x) => '${x['student_id'] ?? x['id']}' == '$id');
    if (match.isEmpty) return;
    final st = match.first;
    setState(() {
      _studentId = st['student_id'] ?? st['id'];
      _name.text = _v(st, ['student_name', 'name']);
      _className.text = _v(st, ['class_name', 'nama_kelas', 'kelas']);
      final g = _v(st, ['gender', 'jenis_kelamin']).toLowerCase();
      if (g.startsWith('p')) _gender = 'Perempuan';
      if (g.startsWith('l')) _gender = 'Laki-laki';
      final phone = _v(st, ['parent_phone', 'guardian_phone']);
      if (phone.isNotEmpty) _parentPhone.text = PhoneNumber.format(phone);
      final parent = _v(st, ['parent_name', 'father_name', 'mother_name']);
      if (parent.isNotEmpty) _parentName.text = parent;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _className,
      _birth,
      _parentName,
      _parentPhone,
      _address,
      _time,
      _place,
      _reporter,
      _description,
      _factorOther,
      _actionOther,
      _actionNote,
      _followUpResult,
      _nextService,
      _evalNote,
      _bkName,
      _homeroomName,
      _parentSignName,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate(bool incident) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: incident ? _incidentDate : _signDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (incident) {
        _incidentDate = picked;
      } else {
        _signDate = picked;
      }
    });
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty ||
        _className.text.trim().isEmpty ||
        _gender.isEmpty ||
        _description.text.trim().isEmpty ||
        _types.isEmpty) {
      setState(() => _error =
          'Wajib diisi: nama siswa, kelas, jenis kelamin (pilih eksplisit), '
              'jenis permasalahan, dan uraian permasalahan.');
      return;
    }
    final phoneError = PhoneNumber.validate(_parentPhone.text);
    if (phoneError != null) {
      setState(() => _error = 'Nomor HP orang tua: $phoneError');
      return;
    }
    if (widget.previewSample) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pratinjau contoh — tidak disimpan.')));
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final body = <String, dynamic>{
        if (_studentId != null) 'student_id': _studentId,
        'student_name': _name.text.trim(),
        'class_name': _className.text.trim(),
        'gender': _gender,
        'birth_place_date': _birth.text.trim(),
        'parent_name': _parentName.text.trim(),
        'parent_phone': PhoneNumber.normalize(_parentPhone.text) ?? '',
        'address': _address.text.trim(),
        'incident_date': _ymd(_incidentDate),
        'incident_time': _time.text.trim(),
        'incident_place': _place.text.trim(),
        'reporter_name': _reporter.text.trim(),
        'problem_types': _types.toList(),
        'description': _description.text.trim(),
        'causal_factors': _factors.toList(),
        'causal_factor_other': _factorOther.text.trim(),
        'actions_taken': _actions.toList(),
        'action_other': _actionOther.text.trim(),
        'action_note': _actionNote.text.trim(),
        'follow_up_result': _followUpResult.text.trim(),
        'next_service_plan': _nextService.text.trim(),
        'evaluation': _evaluation,
        'evaluation_note': _evalNote.text.trim(),
        'status': _status,
        'signatures': {
          'bk_teacher_name': _bkName.text.trim(),
          'bk_signed': _signBk,
          'homeroom_teacher_name': _homeroomName.text.trim(),
          'homeroom_signed': _signHomeroom,
          'parent_name': _parentSignName.text.trim(),
          'parent_signed': _signParent,
          'signed_date': _ymd(_signDate),
        },
      };
      final existingId = widget.existing?['id'];
      if (existingId != null) {
        await ApiClient.instance.updateBkRecord(existingId, body);
      } else {
        await ApiClient.instance.createBkRecord(body);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(existingId != null
              ? 'Perubahan catatan BK tersimpan di server.'
              : 'Catatan BK tersimpan di server.')));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final waiting = e is ApiException &&
          (e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 200);
      setState(() {
        _saving = false;
        _error = waiting
            ? 'Belum tersimpan: server BK belum siap '
                '(API_REQUEST.md butir 23). Data sensitif ini tidak '
                'disimpan di HP. Coba lagi setelah server dibuat.'
            : 'Belum tersimpan: ${e is ApiException ? e.message : e}';
      });
    }
  }

  Widget _section(
      String letter, String title, IconData icon, List<Widget> children) {
    return _BkCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [
                AppColors.emeraldDeep,
                AppColors.emeraldLight,
              ]),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.goldLight, width: 1.2),
            ),
            alignment: Alignment.center,
            child: Text(letter,
                style: const TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 9),
          Icon(icon, size: 18, color: AppColors.goldDark),
          const SizedBox(width: 6),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Container(
                width: 44,
                height: 3,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    AppColors.goldMain,
                    AppColors.goldLight,
                  ]),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 11),
        ...children,
      ]),
    );
  }

  Widget _field(TextEditingController c, String label, IconData icon,
      {int lines = 1, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: TextField(
        controller: c,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 2,
        decoration:
            _bkFieldDecoration(context, label: label, icon: icon, hint: hint),
      ),
    );
  }

  Widget _chips(List<String> options, Set<String> selected) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Wrap(spacing: 7, runSpacing: 7, children: [
        for (final o in options)
          FilterChip(
            label: Text(o, style: const TextStyle(fontSize: 11)),
            selected: selected.contains(o),
            selectedColor: AppColors.emeraldDeep,
            backgroundColor: Colors.white,
            side: BorderSide(
                color: selected.contains(o)
                    ? AppColors.goldMain
                    : AppColors.borderLight),
            checkmarkColor: AppColors.goldLight,
            labelStyle: TextStyle(
                color:
                    selected.contains(o) ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w800),
            onSelected: (v) =>
                setState(() => v ? selected.add(o) : selected.remove(o)),
          ),
      ]),
    );
  }

  Widget _singleChips(
      List<String> options, String value, ValueChanged<String> onPick) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Wrap(spacing: 7, runSpacing: 7, children: [
        for (final o in options)
          ChoiceChip(
            label: Text(o, style: const TextStyle(fontSize: 11)),
            selected: value == o,
            selectedColor: AppColors.emeraldDeep,
            backgroundColor: Colors.white,
            side: BorderSide(
                color: value == o ? AppColors.goldMain : AppColors.borderLight),
            labelStyle: TextStyle(
                color: value == o ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w800),
            onSelected: (_) => setState(() => onPick(o)),
          ),
      ]),
    );
  }

  Widget _dateRow(String label, DateTime date, bool incident) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _pickDate(incident),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.goldLight),
              ),
              child: Row(children: [
                const Icon(Icons.date_range_rounded,
                    size: 19, color: AppColors.goldDark),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('$label: ${fmtDateId(_ymd(date))}',
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800))),
                const Icon(Icons.edit_calendar_rounded, size: 17),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _signRow(String label, TextEditingController name, bool signed,
      ValueChanged<bool> onSigned) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _field(name, 'Nama $label', Icons.draw_rounded),
        FilterChip(
          label: Text(
              signed
                  ? '$label sudah tanda tangan'
                  : '$label belum tanda tangan',
              style: const TextStyle(fontSize: 11)),
          selected: signed,
          selectedColor: AppColors.emeraldDeep,
          backgroundColor: Colors.white,
          side: BorderSide(
              color: signed ? AppColors.goldMain : AppColors.borderLight),
          checkmarkColor: AppColors.goldLight,
          labelStyle: TextStyle(
              color: signed ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w800),
          onSelected: (v) => setState(() => onSigned(v)),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: Column(children: [
        _BkHeader(
          title: widget.existing != null
              ? 'Ubah Rekam Siswa Bermasalah'
              : 'Form Rekam Siswa Bermasalah',
          subtitle: 'Dokumentasi & penanganan secara bijaksana • '
              'isi A sampai H, catatan rahasia',
          icon: Icons.assignment_rounded,
          badge: widget.previewSample ? 'PRATINJAU' : 'A–H • RAHASIA',
        ),
        Expanded(
            child: ResponsiveContent(
          child: ListView(
            padding: AppResponsive.pagePadding(context, bottom: 40),
            children: [
              _section('A', 'Identitas Siswa', Icons.badge_rounded, [
                if (_studentsLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 9),
                    child: Row(children: [
                      SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 8),
                      Text('Memuat daftar siswa…',
                          style: TextStyle(fontSize: 11.5)),
                    ]),
                  )
                else if (_studentOptions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: DropdownButtonFormField<dynamic>(
                      value: _studentOptions
                          .where((x) =>
                              '${x['student_id'] ?? x['id']}' == '$_studentId')
                          .map((x) => x['student_id'] ?? x['id'])
                          .firstOrNull,
                      isExpanded: true,
                      decoration: _bkFieldDecoration(context,
                          label: 'Pilih siswa dari daftar',
                          icon: Icons.person_search_rounded,
                          hint: 'Nama & kelas terisi otomatis'),
                      items: [
                        for (final st in _studentOptions)
                          DropdownMenuItem<dynamic>(
                            value: st['student_id'] ?? st['id'],
                            child: Text(
                              '${_v(st, ['student_name', 'name'])}'
                              '${_v(st, [
                                    'class_name',
                                    'nama_kelas'
                                  ]).isEmpty ? '' : ' • ${_v(st, [
                                      'class_name',
                                      'nama_kelas'
                                    ])}'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _pickStudent,
                    ),
                  )
                else if (_studentsFailed)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 9),
                    child: Text(
                        'Daftar siswa belum bisa dimuat; isi nama & kelas manual di bawah.',
                        style: TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ),
                _field(_name, 'Nama siswa *', Icons.person_rounded),
                _field(_className, 'Kelas *', Icons.class_rounded),
                const Text('Jenis kelamin * (pilih salah satu)',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                _singleChips(
                    ['Laki-laki', 'Perempuan'], _gender, (v) => _gender = v),
                _field(_birth, 'Tempat, tanggal lahir', Icons.cake_rounded),
                _field(_parentName, 'Nama orang tua/wali',
                    Icons.family_restroom_rounded),
                _field(_parentPhone, 'Nomor HP orang tua', Icons.phone_rounded,
                    hint: '0812-3456-7890'),
                _field(_address, 'Alamat', Icons.home_rounded, lines: 2),
              ]),
              const SizedBox(height: 10),
              _section('B', 'Data Permasalahan', Icons.report_rounded, [
                _dateRow('Tanggal kejadian', _incidentDate, true),
                _field(_time, 'Waktu kejadian', Icons.schedule_rounded,
                    hint: 'mis. 07.15 WIB'),
                _field(_place, 'Tempat', Icons.place_rounded),
                _field(_reporter, 'Pelapor', Icons.record_voice_over_rounded),
                const Text('Jenis permasalahan * (boleh lebih dari satu)',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                _chips(bkProblemTypes, _types),
                _field(_description, 'Uraian permasalahan *',
                    Icons.edit_note_rounded,
                    lines: 3),
              ]),
              const SizedBox(height: 10),
              _section('C', 'Faktor Penyebab', Icons.psychology_rounded, [
                _chips(bkFactors, _factors),
                _field(_factorOther, 'Faktor lainnya', Icons.add_rounded),
              ]),
              const SizedBox(height: 10),
              _section('D', 'Tindakan yang Telah Dilakukan',
                  Icons.handshake_rounded, [
                _chips(bkActions, _actions),
                _field(_actionOther, 'Tindakan lainnya', Icons.add_rounded),
                _field(_actionNote, 'Keterangan tindakan', Icons.notes_rounded,
                    lines: 2),
              ]),
              const SizedBox(height: 10),
              _section(
                  'E', 'Hasil Tindak Lanjut', Icons.track_changes_rounded, [
                _field(_followUpResult, 'Hasil tindak lanjut',
                    Icons.fact_check_rounded,
                    lines: 3),
              ]),
              const SizedBox(height: 10),
              _section(
                  'F', 'Rencana Layanan Berikutnya', Icons.next_plan_rounded, [
                _field(_nextService, 'Rencana layanan berikutnya',
                    Icons.calendar_month_rounded,
                    lines: 3),
              ]),
              const SizedBox(height: 10),
              _section(
                  'G', 'Evaluasi Perkembangan', Icons.trending_up_rounded, [
                _singleChips(
                    bkEvaluations, _evaluation, (v) => _evaluation = v),
                _field(_evalNote, 'Catatan evaluasi', Icons.notes_rounded,
                    lines: 2),
                const Text('Status penanganan',
                    style:
                        TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                _singleChips(bkStatuses, _status, (v) => _status = v),
              ]),
              const SizedBox(height: 10),
              _section('H', 'Tanda Tangan', Icons.draw_rounded, [
                _signRow('Guru BK', _bkName, _signBk, (v) => _signBk = v),
                _signRow('Wali Kelas', _homeroomName, _signHomeroom,
                    (v) => _signHomeroom = v),
                _signRow('Orang Tua/Wali', _parentSignName, _signParent,
                    (v) => _signParent = v),
                _dateRow('Tanggal tanda tangan', _signDate, false),
                const Text(
                    'Tanda tangan basah tetap di form kertas bila '
                    'diperlukan; di aplikasi tercatat nama, status, '
                    'tanggal, dan audit siapa mencatat (server).',
                    style: TextStyle(
                        fontSize: 10.5,
                        height: 1.4,
                        color: AppColors.textSecondary)),
              ]),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!,
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB91C1C),
                        height: 1.4)),
              ],
              const SizedBox(height: 14),
              PremiumPrimaryButton(
                label: widget.previewSample
                    ? 'Simpan (Pratinjau Contoh)'
                    : widget.existing != null
                        ? 'Simpan Perubahan BK'
                        : 'Simpan Catatan BK',
                icon: Icons.save_rounded,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        )),
      ]),
    );
  }
}

class BkRecordDetailScreen extends StatefulWidget {
  final Map<String, dynamic> record;
  final bool previewSample;
  const BkRecordDetailScreen(
      {super.key, required this.record, this.previewSample = false});

  @override
  State<BkRecordDetailScreen> createState() => _BkRecordDetailScreenState();
}

class _BkRecordDetailScreenState extends State<BkRecordDetailScreen> {
  late Map<String, dynamic> record;

  @override
  void initState() {
    super.initState();
    record = widget.record;
  }

  String _s(List<String> keys, [String fb = '-']) {
    for (final k in keys) {
      final v = stripHtmlInline(record[k]);
      if (v.isNotEmpty) return v;
    }
    return fb;
  }

  String _list(List<String> keys) {
    for (final key in keys) {
      final raw = record[key];
      if (raw is List && raw.isNotEmpty) {
        return raw.map((e) => stripHtmlInline(e)).join(', ');
      }
      final v = stripHtmlInline(raw);
      if (v.isNotEmpty) return v;
    }
    return '-';
  }

  Map<String, dynamic> get _sig => record['signatures'] is Map
      ? Map<String, dynamic>.from(record['signatures'] as Map)
      : record;

  String _sigText(
      String label, List<String> nameKeys, List<String> signedKeys) {
    var name = '-';
    for (final k in nameKeys) {
      final v = stripHtmlInline(_sig[k]);
      if (v.isNotEmpty) {
        name = v;
        break;
      }
    }
    final signed = signedKeys
        .any((k) => _sig[k] == true || _sig[k] == 1 || '${_sig[k]}' == 'true');
    return '$name — ${signed ? 'sudah tanda tangan' : 'belum tanda tangan'}';
  }

  String _person(dynamic v) {
    if (v is Map) {
      final m = Map<String, dynamic>.from(v);
      for (final k in ['name', 'nama', 'username']) {
        final t = stripHtmlInline(m[k]);
        if (t.isNotEmpty) return t;
      }
      return '-';
    }
    final t = stripHtmlInline(v);
    return t.isEmpty ? '-' : t;
  }

  Future<void> _edit() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BkRecordFormScreen(
            previewSample: widget.previewSample, existing: record),
      ),
    );
    if (saved != true || !mounted) return;
    if (widget.previewSample) return;
    // Muat ulang detail dari server; gagal = kembali ke daftar
    // agar daftar yang memuat ulang (tidak tampil data lama).
    try {
      final fresh = await ApiClient.instance.getBkRecord(record['id']);
      if (!mounted) return;
      if (fresh.isNotEmpty) {
        setState(() => record = {...record, ...fresh});
        return;
      }
    } catch (_) {}
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    // SEMUA field A–H form kertas + audit pencatat.
    final sections = <(String, List<(String, String)>)>[
      (
        'A. Identitas Siswa',
        [
          ('Nama siswa', _s(['student_name', 'name'])),
          ('Kelas', _s(['class_name', 'nama_kelas'])),
          ('Jenis kelamin', _s(['gender', 'jenis_kelamin'])),
          (
            'Tempat, tanggal lahir',
            _s(['birth_place_date', 'tempat_tanggal_lahir'])
          ),
          ('Nama orang tua/wali', _s(['parent_name', 'guardian_name'])),
          (
            'Nomor HP orang tua',
            _s(['parent_phone', 'guardian_phone']) == '-'
                ? '-'
                : PhoneNumber.format(_s(['parent_phone', 'guardian_phone']))
          ),
          ('Alamat', _s(['address', 'parent_address'])),
        ]
      ),
      (
        'B. Data Permasalahan',
        [
          ('Tanggal kejadian', fmtDateId(record['incident_date'])),
          ('Waktu kejadian', _s(['incident_time'])),
          ('Tempat', _s(['incident_place', 'place'])),
          ('Pelapor', _s(['reporter_name', 'reporter'])),
          ('Jenis permasalahan', _list(['problem_types', 'problem_type'])),
          ('Uraian permasalahan', _s(['description'])),
        ]
      ),
      (
        'C. Faktor Penyebab',
        [
          ('Faktor penyebab', _list(['causal_factors', 'factors'])),
          ('Faktor lainnya', _s(['causal_factor_other', 'factor_other'])),
        ]
      ),
      (
        'D. Tindakan yang Telah Dilakukan',
        [
          ('Tindakan', _list(['actions_taken', 'actions'])),
          ('Tindakan lainnya', _s(['action_other'])),
          ('Keterangan tindakan', _s(['action_note'])),
        ]
      ),
      (
        'E. Hasil Tindak Lanjut',
        [
          ('Hasil tindak lanjut', _s(['follow_up_result'])),
        ]
      ),
      (
        'F. Rencana Layanan Berikutnya',
        [
          ('Rencana layanan', _s(['next_service_plan', 'next_service'])),
        ]
      ),
      (
        'G. Evaluasi Perkembangan',
        [
          ('Evaluasi', _s(['evaluation'])),
          ('Catatan evaluasi', _s(['evaluation_note'])),
          ('Status penanganan', _s(['status'], 'Baru')),
        ]
      ),
      (
        'H. Tanda Tangan',
        [
          (
            'Guru BK',
            _sigText('Guru BK', ['bk_teacher_name', 'bk_name'],
                ['bk_signed', 'bk_teacher_signed'])
          ),
          (
            'Wali Kelas',
            _sigText('Wali Kelas', ['homeroom_teacher_name', 'homeroom_name'],
                ['homeroom_signed', 'homeroom_teacher_signed'])
          ),
          (
            'Orang Tua/Wali',
            _sigText('Orang Tua/Wali', ['parent_name', 'parent_sign_name'],
                ['parent_signed'])
          ),
          ('Tanggal tanda tangan', fmtDateId(_sig['signed_date'])),
        ]
      ),
      (
        'Catatan Sistem',
        [
          (
            'Dicatat oleh',
            _person(record['created_by'] ?? record['created_by_name'])
          ),
          ('Dibuat', fmtDateId(record['created_at'])),
          (
            'Terakhir diubah oleh',
            _person(record['updated_by'] ?? record['updated_by_name'])
          ),
          ('Terakhir diubah', fmtDateId(record['updated_at'])),
        ]
      ),
    ];
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: Column(children: [
        _BkHeader(
          title: 'Detail Catatan BK',
          subtitle: 'Rekam siswa bermasalah • pendampingan bijaksana',
          icon: Icons.favorite_rounded,
          badge: widget.previewSample ? 'PRATINJAU' : 'RAHASIA',
        ),
        Expanded(
            child: ResponsiveContent(
          child: ListView(
            padding: AppResponsive.pagePadding(context, bottom: 40),
            children: [
              if (widget.previewSample)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text('PRATINJAU DATA CONTOH',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.goldDark)),
                ),
              for (final section in sections) ...[
                _BkCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(section.$1,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 9),
                        for (final r in section.$2)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.$1,
                                      style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w900,
                                          color: AppColors.emeraldDeep)),
                                  Text(r.$2,
                                      style: const TextStyle(
                                          fontSize: 12, height: 1.4)),
                                ]),
                          ),
                      ]),
                ),
                const SizedBox(height: 10),
              ],
              PremiumPrimaryButton(
                label: 'Ubah Catatan BK',
                icon: Icons.edit_note_rounded,
                onPressed: _edit,
              ),
            ],
          ),
        )),
      ]),
    );
  }
}
