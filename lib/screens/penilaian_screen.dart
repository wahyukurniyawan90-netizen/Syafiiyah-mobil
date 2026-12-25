import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Penilaian & Rapor Santri untuk guru.
///
/// Pilihan mapel + kelas HANYA dari GET /teacher/classes, yaitu
/// kelas yang terhubung/diajar akun guru yang login — bukan semua
/// mapel/kelas sekolah. Nilai dibaca dari
/// GET /teacher/classes/{id}/grades?subject_id=... dan daftar
/// santri dari respons yang sama (cadangan
/// GET /teacher/classes/{id}/students).
///
/// Simpan nilai: POST /teacher/classes/{id}/grades. Endpoint
/// simpan ini BELUM terbukti di server; balasan penolakan
/// diteruskan apa adanya dan tidak pernah diklaim berhasil.
/// Chip premium dengan area sentuh 48dp.
Widget _chipSentuh({
  required String label,
  required bool selected,
  required VoidCallback onTap,
  IconData? icon,
}) =>
    GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 48,
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1,
          child: IgnorePointer(
            child: PremiumFilterChip(
                label: label, selected: selected, onTap: onTap, icon: icon),
          ),
        ),
      ),
    );

class PenilaianScreen extends StatefulWidget {
  /// Data contoh berlabel untuk pratinjau/screenshot saja.
  final List<Map<String, dynamic>>? previewClasses;
  final Map<String, dynamic>? previewGrades;
  final int initialTab;

  const PenilaianScreen({
    super.key,
    this.previewClasses,
    this.previewGrades,
    this.initialTab = 0,
  });

  @override
  State<PenilaianScreen> createState() => _PenilaianState();
}

const penilaianTypes = <(String, String)>[
  ('harian', 'Harian'),
  ('tugas', 'Tugas'),
  ('praktik', 'Praktik'),
  ('uts', 'UTS'),
  ('uas', 'UAS'),
];

