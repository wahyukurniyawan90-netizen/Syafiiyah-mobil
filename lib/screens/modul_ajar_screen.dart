import 'dart:io';
import '../core/json_value.dart';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/premium_form.dart';

/// Modul Ajar guru Kurikulum Merdeka (keputusan Sandi 2026-12-21).
/// Guru membuat langkah demi langkah, draf dibantu template,
/// hasil cetak seperti buku. Kepala sekolah/admin memantau
/// kelengkapan per guru.

/// Id dari server bisa datang sebagai angka atau teks angka
/// (mis. "12"). Jangan cast paksa: itu layar merah
/// "String is not a subtype of num" di HP Sandi 2026-12-22.
int? modulIdDari(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}'.trim());
}

/// Sekolah TIDAK punya proyektor/infocus (Sandi 2026-12-25):
/// saring teks draf AI / data lama yang menyebutnya, ganti
/// sarana yang benar-benar ada. Dipakai saat draf AI masuk,
/// modul lama dibuka, dan sebelum simpan.
String modulTanpaProyektor(String input) {
  if (input.isEmpty) return input;
  const alat = r'(?:proyektor|infocus|in\s*focus|lcd\s*projector|projector)';
  var out = input;
  out = out.replaceAll(
      RegExp(r'\b(?:ditayangkan|ditampilkan|diproyeksikan)\b[^.\n]*?\b' +
              alat +
              r'\b',
          caseSensitive: false),
      'ditulis di papan tulis dan ditampilkan di HP/Chromebook siswa');
  out = out.replaceAll(
      RegExp(r'\blayar\s+' + alat + r'\b', caseSensitive: false),
      'papan tulis');
  // Butir daftar: "papan tulis, proyektor, perangkat" -> buang
  // butir proyektornya saja, jangan jadi papan tulis dobel.
  out = out.replaceAll(
      RegExp(r',\s*' + alat + r'\b', caseSensitive: false), '');
  out = out.replaceAll(
      RegExp(r'\b' + alat + r'\s*,\s*', caseSensitive: false), '');
  out = out.replaceAll(
      RegExp(r'\b' + alat + r'\b', caseSensitive: false), 'papan tulis');
  out = out.replaceAll(
      RegExp(r'papan tulis,\s*papan tulis', caseSensitive: false),
      'papan tulis');
  return out;
}

class ModulAjarScreen extends StatefulWidget {
  const ModulAjarScreen({super.key, this.seedData});

  /// Data contoh untuk tes/screenshot (berlabel di layar).
  final Map<String, dynamic>? seedData;

  @override
  State<ModulAjarScreen> createState() => _ModulAjarScreenState();
}

