import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import 'api_features_screen.dart' show fmtDateId;
import 'bank_soal_screen.dart';
import 'cbt_webview_screen.dart';
import 'kbm_delegation_screen.dart';
import 'teacher_work_screen.dart';
import '../widgets/premium_form.dart';

enum AcademicModuleType {
  materials,
  tasks,
  exams,
  grades,
  attendance,
  teacherSessions,
  teacherDuty,
  kbmDelegations,
  agenda,
}

class AcademicModuleScreen extends StatefulWidget {
  final AcademicModuleType type;
  final String title;

  /// Data contoh hanya untuk screenshot/tes, berlabel di layar.
  final List<dynamic>? previewItems;

  /// Pasangan kelas-mapel contoh (screenshot/tes form guru).
  final List<dynamic>? previewContexts;

  const AcademicModuleScreen({
    super.key,
    required this.type,
    required this.title,
    this.previewItems,
    this.previewContexts,
  });

  @override
  State<AcademicModuleScreen> createState() => _AcademicModuleScreenState();
}

class _AcademicModuleScreenState extends State<AcademicModuleScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _items = [];
  String _query = '';
  String _filter = 'Semua';
  List<Map<String, dynamic>> _materialContexts = [];
  List<Map<String, dynamic>> _examContexts = [];
  bool _examContextsLoaded = false;

  bool get _isExams => widget.type == AcademicModuleType.exams;

  /// Guru/admin/kepsek mengelola bank; siswa hanya memantau ujian.
  bool get _canManageExams =>
      _isExams &&
      (widget.previewContexts != null ||
          ApiClient.instance.currentRole == 'guru' ||
          ApiClient.instance.isAdminOrPrincipal);

  /// Admin/kepala sekolah melihat semua bank; guru biasa hanya
  /// mapel ampuannya (PAI bukan ampunan Sandi, jangan tampil).
  bool get _seeAllExams =>
      widget.previewContexts == null && ApiClient.instance.isAdminOrPrincipal;

  bool get _isTeacherMaterials =>
      widget.type == AcademicModuleType.materials &&
      (widget.previewContexts != null ||
          ApiClient.instance.currentRole == 'guru');

  /// Guru di Tugas & PR: tombol buat tugas membuka form
  /// (POST /teacher/tasks, Sandi 26 Des 2026).
  bool get _isTeacherTasks =>
      widget.type == AcademicModuleType.tasks &&
      (widget.previewContexts != null ||
          ApiClient.instance.currentRole == 'guru');

  Future<void> _openCreateTask() async {
    if (_materialContexts.isEmpty && widget.previewItems == null) {
      try {
        final ws = await ApiClient.instance.getTeacherMaterialWorkspace();
        final ctx = ws['contexts'];
        if (ctx is List) {
          _materialContexts = ctx
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {}
    }
    if (!mounted) return;
    if (_materialContexts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Pasangan kelas-mapel yang Anda ampu belum termuat. Tarik untuk memuat ulang.')));
      return;
    }
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => TaskFormScreen(
              contexts: _materialContexts,
              preview: widget.previewItems != null,
            )));
    if (saved == true && mounted && widget.previewItems == null) _load();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.previewItems != null) {
      setState(() {
        _items = widget.previewItems!;
        _materialContexts = (widget.previewContexts ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _examContexts = _materialContexts;
        _examContextsLoaded = widget.previewContexts != null;
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      dynamic res;
      switch (widget.type) {
        case AcademicModuleType.materials:
          res = await ApiClient.instance.getMaterials();
          break;
        case AcademicModuleType.tasks:
          res = await ApiClient.instance.getTasks();
          break;
        case AcademicModuleType.exams:
          res = await ApiClient.instance.getExams();
          break;
        case AcademicModuleType.grades:
          res = await ApiClient.instance.getGrades();
          break;
        case AcademicModuleType.attendance:
          res = await ApiClient.instance.getAttendance();
          break;
        case AcademicModuleType.teacherSessions:
          res = await ApiClient.instance.getTeacherSessions();
          break;
        case AcademicModuleType.teacherDuty:
          res = await ApiClient.instance.getTeacherDuty();
          break;
        case AcademicModuleType.kbmDelegations:
          res = await ApiClient.instance.getKbmDelegations();
          break;
        case AcademicModuleType.agenda:
          res = await ApiClient.instance.getAgenda();
          break;
      }

      final normalized = academicItems(res);
      if (!mounted) return;
      setState(() {
        _items = normalized;
        _loading = false;
      });
      if (_isExams &&
          ApiClient.instance.currentRole == 'guru' &&
          !ApiClient.instance.isAdminOrPrincipal) {
        try {
          final ws = await ApiClient.instance.getTeacherMaterialWorkspace();
          final ctx = ws['contexts'];
          if (mounted && ctx is List) {
            setState(() {
              _examContexts = ctx
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
              _examContextsLoaded = true;
            });
          }
        } catch (_) {
          // Saringan ampunan belum termuat: banner jujur tampil,
          // patch server tetap menolak bank di luar ampunan.
        }
      }
      if (_isTeacherMaterials || _isTeacherTasks) {
        try {
          final ws = await ApiClient.instance.getTeacherMaterialWorkspace();
          final ctx = ws['contexts'];
          if (mounted && ctx is List) {
            setState(() => _materialContexts = ctx
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList());
          }
        } catch (_) {
          // Daftar tetap tampil; tombol tambah menjelaskan bila
          // pasangan kelas-mapel belum termuat.
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _taskStatusLabel(dynamic status) {
    switch ((status ?? '').toString()) {
      case 'submitted':
        return 'Sudah dikumpulkan';
      case 'late':
        return 'Terlambat';
      case 'graded':
        return 'Sudah dinilai';
      case 'not_submitted':
        return 'Belum dikumpulkan';
      default:
        return statusLabelId(status); // pending/acc diterjemahkan
    }
  }

  Future<void> _submitTask(Map<String, dynamic> item) async {
    final noteCtrl = TextEditingController();
    XFile? picked;
    final send = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PremiumSheetHeader(
                icon: Icons.upload_file_rounded,
                title: 'Kumpulkan: ${item['title'] ?? 'Tugas'}',
                subtitle:
                    'Foto hasil pekerjaanmu, lalu kirim ke guru. File foto JPG/PNG.',
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final img = await ImagePicker().pickImage(
                            source: ImageSource.camera, imageQuality: 85);
                        if (img != null) setSheet(() => picked = img);
                      },
                      icon: const Icon(Icons.photo_camera_rounded, size: 18),
                      label: const Text('Kamera'),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final img = await ImagePicker().pickImage(
                            source: ImageSource.gallery, imageQuality: 85);
                        if (img != null) setSheet(() => picked = img);
                      },
                      icon: const Icon(Icons.photo_library_rounded, size: 18),
                      label: const Text('Galeri'),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50)),
                    ),
                  ),
                ],
              ),
              if (picked != null) ...[
                const SizedBox(height: 8),
                Text('Terpilih: ${picked!.name}',
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.emeraldMain)),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLength: 500,
                decoration: premiumFieldDecoration(
                  label: 'Catatan untuk guru (boleh kosong)',
                  icon: Icons.edit_note_rounded,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: PremiumPrimaryButton(
                  label: 'Kirim Tugas',
                  icon: Icons.send_rounded,
                  onPressed:
                      picked == null ? null : () => Navigator.of(ctx).pop(true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (send != true || picked == null) return;
    try {
      await ApiClient.instance.submitTask(
        item['id'],
        fileBytes: await picked!.readAsBytes(),
        fileName: picked!.name,
        note: noteCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tugas berhasil dikumpulkan.')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _openWebPortal() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CbtWebViewScreen(
          title: 'Portal SyafiiyahCBT',
          url: ApiClient.webCbtUrl,
        ),
      ),
    );
  }

  List<String> get _filterOptions {
    switch (widget.type) {
      case AcademicModuleType.tasks:
        return [
          'Semua',
          'Belum',
          'Sudah dikumpulkan',
          'Terlambat',
          'Sudah dinilai'
        ];
      case AcademicModuleType.exams:
        return _canManageExams
            ? ['Semua', 'Ada soal', 'Belum ada soal']
            : ['Semua', 'Mendatang', 'Lampau'];
      case AcademicModuleType.agenda:
        return ['Semua', 'Mendatang', 'Lampau'];
      case AcademicModuleType.attendance:
        return ['Semua', 'Hadir', 'Izin', 'Sakit', 'Alpa'];
      case AcademicModuleType.grades:
        return ['Semua', 'Nilai terendah', 'Nilai tertinggi'];
      default:
        return ['Semua'];
    }
  }

  List<dynamic> get _shown {
    var source = _items;
    if (_isExams && _canManageExams && _examContextsLoaded) {
      source = filterBankSoal(
        _items
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
        taught: TaughtSubjects.fromContexts(_examContexts),
        seeAll: _seeAllExams,
      );
    }
    var list = source.where((raw) {
      if (_query.isEmpty) return true;
      return raw.toString().toLowerCase().contains(_query.toLowerCase());
    }).toList();
    Map<String, dynamic> m(dynamic r) =>
        r is Map ? Map<String, dynamic>.from(r) : {};
    if (_filter != 'Semua') {
      list = list.where((raw) {
        final it = m(raw);
        final st =
            (it['status'] ?? it['status_ujian'] ?? '').toString().toLowerCase();
        switch (_filter) {
          case 'Belum':
            return st.isEmpty || st.contains('not') || st.contains('belum');
          case 'Sudah dikumpulkan':
            return st == 'submitted';
          case 'Terlambat':
            return st == 'late' || st.contains('terlambat');
          case 'Sudah dinilai':
            return st == 'graded';
          case 'Hadir':
          case 'Izin':
          case 'Sakit':
          case 'Alpa':
            return attendanceStatusLabel(it['status'] ?? it['keterangan']) ==
                _filter;
          case 'Ada soal':
            return bankQuestionCount(it) > 0;
          case 'Belum ada soal':
            return bankQuestionCount(it) == 0;
          case 'Mendatang':
          case 'Lampau':
            final d = DateTime.tryParse((it['start_at'] ??
                    it['tanggal'] ??
                    it['tgl_mulai'] ??
                    it['exam_date'] ??
                    '')
                .toString()
                .replaceFirst(' ', 'T'));
            if (d == null) return _filter == 'Mendatang';
            final now = DateTime.now();
            final past = DateTime(d.year, d.month, d.day)
                .isBefore(DateTime(now.year, now.month, now.day));
            return _filter == 'Lampau' ? past : !past;
          default:
            return true;
        }
      }).toList();
    }
    if (widget.type == AcademicModuleType.agenda) {
      DateTime? dOf(dynamic r) {
        final it = m(r);
        return DateTime.tryParse(
            (it['start_at'] ?? it['tanggal'] ?? it['tgl_mulai'] ?? '')
                .toString()
                .replaceFirst(' ', 'T'));
      }

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      bool pastOf(dynamic r) {
        final d = dOf(r);
        return d != null && DateTime(d.year, d.month, d.day).isBefore(today);
      }

      list.sort((a, b) {
        final pa = pastOf(a), pb = pastOf(b);
        if (pa != pb) return pa ? 1 : -1; // mendatang di atas, lampau di bawah
        final da = dOf(a), db = dOf(b);
        if (da == null || db == null) return 0;
        return pa ? db.compareTo(da) : da.compareTo(db);
      });
    }
    if (_filter == 'Nilai terendah' || _filter == 'Nilai tertinggi') {
      double v(dynamic r) => (gradeValueOf(m(r)) ?? 0).toDouble();
      list.sort((a, b) => _filter == 'Nilai terendah'
          ? v(a).compareTo(v(b))
          : v(b).compareTo(v(a)));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    // Titip KBM punya alur sendiri: tombol + form + status.
    if (widget.type == AcademicModuleType.kbmDelegations) {
      return const KbmDelegationScreen();
    }
    return Scaffold(
      appBar: premiumAppBar(
        title: widget.title,
        actions: [
          if (widget.type == AcademicModuleType.exams ||
              widget.type == AcademicModuleType.teacherSessions)
            IconButton(
              tooltip: 'Buka Portal Web CBT',
              onPressed: _openWebPortal,
              icon: const Icon(Icons.open_in_new_rounded),
            ),
        ],
      ),
      floatingActionButton: _isTeacherTasks
          ? FloatingActionButton.extended(
              onPressed: _openCreateTask,
              backgroundColor: AppColors.emeraldDeep,
              foregroundColor: Colors.white,
              extendedPadding: const EdgeInsets.symmetric(horizontal: 14),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Buat Tugas',
                  style: TextStyle(
                      fontSize: AppSizes.fontBody,
                      fontWeight: FontWeight.w900)),
            )
          : _isTeacherMaterials
              ? FloatingActionButton.extended(
                  // Kecil rapi (Sandi 26 Des 2026): FAB bawaan kebesaran
                  // dan menutupi kartu terakhir.
                  onPressed: () => _openMaterialForm(),
                  backgroundColor: AppColors.emeraldDeep,
                  foregroundColor: Colors.white,
                  extendedPadding:
                      const EdgeInsets.symmetric(horizontal: 14),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Buat Materi',
                      style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          fontWeight: FontWeight.w900)),
                )
              : _canManageExams
                  ? FloatingActionButton.extended(
                      onPressed: () => _openBankForm(),
                      backgroundColor: AppColors.emeraldDeep,
                      foregroundColor: Colors.white,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Buat Bank Soal',
                          style: TextStyle(fontWeight: FontWeight.w900)),
                    )
                  : null,
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep))
              : _error != null
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
                      children: [
                        PremiumEmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: 'Belum bisa memuat',
                          message: _error!,
                          color: const Color(0xFFDC2626),
                          actionLabel: 'Muat Ulang',
                          actionIcon: Icons.refresh_rounded,
                          onAction: _load,
                        ),
                      ],
                    )
                  : _items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 28, 16, 96),
                          children: [
                            PremiumSectionTitle(
                                icon: _iconForType(),
                                title: widget.title,
                                subtitle: _isTeacherTasks
                                    ? 'Tugas untuk siswa tampil di sini'
                                    : _isTeacherMaterials
                                        ? 'Materi ajar untuk siswa tampil di sini'
                                        : 'Isi menu ini tampil di sini'),
                            const SizedBox(height: 10),
                            PremiumEmptyState(
                              icon: _iconForType(),
                              title: _isTeacherTasks
                                  ? 'Belum ada tugas & PR'
                                  : 'Belum ada ${widget.title.toLowerCase()}',
                              message: _isTeacherTasks
                                  ? 'Ketuk Buat Tugas untuk membuat tugas pertama untuk siswa kelas yang Anda ampu.'
                                  : _isTeacherMaterials
                                      ? 'Ketuk Buat Materi untuk membuat materi pertama untuk siswa.'
                                      : widget.type == AcademicModuleType.exams
                                          ? 'Belum ada data ujian saat ini. Portal CBT bisa dibuka dari tombol di bawah.'
                                          : 'Belum ada data ${widget.title.toLowerCase()} saat ini. Data dari server akan tampil di sini.',
                              color: _accentForType(),
                              actionLabel: _isTeacherTasks
                                  ? 'Buat Tugas Pertama'
                                  : _isTeacherMaterials
                                      ? 'Buat Materi Pertama'
                                      : widget.type == AcademicModuleType.exams
                                          ? 'Buka Portal SyafiiyahCBT'
                                          : null,
                              actionIcon: _isTeacherTasks
                                  ? Icons.assignment_add
                                  : _isTeacherMaterials
                                      ? Icons.add_rounded
                                      : Icons.language_rounded,
                              onAction: _isTeacherTasks
                                  ? _openCreateTask
                                  : _isTeacherMaterials
                                      ? () => _openMaterialForm()
                                      : widget.type == AcademicModuleType.exams
                                          ? _openWebPortal
                                          : null,
                            ),
                          ],
                        )
                      : ListView(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 96),
                          children: [
                            if (widget.previewItems != null) ...[
                              const Text('PRATINJAU DATA CONTOH',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.goldDark)),
                              const SizedBox(height: 6),
                            ],
                            TextField(
                              onChanged: (v) =>
                                  setState(() => _query = v.trim()),
                              decoration: premiumFieldDecoration(
                                label: 'Cari ${widget.title.toLowerCase()}',
                                hint: 'Ketik judul, mapel, kelas, nama…',
                                icon: Icons.search_rounded,
                              ),
                            ),
                            if (_filterOptions.length > 1) ...[
                              const SizedBox(height: 8),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(children: [
                                  for (final o in _filterOptions) ...[
                                    PremiumFilterChip(
                                      label: o,
                                      selected: _filter == o,
                                      onTap: () => setState(() => _filter = o),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                ]),
                              ),
                            ],
                            const SizedBox(height: 8),
                            if (widget.type ==
                                AcademicModuleType.teacherSessions)
                              _sessionSummary()
                            else if (widget.type ==
                                AcademicModuleType.materials)
                              _materialSummary()
                            else if (_isExams)
                              _bankSummary()
                            else if (widget.type == AcademicModuleType.agenda)
                              _agendaSummary()
                            else
                              _genericSummary(),
                            const SizedBox(height: 6),
                            if (_shown.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: PremiumEmptyState(
                                  icon: Icons.search_off_rounded,
                                  title: 'Tidak ada data yang cocok',
                                  message:
                                      'Coba kata pencarian atau saringan lain.',
                                  color: _accentForType(),
                                ),
                              )
                            else
                              for (var i = 0; i < _shown.length; i++) ...[
                                if (widget.type == AcademicModuleType.agenda &&
                                    _filter == 'Semua' &&
                                    _agendaSectionChanged(i))
                                  _agendaSectionHeader(_shown[i]),
                                _buildItemCard(_shown[i]),
                                SizedBox(
                                    height: widget.type ==
                                                AcademicModuleType
                                                    .teacherSessions ||
                                            widget.type ==
                                                AcademicModuleType.materials
                                        ? 6
                                        : 8),
                              ],
                          ],
                        ),
        ),
      )),
    );
  }

  DateTime? _agendaDate(Map<String, dynamic> item) => DateTime.tryParse(
      (item['start_at'] ?? item['tanggal'] ?? item['tgl_mulai'] ?? '')
          .toString()
          .replaceFirst(' ', 'T'));

  bool _agendaPast(Map<String, dynamic> item) {
    final d = _agendaDate(item);
    if (d == null) return false;
    final now = DateTime.now();
    return DateTime(d.year, d.month, d.day)
        .isBefore(DateTime(now.year, now.month, now.day));
  }

  bool _agendaSectionChanged(int i) {
    Map<String, dynamic> m(dynamic r) =>
        r is Map ? Map<String, dynamic>.from(r) : {};
    if (i == 0) return true;
    return _agendaPast(m(_shown[i])) != _agendaPast(m(_shown[i - 1]));
  }

  Widget _agendaSummary() {
    final upcoming = _shown
        .where(
            (r) => !_agendaPast(r is Map ? Map<String, dynamic>.from(r) : {}))
        .length;
    final past = _shown.length - upcoming;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF064E3B), Color(0xFF059669)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFD4A017).withOpacity(.65)),
      ),
      child: Row(children: [
        const Icon(Icons.event_available_rounded,
            color: Color(0xFFF6C453), size: 17),
        const SizedBox(width: 7),
        Text('$upcoming mendatang',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w900)),
        const SizedBox(width: 8),
        Text('•  $past sudah lewat',
            style: TextStyle(
                color: Colors.white.withOpacity(.82),
                fontSize: 11,
                fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _agendaSectionHeader(dynamic raw) {
    final item =
        raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    final past = _agendaPast(item);
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 5),
      child: Row(children: [
        Icon(past ? Icons.history_rounded : Icons.upcoming_rounded,
            size: 14,
            color: past ? context.premium.muted : AppColors.emeraldMain),
        const SizedBox(width: 5),
        Text(past ? 'Sudah lewat' : 'Mendatang',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: past ? context.premium.muted : AppColors.emeraldMain)),
        const SizedBox(width: 7),
        Expanded(child: Divider(color: Color(0xFFD4A017).withOpacity(.45))),
      ]),
    );
  }

  Widget _buildAgendaCard(Map<String, dynamic> item) {
    final d = _agendaDate(item);
    final past = _agendaPast(item);
    final now = DateTime.now();
    final days = d == null
        ? null
        : DateTime(d.year, d.month, d.day)
            .difference(DateTime(now.year, now.month, now.day))
            .inDays;
    final countdown = days == null
        ? ''
        : days == 0
            ? 'Hari ini'
            : days == 1
                ? 'Besok'
                : days > 1
                    ? '$days hari lagi'
                    : '${-days} hari lalu';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des'
    ];
    final title = cleanField(item, ['title', 'judul', 'nama'], 'Agenda');
    final category =
        categoryLabelId(item['category_label'] ?? item['category'] ?? '');
    final location = stripHtmlInline(item['location'] ?? item['tempat']);
    final time = d == null
        ? ''
        : '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
    final desc =
        stripHtmlInline(item['description'] ?? item['body'] ?? item['isi']);
    return Opacity(
      opacity: past ? .62 : 1,
      child: PremiumCard(
        padding: const EdgeInsets.all(9),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: past
                      ? [const Color(0xFF9CA3AF), const Color(0xFF6B7280)]
                      : [const Color(0xFF064E3B), const Color(0xFF059669)]),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: Color(0xFFD4A017).withOpacity(.7)),
            ),
            child: Column(children: [
              Text(d == null ? '-' : '${d.day}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1,
                      fontWeight: FontWeight.w900)),
              Text(d == null ? '' : months[d.month - 1],
                  style: const TextStyle(
                      color: Color(0xFFF6C453),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900)),
            ]),
          ),
          const SizedBox(width: 9),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                          color: context.premium.onSurface)),
                ),
                if (countdown.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: past
                          ? const Color(0xFFF3F4F6)
                          : const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color: past
                              ? context.premium.border
                              : Color(0xFFD4A017).withOpacity(.6)),
                    ),
                    child: Text(countdown,
                        style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: past
                                ? context.premium.muted
                                : AppColors.goldDark)),
                  ),
                ],
              ]),
              const SizedBox(height: 3),
              Text(
                [
                  if (d != null)
                    formatDateId(
                        item['start_at'] ??
                            item['tanggal'] ??
                            item['tgl_mulai'],
                        withTime: false),
                  if (time.isNotEmpty && time != '00.00') time,
                  if (location.isNotEmpty) location,
                ].join(' • '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.3, color: context.premium.muted),
              ),
              if (category.isNotEmpty || desc.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [
                  if (category.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(category,
                          style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.emeraldDeep)),
                    ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(desc,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10, color: context.premium.muted)),
                    ),
                  ],
                ]),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _buildItemCard(dynamic raw) {
    final item =
        raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    if (widget.type == AcademicModuleType.teacherSessions) {
      return _buildSessionCard(item);
    }
    if (widget.type == AcademicModuleType.materials) {
      return _buildMaterialCard(item);
    }
    if (widget.type == AcademicModuleType.agenda) {
      return _buildAgendaCard(item);
    }
    if (_isExams) {
      return BankSoalCard(
        item: item,
        canManage: _canManageExams,
        onTap: () => _openBank(item),
        onEdit: _canManageExams ? () => _openBankForm(item) : null,
        onDelete: _canManageExams ? () => _deleteBank(item) : null,
      );
    }

    var title = cleanField(
        item,
        [
          'title',
          'teacher_name',
          'nama_guru',
          'judul_materi',
          'nama_mapel',
          'subject_name',
          'materi'
        ],
        'Item');
    // Kehadiran Saya: baris {tanggal, status:'S'} dulu tampil
    // judul "Item" status "S" (tes Vivo siswa).
    if (widget.type == AcademicModuleType.attendance) {
      final d =
          formatDateId(item['tanggal'] ?? item['date'] ?? item['created_at']);
      title = d.isNotEmpty ? 'Kehadiran $d' : 'Kehadiran';
    }

    final subtitleParts = <String>[];
    for (final k in [
      'day_label',
      'duty_note',
      'no_hp',
      'nama_mapel',
      'nama_kelas',
      'class_name',
      'location',
      'tgl_mulai',
      'start_at',
      'tanggal'
    ]) {
      var v = stripHtmlInline(item[k]);
      if (k == 'start_at' || k == 'tanggal' || k == 'tgl_mulai') {
        v = formatDateId(item[k]);
      }
      if (v.isNotEmpty && v != title) subtitleParts.add(v);
    }

    final badge = (item['predikat'] ??
            item['status_ujian'] ??
            (widget.type == AcademicModuleType.tasks && item['status'] != null
                ? _taskStatusLabel(item['status'])
                : widget.type == AcademicModuleType.attendance
                    ? attendanceStatusLabel(
                        item['status'] ?? item['keterangan'])
                    : item['status']) ??
            item['category'] ??
            (item['akhir'] != null ? 'Nilai: ${item['akhir']}' : null) ??
            (item['nilai'] != null ? 'Nilai: ${item['nilai']}' : null))
        ?.toString();

    final rawLink =
        (item['link_file'] ?? item['youtube'] ?? item['file_url'])?.toString();
    final link = rawLink == null || rawLink.isEmpty
        ? null
        : ApiClient.resolveMediaUrl(rawLink);

    final isDuty = widget.type == AcademicModuleType.teacherDuty;
    return PremiumCard(
      padding: EdgeInsets.all(isDuty ? 9 : 10),
      child: Row(
        crossAxisAlignment:
            isDuty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          // Piket Guru (Sandi 26 Des 2026): foto guru asli kecil
          // lingkaran cincin emas, bukan ikon perisai. Server roster
          // sudah mengirim g.foto; belum ada/gagal dimuat = inisial
          // nama (PersonAvatar), jangan ikon kosong. Ketuk foto =
          // pop-up foto lingkaran besar + nama + jadwal piket.
          if (isDuty)
            GestureDetector(
              onTap: () => _showDutyPhoto(item, title, subtitleParts),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.goldMain.withValues(alpha: 0.75),
                      width: 1.4),
                ),
                child: PersonAvatar(
                  name: title,
                  photo: PersonAvatar.photoOf(item),
                  size: 40,
                  fallbackIcon: Icons.shield_rounded,
                ),
              ),
            )
          else
            PremiumSoftIcon(
                icon: _iconForType(), color: _accentForType(), size: 42),
          SizedBox(width: isDuty ? 10 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: context.premium.onSurface,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitleParts.take(3).join(' • '),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 10.6, color: context.premium.muted),
                  ),
                ],
                if (item['nilai'] != null || item['akhir'] != null) ...[
                  const SizedBox(height: 7),
                  Wrap(spacing: 6, runSpacing: 5, children: [
                    _chip(
                        Icons.menu_book_rounded,
                        'Pengetahuan ${item['nilai'] ?? '-'}',
                        AppColors.emeraldSoft,
                        AppColors.emeraldDeep),
                    _chip(Icons.stars_rounded, 'Akhir ${item['akhir'] ?? '-'}',
                        AppColors.goldSoft, AppColors.goldDark),
                  ]),
                ],
                if (widget.type == AcademicModuleType.tasks ||
                    widget.type == AcademicModuleType.agenda) ...[
                  if (stripHtmlInline(
                          item['description'] ?? item['body'] ?? item['isi'])
                      .isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                        excerptAtWordBoundary(
                            item['description'] ?? item['body'] ?? item['isi'],
                            maxChars: 220),
                        maxLines: 5,
                        softWrap: true,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                            fontSize: 11, color: context.premium.muted)),
                  ],
                  if (item['deadline'] != null || item['score'] != null) ...[
                    const SizedBox(height: 7),
                    Wrap(spacing: 6, runSpacing: 5, children: [
                      if (item['deadline'] != null)
                        _chip(
                            Icons.schedule_rounded,
                            'Tenggat ${fmtDateId(item['deadline'])}',
                            AppColors.goldSoft,
                            AppColors.goldDark),
                      if (item['score'] != null)
                        _chip(Icons.stars_rounded, 'Nilai ${item['score']}',
                            AppColors.emeraldSoft, AppColors.emeraldDeep),
                    ]),
                  ],
                  if ((item['teacher_note'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                        'Catatan guru: ${stripHtmlInline(item['teacher_note'])}',
                        style: TextStyle(
                            fontSize: 11, color: context.premium.muted)),
                  ],
                  if (widget.type == AcademicModuleType.tasks &&
                      item['status'] != 'graded' &&
                      ApiClient.instance.currentRole == 'siswa') ...[
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () => _submitTask(item),
                      icon: const Icon(Icons.upload_file_rounded, size: 17),
                      label: Text(
                          item['status'] == 'submitted' ||
                                  item['status'] == 'late'
                              ? 'Kumpulkan Ulang'
                              : 'Kumpulkan Tugas',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w900)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emeraldDeep,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ],
                ],
                if (link != null && link.isNotEmpty) ...[
                  const SizedBox(height: 7),
                  InkWell(
                    onTap: () async {
                      final ok = await launchUrl(Uri.parse(link),
                          mode: LaunchMode.externalApplication);
                      if (!ok && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Tidak bisa membuka tautan.')));
                      }
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      alignment: Alignment.centerLeft,
                      child: const Text(
                        'Buka Tautan Materi →',
                        style: TextStyle(
                          fontSize: 10.6,
                          fontWeight: FontWeight.w700,
                          color: AppColors.emeraldMain,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (badge != null && badge.isNotEmpty)
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: _accentForType()
                      .withValues(alpha: context.isDark ? 0.30 : 0.13),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: _accentForType().withValues(alpha: 0.5)),
                ),
                child: Text(
                  badge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 9.8,
                    fontWeight: FontWeight.w900,
                    color: context.isDark
                        ? Color.lerp(_accentForType(), Colors.white, 0.5)
                        : _accentForType(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ---- Bank Soal CBT: pantau/preview/analisis + kelola guru.
  Future<void> _openBank(Map<String, dynamic> item) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => BankSoalDetailScreen(
              item: item,
              canManage: _canManageExams,
              preview: widget.previewItems != null,
              contexts: _examContexts,
            )));
    if (changed == true && mounted && widget.previewItems == null) _load();
  }

  Future<void> _openBankForm([Map<String, dynamic>? item]) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => BankSoalFormScreen(
              contexts: _examContexts,
              item: item,
              preview: widget.previewItems != null,
            )));
    if (saved == true && mounted && widget.previewItems == null) _load();
  }

  Future<void> _deleteBank(Map<String, dynamic> item) async {
    if (!await confirmDeleteBank(context, item) || !mounted) return;
    if (widget.previewItems != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pratinjau data contoh: tidak ada yang dihapus.')));
      return;
    }
    try {
      await ApiClient.instance.deleteBankSoal(bankInt(item['id']));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bank soal berhasil dihapus.')));
      _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Belum bisa menghapus. $bankWaitingServer')));
    }
  }

  Widget _bankSummary() {
    final shownMaps = _shown
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final a = bankListAnalysis(shownMaps);
    final hidden = _items.length - shownMaps.length;
    final taughtCodes =
        TaughtSubjects.fromContexts(_examContexts).codes.toList()..sort();
    final perMapel = (a['per_subject'] as Map<String, int>)
        .entries
        .map((e) => '${e.key} ${e.value}')
        .join(' • ');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.emeraldDeep, Color(0xFF0B7A55)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.goldLight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.quiz_rounded, size: 16, color: Color(0xFFFDE68A)),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
                '${a['banks']} bank soal • ${a['questions']} soal'
                '${perMapel.isEmpty ? '' : ' • $perMapel'}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
          ),
          if ((a['pg'] as int) > 0 || (a['essay'] as int) > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(999)),
              child: Text('${a['pg']} PG • ${a['essay']} esai tampil',
                  style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emeraldDeep)),
            ),
        ]),
        if (_canManageExams && !_seeAllExams) ...[
          const SizedBox(height: 5),
          Text(
              _examContextsLoaded
                  ? 'Sesuai mapel ampunan Anda'
                      '${taughtCodes.isEmpty ? '' : ': ${taughtCodes.join(' • ')}'}'
                      '${hidden > 0 && _filter == 'Semua' && _query.isEmpty ? ' • $hidden bank di luar ampunan tidak ditampilkan' : ''}'
                  : 'Saringan mapel ampunan belum termuat, tarik untuk memuat ulang.',
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFDE68A))),
        ],
        if (_seeAllExams) ...[
          const SizedBox(height: 5),
          const Text('Admin/kepala sekolah: semua mapel tampil.',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFFDE68A))),
        ],
      ]),
    );
  }

  // ---- Materi Ajar: bahan belajar guru untuk siswa (isi teks,
  // file, tautan, atau video). Kartu selalu bisa diketuk membuka
  // detail; sebelumnya isi materi dari server tidak ditampilkan
  // sama sekali sehingga materi teks terasa tidak bisa dibuka.
  List<Map<String, String>> _materialAttachments(Map<String, dynamic> item) {
    final out = <Map<String, String>>[];
    void add(String label, dynamic raw, IconData icon) {
      final v = (raw ?? '').toString().trim();
      if (v.isEmpty || v == 'null') return;
      out.add({
        'label': label,
        'url': ApiClient.resolveMediaUrl(v),
        'icon': icon.codePoint.toString()
      });
    }

    add('Tonton Video', item['youtube'], Icons.play_circle_fill_rounded);
    add('Buka Tautan Materi', item['link_file'] ?? item['link'],
        Icons.link_rounded);
    add('Buka Berkas Materi', item['file_url'], Icons.attach_file_rounded);
    // Field file server berupa serialize PHP berisi src/nama berkas.
    final fileRaw = (item['file'] ?? '').toString();
    for (final m in RegExp(r'"src";s:\d+:"([^"]+)"').allMatches(fileRaw)) {
      add('Buka Berkas Materi', m.group(1), Icons.attach_file_rounded);
    }
    return out;
  }

  String _materialBody(Map<String, dynamic> item) =>
      stripHtml(item['description'] ??
          item['isi_materi'] ??
          item['body'] ??
          item['isi'] ??
          item['content']);

  void _openMaterial(Map<String, dynamic> item) {
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => MaterialDetailScreen(item: item)));
  }

  Future<void> _openMaterialForm([Map<String, dynamic>? item]) async {
    if (_materialContexts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Pasangan kelas-mapel yang Anda ampu belum termuat. Tarik untuk memuat ulang.')));
      return;
    }
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => MaterialFormScreen(
              contexts: _materialContexts,
              item: item,
              preview: widget.previewItems != null,
            )));
    if (saved == true && mounted && widget.previewItems == null) _load();
  }

  Widget _materialSummary() {
    final total = _shown.length;
    final withBody = _shown.where((raw) {
      final it =
          raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      return _materialBody(it).isNotEmpty ||
          _materialAttachments(it).isNotEmpty;
    }).length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.emeraldDeep, Color(0xFF0B7A55)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.goldLight),
      ),
      child: Row(children: [
        const Icon(Icons.menu_book_rounded, size: 16, color: Color(0xFFFDE68A)),
        const SizedBox(width: 7),
        Expanded(
          child: Text('$total materi • ketuk kartu untuk membaca',
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: Colors.white)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
              color: const Color(0xFFD1FAE5),
              borderRadius: BorderRadius.circular(999)),
          child: Text('$withBody siap dibuka',
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.emeraldDeep)),
        ),
      ]),
    );
  }

  Widget _buildMaterialCard(Map<String, dynamic> item) {
    final title = cleanField(
        item,
        ['title', 'judul_materi', 'nama_mapel', 'subject_name', 'materi'],
        'Materi');
    final subject = cleanField(item, ['nama_mapel', 'subject_name'], '');
    final cls = cleanField(item, ['nama_kelas', 'class_name', 'kelas'], '');
    final teacher = cleanField(item, ['teacher_name', 'nama_guru'], '');
    final body = _materialBody(item);
    final attachments = _materialAttachments(item);
    final hasVideo = attachments.any((a) => a['label'] == 'Tonton Video');
    final hasFile = attachments.any((a) => a['label'] != 'Tonton Video');
    final minutes = body.isEmpty
        ? 0
        : (body.split(RegExp(r'\s+')).length / 180).ceil().clamp(1, 99);
    final subtitle = [
      if (subject.isNotEmpty) subject,
      if (cls.isNotEmpty) cls,
    ].join('  •  ');
    // Kecil rapi premium (Sandi 26 Des 2026): kartu lama kebesaran,
    // tombol Edit melayang di tengah barisan chip setinggi 48 dengan
    // space kosong besar di bawahnya. Sekarang: ikon 30, isi maks
    // 2 baris, chip ringkas satu baris, Edit tombol kecil sejajar
    // kanan di baris bawah kartu, chip "Ketuk untuk membuka" dibuang
    // (sudah ada di ringkasan atas daftar).
    return PremiumCard(
      onTap: () => _openMaterial(item),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PremiumSoftIcon(
              icon: hasVideo
                  ? Icons.play_circle_fill_rounded
                  : Icons.menu_book_rounded,
              color:
                  hasVideo ? const Color(0xFFB91C1C) : const Color(0xFF0F766E),
              size: 30),
          const SizedBox(width: 8),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: AppSizes.fontCardTitle,
                      height: 1.15,
                      color: context.premium.onSurface)),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(subtitle,
                    maxLines: 2,
                    softWrap: true,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: AppSizes.fontCaption,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: context.premium.muted)),
              ],
            ]),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded,
              size: 18, color: AppColors.goldDark),
        ]),
        if (body.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(excerptAtWordBoundary(body, maxChars: 110),
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: AppSizes.fontCaption,
                  height: 1.25,
                  color: context.premium.muted)),
        ],
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: Wrap(spacing: 4, runSpacing: 4, children: [
              if (body.isNotEmpty)
                _chip(Icons.article_rounded, 'Isi materi',
                    AppColors.emeraldSoft, AppColors.emeraldDeep),
              if (hasVideo)
                _chip(Icons.play_circle_fill_rounded, 'Video',
                    const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
              if (hasFile)
                _chip(Icons.attach_file_rounded, 'Berkas/tautan',
                    const Color(0xFFFEF3C7), AppColors.goldDark),
              if (minutes > 0)
                _chip(Icons.schedule_rounded, '±$minutes menit baca',
                    context.premium.chipBg, context.premium.chipFg),
            ]),
          ),
          if (_isTeacherMaterials) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: () => _openMaterialForm(item),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.emeraldDeep,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.goldLight),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.edit_rounded, size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text('Edit',
                      style: TextStyle(
                          fontSize: AppSizes.fontSmall,
                          fontWeight: FontWeight.w900,
                          color: Colors.white)),
                ]),
              ),
            ),
          ],
        ]),
        if (teacher.isNotEmpty) ...[
          const SizedBox(height: 5),
          Row(children: [
            Icon(Icons.person_rounded,
                size: 11, color: context.premium.muted),
            const SizedBox(width: 3),
            Expanded(
              child: Text(dedupeRepeatedName(teacher),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontSmall,
                      fontWeight: FontWeight.w700,
                      color: context.premium.muted)),
            ),
          ]),
        ],
      ]),
    );
  }

  DateTime? _todayAt(dynamic v) {
    final t = (v ?? '').toString().trim();
    final m = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(t);
    if (m == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, int.parse(m.group(1)!),
        int.parse(m.group(2)!));
  }

  String _hm(dynamic v) {
    final t = (v ?? '').toString().trim();
    return t.length >= 5 ? t.substring(0, 5) : t;
  }

  Widget _chip(IconData icon, String label, Color bg, Color fg) {
    final dark = context.isDark;
    final fg2 = dark ? Color.lerp(fg, Colors.white, 0.45)! : fg;
    final filled = bg == AppColors.emeraldDeep;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
          color: filled ? bg : fg.withValues(alpha: dark ? 0.28 : 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: fg.withValues(alpha: 0.45))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 11, color: filled ? Colors.white : fg2),
        const SizedBox(width: 3),
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: filled ? Colors.white : fg2)),
        ),
      ]),
    );
  }

  void _openTeacherWork() {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const TeacherWorkScreen()));
  }

  Widget _sessionSummary() {
    final total = _shown.length;
    final belum = _shown.where((raw) {
      final it =
          raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
      return !teacherJournalFilled(it);
    }).length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.emeraldDeep, Color(0xFF0B7A55)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.goldLight),
      ),
      child: Row(children: [
        const Icon(Icons.cast_for_education_rounded,
            size: 16, color: Color(0xFFFDE68A)),
        const SizedBox(width: 7),
        Text('$total sesi hari ini',
            style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: Colors.white)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
              color: belum == 0
                  ? const Color(0xFFD1FAE5)
                  : const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(999)),
          child: Text(
              belum == 0 ? 'Semua jurnal terisi' : '$belum jurnal belum diisi',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color:
                      belum == 0 ? AppColors.emeraldDeep : AppColors.goldDark)),
        ),
      ]),
    );
  }

  Widget _buildSessionCard(Map<String, dynamic> item) {
    final subject = cleanField(
        item, ['subject_name', 'nama_mapel', 'title', 'materi'], 'Pelajaran');
    final cls = cleanField(item, ['class_name', 'nama_kelas', 'kelas'], '');
    final start = item['start_time'] ?? item['jam_mulai'] ?? item['start'];
    final end = item['end_time'] ?? item['jam_selesai'] ?? item['end'];
    final st = _todayAt(start);
    final en = _todayAt(end);
    final now = DateTime.now();
    final status = st == null
        ? 'Jadwal hari ini'
        : now.isBefore(st)
            ? 'Belum mulai'
            : (en != null && now.isAfter(en))
                ? 'Selesai'
                : 'Berlangsung';
    final filled = teacherJournalFilled(item);
    final needsAction = !filled && status != 'Belum mulai';
    // Presensi: hanya tampilkan angka/status bila server mengirimnya.
    final attFlag = item['attendance_filled'] ??
        item['presensi_filled'] ??
        item['has_attendance'];
    final attCount = item['attendance_count'] ??
        item['present_count'] ??
        item['hadir_count'];
    final total = item['total_students'] ?? item['students_total'];
    final String presensi;
    if (attCount != null) {
      presensi = total != null
          ? 'Presensi $attCount/$total'
          : 'Presensi $attCount siswa';
    } else if (attFlag == true || attFlag == 1 || attFlag == '1') {
      presensi = 'Presensi terisi';
    } else if (attFlag != null) {
      presensi = 'Presensi belum diisi';
    } else {
      presensi = 'Presensi belum dicek';
    }
    final timeLabel =
        [_hm(start), _hm(end)].where((e) => e.isNotEmpty).join('–');
    final subtitle = [
      if (cls.isNotEmpty) cls,
      if (timeLabel.isNotEmpty) timeLabel,
    ].join('  •  ');
    return PremiumCard(
      onTap: _openTeacherWork,
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          PremiumSoftIcon(
              icon: Icons.cast_for_education_rounded,
              color: needsAction
                  ? const Color(0xFFB45309)
                  : const Color(0xFF0369A1),
              size: 36),
          const SizedBox(width: 8),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(subject,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      height: 1.15,
                      color: context.premium.onSurface)),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 10.4,
                        fontWeight: FontWeight.w700,
                        color: context.premium.muted)),
              ],
            ]),
          ),
          const SizedBox(width: 6),
          _chip(
              status == 'Berlangsung'
                  ? Icons.play_circle_fill_rounded
                  : status == 'Selesai'
                      ? Icons.check_circle_rounded
                      : Icons.schedule_rounded,
              status,
              status == 'Berlangsung'
                  ? const Color(0xFFFEE2E2)
                  : AppColors.emeraldSoft,
              status == 'Berlangsung'
                  ? const Color(0xFFB91C1C)
                  : AppColors.emeraldDeep),
        ]),
        const SizedBox(height: 7),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Expanded(
            child: Wrap(spacing: 5, runSpacing: 5, children: [
              _chip(
                  filled
                      ? Icons.check_circle_rounded
                      : Icons.warning_amber_rounded,
                  filled ? 'Jurnal sudah diisi' : 'Jurnal belum diisi',
                  filled ? AppColors.emeraldSoft : const Color(0xFFFEF3C7),
                  filled ? AppColors.emeraldDeep : AppColors.goldDark),
              _chip(Icons.fact_check_rounded, presensi, context.premium.chipBg,
                  context.premium.chipFg),
            ]),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _openTeacherWork,
            icon: const Icon(Icons.edit_note_rounded, size: 14),
            label: Text(filled ? 'Lihat Jurnal' : 'Isi Jurnal',
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  needsAction ? const Color(0xFFB45309) : AppColors.emeraldDeep,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 9),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11)),
            ),
          ),
        ]),
      ]),
    );
  }

  /// Pop-up foto guru piket: foto lingkaran besar fokus, nama,
  /// jadwal piket + nomor HP bila ada. Foto belum ada/gagal =
  /// inisial besar, jujur tidak mengarang foto.
  Future<void> _showDutyPhoto(Map<String, dynamic> item, String name,
      List<String> subtitleParts) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: Icons.shield_rounded,
        title: name,
        subtitle: subtitleParts.take(2).join(' • '),
        primaryLabel: 'Tutup',
        primaryIcon: Icons.check_rounded,
        onPrimary: () => Navigator.pop(ctx),
        showCancel: false,
        child: Center(
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.goldMain.withValues(alpha: 0.8),
                  width: 2),
            ),
            child: PersonAvatar(
              name: name,
              photo: PersonAvatar.photoOf(item),
              size: 148,
              fallbackIcon: Icons.shield_rounded,
            ),
          ),
        ),
      ),
    );
  }

  Color _accentForType() {
    switch (widget.type) {
      case AcademicModuleType.materials:
        return const Color(0xFF0F766E);
      case AcademicModuleType.tasks:
        return const Color(0xFF1D4ED8);
      case AcademicModuleType.exams:
        return const Color(0xFF7C3AED);
      case AcademicModuleType.grades:
        return AppColors.goldDark;
      case AcademicModuleType.attendance:
        return AppColors.emeraldMain;
      case AcademicModuleType.teacherSessions:
        return const Color(0xFF0369A1);
      case AcademicModuleType.teacherDuty:
        return const Color(0xFFBE185D);
      case AcademicModuleType.kbmDelegations:
        return const Color(0xFFB45309);
      case AcademicModuleType.agenda:
        return const Color(0xFF0B5D47);
    }
  }

  /// Ringkasan angka isi menu (Tugas/Nilai/Kehadiran/dll):
  /// ubin KPI premium, bukan teks "N data" polos.
  Widget _genericSummary() {
    final total = _shown.length;
    final accent = _accentForType();
    String secondValue;
    String secondLabel;
    IconData secondIcon;
    if (widget.type == AcademicModuleType.grades) {
      final vals = <num>[];
      for (final raw in _shown) {
        final it = raw is Map ? Map<String, dynamic>.from(raw) : {};
        final v = it['akhir'] ?? it['nilai'] ?? it['score'];
        final n = v is num ? v : num.tryParse('${v ?? ''}');
        if (n != null) vals.add(n);
      }
      secondValue = vals.isEmpty
          ? '-'
          : (vals.reduce((a, b) => a + b) / vals.length).toStringAsFixed(0);
      secondLabel = 'Rata-rata nilai';
      secondIcon = Icons.stars_rounded;
    } else if (widget.type == AcademicModuleType.tasks) {
      final done = _shown.where((raw) {
        final it = raw is Map ? Map<String, dynamic>.from(raw) : {};
        final st = '${it['status'] ?? ''}'.toLowerCase();
        return st == 'graded' || st == 'submitted' || st == 'late';
      }).length;
      secondValue = '$done';
      secondLabel = 'Sudah dikumpulkan';
      secondIcon = Icons.task_alt_rounded;
    } else if (widget.type == AcademicModuleType.attendance) {
      final hadir = _shown.where((raw) {
        final it = raw is Map ? Map<String, dynamic>.from(raw) : {};
        return attendanceStatusLabel(it['status'] ?? it['keterangan']) ==
            'Hadir';
      }).length;
      secondValue = '$hadir';
      secondLabel = 'Hari hadir';
      secondIcon = Icons.check_circle_rounded;
    } else {
      secondValue = '${_items.length}';
      secondLabel = 'Semua data';
      secondIcon = Icons.list_alt_rounded;
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
          child: PremiumKpiTile(
              icon: _iconForType(),
              value: '$total',
              label: '${widget.title} tampil',
              color: accent)),
      const SizedBox(width: 8),
      Expanded(
          child: PremiumKpiTile(
              icon: secondIcon,
              value: secondValue,
              label: secondLabel,
              color: AppColors.goldDark)),
      const SizedBox(width: 8),
      Expanded(
          child: PremiumKpiTile(
              icon: Icons.touch_app_rounded,
              value: total == 0 ? '-' : 'Ketuk',
              label: 'Kartu untuk rincian',
              color: const Color(0xFF0F766E))),
    ]);
  }

  IconData _iconForType() {
    switch (widget.type) {
      case AcademicModuleType.materials:
        return Icons.menu_book_rounded;
      case AcademicModuleType.tasks:
        return Icons.assignment_rounded;
      case AcademicModuleType.exams:
        return Icons.computer_rounded;
      case AcademicModuleType.grades:
        return Icons.stars_rounded;
      case AcademicModuleType.attendance:
        return Icons.fact_check_rounded;
      case AcademicModuleType.teacherSessions:
        return Icons.cast_for_education_rounded;
      case AcademicModuleType.teacherDuty:
        return Icons.shield_rounded;
      case AcademicModuleType.kbmDelegations:
        return Icons.forward_to_inbox_rounded;
      case AcademicModuleType.agenda:
        return Icons.event_note_rounded;
    }
  }
}

