import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/json_value.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// ============================================================
/// BELAJAR MANDIRI — bab berurutan, materi, kuis, pantauan
/// ============================================================
///
/// Siswa: pilih mata pelajaran, baca materi bab yang terbuka,
/// tandai selesai, kerjakan kuis; lulus KKM membuka bab
/// berikutnya (mode kunci berurutan). Soal dari server tidak
/// pernah membawa kunci jawaban; penilaian di server.
///
/// Guru: dua tab yang dibuat sangat mudah —
///   1. Buat Materi: pilih kelas-mapel ampunan, buat bab,
///      isi materi dan soal kuisnya. Tombol "Buatkan Draf AI"
///      mengisi form untuk diperiksa guru sebelum simpan.
///   2. Pantau Anak: kemajuan tiap siswa per bab.
///
/// [initialData] hanya untuk tes render/screenshot tanpa
/// server: bentuknya {catalog, subjectDetail, quizResult}
/// untuk siswa dan {workspace, monitor, aiDraft} untuk guru.
/// Di pemakaian asli selalu null dan data diambil dari API.
class BelajarMandiriScreen extends StatefulWidget {
  final bool teacherMode;
  final Map<String, dynamic>? initialData;

  const BelajarMandiriScreen({
    super.key,
    required this.teacherMode,
    this.initialData,
  });

  @override
  State<BelajarMandiriScreen> createState() => _BelajarMandiriScreenState();
}

// ---------- pembaca nilai aman ----------

int _i(dynamic v) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}'.trim()) ?? 0;

double _d(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}'.trim()) ?? 0;

String _s(Map m, List<String> keys, [String fallback = '']) {
  for (final k in keys) {
    final v = stripHtmlInline(m[k]);
    if (v.isNotEmpty && v != 'null') return v;
  }
  return fallback;
}

List<Map<String, dynamic>> _maps(dynamic v) => jsonMapList(v);

String _pctText(double pct) => '${pct.clamp(0, 100).round()}%';

/// Mode kunci bab server (lock_mode/is_locked): 0 bertingkat/
/// berurutan, 1 dikunci manual guru, 2 bebas akses. Ejaan teks
/// lama tetap diterima supaya tidak pecah.
int belajarLockModeValue(dynamic raw) {
  final v = '${raw ?? ''}'.trim().toLowerCase();
  if (v == '2' ||
      v.contains('open') ||
      v.contains('bebas') ||
      v.contains('free') ||
      v == 'none') {
    return 2;
  }
  if (v == '1' || v.contains('manual') || v.contains('locked')) return 1;
  return 0;
}

String belajarLockModeLabel(dynamic raw) => switch (belajarLockModeValue(raw)) {
      2 => 'Bebas',
      1 => 'Dikunci Manual',
      _ => 'Berurutan',
    };

bool _isOpenLock(dynamic raw) => belajarLockModeValue(raw) == 2;

/// Alias field server lokal (README-SERVER.md) selain kontrak
/// awal: is_unlocked, best_nilai, is_completed, kkm_kuis,
/// urutan, judul_bab, total_materi/total_soal, siswa_lulus.
bool _unlockedOf(Map c) => jsonBool(c['is_unlocked'] ?? c['unlocked']);
dynamic _bestOf(Map c) => c['best_nilai'] ?? c['best_score'];
int _kkmOf(Map c) {
  final v = _i(c['kkm'] ?? c['kkm_kuis']);
  return v > 0 ? v : 75;
}

int _orderOf(Map m) => _i(m['order'] ?? m['urutan']);
bool _completedOf(Map m) => jsonBool(m['is_completed'] ?? m['completed']);
dynamic _lockRawOf(Map c) => c['lock_mode'] ?? c['is_locked'];
String _chapterTitleOf(Map c, [String fallback = 'Bab']) =>
    _s(c, ['title', 'judul_bab', 'judul'], fallback);

Map<String, dynamic> _deepCopy(Map<String, dynamic>? m) => m == null
    ? <String, dynamic>{}
    : Map<String, dynamic>.from(jsonDecode(jsonEncode(m)) as Map);

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String _errorText(Object e) =>
    e is ApiException ? e.message : 'Terjadi kendala. Coba lagi ya.';

// ---------- potongan tampilan bersama ----------

class _BmCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? borderColor;
  const _BmCard({required this.child, this.onTap, this.borderColor});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.cardRadius);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: radius,
        border:
            Border.all(color: borderColor ?? AppColors.borderLight, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: AppColors.emeraldDeep.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.cardPadding),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _BmChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  const _BmChip(this.icon, this.label,
      {this.bg = AppColors.emeraldSoft, this.fg = AppColors.emeraldDeep});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSizes.chipPadding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: fg),
        const SizedBox(width: 4),
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: AppSizes.chipFont,
                  fontWeight: FontWeight.w800,
                  color: fg)),
        ),
      ]),
    );
  }
}

class _BmProgress extends StatelessWidget {
  final double pct;
  const _BmProgress(this.pct);

  @override
  Widget build(BuildContext context) {
    final value = (pct.clamp(0, 100) / 100).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 7,
        backgroundColor: AppColors.emeraldSoft,
        valueColor: const AlwaysStoppedAnimation(AppColors.emeraldLight),
      ),
    );
  }
}

class _BmEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  const _BmEmpty(
      {required this.icon, required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return _BmCard(
      child: Column(children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                colors: [AppColors.goldLight, AppColors.goldMain]),
          ),
          child: Icon(icon, color: AppColors.emeraldDark, size: 23),
        ),
        const SizedBox(height: 8),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary)),
        const SizedBox(height: 3),
        Text(message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 11.5, height: 1.4, color: AppColors.textSecondary)),
      ]),
    );
  }
}

class _BmError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _BmError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return _BmCard(
      borderColor: const Color(0xFFFECACA),
      child: Column(children: [
        const Icon(Icons.cloud_off_rounded, color: Color(0xFFDC2626), size: 30),
        const SizedBox(height: 6),
        const Text('Belum bisa memuat',
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary)),
        const SizedBox(height: 3),
        Text(message,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 11.5, height: 1.4, color: AppColors.textSecondary)),
        const SizedBox(height: 10),
        PremiumPrimaryButton(
          label: 'Coba Lagi',
          icon: Icons.refresh_rounded,
          onPressed: onRetry,
        ),
      ]),
    );
  }
}

class _BmLoading extends StatelessWidget {
  final String label;
  const _BmLoading(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(children: [
        const CircularProgressIndicator(color: AppColors.emeraldDeep),
        const SizedBox(height: 10),
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary)),
      ]),
    );
  }
}

/// Kepala halaman hijau-emas ringkas (ringkasan di atas daftar).
class _BmHero extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  const _BmHero(
      {required this.icon,
      required this.title,
      required this.subtitle,
      this.trailing});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.emeraldDark, AppColors.emeraldMain],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        border: Border.all(color: AppColors.goldLight, width: 1),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: AppColors.goldLight.withValues(alpha: 0.7)),
          ),
          child: Icon(icon, color: AppColors.goldLight, size: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
            const SizedBox(height: 2),
            Text(subtitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: Colors.white.withValues(alpha: 0.88))),
          ]),
        ),
        if (trailing != null) ...[const SizedBox(width: 8), trailing!],
      ]),
    );
  }
}

class _BmStepLabel extends StatelessWidget {
  final int step;
  final String text;
  const _BmStepLabel(this.step, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient:
              LinearGradient(colors: [AppColors.goldLight, AppColors.goldMain]),
        ),
        child: Text('$step',
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDark)),
      ),
      const SizedBox(width: 7),
      Expanded(
        child: Text(text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary)),
      ),
    ]);
  }
}

Future<bool> _confirmDelete(
    BuildContext context, String title, String message) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => PremiumDialog(
      icon: Icons.delete_outline_rounded,
      title: title,
      subtitle: message,
      primaryLabel: 'Ya, Hapus',
      primaryIcon: Icons.delete_rounded,
      danger: true,
      onPrimary: () => Navigator.pop(dialogContext, true),
      child: const Text(
        'Yang sudah dihapus tidak bisa dikembalikan.',
        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
    ),
  );
  return ok ?? false;
}

// ---------- layar utama ----------

class _BelajarMandiriScreenState extends State<BelajarMandiriScreen> {
  late final Map<String, dynamic> _preview = _deepCopy(widget.initialData);
  bool get _isPreview => widget.initialData != null;
  ApiClient get _api => ApiClient.instance;

  // Siswa
  bool _catalogLoading = true;
  String? _catalogError;
  List<Map<String, dynamic>> _catalog = [];

  // Guru
  int _tab = 0; // 0 Buat Materi, 1 Pantau Anak
  bool _wsLoading = true;
  String? _wsError;
  List<Map<String, dynamic>> _pairs = [];
  List<Map<String, dynamic>> _chapters = [];
  String? _pairKey;

  bool _monLoading = false;
  String? _monError;
  Map<String, dynamic>? _monitor;
  String? _monitorPairKey;

  @override
  void initState() {
    super.initState();
    if (widget.teacherMode) {
      _loadWorkspace();
    } else {
      _loadCatalog();
    }
  }

  // ----- siswa: katalog -----

  Future<void> _loadCatalog() async {
    setState(() {
      _catalogLoading = true;
      _catalogError = null;
    });
    try {
      final items = _isPreview
          ? _maps(_preview['catalog'])
          : await _api.getBelajarMandiriCatalog();
      if (!mounted) return;
      setState(() {
        _catalog = items;
        _catalogLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _catalogLoading = false;
        _catalogError = _errorText(e);
      });
    }
  }