class _ModulAjarScreenState extends State<ModulAjarScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _modules = [];
  List<Map<String, dynamic>> _monitor = [];
  List<Map<String, dynamic>> _assignments = [];
  List<Map<String, dynamic>> _mapels = [];
  List<Map<String, dynamic>> _classes = [];
  bool _canMonitor = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = widget.seedData ?? await ApiClient.instance.getModulAjar();
      if (!mounted) return;
      setState(() {
        _modules = _list(data['modules']);
        _monitor = _list(data['monitor']);
        _assignments = _list(data['assignments']);
        _mapels = _list(data['mapels']);
        _classes = _list(data['classes']);
        _canMonitor = jsonBool(data['can_monitor']);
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

  Future<void> _openWizard([Map<String, dynamic>? existing]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _ModulWizardScreen(
          existing: existing,
          assignments: _assignments,
          mapels: _mapels,
          classes: _classes,
          canMonitor: _canMonitor,
          seedMode: widget.seedData != null,
        ),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _print(Map<String, dynamic> m) async {
    try {
      final html = await ApiClient.instance
          .getModulAjarPrintHtml(modulIdDari(m['id']) ?? 0);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/modul-ajar-${m['id']}.html');
      await file.writeAsString(html);
      await Share.shareXFiles([XFile(file.path)],
          text: 'Modul Ajar ${m['title']} — buka lalu cetak/simpan PDF');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal cetak: $e')));
    }
  }

  Future<void> _delete(Map<String, dynamic> m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: Icons.delete_outline_rounded,
        title: 'Hapus Modul Ajar?',
        child: Text('Modul "${m['title']}" akan dihapus dari daftar.',
            style: const TextStyle(fontSize: 12)),
        primaryLabel: 'Hapus',
        primaryIcon: Icons.delete_rounded,
        danger: true,
        onPrimary: () => Navigator.of(ctx).pop(true),
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.instance.deleteModulAjar(modulIdDari(m['id']) ?? 0);
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Modul Ajar'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openWizard(),
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, size: 19),
        label: const Text('Buat Modul Ajar',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.emeraldDeep))
          : RefreshIndicator(
              onRefresh: _load,
              color: AppColors.emeraldDeep,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
                children: [
                  if (widget.seedData != null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('Data contoh untuk pratinjau tampilan.',
                          style: TextStyle(
                              fontSize: 10.5,
                              fontStyle: FontStyle.italic,
                              color: AppColors.textMuted)),
                    ),
                  if (_error != null)
                    Text(_error!,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  if (_canMonitor && _monitor.isNotEmpty) ...[
                    const Text('Pantauan Kelengkapan Guru',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDeep)),
                    const SizedBox(height: 7),
                    for (final t in _monitor) _monitorRow(t),
                    const SizedBox(height: 14),
                  ],
                  const Text('Modul Ajar Saya',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: AppColors.emeraldDeep)),
                  const SizedBox(height: 7),
                  if (_modules.isEmpty)
                    const Text(
                        'Belum ada modul ajar. Ketuk Buat Modul Ajar, ikuti langkahnya, drafnya dibantu otomatis.',
                        style: TextStyle(
                            fontSize: 11.5, color: AppColors.textSecondary)),
                  for (final m in _modules) _moduleCard(m),
                ],
              ),
            ),
    );
  }

  Widget _monitorRow(Map<String, dynamic> t) {
    final sudah = jsonBool(t['sudah']);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(children: [
        Icon(sudah ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 17,
            color: sudah ? AppColors.emeraldMain : AppColors.goldDark),
        const SizedBox(width: 8),
        Expanded(
          child: Text('${t['nama_guru']}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
        ),
        Text(sudah ? '${t['total']} modul' : 'Belum ada',
            style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                color: sudah ? AppColors.emeraldMain : AppColors.goldDark)),
      ]),
    );
  }

  Widget _moduleCard(Map<String, dynamic> m) {
    final selesai = m['status'] == 'published';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        border: Border.all(
            color: selesai ? AppColors.goldMain : AppColors.borderLight),
        boxShadow: [
          BoxShadow(
              color: AppColors.emeraldDark.withValues(alpha: 0.05),
              blurRadius: 9,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.emeraldMain, AppColors.emeraldDeep]),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.menu_book_rounded,
              color: AppColors.goldLight, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${m['title']}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12.3, fontWeight: FontWeight.w900, height: 1.25)),
            const SizedBox(height: 2),
            Text(
                '${m['nama_mapel'] ?? ''} • ${m['nama_kelas'] ?? ''} • ${selesai ? 'Selesai' : 'Draf'}',
                style: const TextStyle(
                    fontSize: 10.5, color: AppColors.textSecondary)),
            if (_canMonitor && (m['nama_guru'] ?? '').toString().isNotEmpty)
              Text('${m['nama_guru']}',
                  style: const TextStyle(
                      fontSize: 10.5, color: AppColors.textMuted)),
          ]),
        ),
        IconButton(
          tooltip: 'Cetak / PDF',
          onPressed: () => _print(m),
          icon: const Icon(Icons.print_rounded,
              size: 19, color: AppColors.emeraldMain),
        ),
        IconButton(
          tooltip: 'Ubah',
          onPressed: () => _openWizard(m),
          icon: const Icon(Icons.edit_rounded,
              size: 18, color: AppColors.goldDark),
        ),
        IconButton(
          tooltip: 'Hapus',
          onPressed: () => _delete(m),
          icon: const Icon(Icons.delete_outline_rounded,
              size: 18, color: AppColors.textMuted),
        ),
      ]),
    );
  }
}

/// Wizard 5 langkah membuat modul ajar.
class _ModulWizardScreen extends StatefulWidget {
  const _ModulWizardScreen({
    required this.assignments,
    required this.mapels,
    required this.classes,
    this.canMonitor = false,
    this.existing,
    this.seedMode = false,
  });
  final Map<String, dynamic>? existing;
  final List<Map<String, dynamic>> assignments;
  final List<Map<String, dynamic>> mapels;
  final List<Map<String, dynamic>> classes;

  /// Admin/kepala sekolah boleh semua mapel/kelas. Guru biasa
  /// hanya mapel+kelas yang diampu di sistem (penugasan),
  /// walau server lama mengirim daftar semua mapel/kelas.
  /// (Koreksi Sandi 2026-12-22.)
  final bool canMonitor;
  final bool seedMode;

  @override
  State<_ModulWizardScreen> createState() => _ModulWizardScreenState();
}

class _ModulWizardScreenState extends State<_ModulWizardScreen> {
  int _step = 0;
  bool _saving = false;
  bool _aiLoading = false;
  bool _saranLoading = false;
  bool _saranDariAi = false;
  int? _saranTerpilih;
  List<Map<String, dynamic>> _saranTopik = const [];
  int? _mapelId;
  int? _kelasId;
  String _status = 'draft';
  final _c = <String, TextEditingController>{};