/// Detail Materi Ajar: isi teks materi dari server ditampilkan
/// rapi, berkas/tautan/video dibuka dari tombolnya.
class MaterialDetailScreen extends StatelessWidget {
  final Map<String, dynamic> item;
  const MaterialDetailScreen({super.key, required this.item});

  List<Map<String, String>> get _attachments {
    final out = <Map<String, String>>[];
    void add(String label, dynamic raw) {
      final v = (raw ?? '').toString().trim();
      if (v.isEmpty || v == 'null') return;
      out.add({'label': label, 'url': ApiClient.resolveMediaUrl(v)});
    }

    add('Tonton Video', item['youtube']);
    add('Buka Tautan Materi', item['link_file'] ?? item['link']);
    add('Buka Berkas Materi', item['file_url']);
    final fileRaw = (item['file'] ?? '').toString();
    for (final m in RegExp(r'"src";s:\d+:"([^"]+)"').allMatches(fileRaw)) {
      add('Buka Berkas Materi', m.group(1));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final title = cleanField(
        item,
        ['title', 'judul_materi', 'nama_mapel', 'subject_name', 'materi'],
        'Materi Ajar');
    final subject = cleanField(item, ['nama_mapel', 'subject_name'], '');
    final cls = cleanField(item, ['nama_kelas', 'class_name', 'kelas'], '');
    final teacher = cleanField(item, ['teacher_name', 'nama_guru'], '');
    final body = stripHtml(item['description'] ??
        item['isi_materi'] ??
        item['body'] ??
        item['isi'] ??
        item['content']);
    final meta = [
      if (subject.isNotEmpty) subject,
      if (cls.isNotEmpty) cls,
      if (teacher.isNotEmpty) teacher,
    ].join('  •  ');
    // Paragraf dipisah; baris judul bernomor dibuat menonjol.
    final paragraphs = materialParagraphs(body);
    return Scaffold(
      appBar: premiumAppBar(title: 'Materi Ajar'),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 96),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [
                  AppColors.emeraldDeep,
                  Color(0xFF0B7A55),
                  Color(0xFF065F46)
                ]),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.goldLight),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                            color: const Color(0x33FDE68A),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: const Color(0xFFFDE68A))),
                        child: const Icon(Icons.menu_book_rounded,
                            color: Color(0xFFFDE68A), size: 18),
                      ),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Text('Bahan belajar untuk siswa',
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFDE68A))),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16,
                            height: 1.25,
                            fontWeight: FontWeight.w900,
                            color: Colors.white)),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(meta,
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFD1FAE5))),
                    ],
                  ]),
            ),
            if (_attachments.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final a in _attachments) ...[
                SizedBox(
                  width: double.infinity,
                  child: PremiumPrimaryButton(
                    label: a['label']!,
                    icon: a['label'] == 'Tonton Video'
                        ? Icons.play_circle_fill_rounded
                        : Icons.open_in_new_rounded,
                    onPressed: () async {
                      final ok = await launchUrl(Uri.parse(a['url']!),
                          mode: LaunchMode.externalApplication);
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Tidak bisa membuka tautan.')));
                      }
                    },
                  ),
                ),
                const SizedBox(height: 7),
              ],
            ],
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
              decoration: context.premium.cardDecoration(radius: 18),
              child: body.isEmpty
                  ? Text(
                      'Isi teks materi belum ada di server. '
                      'Buka berkas/tautan/video di atas bila tersedia, '
                      'atau tanyakan ke guru pengampu.',
                      style:
                          TextStyle(fontSize: 12, color: context.premium.muted))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final para in paragraphs) ...[
                          Text(para,
                              style: TextStyle(
                                  fontSize: RegExp(r'^\d+[.)]\s').hasMatch(para)
                                      ? 13.5
                                      : 12.5,
                                  height: 1.45,
                                  fontWeight:
                                      RegExp(r'^\d+[.)]\s').hasMatch(para)
                                          ? FontWeight.w900
                                          : FontWeight.w500,
                                  color: RegExp(r'^\d+[.)]\s').hasMatch(para)
                                      ? context.premium.iconFg
                                      : context.premium.onSurface)),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      )),
    );
  }
}