  Future<void> _openSubject(Map<String, dynamic> subject) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _BmSubjectScreen(
        subject: subject,
        preview: _isPreview ? _preview : null,
      ),
    ));
    if (!mounted) return;
    if (_isPreview) {
      // Kemajuan katalog contoh dihitung ulang dari babnya.
      final parsed = _preview['_subjectDetailParsed'];
      final detail = parsed is Map<String, dynamic>
          ? parsed
          : jsonMap(_preview['subjectDetail']);
      final chapters = _maps(detail['chapters']);
      if (chapters.isNotEmpty) {
        final passed = chapters.where((c) => jsonBool(c['is_passed'])).length;
        setState(() {
          subject['total_bab'] = chapters.length;
          subject['bab_selesai'] = passed;
          subject['progress_pct'] =
              chapters.isEmpty ? 0 : passed * 100 ~/ chapters.length;
        });
      }
    } else {
      _loadCatalog();
    }
  }

  Widget _studentBody() {
    if (_catalogLoading) return const _BmLoading('Memuat mata pelajaran…');
    if (_catalogError != null) {
      return _BmError(message: _catalogError!, onRetry: _loadCatalog);
    }
    final totalBab =
        _catalog.fold<int>(0, (sum, s) => sum + _i(s['total_bab']));
    final doneBab =
        _catalog.fold<int>(0, (sum, s) => sum + _i(s['bab_selesai']));
    final avg = _catalog.isEmpty
        ? 0.0
        : _catalog.fold<double>(0, (sum, s) => sum + _d(s['progress_pct'])) /
            _catalog.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _BmHero(
        icon: Icons.auto_stories_rounded,
        title: 'Belajar bab demi bab, sesuai kecepatanmu',
        subtitle: _catalog.isEmpty
            ? 'Baca materi, kerjakan kuis, lulus KKM untuk '
                'membuka bab berikutnya.'
            : '$doneBab dari $totalBab bab sudah lulus di '
                '${_catalog.length} mata pelajaran.',
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.goldSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(_pctText(avg),
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: AppColors.goldDark)),
        ),
      ),
      const SizedBox(height: AppSizes.sectionGap),
      if (_catalog.isEmpty)
        const _BmEmpty(
          icon: Icons.menu_book_rounded,
          title: 'Belum ada mata pelajaran',
          message: 'Guru belum menyiapkan bab Belajar Mandiri '
              'untuk kelasmu. Nanti babnya muncul di sini.',
        )
      else
        for (final subject in _catalog) ...[
          _subjectCard(subject),
          const SizedBox(height: AppSizes.sectionGap),
        ],
    ]);
  }

  Widget _subjectCard(Map<String, dynamic> subject) {
    final code = _s(subject, ['subject_code', 'kode_mapel', 'code']);
    final name = subjectLabelNoDup(
        _s(subject, ['subject_name', 'nama_mapel', 'name'], 'Mata Pelajaran'),
        '')
        .replaceAll(RegExp(r'\s*\(' + RegExp.escape(code) + r'\)$'), '');
    final teacher = _s(subject, ['teacher_name', 'nama_guru']);
    final total = _i(subject['total_bab']);
    final done = _i(subject['bab_selesai']);
    final pct = _d(subject['progress_pct']);
    return _BmCard(
      onTap: () => _openSubject(subject),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: AppSizes.tileIcon,
            height: AppSizes.tileIcon,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.goldLight),
            ),
            child: Text(
              code.isNotEmpty
                  ? code.substring(0, code.length.clamp(0, 3)).toUpperCase()
                  : name.substring(0, 1).toUpperCase(),
              style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white),
            ),
          ),
          const SizedBox(width: 9),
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
              if (teacher.isNotEmpty)
                Text('Guru: $teacher',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary)),
            ]),
          ),
          const SizedBox(width: 6),
          Text(_pctText(pct),
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emeraldDeep)),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted, size: 20),
        ]),
        const SizedBox(height: 8),
        _BmProgress(pct),
        const SizedBox(height: 5),
        Text(
          total == 0
              ? 'Bab belum disiapkan guru'
              : '$done dari $total bab lulus',
          style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary),
        ),
      ]),
    );
  }

  // ----- guru: ruang kerja -----

  String _keyOfPair(Map<String, dynamic> pair) =>
      '${_i(pair['class_id'])}_${_i(pair['subject_id'])}';

  Map<String, dynamic>? get _pair {
    for (final p in _pairs) {
      if (_keyOfPair(p) == _pairKey) return p;
    }
    return _pairs.isEmpty ? null : _pairs.first;
  }

  Future<void> _loadWorkspace() async {
    setState(() {
      _wsLoading = true;
      _wsError = null;
    });
    try {
      final data = _isPreview
          ? jsonMap(_preview['workspace'])
          : await _api.getTeacherBelajarMandiriWorkspace();
      if (!mounted) return;
      setState(() {
        _pairs = _maps(data['pairs']);
        // Di mode contoh daftar bab yang sama dipakai ulang agar
        // suntingan lokal tidak hilang saat memuat ulang.
        if (!_isPreview || _chapters.isEmpty) {
          _chapters = _maps(data['chapters']);
        }
        _pairKey ??= _pairs.isEmpty ? null : _keyOfPair(_pairs.first);
        _wsLoading = false;
      });
      if (_tab == 1) _loadMonitor();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _wsLoading = false;
        _wsError = _errorText(e);
      });
    }
  }

  List<Map<String, dynamic>> get _pairChapters {
    final pair = _pair;
    if (pair == null) return const [];
    final list = _chapters
        .where((c) =>
            _i(c['class_id']) == _i(pair['class_id']) &&
            _i(c['subject_id']) == _i(pair['subject_id']))
        .toList()
      ..sort((a, b) => _orderOf(a).compareTo(_orderOf(b)));
    return list;
  }

  void _selectPair(String? key) {
    if (key == null || key == _pairKey) return;
    setState(() {
      _pairKey = key;
      _monitor = null;
      _monitorPairKey = null;
      _monError = null;
    });
    if (_tab == 1) _loadMonitor();
  }

  Widget _pairPicker() {
    return DropdownButtonFormField<String>(
      value: _pair == null ? null : _keyOfPair(_pair!),
      isExpanded: true,
      decoration: premiumFieldDecoration(
        label: 'Kelas & mata pelajaran yang Anda ampu',
        icon: Icons.school_rounded,
      ),
      items: [
        for (final pair in _pairs)
          DropdownMenuItem<String>(
            value: _keyOfPair(pair),
            child: Text(
              '${_s(pair, ['class_name', 'nama_kelas'], 'Kelas')} • '
              '${subjectLabelNoDup(_s(pair, ['subject_name', 'nama_mapel'], 'Mapel'), _s(pair, ['subject_code', 'kode_mapel', 'code']))}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5),
            ),
          ),
      ],
      onChanged: _selectPair,
    );
  }

  Widget _teacherTabs() {
    Widget tab(int index, IconData icon, String label) {
      final active = _tab == index;
      return Expanded(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: () {
              if (_tab == index) return;
              setState(() => _tab = index);
              if (index == 1) _loadMonitor();
            },
            child: Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: active
                    ? const LinearGradient(
                        colors: [AppColors.emeraldDeep, AppColors.emeraldLight])
                    : null,
                color: active ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                border: active ? Border.all(color: AppColors.goldLight) : null,
              ),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon,
                    size: 16,
                    color: active ? Colors.white : AppColors.textSecondary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color:
                              active ? Colors.white : AppColors.textSecondary)),
                ),
              ]),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(children: [
        tab(0, Icons.edit_note_rounded, 'Buat Materi'),
        const SizedBox(width: 4),
        tab(1, Icons.monitor_heart_rounded, 'Pantau Anak'),
      ]),
    );
  }

  Widget _teacherBody() {
    if (_wsLoading) return const _BmLoading('Memuat kelas ampunan Anda…');
    if (_wsError != null) {
      return _BmError(message: _wsError!, onRetry: _loadWorkspace);
    }
    if (_pairs.isEmpty) {
      return const _BmEmpty(
        icon: Icons.school_rounded,
        title: 'Belum ada kelas-mapel ampunan',
        message: 'Akun Anda belum tercatat mengampu kelas dan mata '
            'pelajaran. Minta admin mengisi ampunan mengajar dulu, '
            'lalu buka lagi halaman ini.',
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _teacherTabs(),
      const SizedBox(height: AppSizes.sectionGap),
      if (_tab == 0) _buildTab() else _monitorTab(),
    ]);
  }

  // ----- guru: simpan/hapus bab, materi, soal -----

  /// Pembuat draf AI untuk form; hasil hanya mengisi form.
  Future<Map<String, dynamic>> Function(String topic) _aiDraftFor(String kind,
      {int? chapterId}) {
    return (topic) async {
      if (_isPreview) {
        final byKind = jsonMap(_preview['aiDrafts']);
        final draft = byKind[kind] ?? _preview['aiDraft'];
        final map = jsonMap(draft);
        if (map.isEmpty) {
          throw ApiException('Draf AI contoh belum tersedia.');
        }
        return map;
      }
      final pair = _pair;
      if (pair == null) {
        throw ApiException('Pilih kelas dan mata pelajaran dulu.');
      }
      return _api.belajarMandiriAiDraft(
        kind: kind,
        classId: _i(pair['class_id']),
        subjectId: _i(pair['subject_id']),
        topic: topic,
        chapterId: chapterId,
      );
    };
  }

  Future<int> _saveChapter(Map<String, dynamic> body) async {
    if (_isPreview) {
      final id = _i(body['id']);
      if (id > 0) {
        for (final c in _chapters) {
          if (_i(c['id']) == id) c.addAll(body);
        }
      } else {
        final pair = _pair!;
        final newId = _chapters.fold<int>(
                0, (m, c) => _i(c['id']) > m ? _i(c['id']) : m) +
            1;
        _chapters.add({
          ...body,
          'id': newId,
          'class_name': _s(pair, ['class_name']),
          'subject_name': _s(pair, ['subject_name', 'nama_mapel']),
          'order': _pairChapters.length + 1,
          'total_materi': 0,
          'total_soal': 0,
          'siswa_lulus': 0,
          'materials': <Map<String, dynamic>>[],
          'questions': <Map<String, dynamic>>[],
        });
      }
      if (mounted) setState(() {});
      return id > 0
          ? id
          : _chapters.fold<int>(0, (m, c) => _i(c['id']) > m ? _i(c['id']) : m);
    }
    final saved = await _api.saveTeacherBelajarMandiriChapter(body);
    await _loadWorkspace();
    final id = _i(saved['id'] ?? body['id']);
    if (id > 0) return id;
    // Balasan tanpa id: cari bab judul sama di pasangan ini.
    for (final c in _pairChapters.reversed) {
      if (_chapterTitleOf(c, '') == '${body['title']}') return _i(c['id']);
    }
    return 0;
  }

  /// Simpan materi+soal dari draf AI bab sesudah babnya
  /// tersimpan (alur server). Mengembalikan jumlah yang gagal;
  /// yang gagal tidak menghalangi bab tersimpan.
  Future<int> _saveChapterDraftItems(
    int chapterId,
    List<Map<String, dynamic>> materials,
    List<Map<String, dynamic>> questions,
  ) async {
    if (chapterId <= 0) return materials.length + questions.length;
    var failed = 0;
    Map<String, dynamic>? chapter;
    for (final c in _chapters) {
      if (_i(c['id']) == chapterId) chapter = c;
    }
    for (final m in materials) {
      final body = {
        'chapter_id': chapterId,
        'title': _s(m, ['title', 'judul'], 'Materi'),
        'body': stripHtml(m['body'] ?? m['isi']),
      };
      if ('${body['body']}'.isEmpty) {
        failed++;
        continue;
      }
      try {
        if (_isPreview) {
          if (chapter == null) {
            failed++;
          } else {
            _applyLocalItem(chapter, 'materials', body);
          }
        } else {
          await _api.saveTeacherBelajarMandiriMaterial(body);
        }
      } catch (_) {
        failed++;
      }
    }
    for (final q in questions) {
      final options = jsonMap(q['options']);
      final body = {
        'chapter_id': chapterId,
        'question': _s(q, ['question', 'soal']),
        'options': {
          for (final letter in const ['a', 'b', 'c', 'd'])
            letter: stripHtmlInline(options[letter] ?? q['opsi_$letter']),
        },
        'answer': '${q['answer'] ?? q['kunci'] ?? 'a'}'.trim().toLowerCase(),
        'explanation': _s(
            q, ['explanation', 'pembahasan'], 'Pembahasan belum diisi guru.'),
      };
      if ('${body['question']}'.isEmpty) {
        failed++;
        continue;
      }
      try {
        if (_isPreview) {
          if (chapter == null) {
            failed++;
          } else {
            _applyLocalItem(chapter, 'questions', body);
          }
        } else {
          await _api.saveTeacherBelajarMandiriQuestion(body);
        }
      } catch (_) {
        failed++;
      }
    }
    if (!_isPreview) await _loadWorkspace();
    if (mounted) setState(() {});
    return failed;
  }

  Future<void> _deleteChapter(Map<String, dynamic> chapter) async {
    final ok = await _confirmDelete(
      context,
      'Hapus bab ini?',
      'Bab "${_chapterTitleOf(chapter, 'Tanpa judul')}" beserta materi '
          'dan soal kuisnya akan dihapus.',
    );
    if (!ok || !mounted) return;
    try {
      if (_isPreview) {
        _chapters.removeWhere((c) => _i(c['id']) == _i(chapter['id']));
        setState(() {});
      } else {
        await _api.deleteTeacherBelajarMandiriChapter(_i(chapter['id']));
        await _loadWorkspace();
      }
      if (mounted) _snack(context, 'Bab berhasil dihapus.');
    } catch (e) {
      if (mounted) _snack(context, 'Belum bisa menghapus. ${_errorText(e)}');
    }
  }

  Future<void> _openChapterForm({Map<String, dynamic>? chapter}) async {
    final pair = _pair;
    if (pair == null) return;
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => _BmChapterForm(
        pair: pair,
        chapter: chapter,
        onSave: _saveChapter,
        onSaveDraftItems: _saveChapterDraftItems,
        onAiDraft: _aiDraftFor('bab', chapterId: _i(chapter?['id'])),
      ),
    ));
    if (saved == true && mounted) {
      _snack(context,
          chapter == null ? 'Bab baru tersimpan.' : 'Bab berhasil diubah.');
    }
  }

  /// Sesudah materi/soal berubah di server, ambil bab terbaru
  /// dari ruang kerja; mode contoh cukup memakai data lokal.
  Future<Map<String, dynamic>?> _freshChapter(int chapterId) async {
    if (_isPreview) return null;
    await _loadWorkspace();
    for (final c in _chapters) {
      if (_i(c['id']) == chapterId) return c;
    }
    return null;
  }

  void _applyLocalItem(
      Map<String, dynamic> chapter, String key, Map<String, dynamic> body) {
    final list = _maps(chapter[key]);
    final id = _i(body['id']);
    if (id > 0) {
      for (final item in list) {
        if (_i(item['id']) == id) item.addAll(body);
      }
    } else {
      final newId =
          list.fold<int>(0, (m, e) => _i(e['id']) > m ? _i(e['id']) : m) + 1;
      list.add({...body, 'id': newId, 'order': list.length + 1});
    }
    chapter[key] = list;
    chapter[key == 'materials' ? 'total_materi' : 'total_soal'] = list.length;
  }

  Future<Map<String, dynamic>?> _saveMaterial(
      Map<String, dynamic> chapter, Map<String, dynamic> body) async {
    if (_isPreview) {
      _applyLocalItem(chapter, 'materials', body);
      return null;
    }
    await _api.saveTeacherBelajarMandiriMaterial(body);
    return _freshChapter(_i(chapter['id']));
  }

  Future<Map<String, dynamic>?> _deleteMaterial(
      Map<String, dynamic> chapter, Map<String, dynamic> material) async {
    if (_isPreview) {
      final list = _maps(chapter['materials'])
        ..removeWhere((m) => _i(m['id']) == _i(material['id']));
      chapter['materials'] = list;
      chapter['total_materi'] = list.length;
      return null;
    }
    await _api.deleteTeacherBelajarMandiriMaterial(_i(material['id']));
    return _freshChapter(_i(chapter['id']));
  }

  Future<Map<String, dynamic>?> _saveQuestion(
      Map<String, dynamic> chapter, Map<String, dynamic> body) async {
    if (_isPreview) {
      _applyLocalItem(chapter, 'questions', body);
      return null;
    }
    await _api.saveTeacherBelajarMandiriQuestion(body);
    return _freshChapter(_i(chapter['id']));
  }

  Future<Map<String, dynamic>?> _deleteQuestion(
      Map<String, dynamic> chapter, Map<String, dynamic> question) async {
    if (_isPreview) {
      final list = _maps(chapter['questions'])
        ..removeWhere((q) => _i(q['id']) == _i(question['id']));
      chapter['questions'] = list;
      chapter['total_soal'] = list.length;
      return null;
    }
    await _api.deleteTeacherBelajarMandiriQuestion(_i(question['id']));
    return _freshChapter(_i(chapter['id']));
  }

  Future<void> _openChapterEditor(Map<String, dynamic> chapter) async {
    final pair = _pair;
    if (pair == null) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _BmChapterEditorScreen(
        chapter: chapter,
        pairLabel: '${_s(pair, ['class_name'], 'Kelas')} • ${_s(pair, [
              'subject_name'
            ], 'Mapel')}',
        onSaveMaterial: (body) => _saveMaterial(chapter, body),
        onDeleteMaterial: (m) => _deleteMaterial(chapter, m),
        onSaveQuestion: (body) => _saveQuestion(chapter, body),
        onDeleteQuestion: (q) => _deleteQuestion(chapter, q),
        onAiDraft: (kind) => _aiDraftFor(kind, chapterId: _i(chapter['id'])),
      ),
    ));
    if (!mounted) return;
    if (_isPreview) {
      setState(() {});
    } else {
      _loadWorkspace();
    }
  }

  // ----- guru: tab Buat Materi -----

  Widget _teacherChapterCard(Map<String, dynamic> chapter, int index) {
    final materialCount =
        chapter['total_materi'] != null || chapter['material_count'] != null
            ? _i(chapter['total_materi'] ?? chapter['material_count'])
            : _maps(chapter['materials']).length;
    final questionCount =
        chapter['total_soal'] != null || chapter['question_count'] != null
            ? _i(chapter['total_soal'] ?? chapter['question_count'])
            : _maps(chapter['questions']).length;
    final passedStudents =
        _i(chapter['siswa_lulus'] ?? chapter['passed_students']);
    return _BmCard(
      onTap: () => _openChapterEditor(chapter),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
                colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
            border: Border.all(color: AppColors.goldLight),
          ),
          child: Text('${index + 1}',
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Colors.white)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_chapterTitleOf(chapter, 'Bab ${index + 1}'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary)),
            if (_s(chapter, ['description']).isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(_s(chapter, ['description']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 7),
            Wrap(spacing: 6, runSpacing: 5, children: [
              _BmChip(Icons.flag_rounded, 'KKM ${_kkmOf(chapter)}',
                  bg: AppColors.goldSoft, fg: AppColors.goldDark),
              _BmChip(
                  _isOpenLock(_lockRawOf(chapter))
                      ? Icons.lock_open_rounded
                      : Icons.lock_rounded,
                  belajarLockModeLabel(_lockRawOf(chapter)),
                  bg: const Color(0xFFEFF6FF),
                  fg: const Color(0xFF1D4ED8)),
              _BmChip(Icons.menu_book_rounded, '$materialCount materi'),
              _BmChip(Icons.quiz_rounded, '$questionCount soal'),
              _BmChip(
                  Icons.emoji_events_rounded, '$passedStudents siswa lulus'),
            ]),
            const SizedBox(height: 6),
            const Text('Ketuk bab untuk mengisi materi & soal kuisnya',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.emeraldDeep)),
          ]),
        ),
        Column(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: 'Edit bab',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit_rounded,
                size: 19, color: AppColors.emeraldDeep),
            onPressed: () => _openChapterForm(chapter: chapter),
          ),
          IconButton(
            tooltip: 'Hapus bab',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline_rounded,
                size: 19, color: Color(0xFFDC2626)),
            onPressed: () => _deleteChapter(chapter),
          ),
        ]),
      ]),
    );
  }

  Widget _buildTab() {
    final chapters = _pairChapters;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _BmHero(
        icon: Icons.edit_note_rounded,
        title: 'Buat bab, materi, dan kuis untuk anak',
        subtitle: 'Tiga langkah mudah: pilih kelas-mapel, buat bab, '
            'lalu isi materi dan soal kuisnya. Boleh dibantu AI.',
      ),
      const SizedBox(height: 14),
      const _BmStepLabel(1, 'Pilih kelas & mata pelajaran'),
      const SizedBox(height: AppSizes.sectionGap),
      _pairPicker(),
      const SizedBox(height: 14),
      const _BmStepLabel(2, 'Buat bab, lalu ketuk bab untuk mengisinya'),
      const SizedBox(height: AppSizes.sectionGap),
      PremiumPrimaryButton(
        label: 'Bab Baru',
        icon: Icons.add_rounded,
        onPressed: () => _openChapterForm(),
      ),
      const SizedBox(height: AppSizes.sectionGap),
      if (chapters.isEmpty)
        const _BmEmpty(
          icon: Icons.auto_stories_rounded,
          title: 'Belum ada bab',
          message: 'Kelas-mapel ini belum punya bab Belajar Mandiri. '
              'Ketuk tombol Bab Baru di atas untuk mulai.',
        )
      else
        for (var idx = 0; idx < chapters.length; idx++) ...[
          _teacherChapterCard(chapters[idx], idx),
          const SizedBox(height: AppSizes.sectionGap),
        ],
    ]);
  }

  // ----- guru: tab Pantau Anak -----

  Future<void> _loadMonitor({bool force = false}) async {
    final pair = _pair;
    if (pair == null) return;
    final key = _keyOfPair(pair);
    if (!force && _monitor != null && _monitorPairKey == key) return;
    setState(() {
      _monLoading = true;
      _monError = null;
    });
    try {
      final data = _isPreview
          ? jsonMap(_preview['monitor'])
          : await _api.getTeacherBelajarMandiriMonitor(
              classId: _i(pair['class_id']),
              subjectId: _i(pair['subject_id']),
            );
      if (!mounted) return;
      setState(() {
        _monitor = data;
        _monitorPairKey = key;
        _monLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _monLoading = false;
        _monError = _errorText(e);
      });
    }
  }

  Widget _statCard(IconData icon, String value, String label) {
    return Expanded(
      child: _BmCard(
        child: Column(children: [
          Icon(icon, size: 20, color: AppColors.goldDark),
          const SizedBox(height: 4),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emeraldDeep)),
          Text(label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 10.5,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary)),
        ]),
      ),
    );
  }

  Widget _monitorTab() {
    final monitor = _monitor;
    final summary = jsonMap(monitor?['summary']);
    final students = _maps(monitor?['students']);
    final chaptersMeta = _maps(monitor?['chapters']);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _BmHero(
        icon: Icons.monitor_heart_rounded,
        title: 'Pantau kemajuan anak',
        subtitle: 'Lihat siapa sudah membaca materi dan lulus kuis '
            'tiap bab. Ketuk nama anak untuk rincian per bab.',
      ),
      const SizedBox(height: 14),
      const _BmStepLabel(1, 'Pilih kelas & mata pelajaran'),
      const SizedBox(height: AppSizes.sectionGap),
      _pairPicker(),
      const SizedBox(height: 14),
      if (_monLoading)
        const _BmLoading('Memuat kemajuan anak…')
      else if (_monError != null)
        _BmError(message: _monError!, onRetry: () => _loadMonitor(force: true))
      else if (monitor == null)
        const _BmEmpty(
          icon: Icons.groups_rounded,
          title: 'Data pantauan belum dimuat',
          message: 'Pilih kelas dan mata pelajaran untuk melihat '
              'kemajuan anak.',
        )
      else ...[
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _statCard(
              Icons.groups_rounded,
              '${_i(summary['total_students'] ?? summary['total_siswa'] ?? summary['students'])}',
              'Siswa'),
          const SizedBox(width: AppSizes.sectionGap),
          _statCard(
              Icons.trending_up_rounded,
              _pctText(_d(summary['class_avg_progress'] ??
                  summary['progress_pct_rata_rata'] ??
                  summary['avg_progress'])),
              'Rata-rata kemajuan'),
          const SizedBox(width: AppSizes.sectionGap),
          _statCard(
              Icons.emoji_events_rounded,
              '${_i(summary['siswa_tuntas'] ?? summary['passed_bab'])}',
              summary['siswa_tuntas'] != null
                  ? 'Siswa tuntas semua bab'
                  : 'Bab lulus (semua anak)'),
        ]),
        const SizedBox(height: 14),
        const _BmStepLabel(2, 'Kemajuan tiap anak'),
        const SizedBox(height: AppSizes.sectionGap),
        if (students.isEmpty)
          const _BmEmpty(
            icon: Icons.groups_rounded,
            title: 'Belum ada siswa',
            message: 'Kelas ini belum punya siswa, atau babnya '
                'belum dibuat. Buat bab dulu di tab Buat Materi.',
          )
        else
          for (final student in students) ...[
            _BmCard(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => _BmMonitorStudentScreen(
                  student: student,
                  chaptersMeta: chaptersMeta,
                ),
              )),
              child: Row(children: [
                PersonAvatar(
                    name: _s(student, ['name', 'nama'], 'Siswa'), size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_s(student, ['name', 'nama'], 'Siswa'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary)),
                        if (_s(student, ['nis']).isNotEmpty)
                          Text('NIS ${_s(student, ['nis'])}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        _BmProgress(_d(student['progress_pct'])),
                      ]),
                ),
                const SizedBox(width: 8),
                Text(_pctText(_d(student['progress_pct'])),
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: AppColors.emeraldDeep)),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted, size: 20),
              ]),
            ),
            const SizedBox(height: AppSizes.sectionGap),
          ],
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: premiumAppBar(
        title: widget.teacherMode ? 'Belajar Mandiri Guru' : 'Belajar Mandiri',
      ),
      body: RefreshIndicator(
        color: AppColors.emeraldDeep,
        onRefresh: () async {
          if (widget.teacherMode) {
            _monitorPairKey = null;
            await _loadWorkspace();
          } else {
            await _loadCatalog();
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePaddingH, 10, AppSizes.pagePaddingH, 24),
          children: [
            widget.teacherMode ? _teacherBody() : _studentBody(),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SISWA: daftar bab satu mata pelajaran
// ============================================================

class _BmSubjectScreen extends StatefulWidget {
  final Map<String, dynamic> subject;
  final Map<String, dynamic>? preview;
  const _BmSubjectScreen({required this.subject, this.preview});

  @override
  State<_BmSubjectScreen> createState() => _BmSubjectScreenState();
}

class _BmSubjectScreenState extends State<_BmSubjectScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _subjectInfo = {};
  List<Map<String, dynamic>> _chapters = [];

  int get _subjectId => _i(widget.subject['subject_id'] ??
      widget.subject['id_mapel'] ??
      widget.subject['id']);
  String get _subjectName => _s(
      _subjectInfo.isEmpty ? widget.subject : _subjectInfo,
      ['subject_name', 'nama_mapel', 'name'],
      'Mata Pelajaran');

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
      Map<String, dynamic> detail;
      final preview = widget.preview;
      if (preview != null) {
        // Hasil parse disimpan di map contoh yang sama agar
        // tanda selesai/hasil kuis lokal tidak hilang.
        final cached = preview['_subjectDetailParsed'];
        if (cached is Map<String, dynamic>) {
          detail = cached;
        } else {
          final byId = jsonMap(preview['subjectDetails']);
          final raw = byId['$_subjectId'] ?? preview['subjectDetail'];
          detail = jsonMap(raw);
          detail['chapters'] = _maps(detail['chapters']);
          preview['_subjectDetailParsed'] = detail;
        }
      } else {
        detail = await ApiClient.instance.getBelajarMandiriChapters(_subjectId);
        detail['chapters'] = _maps(detail['chapters']);
      }
      if (!mounted) return;
      final chapters = _maps(detail['chapters'])
        ..sort((a, b) => _orderOf(a).compareTo(_orderOf(b)));
      detail['chapters'] = chapters;
      setState(() {
        _subjectInfo = jsonMap(detail['subject']).isEmpty
            ? detail
            : jsonMap(detail['subject']);
        _chapters = chapters;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _errorText(e);
      });
    }
  }

  /// Muat ulang detail sesudah kuis/tandai selesai; mengembalikan
  /// bab terbaru (kunci bab berikutnya bisa berubah).
  Future<Map<String, dynamic>?> _reloadChapter(int chapterId) async {
    if (widget.preview != null) {
      for (final c in _chapters) {
        if (_i(c['id']) == chapterId) return c;
      }
      return null;
    }
    await _load();
    for (final c in _chapters) {
      if (_i(c['id']) == chapterId) return c;
    }
    return null;
  }

  Future<void> _openChapter(Map<String, dynamic> chapter) async {
    if (!_unlockedOf(chapter)) {
      final reason = _s(chapter, ['lock_reason']);
      _snack(
          context,
          reason.isNotEmpty
              ? reason
              : 'Bab ini masih terkunci. Luluskan bab sebelumnya dulu ya.');
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _BmChapterScreen(
        chapter: chapter,
        subjectName: _subjectName,
        preview: widget.preview,
        reloadChapter: _reloadChapter,
      ),
    ));
    if (!mounted) return;
    if (widget.preview != null) {
      setState(() {});
    } else {
      _load();
    }
  }

  Widget _chapterCard(Map<String, dynamic> chapter, int index) {
    final unlocked = _unlockedOf(chapter);
    final passed = jsonBool(chapter['is_passed']);
    final best = _bestOf(chapter);
    final attempts = _i(chapter['attempt_count']);
    final materials = _maps(chapter['materials']);
    final totalMaterials = _i(chapter['total_materi']) > 0
        ? _i(chapter['total_materi'])
        : materials.length;
    final doneMaterials = chapter['materi_done'] != null
        ? _i(chapter['materi_done'])
        : materials.where(_completedOf).length;
    final title = _chapterTitleOf(chapter, 'Bab ${index + 1}');
    final desc = _s(chapter, ['description', 'deskripsi']);
    final reason = _s(chapter, ['lock_reason']);
    return _BmCard(
      onTap: () => _openChapter(chapter),
      borderColor: passed ? AppColors.goldMain : null,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: !unlocked
                  ? const [Color(0xFFCBD5E1), Color(0xFF94A3B8)]
                  : passed
                      ? const [AppColors.goldLight, AppColors.goldMain]
                      : const [AppColors.emeraldDeep, AppColors.emeraldLight],
            ),
            border: Border.all(color: AppColors.goldLight),
          ),
          child: !unlocked
              ? const Icon(Icons.lock_rounded, size: 17, color: Colors.white)
              : passed
                  ? const Icon(Icons.check_rounded,
                      size: 19, color: AppColors.emeraldDark)
                  : Text('${index + 1}',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Colors.white)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: unlocked
                        ? AppColors.textPrimary
                        : AppColors.textSecondary)),
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 7),
            Wrap(spacing: 6, runSpacing: 5, children: [
              _BmChip(Icons.flag_rounded, 'KKM ${_kkmOf(chapter)}',
                  bg: AppColors.goldSoft, fg: AppColors.goldDark),
              if (passed)
                _BmChip(Icons.emoji_events_rounded,
                    'Lulus${best == null ? '' : ' • nilai ${_i(best)}'}')
              else if (!unlocked)
                const _BmChip(Icons.lock_rounded, 'Terkunci',
                    bg: Color(0xFFF1F5F9), fg: AppColors.textSecondary)
              else
                const _BmChip(Icons.lock_open_rounded, 'Terbuka'),
              if (totalMaterials > 0)
                _BmChip(Icons.menu_book_rounded,
                    'Materi $doneMaterials/$totalMaterials',
                    bg: const Color(0xFFEFF6FF), fg: const Color(0xFF1D4ED8)),
              if (attempts > 0 && !passed)
                _BmChip(Icons.replay_rounded, 'Sudah coba $attempts kali',
                    bg: const Color(0xFFFFF7ED), fg: const Color(0xFFC2410C)),
            ]),
            if (!unlocked && reason.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(reason,
                  style: const TextStyle(
                      fontSize: 11,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary)),
            ],
          ]),
        ),
        if (unlocked)
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted, size: 20),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final passedCount = _chapters.where((c) => jsonBool(c['is_passed'])).length;
    var teacher = _s(_subjectInfo, ['teacher_name', 'nama_guru']);
    if (teacher.isEmpty) {
      teacher = _s(widget.subject, ['teacher_name', 'nama_guru']);
    }
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: premiumAppBar(title: _subjectName),
      body: RefreshIndicator(
        color: AppColors.emeraldDeep,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
              AppSizes.pagePaddingH, 10, AppSizes.pagePaddingH, 24),
          children: [
            if (_loading)
              const _BmLoading('Memuat bab-babnya…')
            else if (_error != null)
              _BmError(message: _error!, onRetry: _load)
            else ...[
              _BmHero(
                icon: Icons.route_rounded,
                title: _chapters.isEmpty
                    ? 'Bab belum disiapkan'
                    : '$passedCount dari ${_chapters.length} bab lulus',
                subtitle: teacher.isNotEmpty
                    ? 'Guru: $teacher. Bab terbuka satu demi satu; '
                        'lulus kuis membuka bab berikutnya.'
                    : 'Bab terbuka satu demi satu; lulus kuis '
                        'membuka bab berikutnya.',
              ),
              const SizedBox(height: AppSizes.sectionGap),
              if (_chapters.isEmpty)
                const _BmEmpty(
                  icon: Icons.menu_book_rounded,
                  title: 'Belum ada bab',
                  message: 'Guru belum menyiapkan bab untuk mata '
                      'pelajaran ini. Coba cek lagi nanti ya.',
                )
              else
                for (var idx = 0; idx < _chapters.length; idx++) ...[
                  _chapterCard(_chapters[idx], idx),
                  const SizedBox(height: AppSizes.sectionGap),
                ],
            ],
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SISWA: isi satu bab (materi + kuis)
// ============================================================

class _BmChapterScreen extends StatefulWidget {
  final Map<String, dynamic> chapter;
  final String subjectName;
  final Map<String, dynamic>? preview;
  final Future<Map<String, dynamic>?> Function(int chapterId) reloadChapter;
  const _BmChapterScreen({
    required this.chapter,
    required this.subjectName,
    required this.preview,
    required this.reloadChapter,
  });

  @override
  State<_BmChapterScreen> createState() => _BmChapterScreenState();
}

class _BmChapterScreenState extends State<_BmChapterScreen> {
  late Map<String, dynamic> _chapter = widget.chapter;
  bool get _isPreview => widget.preview != null;

  @override
  void initState() {
    super.initState();
    _normalize();
  }

  /// Materi/soal dinormalisasi SEKALI ke map yang sama, supaya
  /// tanda selesai dan hasil kuis lokal tidak hilang karena
  /// salinan map baru tiap getter dipanggil.
  void _normalize() {
    _chapter['materials'] = _maps(_chapter['materials'])
      ..sort((a, b) => _orderOf(a).compareTo(_orderOf(b)));
    _chapter['questions'] = _maps(_chapter['questions'])
      ..sort((a, b) => _orderOf(a).compareTo(_orderOf(b)));
  }

  List<Map<String, dynamic>> get _materials =>
      (_chapter['materials'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get _questions =>
      (_chapter['questions'] as List).cast<Map<String, dynamic>>();

  Future<void> _refreshChapter() async {
    final fresh = await widget.reloadChapter(_i(_chapter['id']));
    if (!mounted || fresh == null) return;
    setState(() {
      _chapter = fresh;
      _normalize();
    });
  }

  Future<void> _markDone(Map<String, dynamic> material) async {
    if (_isPreview) {
      material['completed'] = true;
      material['is_completed'] = true;
      if (mounted) setState(() {});
      return;
    }
    await ApiClient.instance.markBelajarMandiriMaterialDone(_i(material['id']));
    await _refreshChapter();
  }

  Future<void> _openMaterial(Map<String, dynamic> material) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _BmMaterialScreen(
        material: material,
        chapterTitle: _s(_chapter, ['title'], 'Bab'),
        onMarkDone: () => _markDone(material),
      ),
    ));
    if (mounted) setState(() {});
  }

  Future<Map<String, dynamic>> _submitQuiz(Map<String, String> answers) async {
    if (_isPreview) {
      final result = jsonMap(widget.preview!['quizResult']);
      if (result.isEmpty) {
        throw ApiException('Hasil kuis contoh belum tersedia.');
      }
      // Contoh: bab dianggap lulus/belum sesuai hasil contoh.
      _chapter['is_passed'] = jsonBool(result['is_lulus'] ?? result['passed']);
      _chapter['best_nilai'] = result['nilai'] ?? result['score'];
      _chapter['attempt_count'] = _i(_chapter['attempt_count']) + 1;
      return result;
    }
    return ApiClient.instance
        .submitBelajarMandiriQuiz(_i(_chapter['id']), answers);
  }

  Future<void> _openQuiz() async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _BmQuizScreen(
          chapter: _chapter,
          questions: _questions,
          onSubmit: _submitQuiz,
        ),
      ),
    );
    if (!mounted) return;
    if (submitted == true) {
      if (_isPreview) {
        setState(() {});
      } else {
        await _refreshChapter();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _chapterTitleOf(_chapter);
    final desc = _s(_chapter, ['description', 'deskripsi']);
    final passed = jsonBool(_chapter['is_passed']);
    final best = _bestOf(_chapter);
    final attempts = _i(_chapter['attempt_count']);
    final materials = _materials;
    final questions = _questions;
    final doneMaterials = materials.where(_completedOf).length;
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: premiumAppBar(title: title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSizes.pagePaddingH, 10, AppSizes.pagePaddingH, 24),
        children: [
          _BmHero(
            icon: passed
                ? Icons.emoji_events_rounded
                : Icons.auto_stories_rounded,
            title: title,
            subtitle: desc.isNotEmpty
                ? desc
                : 'Baca materinya, lalu kerjakan kuisnya. '
                    'Nilai minimal lulus (KKM) ${_i(_chapter['kkm'])}.',
          ),
          const SizedBox(height: AppSizes.sectionGap),
          Wrap(spacing: 6, runSpacing: 5, children: [
            _BmChip(Icons.flag_rounded, 'KKM ${_kkmOf(_chapter)}',
                bg: AppColors.goldSoft, fg: AppColors.goldDark),
            if (passed)
              _BmChip(Icons.check_circle_rounded,
                  'Sudah lulus${best == null ? '' : ' • nilai terbaik ${_i(best)}'}')
            else if (best != null)
              _BmChip(Icons.scoreboard_rounded,
                  'Nilai terbaik ${_i(best)} • belum lulus',
                  bg: const Color(0xFFFFF7ED), fg: const Color(0xFFC2410C)),
            if (attempts > 0)
              _BmChip(Icons.replay_rounded, 'Kuis dikerjakan $attempts kali',
                  bg: const Color(0xFFEFF6FF), fg: const Color(0xFF1D4ED8)),
          ]),
          const SizedBox(height: 14),
          const _BmStepLabel(1, 'Baca materinya'),
          const SizedBox(height: AppSizes.sectionGap),
          if (materials.isEmpty)
            const _BmEmpty(
              icon: Icons.menu_book_rounded,
              title: 'Materi belum ada',
              message: 'Guru belum mengisi materi bab ini.',
            )
          else ...[
            Text('$doneMaterials dari ${materials.length} materi selesai',
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            for (final material in materials) ...[
              _BmCard(
                onTap: () => _openMaterial(material),
                child: Row(children: [
                  Icon(
                    _completedOf(material)
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: _completedOf(material)
                        ? AppColors.emeraldLight
                        : AppColors.textMuted,
                    size: 22,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              _s(material, ['title', 'judul', 'judul_materi'],
                                  'Materi'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary)),
                          Text(
                              _completedOf(material)
                                  ? 'Sudah selesai dibaca'
                                  : 'Ketuk untuk membaca',
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                        ]),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.textMuted, size: 20),
                ]),
              ),
              const SizedBox(height: AppSizes.sectionGap),
            ],
          ],
          const SizedBox(height: 6),
          const _BmStepLabel(2, 'Kerjakan kuisnya'),
          const SizedBox(height: AppSizes.sectionGap),
          if (questions.isEmpty)
            const _BmEmpty(
              icon: Icons.quiz_rounded,
              title: 'Kuis belum ada',
              message: 'Guru belum membuat soal kuis bab ini. '
                  'Baca materinya dulu ya.',
            )
          else
            _BmCard(
              borderColor: AppColors.goldMain,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      const Icon(Icons.quiz_rounded,
                          color: AppColors.goldDark, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${questions.length} soal pilihan ganda • '
                          'lulus bila nilai minimal ${_kkmOf(_chapter)}',
                          style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    const Text(
                      'Jawab semua soal, lalu kirim. Nilai langsung '
                      'keluar; belum lulus boleh coba lagi.',
                      style: TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 10),
                    PremiumPrimaryButton(
                      label: attempts > 0 ? 'Kerjakan Kuis Lagi' : 'Mulai Kuis',
                      icon: Icons.play_arrow_rounded,
                      onPressed: _openQuiz,
                    ),
                  ]),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// SISWA: baca satu materi
// ============================================================

class _BmMaterialScreen extends StatefulWidget {
  final Map<String, dynamic> material;
  final String chapterTitle;
  final Future<void> Function() onMarkDone;
  const _BmMaterialScreen({
    required this.material,
    required this.chapterTitle,
    required this.onMarkDone,
  });

  @override
  State<_BmMaterialScreen> createState() => _BmMaterialScreenState();
}

class _BmMaterialScreenState extends State<_BmMaterialScreen> {
  late bool _done = _completedOf(widget.material);
  bool _saving = false;

  Future<void> _mark() async {
    if (_done || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.onMarkDone();
      if (!mounted) return;
      setState(() {
        _done = true;
        _saving = false;
      });
      _snack(context, 'Materi ditandai selesai. Kerja bagus!');
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _snack(context, 'Belum bisa menandai selesai. ${_errorText(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final title =
        _s(widget.material, ['title', 'judul', 'judul_materi'], 'Materi');
    final body = stripHtml(widget.material['body'] ?? widget.material['isi']);
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: premiumAppBar(title: title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSizes.pagePaddingH, 10, AppSizes.pagePaddingH, 24),
        children: [
          _BmHero(
            icon: Icons.menu_book_rounded,
            title: title,
            subtitle: widget.chapterTitle,
          ),
          const SizedBox(height: AppSizes.sectionGap),
          _BmCard(
            child: body.isEmpty
                ? const Text(
                    'Isi materi belum diisi guru.',
                    style: TextStyle(
                        fontSize: 12.5, color: AppColors.textSecondary),
                  )
                : SelectableText(
                    body,
                    style: const TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: AppColors.textPrimary),
                  ),
          ),
          const SizedBox(height: 14),
          PremiumPrimaryButton(
            label: _done ? 'Sudah Selesai' : 'Tandai Selesai',
            icon: _done ? Icons.check_circle_rounded : Icons.check_rounded,
            loading: _saving,
            onPressed: _done ? null : _mark,
          ),
          if (!_done) ...[
            const SizedBox(height: 6),
            const Text(
              'Tekan tombol ini sesudah selesai membaca, supaya '
              'gurumu tahu kemajuanmu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 11, height: 1.35, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// SISWA: kuis pilihan ganda + hasil
// ============================================================

class _BmQuizScreen extends StatefulWidget {
  final Map<String, dynamic> chapter;
  final List<Map<String, dynamic>> questions;
  final Future<Map<String, dynamic>> Function(Map<String, String> answers)
      onSubmit;
  const _BmQuizScreen({
    required this.chapter,
    required this.questions,
    required this.onSubmit,
  });

  @override
  State<_BmQuizScreen> createState() => _BmQuizScreenState();
}

class _BmQuizScreenState extends State<_BmQuizScreen> {
  final Map<int, String> _answers = {};
  bool _submitting = false;
  Map<String, dynamic>? _result;

  int get _answered => _answers.length;
  bool get _allAnswered => _answered >= widget.questions.length;

  Future<void> _submit() async {
    if (!_allAnswered || _submitting) return;
    setState(() => _submitting = true);
    try {
      final result = await widget.onSubmit({
        for (final entry in _answers.entries) '${entry.key}': entry.value,
      });
      if (!mounted) return;
      setState(() {
        _result = result;
        _submitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _snack(context, 'Jawaban belum terkirim. ${_errorText(e)}');
    }
  }

  Widget _optionRow(int questionId, String letter, String text) {
    final selected = _answers[questionId] == letter;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _answers[questionId] = letter),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? AppColors.emeraldSoft : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.emeraldDeep : AppColors.borderLight,
                width: selected ? 1.6 : 0.9,
              ),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: selected
                      ? const LinearGradient(colors: [
                          AppColors.emeraldDeep,
                          AppColors.emeraldLight
                        ])
                      : null,
                  color: selected ? null : Colors.white,
                  border: Border.all(
                      color: selected
                          ? AppColors.goldLight
                          : AppColors.borderLight),
                ),
                child: Text(letter.toUpperCase(),
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                        color:
                            selected ? Colors.white : AppColors.textSecondary)),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(text,
                    style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        color: AppColors.textPrimary)),
              ),
              if (selected)
                const Icon(Icons.check_circle_rounded,
                    size: 18, color: AppColors.emeraldDeep),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _questionCard(Map<String, dynamic> question, int index) {
    final id = _i(question['id']);
    final options = jsonMap(question['options']);
    for (final letter in const ['a', 'b', 'c', 'd', 'e']) {
      options[letter] ??= question['opsi_$letter'];
    }
    return _BmCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.goldLight),
            ),
            child: Text('Soal ${index + 1}',
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AppColors.goldDark)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(_s(question, ['question', 'soal'], 'Soal'),
                style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
          ),
        ]),
        for (final letter in const ['a', 'b', 'c', 'd', 'e'])
          if (stripHtmlInline(options[letter]).isNotEmpty)
            _optionRow(id, letter, stripHtmlInline(options[letter])),
      ]),
    );
  }

  Widget _resultView(Map<String, dynamic> result) {
    // Alias server: nilai/benar/is_lulus/attempt_ke/total_soal.
    final score = _i(result['nilai'] ?? result['score']);
    final correct = _i(result['benar'] ?? result['correct']);
    final total = _i(result['total'] ?? result['total_soal']);
    final kkm =
        _i(result['kkm']) > 0 ? _i(result['kkm']) : _kkmOf(widget.chapter);
    final passed = jsonBool(
        result['is_lulus'] ?? result['passed'] ?? result['status_lulus']);
    final attempt = _i(result['attempt_ke'] ?? result['attempt']);
    final details = _maps(result['details'] ?? result['pembahasan']);
    final questionById = {
      for (final q in widget.questions) _i(q['id']): q,
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _BmCard(
        borderColor: passed ? AppColors.goldMain : const Color(0xFFFDBA74),
        child: Column(children: [
          Container(
            width: 92,
            height: 92,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: passed
                    ? const [AppColors.goldLight, AppColors.goldMain]
                    : const [Color(0xFFFFEDD5), Color(0xFFFDBA74)],
              ),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.goldMain.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('$score',
                  style: const TextStyle(
                      fontSize: 30,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emeraldDark)),
              const Text('nilai',
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.emeraldDark)),
            ]),
          ),
          const SizedBox(height: 10),
          Text(passed ? 'Lulus! Kerja bagus' : 'Belum lulus, tetap semangat',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text(
            passed
                ? 'Kamu menjawab benar $correct dari $total soal dan '
                    'melewati KKM $kkm. Bab berikutnya sudah terbuka.'
                : 'Kamu menjawab benar $correct dari $total soal. '
                    'Nilai minimal lulus (KKM) $kkm. Baca lagi '
                    'materinya, lalu coba lagi ya.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 12, height: 1.45, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            alignment: WrapAlignment.center,
            children: [
              _BmChip(Icons.check_circle_rounded, 'Benar $correct/$total'),
              _BmChip(Icons.flag_rounded, 'KKM $kkm',
                  bg: AppColors.goldSoft, fg: AppColors.goldDark),
              if (attempt > 0)
                _BmChip(Icons.replay_rounded, 'Percobaan ke-$attempt',
                    bg: const Color(0xFFEFF6FF), fg: const Color(0xFF1D4ED8)),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('Pembahasan',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary)),
            ),
            for (final detail in details) ...[
              const SizedBox(height: 8),
              Builder(builder: (context) {
                final qid = _i(detail['question_id'] ?? detail['soal_id']);
                final question = questionById[qid];
                final isCorrect =
                    jsonBool(detail['is_correct'] ?? detail['benar']);
                final key =
                    '${detail['correct_answer'] ?? detail['kunci'] ?? ''}'
                        .trim()
                        .toUpperCase();
                final explanation = _s(detail, ['explanation', 'pembahasan']);
                return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isCorrect
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        size: 18,
                        color: isCorrect
                            ? AppColors.emeraldLight
                            : const Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                question == null
                                    ? 'Soal'
                                    : _s(
                                        question, ['question', 'soal'], 'Soal'),
                                style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary),
                              ),
                              Text(
                                [
                                  if (key.isNotEmpty) 'Kunci: $key',
                                  if (explanation.isNotEmpty) explanation,
                                ].join(' • '),
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    height: 1.4,
                                    color: AppColors.textSecondary),
                              ),
                            ]),
                      ),
                    ]);
              }),
            ],
          ],
        ]),
      ),
      const SizedBox(height: 14),
      PremiumPrimaryButton(
        label: 'Kembali ke Bab',
        icon: Icons.arrow_back_rounded,
        onPressed: () => Navigator.of(context).pop(true),
      ),
      if (!passed) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _result = null;
            _answers.clear();
          }),
          icon: const Icon(Icons.replay_rounded, size: 17),
          label: const Text('Coba Lagi Sekarang'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, AppSizes.buttonHeight),
            foregroundColor: AppColors.emeraldDeep,
            side: const BorderSide(color: AppColors.emeraldDeep),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.buttonRadius)),
            textStyle: const TextStyle(
                fontSize: AppSizes.buttonFont, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final title = _s(widget.chapter, ['title'], 'Kuis Bab');
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: premiumAppBar(title: 'Kuis: $title'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSizes.pagePaddingH, 10, AppSizes.pagePaddingH, 24),
        children: [
          if (_result != null)
            _resultView(_result!)
          else ...[
            _BmHero(
              icon: Icons.quiz_rounded,
              title: 'Jawab semua soal, lalu kirim',
              subtitle: 'Sudah dijawab $_answered dari '
                  '${widget.questions.length} soal • '
                  'lulus bila nilai minimal ${_kkmOf(widget.chapter)}.',
            ),
            const SizedBox(height: AppSizes.sectionGap),
            _BmProgress(widget.questions.isEmpty
                ? 0
                : _answered * 100 / widget.questions.length),
            const SizedBox(height: 12),
            for (var idx = 0; idx < widget.questions.length; idx++) ...[
              _questionCard(widget.questions[idx], idx),
              const SizedBox(height: AppSizes.sectionGap),
            ],
            const SizedBox(height: 6),
            PremiumPrimaryButton(
              label: _allAnswered
                  ? 'Kirim Jawaban'
                  : 'Jawab Semua Soal Dulu ($_answered/${widget.questions.length})',
              icon: Icons.send_rounded,
              loading: _submitting,
              onPressed: _allAnswered ? _submit : null,
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// GURU: rincian kemajuan satu anak per bab
// ============================================================

class _BmMonitorStudentScreen extends StatelessWidget {
  final Map<String, dynamic> student;
  final List<Map<String, dynamic>> chaptersMeta;
  const _BmMonitorStudentScreen(
      {required this.student, required this.chaptersMeta});

  @override
  Widget build(BuildContext context) {
    final name = _s(student, ['name', 'nama'], 'Siswa');
    final rows = _maps(student['chapters']);
    final byId = {
      for (final c in chaptersMeta) _i(c['chapter_id'] ?? c['id']): c
    };
    // Urutkan mengikuti urutan bab; bab tanpa baris kemajuan
    // tetap ditampilkan sebagai belum mulai.
    final ordered = [...chaptersMeta]
      ..sort((a, b) => _orderOf(a).compareTo(_orderOf(b)));
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: premiumAppBar(title: name),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSizes.pagePaddingH, 10, AppSizes.pagePaddingH, 24),
        children: [
          _BmHero(
            icon: Icons.person_rounded,
            title: name,
            subtitle: _s(student, ['nis']).isNotEmpty
                ? 'NIS ${_s(student, ['nis'])} • kemajuan keseluruhan '
                    '${_pctText(_d(student['progress_pct']))}'
                : 'Kemajuan keseluruhan '
                    '${_pctText(_d(student['progress_pct']))}',
          ),
          const SizedBox(height: AppSizes.sectionGap),
          _BmProgress(_d(student['progress_pct'])),
          const SizedBox(height: 14),
          if (ordered.isEmpty && rows.isEmpty)
            const _BmEmpty(
              icon: Icons.auto_stories_rounded,
              title: 'Belum ada bab',
              message: 'Bab Belajar Mandiri kelas ini belum dibuat.',
            )
          else
            for (var idx = 0; idx < ordered.length; idx++) ...[
              Builder(builder: (context) {
                final meta = ordered[idx];
                Map<String, dynamic> row = {};
                for (final r in rows) {
                  if (_i(r['chapter_id']) ==
                      _i(meta['chapter_id'] ?? meta['id'])) {
                    row = r;
                  }
                }
                final passed =
                    jsonBool(row['lulus'] ?? row['passed'] ?? row['is_passed']);
                final best = row['best_nilai'] ?? row['best_score'];
                final attempts = _i(
                    row['attempt'] ?? row['attempt_count'] ?? row['attempts']);
                final done = _i(row['materi_done'] ?? row['material_done']);
                final total = _i(row['total_materi'] ?? row['material_total']);
                return _BmCard(
                  borderColor: passed ? AppColors.goldMain : null,
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: passed
                                  ? const [
                                      AppColors.goldLight,
                                      AppColors.goldMain
                                    ]
                                  : const [
                                      AppColors.emeraldDeep,
                                      AppColors.emeraldLight
                                    ],
                            ),
                            border: Border.all(color: AppColors.goldLight),
                          ),
                          child: passed
                              ? const Icon(Icons.check_rounded,
                                  size: 18, color: AppColors.emeraldDark)
                              : Text('${idx + 1}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    _s(meta, ['title', 'judul_bab'],
                                        _s(row, ['title'], 'Bab ${idx + 1}')),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.textPrimary)),
                                const SizedBox(height: 6),
                                Wrap(spacing: 6, runSpacing: 5, children: [
                                  _BmChip(Icons.menu_book_rounded,
                                      'Materi $done/$total selesai'),
                                  _BmChip(
                                      Icons.quiz_rounded,
                                      best == null
                                          ? 'Kuis belum dikerjakan'
                                          : 'Nilai kuis terbaik ${_i(best)}',
                                      bg: const Color(0xFFEFF6FF),
                                      fg: const Color(0xFF1D4ED8)),
                                  if (attempts > 0)
                                    _BmChip(Icons.replay_rounded,
                                        'Mencoba $attempts kali',
                                        bg: const Color(0xFFFFF7ED),
                                        fg: const Color(0xFFC2410C)),
                                  if (passed)
                                    const _BmChip(
                                        Icons.emoji_events_rounded, 'Lulus')
                                  else
                                    const _BmChip(
                                        Icons.hourglass_bottom_rounded,
                                        'Belum lulus',
                                        bg: Color(0xFFF1F5F9),
                                        fg: AppColors.textSecondary),
                                ]),
                              ]),
                        ),
                      ]),
                );
              }),
              const SizedBox(height: AppSizes.sectionGap),
            ],
          if (ordered.isEmpty && rows.isNotEmpty)
            for (final row in rows) ...[
              _BmCard(
                child: Text(
                  '${_s(byId[_i(row['chapter_id'])] ?? {}, [
                        'title'
                      ], 'Bab')} • '
                  'materi ${_i(row['materi_done'] ?? row['material_done'])}/${_i(row['total_materi'] ?? row['material_total'])} • '
                  '${jsonBool(row['lulus'] ?? row['passed']) ? 'lulus' : 'belum lulus'}',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(height: AppSizes.sectionGap),
            ],
        ],
      ),
    );
  }
}