  static const _fields = [
    'title',
    'initial_competency',
    'facilities',
    'media',
    'target_students',
    'learning_model',
    'learning_outcomes',
    'learning_objectives',
    'meaningful_understanding',
    'trigger_questions',
    'opening_activity',
    'core_activity',
    'closing_activity',
    'diagnostic_assessment',
    'formative_assessment',
    'summative_assessment',
    'student_worksheet',
    'assessment_rubric',
    'references_text',
    'glossary',
    'enrichment',
    'remedial',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    for (final f in _fields) {
      _c[f] = TextEditingController(
          text: modulTanpaProyektor(e?[f]?.toString() ?? ''));
    }
    _mapelId = modulIdDari(e?['id_mapel']) ??
        (widget.assignments.isNotEmpty
            ? modulIdDari(widget.assignments.first['id_mapel'])
            : null);
    _kelasId = modulIdDari(e?['id_kelas']) ??
        (widget.assignments.isNotEmpty
            ? modulIdDari(widget.assignments.first['id_kelas'])
            : null);
    _status = e?['status']?.toString() == 'published' ? 'published' : 'draft';
    // Keterangan + tombol Lanjut/AI mengikuti isian judul
    // secara langsung, tanpa menunggu ketukan tombol.
    _c['title']!.addListener(_onTitleChanged);
  }

  void _onTitleChanged() {
    if (mounted) setState(() {});
  }

  /// Yang masih wajib diisi di Langkah 1, bahasa sederhana.
  /// Kosong = boleh lanjut. (Koreksi Sandi 2026-12-22: tombol
  /// Lanjut tidak boleh bisa sebelum mapel/kelas/judul diisi.)
  List<String> get _belumDiisi => [
        if (_mapelId == null) 'Mata Pelajaran',
        if (_kelasId == null) 'Kelas',
        if (_c['title']!.text.trim().isEmpty) 'Judul / Topik Modul Ajar',
      ];

  bool get _langkah1Lengkap => _belumDiisi.isEmpty;