/// Form Buat/Edit Materi Ajar guru, premium kompak.
/// Cara buatnya sederhana: 1 pilih kelas-mapel yang diampu,
/// 2 judul + isi materi, 3 tautan/video bila ada, lalu
/// Bagikan ke siswa atau simpan Draf.
class MaterialFormScreen extends StatefulWidget {
  final List<Map<String, dynamic>> contexts;
  final Map<String, dynamic>? item;
  final bool preview;
  const MaterialFormScreen({
    super.key,
    required this.contexts,
    this.item,
    this.preview = false,
  });
  @override
  State<MaterialFormScreen> createState() => _MaterialFormScreenState();
}

class _MaterialFormScreenState extends State<MaterialFormScreen> {
  late final TextEditingController _title;
  late final TextEditingController _content;
  late final TextEditingController _link;
  late final TextEditingController _youtube;
  int _contextIndex = 0;
  String _state = 'shared';
  bool _saving = false;
  bool _saved = false;
  String? _saveError;
  // Nilai awal untuk deteksi isian berubah (konfirmasi keluar).
  late final String _initialTitle;
  late final String _initialContent;
  late final String _initialLink;
  late final String _initialYoutube;
  late final int _initialContextIndex;
  late final String _initialState;

  int _intOf(dynamic v) => int.tryParse('${v ?? ''}') ?? 0;