// ============================================================
// GURU: isi satu bab (materi + soal kuis)
// ============================================================

typedef _BmItemSaver = Future<Map<String, dynamic>?> Function(
    Map<String, dynamic> body);
typedef _BmItemDeleter = Future<Map<String, dynamic>?> Function(
    Map<String, dynamic> item);

class _BmChapterEditorScreen extends StatefulWidget {
  final Map<String, dynamic> chapter;
  final String pairLabel;
  final _BmItemSaver onSaveMaterial;
  final _BmItemDeleter onDeleteMaterial;
  final _BmItemSaver onSaveQuestion;
  final _BmItemDeleter onDeleteQuestion;
  final Future<Map<String, dynamic>> Function(String topic) Function(
      String kind) onAiDraft;
  const _BmChapterEditorScreen({
    required this.chapter,
    required this.pairLabel,
    required this.onSaveMaterial,
    required this.onDeleteMaterial,
    required this.onSaveQuestion,
    required this.onDeleteQuestion,
    required this.onAiDraft,
  });

  @override
  State<_BmChapterEditorScreen> createState() => _BmChapterEditorScreenState();
}

class _BmChapterEditorScreenState extends State<_BmChapterEditorScreen> {
  late final Map<String, dynamic> _chapter = widget.chapter;

  @override
  void initState() {
    super.initState();
    _normalize();
  }