class _PenilaianState extends State<PenilaianScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _classes = [];
  int _sel = 0;
  Map<String, dynamic> _grades = {};
  String? _gradesError;
  bool _gradesLoading = false;
  late int _tab = widget.initialTab;
  bool _onlyIncomplete = false;
  String _query = '';
  String _type = 'praktik';
  final _titleCtl = TextEditingController();
  DateTime _date = DateTime.now();
  final Map<String, TextEditingController> _scoreCtls = {};
  bool _saving = false;
  String? _saveMsg;
  bool _saveOk = false;

  bool get _preview => widget.previewClasses != null;
  Map<String, dynamic>? get _cls =>
      _classes.isEmpty ? null : _classes[_sel.clamp(0, _classes.length - 1)];

  @override
  void initState() {
    super.initState();
    if (_preview) {
      _classes = _dedupe(widget.previewClasses!);
      _grades = widget.previewGrades ?? {};
      _loading = false;
    } else {
      _loadClasses();
    }
  }

  @override
  void dispose() {
    _titleCtl.dispose();
    for (final c in _scoreCtls.values) {
      c.dispose();
    }
    super.dispose();
  }

  static Map<String, dynamic> _m(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : {};

  static String _s(Map m, List<String> keys) => cleanField(m, keys);

  /// Satu baris per pasangan mapel+kelas yang diampu akun ini.
  static List<Map<String, dynamic>> _dedupe(List<Map<String, dynamic>> rows) {
    final seen = <String>{};
    final out = <Map<String, dynamic>>[];
    for (final c in rows) {
      final key = '${c['id']}|${c['subject_id']}|${_s(c, [
            'subject_name'
          ])}|${_s(c, ['class_name', 'name'])}';
      if (seen.add(key)) out.add(c);
    }
    return out;
  }

  Future<void> _loadClasses() async {
    if (_classes.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await ApiClient.instance.getTeacherClasses();
      if (!mounted) return;
      setState(() {
        _classes = _dedupe(res.map(_m).toList());
        _error = null;
        _loading = false;
      });
      if (_classes.isNotEmpty) _loadGrades();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadGrades() async {
    final c = _cls;
    if (c == null || _preview) return;
    setState(() {
      _gradesLoading = true;
      _gradesError = null;
    });
    try {
      var g = await ApiClient.instance
          .getTeacherClassGrades(c['id'], c['subject_id']);
      // Bila respons nilai belum memuat santri, ambil daftar santri
      // kelas itu agar tab Santri/input tetap bisa dipakai.
      if ((g['students'] is! List || (g['students'] as List).isEmpty)) {
        try {
          final students =
              await ApiClient.instance.getTeacherClassStudents(c['id']);
          if (students.isNotEmpty) g = {...g, 'students': students};
        } catch (_) {
          // Cadangan gagal: tampilkan data nilai apa adanya.
        }
      }
      if (!mounted) return;
      setState(() {
        _grades = g;
        _gradesLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _gradesError = e.toString();
        _gradesLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _students {
    final raw = _grades['students'] ?? _grades['data'] ?? _grades['items'];
    if (raw is! List) return [];
    return raw.map(_m).toList();
  }

  Map<String, dynamic> _scoresOf(Map<String, dynamic> s) =>
      {...s, ..._m(s['scores'])};

  num? _finalOf(Map<String, dynamic> s) => gradeValueOf(_scoresOf(s));

  bool _isComplete(Map<String, dynamic> s) => _finalOf(s) != null;

  String _nameOf(Map<String, dynamic> s) {
    final n = _s(s, ['name', 'nama', 'student_name']);
    return n.isEmpty ? 'Santri' : n;
  }

  String _idOf(Map<String, dynamic> s) =>
      '${s['student_id'] ?? s['id'] ?? _nameOf(s)}';

  String _fmtScore(num? v) {
    if (v == null) return '—';
    return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
  }

  String get _isoDate =>
      '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    final c = _cls;
    if (c == null || _saving) return;
    final records = <Map<String, dynamic>>[];
    for (final s in _students) {
      final text = _scoreCtls[_idOf(s)]?.text.trim() ?? '';
      if (text.isEmpty) continue;
      final v = num.tryParse(text.replaceAll(',', '.'));
      if (v == null || v < 0 || v > 100) {
        setState(() {
          _saveOk = false;
          _saveMsg = 'Nilai ${_nameOf(s)} harus angka 0–100. Perbaiki dulu ya.';
        });
        return;
      }
      records.add({'student_id': s['student_id'] ?? s['id'], 'score': v});
    }
    if (records.isEmpty) {
      setState(() {
        _saveOk = false;
        _saveMsg = 'Isi minimal satu nilai santri dulu.';
      });
      return;
    }
    if (_preview) {
      setState(() {
        _saveOk = true;
        _saveMsg =
            'Pratinjau: ${records.length} nilai siap disimpan. Di aplikasi asli nilai dikirim ke server.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _saveMsg = null;
    });
    try {
      await ApiClient.instance.saveTeacherClassGrades(
        c['id'],
        subjectId: c['subject_id'],
        type: _type,
        title: _titleCtl.text.trim(),
        date: _isoDate,
        records: records,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveOk = true;
        _saveMsg = '${records.length} nilai tersimpan di server.';
      });
      _loadGrades();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveOk = false;
        _saveMsg =
            'Belum tersimpan. Balasan server: $e Nilai yang Anda isi tidak hilang dari layar ini.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Penilaian & Rapor Santri'),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.emeraldDeep))
            : _error != null && _classes.isEmpty
                ? _message(Icons.cloud_off_rounded,
                    'Data kelas Anda gagal dimuat.\n$_error',
                    onRetry: _loadClasses)
                : _classes.isEmpty
                    ? _message(
                        Icons.groups_rounded,
                        'Belum ada mapel/kelas yang terhubung dengan akun ini. '
                        'Penilaian hanya untuk kelas yang Anda ajar; bila jadwal Anda belum masuk sistem, hubungi admin sekolah.')
                    : RefreshIndicator(
                        onRefresh: () async {
                          await _loadClasses();
                        },
                        color: AppColors.emeraldDeep,
                        child: ListView(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 28),
                          children: [
                            if (_preview) _previewBanner(),
                            _classPicker(),
                            const SizedBox(height: 9),
                            _tabs(),
                            const SizedBox(height: 9),
                            if (_gradesLoading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 18),
                                child: Center(
                                    child: CircularProgressIndicator(
                                        color: AppColors.emeraldDeep)),
                              )
                            else if (_gradesError != null && _grades.isEmpty)
                              _message(Icons.cloud_off_rounded,
                                  'Nilai kelas ini gagal dimuat.\n$_gradesError',
                                  onRetry: _loadGrades)
                            else if (_tab == 0)
                              _summaryTab()
                            else if (_tab == 1)
                              _inputTab()
                            else
                              _studentsTab(),
                          ],
                        ),
                      ),
      )),
      floatingActionButton: _classes.isEmpty || _tab == 1
          ? null
          : FloatingActionButton.extended(
              onPressed: () => setState(() => _tab = 1),
              backgroundColor: AppColors.emeraldDeep,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Input Nilai',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
    );
  }

  Widget _previewBanner() {
    final pal = context.premium;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: pal.softGold,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldMain.withValues(alpha: .5)),
      ),
      child: Row(children: [
        const PremiumSoftIcon(
            icon: Icons.visibility_rounded,
            size: 32,
            color: AppColors.goldDark),
        const SizedBox(width: 8),
        Expanded(
          child: Text('PRATINJAU DATA CONTOH — bukan data asli',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: pal.onSurface)),
        ),
      ]),
    );
  }

  Widget _message(IconData icon, String text, {VoidCallback? onRetry}) =>
      Padding(
        padding: const EdgeInsets.all(16),
        child: PremiumEmptyState(
          icon: icon,
          title: 'Belum bisa ditampilkan',
          message: text,
          actionLabel: onRetry == null ? null : 'Coba Lagi',
          actionIcon: Icons.refresh_rounded,
          onAction: onRetry,
        ),
      );

  Widget _card(Widget child, {EdgeInsets? padding}) => PremiumCard(
        padding: padding ?? const EdgeInsets.all(12),
        child: child,
      );

  /// Pemilih mapel+kelas: hanya yang diampu akun guru ini.
  Widget _classPicker() {
    final c = _cls!;
    final subject = _s(c, ['subject_name']);
    final className = _s(c, ['class_name', 'name']);
    return InkWell(
      onTap: _classes.length < 2 ? null : _pickClass,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [
            AppColors.emeraldDark,
            AppColors.emeraldDeep,
            AppColors.emeraldMain,
          ]),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.goldMain.withValues(alpha: .55)),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.goldLight, AppColors.goldMain]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.school_rounded,
                color: AppColors.emeraldDark, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(spacing: 6, runSpacing: 2, children: [
                  _chip(className.isEmpty ? 'Kelas' : className),
                  Text(
                      _classes.length < 2
                          ? 'Mapel yang Anda ajar'
                          : 'Ketuk untuk ganti mapel/kelas Anda',
                      style: const TextStyle(
                          fontSize: 10, color: Color(0xFFBFE3D4))),
                ]),
                const SizedBox(height: 3),
                Text(subject.isEmpty ? 'Mata Pelajaran' : subject,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
              ],
            ),
          ),
          if (_classes.length > 1)
            const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppColors.goldLight),
        ]),
      ),
    );
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .18),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: Colors.white)),
      );

  Future<void> _pickClass() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const PremiumSheetHeader(
              icon: Icons.school_rounded,
              title: 'Mapel & Kelas Anda',
              subtitle:
                  'Hanya mapel dan kelas yang Anda ajar sesuai jadwal akun ini.',
            ),
            const SizedBox(height: 10),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _classes.length,
                separatorBuilder: (_, __) => const SizedBox(height: 7),
                itemBuilder: (_, i) {
                  final c = _classes[i];
                  final selected = i == _sel;
                  return PremiumCard(
                    padding: EdgeInsets.zero,
                    onTap: () => Navigator.pop(sheetCtx, i),
                    child: PremiumListRow(
                      icon: Icons.school_rounded,
                      iconColor:
                          selected ? AppColors.goldDark : AppColors.emeraldMain,
                      title: _s(c, ['subject_name']),
                      subtitle: '${_s(c, [
                            'class_name',
                            'name'
                          ])} • ${c['student_count'] ?? c['students_count'] ?? '—'} santri',
                      badge: selected ? 'Dipilih' : null,
                      badgeColor: AppColors.goldDark,
                      onTap: () => Navigator.pop(sheetCtx, i),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
    if (picked != null && picked != _sel && mounted) {
      setState(() {
        _sel = picked;
        _grades = {};
        _saveMsg = null;
        _onlyIncomplete = false;
      });
      _loadGrades();
    }
  }

  Widget _tabs() {
    const labels = [
      (Icons.pie_chart_rounded, 'Ringkasan'),
      (Icons.edit_note_rounded, 'Penilaian'),
      (Icons.groups_rounded, 'Santri'),
    ];
    final pal = context.premium;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: pal.border),
        boxShadow: [
          BoxShadow(
              color: AppColors.emeraldDeep.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 5)),
        ],
      ),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _tab = i),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: _tab == i
                      ? const LinearGradient(colors: [
                          AppColors.emeraldDeep,
                          AppColors.emeraldLight
                        ])
                      : null,
                  borderRadius: BorderRadius.circular(999),
                  border:
                      _tab == i ? Border.all(color: AppColors.goldMain) : null,
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(labels[i].$1,
                      size: 16,
                      color: _tab == i ? AppColors.goldLight : pal.muted),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(labels[i].$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: _tab == i ? Colors.white : pal.muted)),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _stat(IconData icon, String label, String value, String note,
          Color color) =>
      Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          PremiumSoftIcon(icon: icon, color: color, size: 34),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface)),
          ),
          Text(label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: context.premium.muted)),
          Text(note,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9.3, color: context.premium.muted)),
        ]),
      );

  Widget _summaryTab() {
    final students = _students;
    final finals = students.map(_finalOf).whereType<num>().toList();
    final avg =
        finals.isEmpty ? null : finals.reduce((a, b) => a + b) / finals.length;
    final complete = students.where(_isComplete).length;
    final incomplete = students.length - complete;
    final pct =
        students.isEmpty ? 0 : (complete * 100 / students.length).round();
    final recent = _recentAssessments();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(Row(children: [
        _stat(
            Icons.bar_chart_rounded,
            'Rata-rata Kelas',
            avg == null ? '—' : avg.toStringAsFixed(1),
            avg == null ? 'Belum ada nilai' : 'dari ${finals.length} santri',
            AppColors.emeraldMain),
        Container(width: 1, height: 64, color: context.premium.border),
        _stat(
            Icons.verified_rounded,
            'Nilai Lengkap',
            '$complete/${students.length}',
            '$pct% kelengkapan',
            AppColors.emeraldDeep),
        Container(width: 1, height: 64, color: context.premium.border),
        _stat(
            Icons.pending_actions_rounded,
            'Belum Lengkap',
            '$incomplete Santri',
            'Perlu input nilai',
            incomplete == 0 ? AppColors.emeraldMain : AppColors.goldDark),
      ])),
      const SizedBox(height: 9),
      if (students.isNotEmpty)
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: students.isEmpty ? 0 : complete / students.length,
            minHeight: 8,
            backgroundColor: context.premium.softGreen,
            color: AppColors.goldMain,
          ),
        ),
      if (incomplete > 0) ...[
        const SizedBox(height: 9),
        InkWell(
          onTap: () => setState(() {
            _tab = 2;
            _onlyIncomplete = true;
          }),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: context.premium.softGold,
              borderRadius: BorderRadius.circular(18),
              border:
                  Border.all(color: AppColors.goldMain.withValues(alpha: .55)),
            ),
            child: Row(children: [
              const PremiumSoftIcon(
                  icon: Icons.info_rounded,
                  size: 34,
                  color: AppColors.goldDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    '$incomplete santri belum memiliki nilai lengkap. Ketuk untuk melihat daftarnya.',
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: context.premium.onSurface)),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.goldDark),
            ]),
          ),
        ),
      ],
      const SizedBox(height: 12),
      const PremiumSectionTitle(
          icon: Icons.assignment_turned_in_rounded,
          title: 'Penilaian & Tugas Terbaru',
          subtitle: 'Catatan penilaian terakhir kelas ini'),
      const SizedBox(height: 7),
      if (recent.isEmpty)
        const PremiumEmptyState(
          icon: Icons.assignment_outlined,
          title: 'Belum ada penilaian',
          message:
              'Belum ada penilaian yang tercatat pada kelas ini. Ketuk Input Nilai untuk mulai.',
        )
      else
        for (final r in recent) ...[
          PremiumCard(
            padding: EdgeInsets.zero,
            child: PremiumListRow(
              icon: Icons.assignment_turned_in_rounded,
              title: r.$1,
              subtitle: r.$2,
            ),
          ),
          const SizedBox(height: 7),
        ],
    ]);
  }

  List<(String, String)> _recentAssessments() {
    final raw = _grades['assessments'] ??
        _grades['recent'] ??
        _grades['recent_assessments'] ??
        _grades['history'];
    if (raw is! List) return [];
    return raw.take(5).map((e) {
      final m = _m(e);
      final title = _s(m, ['title', 'name', 'judul']);
      final type = _s(m, ['type_label', 'type', 'jenis']);
      final date = _s(m, ['date', 'created_at', 'tanggal']);
      return (
        title.isEmpty ? 'Penilaian' : title,
        [type, date].where((x) => x.isNotEmpty).join(' • ')
      );
    }).toList();
  }

  Widget _inputTab() {
    final students = _students;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const PremiumSectionTitle(
            icon: Icons.category_rounded, title: '1. Jenis penilaian'),
        const SizedBox(height: 7),
        Wrap(spacing: 7, runSpacing: 7, children: [
          for (final t in penilaianTypes)
            _chipSentuh(
              label: t.$2,
              selected: _type == t.$1,
              onTap: () => setState(() => _type = t.$1),
            ),
        ]),
        const SizedBox(height: 11),
        const PremiumSectionTitle(
            icon: Icons.title_rounded, title: '2. Judul & tanggal'),
        const SizedBox(height: 7),
        TextField(
          controller: _titleCtl,
          textCapitalization: TextCapitalization.sentences,
          decoration: premiumFieldDecoration(
            label: 'Judul penilaian',
            hint: 'Contoh: Praktik crimping kabel UTP',
            icon: Icons.title_rounded,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final picked = await showPremiumDatePicker(
              context: context,
              initialDate: _date,
              firstDate: DateTime.now().subtract(const Duration(days: 365)),
              lastDate: DateTime.now().add(const Duration(days: 30)),
            );
            if (picked != null) setState(() => _date = picked);
          },
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: context.premium.surfaceAlt,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.premium.border),
            ),
            child: Row(children: [
              const PremiumSoftIcon(
                  icon: Icons.calendar_month_rounded, size: 34),
              const SizedBox(width: 9),
              Expanded(
                child: Text('Tanggal: $_isoDate',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: context.premium.onSurface)),
              ),
              Icon(Icons.keyboard_arrow_down_rounded,
                  color: context.premium.muted),
            ]),
          ),
        ),
      ])),
      const SizedBox(height: 9),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: PremiumSectionTitle(
                icon: Icons.groups_rounded,
                title: '3. Nilai tiap santri (0–100)'),
          ),
          Text('${students.length} santri',
              style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: context.premium.muted)),
        ]),
        const SizedBox(height: 4),
        Text('Kosongkan santri yang belum dinilai. Simpan sekali untuk semua.',
            style: TextStyle(fontSize: 10.5, color: context.premium.muted)),
        const SizedBox(height: 8),
        if (students.isEmpty)
          Text(
              'Daftar santri kelas ini belum diterima dari server, jadi nilai belum bisa diinput.',
              style: TextStyle(fontSize: 11.5, color: context.premium.muted))
        else
          for (final s in students) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              decoration: BoxDecoration(
                color: context.premium.surfaceAlt,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.premium.border),
              ),
              child: Row(children: [
                PersonAvatar(
                    name: _nameOf(s), photo: PersonAvatar.photoOf(s), size: 34),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_nameOf(s),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      Text('Nilai akhir sekarang: ${_fmtScore(_finalOf(s))}',
                          style: TextStyle(
                              fontSize: 10, color: context.premium.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 76,
                  child: TextField(
                    controller: _scoreCtls.putIfAbsent(
                        _idOf(s), () => TextEditingController()),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                    ],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: context.premium.onSurface),
                    decoration: InputDecoration(
                      hintText: '—',
                      hintStyle: TextStyle(color: context.premium.muted),
                      isDense: true,
                      filled: true,
                      fillColor: context.premium.surface,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 14),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              BorderSide(color: context.premium.border)),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              BorderSide(color: context.premium.border)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppColors.goldMain, width: 1.6),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 7),
          ],
      ])),
      if (_saveMsg != null) ...[
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: _saveOk
                ? context.premium.softGreen
                : const Color(0xFFDC2626)
                    .withValues(alpha: context.isDark ? 0.22 : 0.08),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: _saveOk
                    ? AppColors.emeraldMain.withValues(alpha: .5)
                    : const Color(0xFFFCA5A5)),
          ),
          child: Row(children: [
            Icon(_saveOk ? Icons.check_circle_rounded : Icons.error_rounded,
                size: 19,
                color:
                    _saveOk ? AppColors.emeraldMain : const Color(0xFFDC2626)),
            const SizedBox(width: 8),
            Expanded(
                child: Text(_saveMsg!,
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: context.premium.onSurface))),
          ]),
        ),
      ],
      const SizedBox(height: 11),
      PremiumPrimaryButton(
        label: _saving ? 'Menyimpan…' : 'Simpan Semua Nilai',
        icon: Icons.save_rounded,
        onPressed: _saving || students.isEmpty ? null : _save,
      ),
    ]);
  }

  Widget _studentsTab() {
    var students = _students;
    if (_onlyIncomplete) {
      students = students.where((s) => !_isComplete(s)).toList();
    }
    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      students =
          students.where((s) => _nameOf(s).toLowerCase().contains(q)).toList();
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        onChanged: (v) => setState(() => _query = v),
        decoration: premiumFieldDecoration(
          label: 'Cari santri',
          hint: 'Ketik nama santri',
          icon: Icons.search_rounded,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 7, children: [
        for (final f in [(false, 'Semua'), (true, 'Belum Lengkap')])
          _chipSentuh(
            label: f.$2,
            selected: _onlyIncomplete == f.$1,
            onTap: () => setState(() => _onlyIncomplete = f.$1),
          ),
      ]),
      const SizedBox(height: 9),
      if (students.isEmpty)
        PremiumEmptyState(
          icon: Icons.groups_rounded,
          title: 'Tidak ada santri',
          message: _onlyIncomplete
              ? 'Tidak ada santri yang belum lengkap pada daftar ini.'
              : 'Belum ada santri pada kelas ini dari server.',
        )
      else
        for (final s in students) ...[
          Builder(builder: (_) {
            final sc = _scoresOf(s);
            final fin = _finalOf(s);
            return PremiumCard(
              padding: EdgeInsets.zero,
              child: PremiumListRow(
                leading: PersonAvatar(
                    name: _nameOf(s), photo: PersonAvatar.photoOf(s), size: 38),
                title: _nameOf(s),
                subtitle:
                    'Harian ${_fmtScore(_num(sc['harian'] ?? sc['daily']))} • Tugas ${_fmtScore(_num(sc['assignment_avg'] ?? sc['tugas']))} • Praktik ${_fmtScore(_num(sc['praktik'] ?? sc['practice']))} • UTS ${_fmtScore(_num(sc['midterm'] ?? sc['uts']))} • UAS ${_fmtScore(_num(sc['final'] ?? sc['uas']))}',
                badge: '${_fmtScore(fin)} ${fin == null ? 'belum' : 'akhir'}',
                badgeColor:
                    fin == null ? AppColors.goldDark : AppColors.emeraldMain,
              ),
            );
          }),
          const SizedBox(height: 7),
        ],
    ]);
  }

  num? _num(dynamic v) =>
      v is num ? v : num.tryParse('${v ?? ''}'.replaceAll(',', '.'));
}