  @override
  void initState() {
    super.initState();
    final it = widget.item ?? const <String, dynamic>{};
    _title = TextEditingController(
        text: cleanField(it, ['title', 'judul_materi'], ''));
    _content = TextEditingController(
        text: stripHtml(it['description'] ??
            it['isi_materi'] ??
            it['content'] ??
            it['isi'] ??
            ''));
    _link = TextEditingController(
        text: (it['link_file'] ?? it['link'] ?? '').toString());
    _youtube = TextEditingController(text: (it['youtube'] ?? '').toString());
    if ((it['state'] ?? '').toString() == 'draft' ||
        '${it['status'] ?? ''}' == '0') {
      _state = 'draft';
    }
    // Cocokkan pasangan kelas-mapel materi lama.
    final cid = _intOf(it['class_id'] ?? it['id_kelas']);
    final sid = _intOf(it['subject_id'] ?? it['id_mapel']);
    final cls = cleanField(it, ['nama_kelas', 'class_name'], '');
    final subj = cleanField(it, ['nama_mapel', 'subject_name'], '');
    for (var i = 0; i < widget.contexts.length; i++) {
      final c = widget.contexts[i];
      final byId = cid > 0 &&
          sid > 0 &&
          _intOf(c['class_id']) == cid &&
          _intOf(c['subject_id']) == sid;
      final byName = cls.isNotEmpty &&
          subj.isNotEmpty &&
          (c['class_name'] ?? '').toString() == cls &&
          ((c['subject_name'] ?? '').toString() == subj ||
              subj.contains((c['subject_name'] ?? '').toString()));
      if (byId || byName) {
        _contextIndex = i;
        break;
      }
    }
    _initialTitle = _title.text;
    _initialContent = _content.text;
    _initialLink = _link.text;
    _initialYoutube = _youtube.text;
    _initialContextIndex = _contextIndex;
    _initialState = _state;
    for (final c in [_title, _content, _link, _youtube]) {
      c.addListener(() => setState(() {}));
    }
  }