  void _normalize() {
    _chapter['materials'] = _maps(_chapter['materials'])
      ..sort((a, b) => _orderOf(a).compareTo(_orderOf(b)));
    _chapter['questions'] = _maps(_chapter['questions'])
      ..sort((a, b) => _orderOf(a).compareTo(_orderOf(b)));
  }

  List<Map<String, dynamic>> get _materials => _maps(_chapter['materials']);
  List<Map<String, dynamic>> get _questions => _maps(_chapter['questions']);

  void _applyFresh(Map<String, dynamic>? fresh) {
    if (fresh != null && !identical(fresh, _chapter)) {
      _chapter
        ..clear()
        ..addAll(fresh);
    }
    _normalize();
    if (mounted) setState(() {});
  }

  Future<void> _openMaterialForm({Map<String, dynamic>? material}) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => _BmMaterialForm(
        chapter: _chapter,
        material: material,
        onSave: (body) async {
          final fresh = await widget.onSaveMaterial(body);
          _applyFresh(fresh);
        },
        onAiDraft: widget.onAiDraft('materi'),
      ),
    ));
    if (saved == true && mounted) {
      setState(() {});
      _snack(context,
          material == null ? 'Materi tersimpan.' : 'Materi berhasil diubah.');
    }
  }

  Future<void> _openQuestionForm({Map<String, dynamic>? question}) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => _BmQuestionForm(
        chapter: _chapter,
        question: question,
        onSave: (body) async {
          final fresh = await widget.onSaveQuestion(body);
          _applyFresh(fresh);
        },
        onAiDraft: widget.onAiDraft('soal'),
      ),
    ));
    if (saved == true && mounted) {
      setState(() {});
      _snack(context,
          question == null ? 'Soal tersimpan.' : 'Soal berhasil diubah.');
    }
  }

  Future<void> _deleteMaterial(Map<String, dynamic> material) async {
    final ok = await _confirmDelete(
        context,
        'Hapus materi ini?',
        'Materi "${_s(material, [
              'title'
            ], 'Tanpa judul')}" akan dihapus dari bab ini.');
    if (!ok || !mounted) return;
    try {
      _applyFresh(await widget.onDeleteMaterial(material));
      if (mounted) _snack(context, 'Materi berhasil dihapus.');
    } catch (e) {
      if (mounted) _snack(context, 'Belum bisa menghapus. ${_errorText(e)}');
    }
  }

  Future<void> _deleteQuestion(Map<String, dynamic> question) async {
    final ok = await _confirmDelete(
        context, 'Hapus soal ini?', 'Soal ini akan dihapus dari kuis bab ini.');
    if (!ok || !mounted) return;
    try {
      _applyFresh(await widget.onDeleteQuestion(question));
      if (mounted) _snack(context, 'Soal berhasil dihapus.');
    } catch (e) {
      if (mounted) _snack(context, 'Belum bisa menghapus. ${_errorText(e)}');
    }
  }

  Widget _sectionHeader(
      int step, String title, String addLabel, VoidCallback onAdd) {
    return Row(children: [
      Expanded(child: _BmStepLabel(step, title)),
      const SizedBox(width: 8),
      FilledButton.icon(
        onPressed: onAdd,
        icon: const Icon(Icons.add_rounded, size: 16),
        label: Text(addLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.emeraldDeep,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
              side: const BorderSide(color: AppColors.goldLight)),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    ]);
  }

  Widget _itemActions(VoidCallback onEdit, VoidCallback onDelete) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        tooltip: 'Edit',
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.edit_rounded,
            size: 19, color: AppColors.emeraldDeep),
        onPressed: onEdit,
      ),
      IconButton(
        tooltip: 'Hapus',
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.delete_outline_rounded,
            size: 19, color: Color(0xFFDC2626)),
        onPressed: onDelete,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final title = _chapterTitleOf(_chapter);
    final materials = _materials;
    final questions = _questions;
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: premiumAppBar(title: title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSizes.pagePaddingH, 10, AppSizes.pagePaddingH, 24),
        children: [
          _BmHero(
            icon: Icons.auto_stories_rounded,
            title: title,
            subtitle: '${widget.pairLabel} • KKM ${_kkmOf(_chapter)} • '
                'kunci ${belajarLockModeLabel(_lockRawOf(_chapter)).toLowerCase()} • '
                '${_i(_chapter['siswa_lulus'] ?? _chapter['passed_students'])} siswa lulus',
          ),
          const SizedBox(height: 14),
          _sectionHeader(1, 'Materi bacaan anak', 'Tambah Materi',
              () => _openMaterialForm()),
          const SizedBox(height: AppSizes.sectionGap),
          if (materials.isEmpty)
            const _BmEmpty(
              icon: Icons.menu_book_rounded,
              title: 'Belum ada materi',
              message: 'Ketuk Tambah Materi, tulis judul dan isinya. '
                  'Bisa juga minta draf AI lalu diperiksa dulu.',
            )
          else
            for (final material in materials) ...[
              _BmCard(
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.menu_book_rounded,
                          size: 21, color: AppColors.emeraldDeep),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  _s(
                                      material,
                                      ['title', 'judul', 'judul_materi'],
                                      'Materi'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.textPrimary)),
                              if (stripHtmlInline(material['body'])
                                  .isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(stripHtmlInline(material['body']),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        height: 1.35,
                                        color: AppColors.textSecondary)),
                              ],
                            ]),
                      ),
                      _itemActions(() => _openMaterialForm(material: material),
                          () => _deleteMaterial(material)),
                    ]),
              ),
              const SizedBox(height: AppSizes.sectionGap),
            ],
          const SizedBox(height: 6),
          _sectionHeader(
              2, 'Soal kuis bab ini', 'Tambah Soal', () => _openQuestionForm()),
          const SizedBox(height: AppSizes.sectionGap),
          if (questions.isEmpty)
            const _BmEmpty(
              icon: Icons.quiz_rounded,
              title: 'Belum ada soal kuis',
              message: 'Ketuk Tambah Soal, tulis soal, empat pilihan, '
                  'dan kunci jawabannya. Anak lulus bila nilainya '
                  'mencapai KKM.',
            )
          else
            for (var idx = 0; idx < questions.length; idx++) ...[
              Builder(builder: (context) {
                final question = questions[idx];
                final options = jsonMap(question['options']);
                for (final letter in const ['a', 'b', 'c', 'd', 'e']) {
                  options[letter] ??= question['opsi_$letter'];
                }
                final answer =
                    '${question['answer'] ?? question['kunci'] ?? ''}'
                        .trim()
                        .toLowerCase();
                final answerText = stripHtmlInline(options[answer]);
                return _BmCard(
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.goldSoft,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: AppColors.goldLight),
                          ),
                          child: Text('Soal ${idx + 1}',
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.goldDark)),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_s(question, ['question', 'soal'], 'Soal'),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        height: 1.4,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary)),
                                const SizedBox(height: 6),
                                Wrap(spacing: 6, runSpacing: 5, children: [
                                  _BmChip(
                                      Icons.key_rounded,
                                      'Kunci ${answer.toUpperCase()}'
                                      '${answerText.isEmpty ? '' : ': $answerText'}'),
                                ]),
                                if (_s(question, ['explanation', 'pembahasan'])
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  Text(
                                      'Pembahasan: '
                                      '${_s(question, [
                                            'explanation',
                                            'pembahasan'
                                          ])}',
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          height: 1.35,
                                          color: AppColors.textSecondary)),
                                ],
                              ]),
                        ),
                        _itemActions(
                            () => _openQuestionForm(question: question),
                            () => _deleteQuestion(question)),
                      ]),
                );
              }),
              const SizedBox(height: AppSizes.sectionGap),
            ],
        ],
      ),
    );
  }
}