  @override
  void dispose() {
    _c['title']?.removeListener(_onTitleChanged);
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String get _mapelName {
    for (final a in widget.assignments) {
      if (modulIdDari(a['id_mapel']) == _mapelId) {
        return '${a['nama_mapel']}';
      }
    }
    for (final m in widget.mapels) {
      if (modulIdDari(m['id_mapel']) == _mapelId)
        return '${m['nama_mapel']}';
    }
    return 'mata pelajaran ini';
  }

  String get _kelasName {
    for (final a in widget.assignments) {
      if (modulIdDari(a['id_kelas']) == _kelasId)
        return '${a['nama_kelas']}';
    }
    for (final k in widget.classes) {
      if (modulIdDari(k['id_kelas']) == _kelasId)
        return '${k['nama_kelas']}';
    }
    return '';
  }


  /// Saran awal lokal bila AI/server belum tersedia. Jujur dilabeli
  /// bukan AI di layar; guru tetap bisa ketuk lalu ubah judulnya.
  List<Map<String, dynamic>> _saranAwalLokal() {
    final m = _mapelName.toLowerCase();
    List<(String, String)> topik;
    if (m.contains('pengalamatan') || m.contains('ppj')) {
      topik = const [
        ('Pengalamatan IP Address IPv4 dan Subnetting',
            'Dasar sebelum praktik konfigurasi jaringan.'),
        ('Perencanaan Topologi dan Pengalamatan Jaringan LAN',
            'Siswa merancang alamat untuk jaringan sekolah.'),
        ('Pengalamatan IPv6 dan Perbedaannya dengan IPv4',
            'Melanjutkan IPv4 ke teknologi jaringan terbaru.'),
        ('VLAN dan Segmentasi Jaringan',
            'Memisahkan jaringan guru, siswa, dan tamu.'),
        ('Routing Statis dan Dinamis Dasar',
            'Menghubungkan dua jaringan yang berbeda.'),
      ];
    } else if (m.contains('infrastruktur') || m.contains('aij')) {
      topik = const [
        ('Layanan DHCP Server', 'Alamat IP otomatis untuk klien.'),
        ('Layanan DNS Server', 'Nama domain menjadi alamat IP.'),
        ('Web Server dan Hosting Lokal', 'Siswa menerbitkan halaman web.'),
        ('FTP dan Berbagi Berkas di Jaringan',
            'Praktik kirim dan ambil berkas antar komputer.'),
        ('Keamanan Server dan Hak Akses Pengguna',
            'Menjaga server dari akses yang tidak berhak.'),
      ];
    } else if (m.contains('kabel') || m.contains('nirkabel') ||
        m.contains('tjkn')) {
      topik = const [
        ('Media Transmisi Kabel UTP dan Fiber Optik',
            'Mengenal kabel jaringan dan cara memasangnya.'),
        ('Crimping dan Pengujian Kabel LAN',
            'Praktik membuat kabel straight dan crossover.'),
        ('Jaringan Nirkabel dan Access Point',
            'Memasang Wi-Fi yang aman untuk sekolah.'),
        ('Perangkat Jaringan: Switch, Router, dan Modem',
            'Fungsi tiap perangkat dalam jaringan nyata.'),
        ('Troubleshooting Jaringan Dasar',
            'Mencari dan memperbaiki gangguan jaringan.'),
      ];
    } else {
      topik = [
        ('Pengenalan $_mapelName',
            'Konsep dasar dan manfaatnya di dunia kerja.'),
        ('Konsep Inti $_mapelName', 'Materi pokok yang wajib dikuasai.'),
        ('Praktik Terbimbing $_mapelName',
            'Siswa mencoba langsung dengan pendampingan guru.'),
        ('Proyek Kecil $_mapelName',
            'Siswa membuat hasil nyata secara berkelompok.'),
        ('Evaluasi dan Refleksi $_mapelName',
            'Mengukur ketuntasan dan memperbaiki yang kurang.'),
      ];
    }
    return [
      for (var i = 0; i < topik.length; i++)
        {
          'urutan': i + 1,
          'title': topik[i].$1,
          'alasan': topik[i].$2,
          'tujuan': 'Setelah mengikuti pembelajaran, peserta didik mampu '
              'menjelaskan dan mempraktikkan ${topik[i].$1} dengan benar, '
              'disiplin, dan bertanggung jawab.',
        },
    ];
  }

  /// Minta saran topik AI sesuai mapel+kelas terpilih. Server
  /// mempertimbangkan modul yang sudah ada dan jurnal terakhir,
  /// jadi urutannya melanjutkan bab sebelumnya. Gagal -> saran
  /// awal lokal berlabel jujur, bukan mengaku AI.
  Future<void> _mintaSaranAi() async {
    if (_mapelId == null || _kelasId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pilih mata pelajaran dan kelas dulu ya.')));
      return;
    }
    setState(() => _saranLoading = true);
    try {
      if (widget.seedMode) throw Exception('seed');
      final hasil = await ApiClient.instance.modulAjarSaranTopik(
        idMapel: _mapelId!,
        idKelas: _kelasId!,
        namaMapel: _mapelName,
        kelas: _kelasName,
      );
      if (!mounted) return;
      if (hasil.isEmpty) throw Exception('kosong');
      setState(() {
        _saranTopik = hasil;
        _saranDariAi = true;
        _saranTerpilih = null;
        _saranLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saranTopik = _saranAwalLokal();
        _saranDariAi = false;
        _saranTerpilih = null;
        _saranLoading = false;
      });
      if (!widget.seedMode) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'AI belum tersedia, menampilkan saran awal. Judul tetap bisa diubah.')));
      }
    }
  }

  void _pilihSaran(int i) {
    final s = _saranTopik[i];
    setState(() {
      _saranTerpilih = i;
      _c['title']!.text = '${s['title'] ?? ''}';
      final tujuan = '${s['tujuan'] ?? ''}'.trim();
      if (tujuan.isNotEmpty &&
          _c['learning_objectives']!.text.trim().isEmpty) {
        _c['learning_objectives']!.text = tujuan;
      }
    });
  }

  void _resetSaran() {
    _saranTopik = const [];
    _saranTerpilih = null;
    _saranDariAi = false;
  }

  /// Kartu saran topik premium kompak di Langkah 1.
  Widget _kartuSaranAi() {
    final bisaMinta = _mapelId != null && _kelasId != null;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSizes.fieldGap),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE6F4EF), Color(0xFFFFF8E1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        border: Border.all(color: AppColors.goldLight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 26,
            height: 26,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                  colors: [AppColors.emeraldMain, AppColors.emeraldLight]),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                size: 14, color: Colors.white),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bingung mulai dari mana?',
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.emeraldDeep)),
                  Text(
                      'AI menyarankan urutan bab sesuai mapel dan kelas. '
                      'Ketuk satu, judul langsung terisi.',
                      style: TextStyle(
                          fontSize: 10.5,
                          height: 1.3,
                          color: AppColors.textSecondary)),
                ]),
          ),
        ]),
        const SizedBox(height: 10),
        PremiumPrimaryButton(
          label: _saranLoading
              ? 'AI sedang menyusun saran…'
              : (_saranTopik.isEmpty
                  ? 'Minta Saran AI'
                  : 'Minta Saran Lain'),
          icon: Icons.lightbulb_outline_rounded,
          onPressed: (_saranLoading || !bisaMinta) ? null : _mintaSaranAi,
        ),
        if (!bisaMinta)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Pilih mata pelajaran dan kelas dulu ya.',
                style:
                    TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
          ),
        if (_saranTopik.isNotEmpty) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _saranDariAi
                    ? AppColors.emeraldSoft
                    : const Color(0xFFFFF7E0),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.goldLight),
              ),
              child: Text(
                  _saranDariAi
                      ? 'Saran AI • $_mapelName • $_kelasName'
                      : 'Saran awal (AI belum tersedia) • ketuk untuk memakai',
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.emeraldDeep)),
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _saranTopik.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Material(
              color: _saranTerpilih == i
                  ? const Color(0xFFFFF3D6)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _pilihSaran(i),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: _saranTerpilih == i
                            ? AppColors.goldMain
                            : AppColors.borderLight,
                        width: _saranTerpilih == i ? 1.4 : 1),
                  ),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _saranTerpilih == i
                                ? AppColors.goldMain
                                : AppColors.emeraldSoft,
                          ),
                          child: Text(
                              '${_saranTopik[i]['urutan'] ?? i + 1}',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: _saranTerpilih == i
                                      ? Colors.white
                                      : AppColors.emeraldDeep)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${_saranTopik[i]['title'] ?? ''}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        height: 1.25,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary)),
                                if ('${_saranTopik[i]['alasan'] ?? ''}'
                                    .trim()
                                    .isNotEmpty)
                                  Text('${_saranTopik[i]['alasan']}',
                                      style: const TextStyle(
                                          fontSize: 10.5,
                                          height: 1.3,
                                          color: AppColors.textSecondary)),
                              ]),
                        ),
                        Icon(
                            _saranTerpilih == i
                                ? Icons.check_circle_rounded
                                : Icons.touch_app_outlined,
                            size: 18,
                            color: _saranTerpilih == i
                                ? AppColors.goldDark
                                : AppColors.textMuted),
                      ]),
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          const Text(
              'Sesudah memilih, ketuk Buatkan Draf dengan AI di bawah. '
              'Judul dan tujuan tetap bisa diubah.',
              style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
        ],
      ]),
    );
  }

  /// Draf AI Gemini lewat server; gagal -> template lokal jujur.
  Future<void> _buatDrafAi() async {
    final topik = _c['title']!.text.trim();
    if (topik.isEmpty || _mapelId == null || _kelasId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Isi mata pelajaran, kelas, dan topik dulu ya.')));
      return;
    }
    setState(() => _aiLoading = true);
    try {
      if (widget.seedMode) throw Exception('seed');
      final draft = await ApiClient.instance.modulAjarDrafAi(
        idMapel: _mapelId!,
        idKelas: _kelasId!,
        namaMapel: _mapelName,
        kelas: _kelasName,
        topik: topik,
        tujuan: _c['learning_objectives']!.text.trim(),
      );
      if (!mounted) return;
      for (final f in _fields) {
        final v = '${draft[f] ?? ''}'.trim();
        if (v.isNotEmpty && f != 'title') {
          _c[f]!.text = modulTanpaProyektor(v);
        }
      }
      setState(() => _aiLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Draf AI terisi. Periksa dan sesuaikan dengan kelas Anda sebelum disimpan.')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _aiLoading = false);
      _buatDraf();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'AI belum tersedia, memakai draf template. Semua isian bisa diubah.')));
    }
  }

  /// Draf template cerdas lokal dari topik + tujuan. Jujur: ini
  /// draf awal, guru wajib memeriksa dan menyesuaikan.
  void _buatDraf() {
    final topik = _c['title']!.text.trim().isEmpty
        ? 'topik pembelajaran'
        : _c['title']!.text.trim();
    final tujuan = _c['learning_objectives']!.text.trim();
    void set(String k, String v) {
      if (_c[k]!.text.trim().isEmpty) _c[k]!.text = modulTanpaProyektor(v);
    }

    set('initial_competency',
        'Peserta didik telah memahami konsep dasar $_mapelName pada pertemuan sebelumnya dan mampu menggunakan perangkat praktik dengan aman.');
    set('facilities',
        'Ruang kelas/lab, papan tulis, HP/Chromebook siswa, lembar kerja peserta didik, perangkat praktik $_mapelName.');
    set('media',
        'Papan tulis, materi di HP/Chromebook siswa, lembar kerja, dan alat peraga/praktik.');
    set('target_students',
        'Peserta didik reguler; pendampingan tambahan bagi yang belum mencapai tujuan.');
    set('learning_model', 'Problem Based Learning / praktik terbimbing');
    if (tujuan.isEmpty) {
      _c['learning_objectives']!.text =
          'Setelah mengikuti pembelajaran, peserta didik mampu menjelaskan konsep $topik, menerapkan langkah kerjanya dengan benar, dan menunjukkan sikap disiplin serta tanggung jawab.';
    }
    set('meaningful_understanding',
        'Pemahaman tentang $topik membantu peserta didik memecahkan masalah nyata di dunia kerja dan kehidupan sehari-hari.');
    set('trigger_questions',
        'Apa yang terjadi jika $topik tidak diterapkan dengan benar? Di mana kalian pernah melihatnya dalam kehidupan sehari-hari?');
    set('opening_activity',
        '1. Guru membuka dengan salam dan doa.\n2. Presensi dan apersepsi materi sebelumnya.\n3. Menyampaikan tujuan pembelajaran dan pertanyaan pemantik.');
    set('core_activity',
        '1. Guru menjelaskan konsep $topik di papan tulis dengan contoh nyata.\n2. Peserta didik berdiskusi/berpraktik dalam kelompok sesuai LKPD.\n3. Guru membimbing, memberi umpan balik, dan memastikan keselamatan kerja.\n4. Perwakilan kelompok mempresentasikan hasil.');
    set('closing_activity',
        '1. Peserta didik menyimpulkan pembelajaran.\n2. Guru memberi penguatan dan tugas tindak lanjut.\n3. Doa penutup.');
    set('diagnostic_assessment',
        'Tanya jawab awal dan kuis singkat untuk memetakan pemahaman awal peserta didik.');
    set('formative_assessment',
        'Observasi diskusi/praktik, pertanyaan lisan, dan pemeriksaan LKPD selama pembelajaran.');
    set('summative_assessment',
        'Tes tertulis dan/atau unjuk kerja tentang $topik pada akhir lingkup materi.');
    set('student_worksheet',
        'LKPD $topik\n1. Amati contoh yang diberikan guru.\n2. Kerjakan langkah kerja secara berkelompok.\n3. Tuliskan hasil dan kesimpulan kelompokmu.');
    set('assessment_rubric',
        'Aspek | Skor 4 | Skor 3 | Skor 2 | Skor 1\nPemahaman konsep | Sangat tepat | Tepat | Cukup | Kurang\nKeterampilan praktik | Mandiri dan rapi | Mandiri | Dibimbing | Belum mampu\nSikap | Disiplin dan aktif | Disiplin | Cukup | Perlu pembinaan');
    set('references_text',
        'Buku teks $_mapelName Kemendikbudristek, Platform Merdeka Mengajar, dan sumber belajar sekolah.');
    set('glossary',
        'Istilah penting pada topik $topik dijelaskan guru saat pembelajaran.');
    set('enrichment',
        'Peserta didik yang tuntas diberi tantangan proyek lanjutan.');
    set('remedial',
        'Bimbingan ulang dan tugas perbaikan bagi peserta didik yang belum tuntas.');
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Draf terisi. Periksa dan sesuaikan dengan kelas Anda sebelum disimpan.')));
  }

  Future<void> _save() async {
    if (_c['title']!.text.trim().isEmpty ||
        _mapelId == null ||
        _kelasId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Judul/topik, mata pelajaran, dan kelas wajib diisi.')));
      setState(() => _step = 0);
      return;
    }
    setState(() => _saving = true);
    try {
      if (!widget.seedMode) {
        await ApiClient.instance.saveModulAjar({
          if (widget.existing?['id'] != null) 'id': widget.existing!['id'],
          'id_mapel': _mapelId,
          'id_kelas': _kelasId,
          'phase': 'F',
          'status': _status,
          'graduate_dimensions': const [
            'Keimanan dan ketakwaan terhadap Tuhan YME',
            'Penalaran kritis',
            'Kolaborasi',
            'Kemandirian',
          ],
          for (final f in _fields)
            f: modulTanpaProyektor(_c[f]!.text.trim()),
        });
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  Widget _field(String key, String label, {int lines = 3, String? hint}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.fieldGap),
      child: TextField(
        controller: _c[key],
        maxLines: lines,
        style: const TextStyle(fontSize: AppSizes.inputFont),
        decoration: InputDecoration(
          labelText: label,
          helperText: hint,
          helperStyle: const TextStyle(fontSize: 10),
          labelStyle: const TextStyle(fontSize: AppSizes.inputLabelFont),
          contentPadding: AppSizes.inputPadding,
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.inputRadius),
              borderSide: const BorderSide(color: AppColors.borderLight)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.inputRadius),
              borderSide: const BorderSide(color: AppColors.borderLight)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.inputRadius),
              borderSide:
                  const BorderSide(color: AppColors.goldMain, width: 1.4)),
        ),
      ),
    );
  }

  Widget _dropdown(String label, int? value, List<(int, String)> options,
      ValueChanged<int?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.fieldGap),
      child: DropdownButtonFormField<int>(
        value: options.any((o) => o.$1 == value) ? value : null,
        isExpanded: true,
        style: const TextStyle(
            fontSize: AppSizes.inputFont, color: AppColors.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: AppSizes.inputLabelFont),
          contentPadding: AppSizes.inputPadding,
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSizes.inputRadius),
              borderSide: const BorderSide(color: AppColors.borderLight)),
        ),
        items: [
          for (final o in options)
            DropdownMenuItem(
                value: o.$1,
                child:
                    Text(o.$2, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
        selectedItemBuilder: (context) => [
          for (final o in options)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(o.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: AppSizes.inputFont,
                      color: AppColors.textPrimary)),
            ),
        ],
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = [
      'Mapel & Kelas',
      'Topik & Tujuan',
      'Kegiatan',
      'Asesmen & Lampiran',
      'Pratinjau & Simpan',
    ];
    // Satu id satu opsi (dropdown meledak bila value dobel).
    // Guru biasa: HANYA penugasan yang diampu, daftar semua
    // mapel/kelas dari server tidak ikut ditampilkan.
    // Admin/kepala sekolah: semua. Modul lama yang sedang
    // diubah tetap ditampilkan agar tidak hilang dari pilihan.
    final mapelById = <int, String>{};
    final mapelSumber = widget.canMonitor
        ? [...widget.assignments, ...widget.mapels]
        : widget.assignments;
    for (final a in mapelSumber) {
      final id = modulIdDari(a['id_mapel']);
      if (id != null) mapelById.putIfAbsent(id, () => '${a['nama_mapel']}');
    }
    final existingMapelId = modulIdDari(widget.existing?['id_mapel']);
    if (existingMapelId != null && !mapelById.containsKey(existingMapelId)) {
      for (final m in widget.mapels) {
        if (modulIdDari(m['id_mapel']) == existingMapelId) {
          mapelById[existingMapelId] = '${m['nama_mapel']}';
        }
      }
    }
    final mapelOptions =
        mapelById.entries.map((e) => (e.key, e.value)).toList();
    final kelasById = <int, String>{};
    if (widget.canMonitor) {
      for (final a in [...widget.assignments, ...widget.classes]) {
        final id = modulIdDari(a['id_kelas']);
        if (id != null) kelasById.putIfAbsent(id, () => '${a['nama_kelas']}');
      }
    } else {
      // Kelas mengikuti mapel terpilih sesuai pasangan penugasan.
      for (final a in widget.assignments) {
        if (_mapelId != null && modulIdDari(a['id_mapel']) != _mapelId) {
          continue;
        }
        final id = modulIdDari(a['id_kelas']);
        if (id != null) kelasById.putIfAbsent(id, () => '${a['nama_kelas']}');
      }
      final existingKelasId = modulIdDari(widget.existing?['id_kelas']);
      if (existingKelasId != null &&
          existingMapelId == _mapelId &&
          !kelasById.containsKey(existingKelasId)) {
        for (final k in widget.classes) {
          if (modulIdDari(k['id_kelas']) == existingKelasId) {
            kelasById[existingKelasId] = '${k['nama_kelas']}';
          }
        }
      }
    }
    final kelasOptions =
        kelasById.entries.map((e) => (e.key, e.value)).toList();

    final pages = <Widget>[
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _dropdown('Mata Pelajaran', _mapelId, mapelOptions, (v) {
          setState(() {
            _mapelId = v;
            _resetSaran();
            if (!widget.canMonitor) {
              final valid = widget.assignments
                  .where((a) => modulIdDari(a['id_mapel']) == v)
                  .map((a) => modulIdDari(a['id_kelas']))
                  .toList();
              if (!valid.contains(_kelasId)) {
                _kelasId = valid.isNotEmpty ? valid.first : null;
              }
            }
          });
        }),
        if (!widget.canMonitor && widget.assignments.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
                'Penugasan mata pelajaran Anda belum ada di sistem. Hubungi admin agar mapel dan kelas yang Anda ampu diisi dulu.',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF92400E))),
          ),
        _dropdown('Kelas', _kelasId, kelasOptions, (v) {
          setState(() {
            _kelasId = v;
            _resetSaran();
          });
        }),
        _kartuSaranAi(),
        _field('title', 'Judul / Topik Modul Ajar',
            lines: 2,
            hint:
                'Contoh: Pengalamatan IP Address.'),
        if (!_langkah1Lengkap) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E0),
              borderRadius: BorderRadius.circular(AppSizes.inputRadius),
              border: Border.all(color: AppColors.goldLight),
            ),
            child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline_rounded,
                      size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Isi dulu: ${_belumDiisi.join(', ')}. '
                      'Sesudah lengkap, tombol Buatkan Draf dengan AI '
                      'dan Lanjut bisa diketuk.',
                      style: const TextStyle(
                          fontSize: 11,
                          height: 1.35,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF92400E)),
                    ),
                  ),
                ]),
          ),
          const SizedBox(height: 10),
        ],
        PremiumPrimaryButton(
          label:
              _aiLoading ? 'AI sedang membuat draf…' : 'Buatkan Draf dengan AI',
          icon: Icons.auto_awesome_rounded,
          onPressed:
              (_aiLoading || !_langkah1Lengkap) ? null : _buatDrafAi,
        ),
        const SizedBox(height: 6),
        const Text(
            'AI membuat draf dari topik Anda. Bila AI belum tersedia, otomatis memakai draf template. Semua isian bisa diubah.',
            style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
      ]),
      Column(children: [
        _field('learning_objectives', 'Tujuan Pembelajaran',
            hint:
                'Sesudah belajar, siswa bisa apa? Sudah terisi draf, boleh diubah.'),
        _field('learning_outcomes', 'Capaian Pembelajaran (CP)',
            hint:
                'Boleh dikosongkan bila belum tahu, isi dari dokumen CP mapel Anda.'),
        _field('meaningful_understanding', 'Pemahaman Bermakna',
            hint: 'Manfaat materi ini untuk hidup dan dunia kerja siswa.'),
        _field('trigger_questions', 'Pertanyaan Pemantik',
            hint: 'Pertanyaan pembuka yang membuat siswa penasaran.'),
        _field('initial_competency', 'Kompetensi Awal'),
        _field('facilities', 'Sarana dan Prasarana'),
        _field('media', 'Media Pembelajaran', lines: 2),
        _field('target_students', 'Target Peserta Didik', lines: 2),
        _field('learning_model', 'Model Pembelajaran', lines: 1),
      ]),
      Column(children: [
        _field('opening_activity', 'Kegiatan Pendahuluan', lines: 4),
        _field('core_activity', 'Kegiatan Inti', lines: 6),
        _field('closing_activity', 'Kegiatan Penutup', lines: 4),
      ]),
      Column(children: [
        _field('diagnostic_assessment', 'Asesmen Diagnostik',
            hint: 'Cek kemampuan awal siswa sebelum belajar.'),
        _field('formative_assessment', 'Asesmen Formatif',
            hint: 'Penilaian selama proses belajar berlangsung.'),
        _field('summative_assessment', 'Asesmen Sumatif',
            hint: 'Penilaian akhir, misalnya ulangan atau unjuk kerja.'),
        _field('student_worksheet', 'LKPD',
            lines: 4, hint: 'Lembar kerja yang dikerjakan siswa.'),
        _field('assessment_rubric', 'Rubrik Penilaian',
            lines: 4,
            hint: 'Patokan skor, misalnya skor 4 sangat baik sampai 1 kurang.'),
        _field('references_text', 'Bahan Bacaan / Referensi'),
        _field('glossary', 'Glosarium'),
        _field('enrichment', 'Pengayaan', lines: 2),
        _field('remedial', 'Remedial', lines: 2),
      ]),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(
            _c['title']!.text.trim().isEmpty
                ? '(belum ada judul)'
                : _c['title']!.text.trim(),
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDeep)),
        const SizedBox(height: 4),
        Text(
            '$_mapelName • status ${_status == 'published' ? 'Selesai' : 'Draf'}',
            style: const TextStyle(
                fontSize: 11.5, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'draft', label: Text('Draf')),
            ButtonSegment(value: 'published', label: Text('Selesai')),
          ],
          selected: {_status},
          onSelectionChanged: (s) => setState(() => _status = s.first),
        ),
        const SizedBox(height: 12),
        PremiumPrimaryButton(
          label: _saving ? 'Menyimpan…' : 'Simpan Modul Ajar',
          icon: Icons.save_rounded,
          onPressed: _saving ? null : _save,
        ),
        const SizedBox(height: 6),
        const Text(
            'Sesudah tersimpan, ketuk ikon cetak di daftar untuk berkas siap cetak/PDF seperti buku.',
            style: TextStyle(fontSize: 10.5, color: AppColors.textMuted)),
      ]),
    ];

    return Scaffold(
      appBar: premiumAppBar(
          title:
              widget.existing == null ? 'Buat Modul Ajar' : 'Ubah Modul Ajar'),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePaddingH, 10, AppSizes.pagePaddingH, 2),
          child: Row(children: [
            for (var i = 0; i < titles.length; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color:
                        i <= _step ? AppColors.goldMain : AppColors.borderLight,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePaddingH, 2, AppSizes.pagePaddingH, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Langkah ${_step + 1} dari 5 • ${titles[_step]}',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: AppColors.emeraldDeep)),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePaddingH, 2, AppSizes.pagePaddingH, 12),
            children: [pages[_step]],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePaddingH, 4, AppSizes.pagePaddingH, 10),
          child: Row(children: [
            if (_step > 0)
              Expanded(
                child: PremiumCancelButton(
                  label: 'Kembali',
                  onPressed: () => setState(() => _step--),
                ),
              ),
            if (_step > 0) const SizedBox(width: 10),
            if (_step < 4)
              Expanded(
                child: PremiumPrimaryButton(
                  label: 'Lanjut',
                  icon: Icons.arrow_forward_rounded,
                  // Langkah 1 terkunci sampai mapel, kelas, dan
                  // judul terisi; keterangan di atas tombol AI
                  // menyebut persis yang belum diisi.
                  onPressed: (_step == 0 && !_langkah1Lengkap)
                      ? null
                      : () => setState(() => _step++),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