  bool get _dirty =>
      !_saved &&
      (_title.text != _initialTitle ||
          _content.text != _initialContent ||
          _link.text != _initialLink ||
          _youtube.text != _initialYoutube ||
          _contextIndex != _initialContextIndex ||
          _state != _initialState);

  Future<void> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => PremiumDialog(
        icon: Icons.exit_to_app_rounded,
        title: 'Keluar tanpa menyimpan?',
        subtitle: 'Isian materi sudah diubah tetapi belum tersimpan. '
            'Kalau keluar sekarang, isian itu hilang.',
        primaryLabel: 'Ya, Keluar',
        primaryIcon: Icons.exit_to_app_rounded,
        danger: true,
        cancelLabel: 'Tetap di Sini',
        onPrimary: () => Navigator.pop(dialogContext, true),
        child: Text(
          'Tekan Tetap di Sini lalu Simpan Materi bila isian '
          'ingin disimpan.',
          style: TextStyle(
              fontSize: AppSizes.fontBody, color: context.premium.muted),
        ),
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    for (final c in [_title, _content, _link, _youtube]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _missing => [
        if (_title.text.trim().isEmpty) 'Judul materi',
        if (_content.text.trim().isEmpty &&
            _link.text.trim().isEmpty &&
            _youtube.text.trim().isEmpty)
          'Isi materi atau tautan/video',
      ];

  Future<void> _save() async {
    if (_saving) return;
    // Tutup keyboard dulu: tombol simpan menempel di bawah,
    // ketukan tidak boleh tertelan keyboard (tes Vivo 2026-12-25).
    FocusScope.of(context).unfocus();
    // Tombol selalu bereaksi (tes Vivo: diketuk 3x diam saja).
    if (_missing.isNotEmpty) {
      setState(() => _saveError =
          'Belum bisa disimpan, lengkapi dulu: ${_missing.join(', ')}.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_saveError!), duration: const Duration(seconds: 5)));
      return;
    }
    if (widget.contexts.isEmpty) {
      setState(() =>
          _saveError = 'Pasangan kelas-mapel yang Anda ampu belum termuat. '
              'Kembali lalu tarik untuk memuat ulang.');
      return;
    }
    final ctx =
        widget.contexts[_contextIndex.clamp(0, widget.contexts.length - 1)];
    final classId =
        _intOf(ctx['class_id'] ?? ctx['id_kelas'] ?? ctx['kelas_id']);
    final subjectId =
        _intOf(ctx['subject_id'] ?? ctx['id_mapel'] ?? ctx['mapel_id']);
    if (classId <= 0 || subjectId <= 0) {
      setState(() =>
          _saveError = 'Kelas-mapel terpilih belum punya kode dari server. '
              'Pilih pasangan lain atau muat ulang daftar materi.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_saveError!), duration: const Duration(seconds: 5)));
      return;
    }
    final body = <String, dynamic>{
      'class_id': classId,
      'subject_id': subjectId,
      'title': _title.text.trim(),
      'content': _content.text.trim(),
      'link': _link.text.trim(),
      'youtube': _youtube.text.trim(),
      'state': _state,
    };
    if (widget.preview) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('PRATINJAU: materi contoh tidak dikirim.')));
      _saved = true;
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final id = _intOf(widget.item?['id'] ?? widget.item?['id_materi']);
      if (id > 0) {
        await ApiClient.instance.updateTeacherMaterial(id, body);
      } else {
        await ApiClient.instance.createTeacherMaterial(body);
      }
      if (!mounted) return;
      _saved = true;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_state == 'draft'
              ? 'Materi tersimpan sebagai draf.'
              : 'Materi dibagikan ke siswa kelas ini.')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Materi belum tersimpan: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_saveError!), duration: const Duration(seconds: 6)));
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 5, top: 2),
        child: Text(text,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDeep)),
      );

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _dirty && !_saving) _confirmLeave();
      },
      child: Scaffold(
      appBar: premiumAppBar(title: editing ? 'Edit Materi' : 'Buat Materi'),
      // Tombol simpan menempel di bawah, selalu terlihat dan
      // gampang diketuk tanpa menggulir (tes Vivo 2026-12-25:
      // tombol di ujung daftar terasa mati).
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.pagePaddingH, 8,
              AppSizes.pagePaddingH, 10),
          child: PremiumPrimaryButton(
            label: editing ? 'Simpan Perubahan' : 'Simpan Materi',
            icon: Icons.send_rounded,
            loading: _saving,
            onPressed: _save,
          ),
        ),
      ),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 96),
          children: [
            if (widget.preview) ...[
              const Text('PRATINJAU DATA CONTOH',
                  style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: AppColors.goldDark)),
              const SizedBox(height: 6),
            ],
            PremiumSheetHeader(
              icon: Icons.menu_book_rounded,
              title: editing ? 'Edit Materi Ajar' : 'Buat Materi Ajar',
              subtitle:
                  'Pilih kelas-mapel yang Anda ampu, isi judul dan materi, lalu bagikan ke siswa.',
            ),
            const SizedBox(height: 12),
            _label('1 • Kelas dan mata pelajaran yang Anda ampu'),
            // Dropdown pilih satu (perintah Sandi 2026-12-25):
            // mapel tidak tampil semua, form rapi enak dilihat.
            PremiumDropdownField<int>(
              value: widget.contexts.isEmpty ? null : _contextIndex,
              decoration: premiumFieldDecoration(
                label: 'Mata pelajaran • Kelas',
                hint: 'Ketuk untuk memilih',
                icon: Icons.menu_book_rounded,
              ),
              items: [
                for (var i = 0; i < widget.contexts.length; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(
                        '${widget.contexts[i]['subject_name'] ?? 'Mapel'} • ${widget.contexts[i]['class_name'] ?? 'Kelas'}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _contextIndex = v);
              },
            ),
            const SizedBox(height: 12),
            _label('2 • Judul dan isi materi'),
            TextField(
              controller: _title,
              maxLength: 200,
              decoration: premiumFieldDecoration(
                label: 'Judul materi *',
                hint: 'Contoh: Pengkabelan UTP dan RJ-45',
                icon: Icons.title_rounded,
              ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.always),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _content,
              minLines: 5,
              maxLines: 10,
              decoration: premiumFieldDecoration(
                label: 'Isi materi *',
                hint: 'Tulis materi di sini. Siswa membacanya di aplikasi.',
                icon: Icons.article_rounded,
              ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.always),
            ),
            const SizedBox(height: 12),
            _label('3 • Tautan atau video (boleh kosong)'),
            TextField(
              controller: _link,
              keyboardType: TextInputType.url,
              decoration: premiumFieldDecoration(
                label: 'Tautan berkas / Drive',
                hint: 'https://…',
                icon: Icons.link_rounded,
              ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.always),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _youtube,
              keyboardType: TextInputType.url,
              decoration: premiumFieldDecoration(
                label: 'Tautan YouTube',
                hint: 'https://youtube.com/…',
                icon: Icons.play_circle_fill_rounded,
              ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.always),
            ),
            const SizedBox(height: 12),
            _label('4 • Simpan sebagai'),
            Row(children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Bagikan ke siswa',
                      style: TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w900)),
                  selected: _state == 'shared',
                  onSelected: (_) => setState(() => _state = 'shared'),
                  selectedColor: context.premium.chipSelectedBg,
                  backgroundColor: context.premium.chipBg,
                  side: BorderSide(color: context.premium.border),
                  labelStyle: TextStyle(
                      color: _state == 'shared'
                          ? Colors.white
                          : context.premium.chipFg),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Text('Draf dulu',
                      style: TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w900)),
                  selected: _state == 'draft',
                  onSelected: (_) => setState(() => _state = 'draft'),
                  selectedColor: AppColors.goldDark,
                  labelStyle: TextStyle(
                      color: _state == 'draft'
                          ? Colors.white
                          : context.premium.chipFg),
                ),
              ),
            ]),
            if (_missing.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.goldLight)),
                child: Text('Belum diisi: ${_missing.join(', ')}',
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.goldDark)),
              ),
            ],
            if (_saveError != null) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFCA5A5))),
                child: Text(_saveError!,
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB91C1C))),
              ),
            ],
            const SizedBox(height: 14),
          ],
        ),
      )),
      ),
    );
  }
}