// ============================================================
// GURU: form premium (bab / materi / soal) + draf AI
// ============================================================

/// Minta topik draf AI; kosong berarti batal.
Future<String?> _askAiTopic(BuildContext context, String initial) async {
  final controller = TextEditingController(text: initial);
  final topic = await showDialog<String>(
    context: context,
    builder: (dialogContext) => PremiumDialog(
      icon: Icons.auto_awesome_rounded,
      title: 'Buatkan Draf AI',
      subtitle: 'Tulis topiknya. AI mengisi form; periksa dan ubah '
          'dulu sebelum Anda simpan.',
      primaryLabel: 'Buatkan Draf',
      primaryIcon: Icons.auto_awesome_rounded,
      onPrimary: () {
        final value = controller.text.trim();
        if (value.isEmpty) return;
        Navigator.pop(dialogContext, value);
      },
      child: TextField(
        controller: controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: premiumFieldDecoration(
          label: 'Topik',
          icon: Icons.lightbulb_rounded,
          hint: 'Mis. Pengkabelan UTP straight dan cross',
        ),
      ),
    ),
  );
  // Dialog masih beranimasi keluar; buang controller sesudahnya
  // agar tidak dipakai sesudah dispose.
  Future<void>.delayed(const Duration(milliseconds: 400), controller.dispose);
  return topic;
}

/// Kerangka form guru: kepala premium, kartu draf AI, isian,
/// tombol simpan. Draf AI tidak pernah tersimpan sendiri.
class _BmFormScaffold extends StatelessWidget {
  final String appBarTitle;
  final IconData headerIcon;
  final String headerTitle;
  final String headerSubtitle;
  final List<Widget> children;
  final String saveLabel;
  final bool saving;
  final bool aiLoading;
  final VoidCallback onSave;
  final VoidCallback onAi;

  /// Isian berubah dari awal: tombol kembali wajib konfirmasi
  /// dulu, jangan hilang diam-diam (tes Vivo 2026-12-25).
  final bool dirty;
  final String dirtyWhat;
  const _BmFormScaffold({
    required this.appBarTitle,
    required this.headerIcon,
    required this.headerTitle,
    required this.headerSubtitle,
    required this.children,
    required this.saveLabel,
    required this.saving,
    required this.aiLoading,
    required this.onSave,
    required this.onAi,
    this.dirty = false,
    this.dirtyWhat = 'Isian form ini',
  });

  Future<void> _confirmLeave(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => PremiumDialog(
        icon: Icons.exit_to_app_rounded,
        title: 'Keluar tanpa menyimpan?',
        subtitle: '$dirtyWhat sudah diubah tetapi belum tersimpan. '
            'Kalau keluar sekarang, isian itu hilang.',
        primaryLabel: 'Ya, Keluar',
        primaryIcon: Icons.exit_to_app_rounded,
        danger: true,
        cancelLabel: 'Tetap di Sini',
        onPrimary: () => Navigator.pop(dialogContext, true),
        child: const Text(
          'Tekan Tetap di Sini lalu tombol simpan bila isian '
          'ingin disimpan.',
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ),
    );
    if (ok == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // Ruang bawah mengikuti keyboard: tombol simpan dan field
    // terakhir tetap bisa digulir ke atas keyboard, layout
    // tidak bergeser/menyatu saat soal jadi dua baris.
    final keyboardBottom = MediaQuery.of(context).viewInsets.bottom;
    return PopScope(
      canPop: !dirty && !saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && dirty && !saving) _confirmLeave(context);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: AppColors.surfaceBg,
        appBar: premiumAppBar(title: appBarTitle),
        body: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(AppSizes.pagePaddingH, 12,
              AppSizes.pagePaddingH, 24 + keyboardBottom),
          children: [
            PremiumFormHeader(
                icon: headerIcon, title: headerTitle, subtitle: headerSubtitle),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(AppSizes.cardPadding),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(AppSizes.cardRadius),
                border: Border.all(color: AppColors.goldLight),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 18, color: AppColors.goldDark),
                      SizedBox(width: 7),
                      Expanded(
                        child: Text('Dibantu AI, tetap Anda yang memeriksa',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary)),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    const Text(
                      'Draf AI hanya mengisi form di bawah. Ubah seperlunya, '
                      'lalu tekan simpan. Belum tersimpan sebelum Anda simpan.',
                      style: TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 9),
                    OutlinedButton.icon(
                      onPressed: aiLoading || saving ? null : onAi,
                      icon: aiLoading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppColors.goldDark))
                          : const Icon(Icons.auto_awesome_rounded, size: 17),
                      label: Text(aiLoading
                          ? 'AI sedang membuat draf…'
                          : 'Buatkan Draf AI'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.buttonHeight),
                        foregroundColor: AppColors.goldDark,
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.goldMain),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSizes.buttonRadius)),
                        textStyle: const TextStyle(
                            fontSize: AppSizes.buttonFont,
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                  ]),
            ),
            const SizedBox(height: 14),
            ...children,
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: saveLabel,
              icon: Icons.save_rounded,
              loading: saving,
              onPressed: saving ? null : onSave,
            ),
          ],
        ),
      ),
    );
  }
}