/// Form Buat Tugas & PR guru (Sandi 26 Des 2026): dropdown
/// kelas-mapel ampuan, judul, isi, batas kumpul, tautan.
/// Kecil rapi premium, langkah bernomor, simpan menempel bawah.
class TaskFormScreen extends StatefulWidget {
  final List<Map<String, dynamic>> contexts;
  final bool preview;
  const TaskFormScreen({super.key, required this.contexts, this.preview = false});
  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _title = TextEditingController();
  final _content = TextEditingController();
  final _link = TextEditingController();
  int _contextIndex = 0;
  DateTime _deadline = DateTime.now().add(const Duration(days: 3));
  bool _saving = false;
  bool _saved = false;
  String? _saveError;

  int _intOf(dynamic v) => int.tryParse('${v ?? ''}') ?? 0;
  bool get _dirty =>
      !_saved &&
      (_title.text.isNotEmpty || _content.text.isNotEmpty || _link.text.isNotEmpty);

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _content, _link]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _content, _link]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _missing => [
        if (_title.text.trim().isEmpty) 'Judul tugas',
        if (_content.text.trim().isEmpty) 'Isi tugas',
      ];

  String get _deadlineText {
    const bulan = ['Jan','Feb','Mar','Apr','Mei','Jun','Jul','Agu','Sep','Okt','Nov','Des'];
    return '${_deadline.day} ${bulan[_deadline.month - 1]} ${_deadline.year}';
  }

  Future<void> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => PremiumDialog(
        icon: Icons.exit_to_app_rounded,
        title: 'Keluar tanpa menyimpan?',
        subtitle: 'Isian tugas belum tersimpan. Kalau keluar sekarang, isian itu hilang.',
        primaryLabel: 'Ya, Keluar',
        primaryIcon: Icons.exit_to_app_rounded,
        danger: true,
        cancelLabel: 'Tetap di Sini',
        onPrimary: () => Navigator.pop(dialogContext, true),
        child: Text('Tekan Tetap di Sini lalu Kirim Tugas bila ingin disimpan.',
            style: TextStyle(fontSize: AppSizes.fontBody, color: context.premium.muted)),
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (_missing.isNotEmpty) {
      setState(() => _saveError =
          'Belum bisa dikirim, lengkapi dulu: ${_missing.join(', ')}.');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_saveError!), duration: const Duration(seconds: 5)));
      return;
    }
    if (widget.contexts.isEmpty) {
      setState(() => _saveError =
          'Pasangan kelas-mapel yang Anda ampu belum termuat. Kembali lalu tarik untuk memuat ulang.');
      return;
    }
    final ctx = widget.contexts[_contextIndex.clamp(0, widget.contexts.length - 1)];
    final classId = _intOf(ctx['class_id'] ?? ctx['id_kelas']);
    final subjectId = _intOf(ctx['subject_id'] ?? ctx['id_mapel']);
    if (classId <= 0 || subjectId <= 0) {
      setState(() => _saveError =
          'Kelas-mapel terpilih belum punya kode dari server. Pilih pasangan lain.');
      return;
    }
    final d = _deadline;
    final body = <String, dynamic>{
      'class_id': classId,
      'subject_id': subjectId,
      'title': _title.text.trim(),
      'content': _content.text.trim(),
      'link': _link.text.trim(),
      'deadline':
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
    };
    if (widget.preview) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('PRATINJAU: tugas contoh tidak dikirim.')));
      _saved = true;
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await ApiClient.instance.createTeacherTask(body);
      if (!mounted) return;
      _saved = true;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Tugas terkirim ke siswa kelas ini.')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveError = 'Tugas belum terkirim: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_saveError!), duration: const Duration(seconds: 6)));
    }
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 5, top: 2),
        child: Text(text,
            style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: AppColors.emeraldDeep)),
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _dirty && !_saving) _confirmLeave();
      },
      child: Scaffold(
        appBar: premiumAppBar(title: 'Buat Tugas & PR'),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSizes.pagePaddingH, 8, AppSizes.pagePaddingH, 10),
            child: PremiumPrimaryButton(
              label: 'Kirim Tugas ke Siswa',
              icon: Icons.send_rounded,
              loading: _saving,
              onPressed: _save,
            ),
          ),
        ),
        body: PremiumPageBackground(
            child: ResponsiveContent(
          child: ListView(
            padding: AppResponsive.pagePadding(context, bottom: 96),
            children: [
              if (widget.preview) ...[
                const Text('PRATINJAU DATA CONTOH',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: AppColors.goldDark)),
                const SizedBox(height: 6),
              ],
              const PremiumSheetHeader(
                icon: Icons.assignment_add,
                title: 'Buat Tugas & PR',
                subtitle:
                    'Untuk siswa kelas yang Anda ampu. Siswa mengumpulkan dari menu Tugas & PR.',
              ),
              const SizedBox(height: 12),
              _label('1 • Kelas dan mata pelajaran yang Anda ampu'),
              PremiumDropdownField<int>(
                value: widget.contexts.isEmpty ? null : _contextIndex,
                decoration: premiumFieldDecoration(
                  label: 'Mata pelajaran • Kelas',
                  hint: 'Ketuk untuk memilih',
                  icon: Icons.menu_book_rounded,
                ),
                items: [
                  for (var i = 0; i < widget.contexts.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                          '${widget.contexts[i]['subject_name'] ?? 'Mapel'} • ${widget.contexts[i]['class_name'] ?? 'Kelas'}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _contextIndex = v);
                },
              ),
              const SizedBox(height: 12),
              _label('2 • Judul dan isi tugas'),
              TextField(
                controller: _title,
                maxLength: 200,
                decoration: premiumFieldDecoration(
                  label: 'Judul tugas *',
                  hint: 'Contoh: Latihan subnetting IPv4',
                  icon: Icons.title_rounded,
                ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.always),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _content,
                minLines: 4,
                maxLines: 10,
                decoration: premiumFieldDecoration(
                  label: 'Isi tugas *',
                  hint: 'Tulis perintah tugasnya. Siswa membacanya di aplikasi.',
                  icon: Icons.assignment_rounded,
                ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.always),
              ),
              const SizedBox(height: 12),
              _label('3 • Batas kumpul dan tautan (tautan boleh kosong)'),
              InkWell(
                onTap: () async {
                  final picked = await showPremiumDatePicker(
                    context: context,
                    initialDate: _deadline,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => _deadline = picked);
                },
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: premiumFieldDecoration(
                    label: 'Batas kumpul *',
                    icon: Icons.event_rounded,
                  ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.always),
                  child: Text(_deadlineText,
                      style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          fontWeight: FontWeight.w800,
                          color: context.premium.onSurface)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _link,
                keyboardType: TextInputType.url,
                decoration: premiumFieldDecoration(
                  label: 'Tautan berkas / Drive',
                  hint: 'https://…',
                  icon: Icons.link_rounded,
                ).copyWith(floatingLabelBehavior: FloatingLabelBehavior.always),
              ),
              if (_missing.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.goldLight)),
                  child: Text('Belum diisi: ${_missing.join(', ')}',
                      style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.goldDark)),
                ),
              ],
              if (_saveError != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCA5A5))),
                  child: Text(_saveError!,
                      style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFB91C1C))),
                ),
              ],
              const SizedBox(height: 14),
            ],
          ),
        )),
      ),
    );
  }
}