/// Perilaku bersama form: simpan + draf AI dengan pesan jujur.
mixin _BmFormState<T extends StatefulWidget> on State<T> {
  bool saving = false;
  bool aiLoading = false;

  /// Isian berubah -> gambar ulang supaya status kotor
  /// (konfirmasi keluar) selalu mutakhir.
  void dirtyTick() {
    if (mounted) setState(() {});
  }

  void watchDirty(List<TextEditingController> controllers) {
    for (final c in controllers) {
      c.addListener(dirtyTick);
    }
  }

  void unwatchDirty(List<TextEditingController> controllers) {
    for (final c in controllers) {
      c.removeListener(dirtyTick);
    }
  }

  Future<void> runSave(Future<void> Function() action) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await action();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      _snack(context, 'Belum tersimpan. ${_errorText(e)}');
    }
  }

  Future<void> runAi(
    String initialTopic,
    Future<Map<String, dynamic>> Function(String topic) fetch,
    void Function(Map<String, dynamic> draft) apply,
  ) async {
    if (aiLoading) return;
    final topic = await _askAiTopic(context, initialTopic);
    if (topic == null || !mounted) return;
    setState(() => aiLoading = true);
    try {
      final draft = await fetch(topic);
      if (!mounted) return;
      setState(() {
        apply(draft);
        aiLoading = false;
      });
      _snack(context,
          'Draf AI sudah mengisi form. Periksa dulu sebelum simpan ya.');
    } catch (e) {
      if (!mounted) return;
      setState(() => aiLoading = false);
      _snack(context, 'Draf AI belum bisa dibuat. ${_errorText(e)}');
    }
  }
}

class _BmChapterForm extends StatefulWidget {
  final Map<String, dynamic> pair;
  final Map<String, dynamic>? chapter;
  final Future<int> Function(Map<String, dynamic> body) onSave;
  final Future<int> Function(
      int chapterId,
      List<Map<String, dynamic>> materials,
      List<Map<String, dynamic>> questions) onSaveDraftItems;
  final Future<Map<String, dynamic>> Function(String topic) onAiDraft;
  const _BmChapterForm({
    required this.pair,
    required this.chapter,
    required this.onSave,
    required this.onSaveDraftItems,
    required this.onAiDraft,
  });

  @override
  State<_BmChapterForm> createState() => _BmChapterFormState();
}

class _BmChapterFormState extends State<_BmChapterForm>
    with _BmFormState<_BmChapterForm> {
  late final _title =
      TextEditingController(text: _chapterTitleOf(widget.chapter ?? {}, ''));
  late final _description = TextEditingController(
      text: _s(widget.chapter ?? {}, ['description', 'deskripsi']));
  late final _kkm = TextEditingController(
      text: '${widget.chapter == null ? 75 : _kkmOf(widget.chapter!)}');
  // lock_mode server: 0 berurutan, 1 dikunci manual, 2 bebas.
  late int _lockMode = belajarLockModeValue(
      widget.chapter == null ? 0 : _lockRawOf(widget.chapter!));
  List<Map<String, dynamic>> _draftMaterials = [];
  List<Map<String, dynamic>> _draftQuestions = [];

  bool get _editing => widget.chapter != null;

  late final String _initial;
  String _snapshot() => [_title.text, _description.text, _kkm.text, '$_lockMode']
      .join('\u0001');
  bool get _dirty =>
      _snapshot() != _initial ||
      _draftMaterials.isNotEmpty ||
      _draftQuestions.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _initial = _snapshot();
    watchDirty([_title, _description, _kkm]);
  }

  @override
  void dispose() {
    unwatchDirty([_title, _description, _kkm]);
    _title.dispose();
    _description.dispose();
    _kkm.dispose();
    super.dispose();
  }

  void _applyDraft(Map<String, dynamic> draft) {
    final title = _s(draft, ['title', 'judul', 'bab', 'topic', 'topik']);
    if (title.isNotEmpty) _title.text = title;
    final desc =
        stripHtml(draft['description'] ?? draft['deskripsi'] ?? draft['body']);
    if (desc.isNotEmpty) _description.text = desc;
    final kkm = _i(draft['kkm'] ?? draft['kkm_kuis']);
    if (kkm > 0) _kkm.text = '$kkm';
    if (draft['lock_mode'] != null || draft['is_locked'] != null) {
      _lockMode = belajarLockModeValue(_lockRawOf(draft));
    }
    // Draf bab server berisi materi+soal: ikut tersimpan
    // sesudah bab disimpan, lalu bisa diedit di dalam bab.
    _draftMaterials = _maps(draft['materials']);
    _draftQuestions = _maps(draft['questions']);
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      _snack(context, 'Judul bab belum diisi.');
      return;
    }
    final kkm = int.tryParse(_kkm.text.trim()) ?? 0;
    if (kkm < 1 || kkm > 100) {
      _snack(context, 'KKM harus angka 1 sampai 100.');
      return;
    }
    await runSave(() async {
      final chapterId = await widget.onSave({
        if (_editing) 'id': _i(widget.chapter!['id']),
        'class_id': _i(widget.pair['class_id']),
        'subject_id': _i(widget.pair['subject_id']),
        'title': title,
        'description': _description.text.trim(),
        'kkm': kkm,
        'lock_mode': _lockMode,
      });
      if (_draftMaterials.isNotEmpty || _draftQuestions.isNotEmpty) {
        final failed = await widget.onSaveDraftItems(
            chapterId, _draftMaterials, _draftQuestions);
        _draftMaterials = [];
        _draftQuestions = [];
        if (failed > 0 && mounted) {
          _snack(
              context,
              'Bab tersimpan, tetapi $failed materi/soal draf AI gagal '
              'tersimpan. Tambahkan manual di dalam bab ya.');
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pairLabel =
        '${_s(widget.pair, ['class_name'], 'Kelas')} • ${_s(widget.pair, [
              'subject_name',
              'nama_mapel'
            ], 'Mapel')}';
    return _BmFormScaffold(
      appBarTitle: _editing ? 'Edit Bab' : 'Bab Baru',
      headerIcon: Icons.auto_stories_rounded,
      headerTitle: _editing ? 'Edit bab' : 'Buat bab baru',
      headerSubtitle: '$pairLabel. Sesudah bab tersimpan, ketuk babnya '
          'untuk mengisi materi dan soal kuis.',
      saveLabel: _editing ? 'Simpan Perubahan' : 'Simpan Bab',
      saving: saving,
      aiLoading: aiLoading,
      onSave: _save,
      dirty: _dirty,
      dirtyWhat: 'Isian bab ini',
      onAi: () => runAi(_title.text.trim(), widget.onAiDraft, _applyDraft),
      children: [
        TextField(
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          decoration: premiumFieldDecoration(
            label: 'Judul bab *',
            icon: Icons.title_rounded,
            hint: 'Mis. Bab 1 — Pengkabelan UTP',
          ),
        ),
        const SizedBox(height: AppSizes.fieldGap),
        TextField(
          controller: _description,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: premiumFieldDecoration(
            label: 'Keterangan singkat bab',
            icon: Icons.notes_rounded,
            hint: 'Anak akan belajar apa di bab ini?',
          ),
        ),
        const SizedBox(height: AppSizes.fieldGap),
        TextField(
          controller: _kkm,
          keyboardType: TextInputType.number,
          decoration: premiumFieldDecoration(
            label: 'KKM (nilai minimal lulus kuis) *',
            icon: Icons.flag_rounded,
            hint: 'Mis. 75',
          ),
        ),
        const SizedBox(height: AppSizes.fieldGap),
        DropdownButtonFormField<int>(
          value: _lockMode,
          isExpanded: true,
          decoration: premiumFieldDecoration(
            label: 'Urutan membuka bab',
            icon: Icons.lock_rounded,
          ),
          items: const [
            DropdownMenuItem(
              value: 0,
              child: Text('Berurutan — lulus bab sebelumnya dulu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5)),
            ),
            DropdownMenuItem(
              value: 2,
              child: Text('Bebas — semua bab langsung terbuka',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5)),
            ),
            DropdownMenuItem(
              value: 1,
              child: Text('Dikunci manual — anak belum bisa membuka',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5)),
            ),
          ],
          onChanged: (v) => setState(() => _lockMode = v ?? 0),
        ),
        const SizedBox(height: 6),
        Text(
          switch (_lockMode) {
            2 => 'Anak boleh membuka bab ini kapan saja, tanpa urutan.',
            1 => 'Bab ini tertutup untuk anak sampai Anda ubah lagi.',
            _ =>
              'Anak harus lulus kuis bab sebelumnya sebelum bab ini terbuka.',
          },
          style: const TextStyle(
              fontSize: 11.5, height: 1.4, color: AppColors.textSecondary),
        ),
        if (_draftMaterials.isNotEmpty || _draftQuestions.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(AppSizes.cardPadding),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(AppSizes.cardRadius),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Text(
              'Draf AI juga berisi ${_draftMaterials.length} materi dan '
              '${_draftQuestions.length} soal. Keduanya ikut tersimpan '
              'sesudah bab ini disimpan, lalu bisa Anda edit atau hapus '
              'di dalam bab.',
              style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emeraldDeep),
            ),
          ),
        ],
      ],
    );
  }
}

class _BmMaterialForm extends StatefulWidget {
  final Map<String, dynamic> chapter;
  final Map<String, dynamic>? material;
  final Future<void> Function(Map<String, dynamic> body) onSave;
  final Future<Map<String, dynamic>> Function(String topic) onAiDraft;
  const _BmMaterialForm({
    required this.chapter,
    required this.material,
    required this.onSave,
    required this.onAiDraft,
  });

  @override
  State<_BmMaterialForm> createState() => _BmMaterialFormState();
}

class _BmMaterialFormState extends State<_BmMaterialForm>
    with _BmFormState<_BmMaterialForm> {
  late final _title =
      TextEditingController(text: _s(widget.material ?? {}, ['title']));
  late final _body = TextEditingController(
      text: stripHtml(widget.material?['body'] ?? widget.material?['isi']));

  bool get _editing => widget.material != null;

  late final String _initial;
  String _snapshot() => [_title.text, _body.text].join('\u0001');
  bool get _dirty => _snapshot() != _initial;

  @override
  void initState() {
    super.initState();
    _initial = _snapshot();
    watchDirty([_title, _body]);
  }

  @override
  void dispose() {
    unwatchDirty([_title, _body]);
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _applyDraft(Map<String, dynamic> draft) {
    var source = draft;
    final list = _maps(draft['materials']);
    if (list.isNotEmpty) source = list.first;
    final title = _s(source, ['title', 'judul', 'topic', 'topik']);
    if (title.isNotEmpty) _title.text = title;
    final body = stripHtml(source['body'] ??
        source['isi'] ??
        source['content'] ??
        source['description'] ??
        source['materi']);
    if (body.isNotEmpty) _body.text = body;
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      _snack(context, 'Judul materi belum diisi.');
      return;
    }
    if (_body.text.trim().isEmpty) {
      _snack(context, 'Isi materi belum diisi.');
      return;
    }
    await runSave(() => widget.onSave({
          if (_editing) 'id': _i(widget.material!['id']),
          'chapter_id': _i(widget.chapter['id']),
          'title': _title.text.trim(),
          'body': _body.text.trim(),
        }));
  }

  @override
  Widget build(BuildContext context) {
    return _BmFormScaffold(
      appBarTitle: _editing ? 'Edit Materi' : 'Tambah Materi',
      headerIcon: Icons.menu_book_rounded,
      headerTitle: _editing ? 'Edit materi' : 'Materi bacaan anak',
      headerSubtitle: 'Bab: ${_chapterTitleOf(widget.chapter)}. Tulis dengan '
          'bahasa sederhana supaya anak mudah paham.',
      saveLabel: _editing ? 'Simpan Perubahan' : 'Simpan Materi',
      saving: saving,
      aiLoading: aiLoading,
      onSave: _save,
      dirty: _dirty,
      dirtyWhat: 'Isian materi ini',
      onAi: () => runAi(
          _title.text.trim().isEmpty
              ? _chapterTitleOf(widget.chapter, '')
              : _title.text.trim(),
          widget.onAiDraft,
          _applyDraft),
      children: [
        TextField(
          controller: _title,
          textCapitalization: TextCapitalization.sentences,
          decoration: premiumFieldDecoration(
            label: 'Judul materi *',
            icon: Icons.title_rounded,
            hint: 'Mis. Susunan kabel straight dan cross',
          ),
        ),
        const SizedBox(height: AppSizes.fieldGap),
        TextField(
          controller: _body,
          minLines: 8,
          maxLines: 16,
          textCapitalization: TextCapitalization.sentences,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          decoration: premiumFieldDecoration(
            label: 'Isi materi *',
            icon: Icons.article_rounded,
            hint: 'Tulis penjelasan materinya di sini…',
          ).copyWith(alignLabelWithHint: true),
        ),
      ],
    );
  }
}

class _BmQuestionForm extends StatefulWidget {
  final Map<String, dynamic> chapter;
  final Map<String, dynamic>? question;
  final Future<void> Function(Map<String, dynamic> body) onSave;
  final Future<Map<String, dynamic>> Function(String topic) onAiDraft;
  const _BmQuestionForm({
    required this.chapter,
    required this.question,
    required this.onSave,
    required this.onAiDraft,
  });

  @override
  State<_BmQuestionForm> createState() => _BmQuestionFormState();
}

class _BmQuestionFormState extends State<_BmQuestionForm>
    with _BmFormState<_BmQuestionForm> {
  late final _question = TextEditingController(
      text: _s(widget.question ?? {}, ['question', 'soal']));
  late final Map<String, TextEditingController> _options = {
    for (final letter in const ['a', 'b', 'c', 'd'])
      letter: TextEditingController(
          text: stripHtmlInline(jsonMap(widget.question?['options'])[letter] ??
              widget.question?['opsi_$letter'])),
  };
  late String _answer = () {
    final raw =
        '${widget.question?['answer'] ?? widget.question?['kunci'] ?? 'a'}'
            .trim()
            .toLowerCase();
    return const ['a', 'b', 'c', 'd'].contains(raw) ? raw : 'a';
  }();
  // Draf AI soal server berisi 5 soal: pertama mengisi form,
  // sisanya ikut tersimpan sesudah soal ini disimpan.
  List<Map<String, dynamic>> _extraQuestions = [];
  late final _explanation = TextEditingController(
      text: _s(widget.question ?? {}, ['explanation', 'pembahasan']));

  bool get _editing => widget.question != null;

  late final String _initial;
  String _snapshot() => [
        _question.text,
        for (final letter in const ['a', 'b', 'c', 'd'])
          _options[letter]!.text,
        _answer,
        _explanation.text,
      ].join('\u0001');
  bool get _dirty => _snapshot() != _initial || _extraQuestions.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _initial = _snapshot();
    watchDirty([_question, ..._options.values, _explanation]);
  }

  @override
  void dispose() {
    unwatchDirty([_question, ..._options.values, _explanation]);
    _question.dispose();
    for (final c in _options.values) {
      c.dispose();
    }
    _explanation.dispose();
    super.dispose();
  }

  void _applyDraft(Map<String, dynamic> draft) {
    var source = draft;
    final list = _maps(draft['questions']);
    if (list.isNotEmpty) {
      source = list.first;
      _extraQuestions = list.skip(1).toList();
    }
    final question = _s(source, ['question', 'soal']);
    if (question.isNotEmpty) _question.text = question;
    final rawOptions = source['options'] ?? source['pilihan'];
    if (rawOptions is Map) {
      final options = jsonMap(rawOptions);
      for (final letter in const ['a', 'b', 'c', 'd']) {
        final text = stripHtmlInline(options[letter]);
        if (text.isNotEmpty) _options[letter]!.text = text;
      }
    } else if (rawOptions is List) {
      const letters = ['a', 'b', 'c', 'd'];
      for (var i = 0; i < rawOptions.length && i < 4; i++) {
        final text = stripHtmlInline(rawOptions[i]);
        if (text.isNotEmpty) _options[letters[i]]!.text = text;
      }
    }
    final rawAnswer =
        '${source['answer'] ?? source['kunci'] ?? ''}'.trim().toLowerCase();
    if (const ['a', 'b', 'c', 'd'].contains(rawAnswer)) {
      _answer = rawAnswer;
    } else if (rawAnswer.isNotEmpty) {
      // Kunci berupa teks jawaban: cocokkan dengan pilihan.
      for (final letter in const ['a', 'b', 'c', 'd']) {
        if (_options[letter]!.text.trim().toLowerCase() == rawAnswer) {
          _answer = letter;
          break;
        }
      }
    }
    final explanation = _s(source, ['explanation', 'pembahasan']);
    if (explanation.isNotEmpty) _explanation.text = explanation;
  }

  Future<void> _save() async {
    if (_question.text.trim().isEmpty) {
      _snack(context, 'Soalnya belum ditulis.');
      return;
    }
    for (final letter in const ['a', 'b', 'c', 'd']) {
      if (_options[letter]!.text.trim().isEmpty) {
        _snack(context, 'Pilihan ${letter.toUpperCase()} belum diisi.');
        return;
      }
    }
    if (_explanation.text.trim().isEmpty) {
      _snack(context, 'Pembahasan belum diisi. Anak melihatnya sesudah kuis.');
      return;
    }
    await runSave(() async {
      await widget.onSave({
        if (_editing) 'id': _i(widget.question!['id']),
        'chapter_id': _i(widget.chapter['id']),
        'question': _question.text.trim(),
        'options': {
          for (final letter in const ['a', 'b', 'c', 'd'])
            letter: _options[letter]!.text.trim(),
        },
        'answer': _answer,
        'explanation': _explanation.text.trim(),
      });
      var failed = 0;
      for (final extra in _extraQuestions) {
        final options = jsonMap(extra['options']);
        try {
          await widget.onSave({
            'chapter_id': _i(widget.chapter['id']),
            'question': _s(extra, ['question', 'soal']),
            'options': {
              for (final letter in const ['a', 'b', 'c', 'd'])
                letter:
                    stripHtmlInline(options[letter] ?? extra['opsi_$letter']),
            },
            'answer': '${extra['answer'] ?? extra['kunci'] ?? 'a'}'
                .trim()
                .toLowerCase(),
            'explanation': _s(extra, ['explanation', 'pembahasan'],
                'Pembahasan belum diisi guru.'),
          });
        } catch (_) {
          failed++;
        }
      }
      _extraQuestions = [];
      if (failed > 0 && mounted) {
        _snack(
            context,
            'Soal tersimpan, tetapi $failed soal draf AI lain gagal '
            'tersimpan. Tambahkan manual ya.');
      }
    });
  }

  Widget _answerPicker() {
    return Row(children: [
      for (final letter in const ['a', 'b', 'c', 'd']) ...[
        Expanded(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _answer = letter),
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: _answer == letter
                      ? const LinearGradient(colors: [
                          AppColors.emeraldDeep,
                          AppColors.emeraldLight
                        ])
                      : null,
                  color: _answer == letter ? null : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _answer == letter
                        ? AppColors.goldLight
                        : AppColors.borderLight,
                    width: _answer == letter ? 1.4 : 0.9,
                  ),
                ),
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (_answer == letter) ...[
                    const Icon(Icons.key_rounded,
                        size: 15, color: AppColors.goldLight),
                    const SizedBox(width: 4),
                  ],
                  Text(letter.toUpperCase(),
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: _answer == letter
                              ? Colors.white
                              : AppColors.textSecondary)),
                ]),
              ),
            ),
          ),
        ),
        if (letter != 'd') const SizedBox(width: 7),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return _BmFormScaffold(
      appBarTitle: _editing ? 'Edit Soal' : 'Tambah Soal',
      headerIcon: Icons.quiz_rounded,
      headerTitle: _editing ? 'Edit soal kuis' : 'Soal kuis baru',
      headerSubtitle: 'Bab: ${_chapterTitleOf(widget.chapter)}. Tulis soal, '
          'empat pilihan, lalu pilih kunci jawabannya.',
      saveLabel: _editing ? 'Simpan Perubahan' : 'Simpan Soal',
      saving: saving,
      aiLoading: aiLoading,
      onSave: _save,
      dirty: _dirty,
      dirtyWhat: 'Isian soal ini',
      onAi: () => runAi(
          _chapterTitleOf(widget.chapter, ''), widget.onAiDraft, _applyDraft),
      children: [
        // Soal dua baris tidak menggeser pilihan: tinggi soal
        // tetap (3-5 baris), tiap pilihan kotaknya sendiri bisa
        // membungkus 2 baris, jarak antarfield selalu sama, dan
        // scrollPadding menjaga field fokus di atas keyboard.
        TextField(
          controller: _question,
          minLines: 3,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          decoration: premiumFieldDecoration(
            label: 'Soal *',
            icon: Icons.help_rounded,
            hint: 'Mis. Susunan kabel straight dipakai untuk…',
          ).copyWith(alignLabelWithHint: true),
        ),
        const SizedBox(height: AppSizes.fieldGap + 2),
        for (final letter in const ['a', 'b', 'c', 'd']) ...[
          TextField(
            controller: _options[letter],
            minLines: 1,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            scrollPadding: const EdgeInsets.only(bottom: 140),
            decoration: premiumFieldDecoration(
              label: 'Pilihan ${letter.toUpperCase()} *',
              icon: Icons.radio_button_unchecked_rounded,
            ).copyWith(alignLabelWithHint: true),
          ),
          const SizedBox(height: AppSizes.fieldGap + 2),
        ],
        const Text('Kunci jawaban yang benar *',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: AppColors.textPrimary)),
        const SizedBox(height: 6),
        _answerPicker(),
        const SizedBox(height: AppSizes.fieldGap),
        TextField(
          controller: _explanation,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          scrollPadding: const EdgeInsets.only(bottom: 140),
          decoration: premiumFieldDecoration(
            label: 'Pembahasan *',
            icon: Icons.lightbulb_rounded,
            hint: 'Kenapa jawaban itu yang benar?',
          ).copyWith(alignLabelWithHint: true),
        ),
        if (_extraQuestions.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(AppSizes.cardPadding),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(AppSizes.cardRadius),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Text(
              'Draf AI juga berisi ${_extraQuestions.length} soal lain. '
              'Semuanya ikut tersimpan sesudah soal ini disimpan, lalu '
              'bisa Anda edit atau hapus di daftar soal bab.',
              style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: AppColors.emeraldDeep),
            ),
          ),
        ],
      ],
    );
  }
}