/// Status kehadiran huruf tunggal server: H/I/S/A/T.
String attendanceStatusLabel(dynamic raw) {
  switch ((raw ?? '').toString().trim().toLowerCase()) {
    case 'h':
    case 'hadir':
    case 'present':
      return 'Hadir';
    case 'i':
    case 'izin':
    case 'permit':
      return 'Izin';
    case 's':
    case 'sakit':
    case 'sick':
      return 'Sakit';
    case 'a':
    case 'alpa':
    case 'alpha':
    case 'absent':
      return 'Alpa';
    case 't':
    case 'terlambat':
    case 'late':
      return 'Terlambat';
    case '':
    case 'null':
      return 'Belum ada';
    default:
      return statusLabelId(raw);
  }
}

List<dynamic> academicItems(dynamic response) {
  if (response is List) return response;
  if (response is Map && response.isNotEmpty) {
    // Piket guru: tampilkan roster lengkap (bukan assignments yang
    // bisa kosong), urut hari, dengan label hari bahasa Indonesia.
    final roster = response['roster'];
    if (roster is List && roster.isNotEmpty) {
      const dayNames = {
        1: 'Senin',
        2: 'Selasa',
        3: 'Rabu',
        4: 'Kamis',
        5: 'Jumat',
        6: 'Sabtu',
        7: 'Minggu',
      };
      final today = int.tryParse((response['day'] ?? '').toString());
      final items = roster.map((raw) {
        final m =
            raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
        final day = int.tryParse((m['day'] ?? '').toString());
        m['day_label'] =
            'Piket ${dayNames[day] ?? ''}${day != null && day == today ? ' • hari ini' : ''}';
        return m;
      }).toList()
        ..sort((a, b) => (int.tryParse((a['day'] ?? '').toString()) ?? 9)
            .compareTo(int.tryParse((b['day'] ?? '').toString()) ?? 9));
      return items;
    }
    for (final key in [
      'data',
      'results',
      'children',
      'grades',
      'tasks',
      'materials',
      'exams',
      'announcements',
      'agenda',
      'items',
      'sessions',
      'records',
      'requests',
      'delegations',
      'today_team',
      'assignments',
      'logs',
      'history',
      'attendance_history',
      'attendance',
      'riwayat'
    ]) {
      if (response[key] is List && (response[key] as List).isNotEmpty) {
        return response[key] as List;
      }
    }
    // Semua daftar kosong: jujur kosong, bukan satu kartu mentah.
    // Map ringkasan (kehadiran/nilai) juga bukan kartu "Item".
    final hasList = response.values.any((v) => v is List);
    final looksSummary = response.keys.any((k) => const {
          'hadir',
          'izin',
          'sakit',
          'alpa',
          'alpha',
          'present',
          'absent',
          'attendance_percent',
          'average',
          'rata_rata',
          'total'
        }.contains(k.toString().toLowerCase()));
    return (hasList || looksSummary) ? [] : [response];
  }
  return [];
}
