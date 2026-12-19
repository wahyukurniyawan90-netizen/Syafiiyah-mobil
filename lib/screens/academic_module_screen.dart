import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import 'api_features_screen.dart' show fmtDateId;
import 'cbt_webview_screen.dart';
import 'kbm_delegation_screen.dart';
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

  const AcademicModuleScreen({
    super.key,
    required this.type,
    required this.title,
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
        return (status ?? '').toString();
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
        return ['Semua', 'Belum', 'Sudah dikumpulkan', 'Terlambat', 'Sudah dinilai'];
      case AcademicModuleType.exams:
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
    var list = _items.where((raw) {
      if (_query.isEmpty) return true;
      return raw.toString().toLowerCase().contains(_query.toLowerCase());
    }).toList();
    Map<String, dynamic> m(dynamic r) =>
        r is Map ? Map<String, dynamic>.from(r) : {};
    if (_filter != 'Semua') {
      list = list.where((raw) {
        final it = m(raw);
        final st = (it['status'] ?? it['status_ujian'] ?? '').toString().toLowerCase();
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
            return st.contains(_filter.toLowerCase()) ||
                (it['keterangan'] ?? '').toString().toLowerCase().contains(_filter.toLowerCase());
          case 'Mendatang':
          case 'Lampau':
            final d = DateTime.tryParse((it['start_at'] ?? it['tanggal'] ?? it['tgl_mulai'] ?? it['exam_date'] ?? '')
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
    if (_filter == 'Nilai terendah' || _filter == 'Nilai tertinggi') {
      double v(dynamic r) =>
          (gradeValueOf(m(r)) ?? 0).toDouble();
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
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep))
              : _error != null
                  ? ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 58),
                        const Icon(Icons.cloud_off_rounded,
                            size: 52, color: AppColors.textMuted),
                        const SizedBox(height: 10),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Center(
                          child: ElevatedButton(
                              onPressed: _load,
                              child: const Text('Muat Ulang')),
                        ),
                      ],
                    )
                  : _items.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            const SizedBox(height: 78),
                            const Icon(Icons.inbox_rounded,
                                size: 56, color: AppColors.textMuted),
                            const SizedBox(height: 10),
                            Text(
                              'Belum ada data ${widget.title.toLowerCase()} saat ini.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 13),
                            ),
                            if (widget.type == AcademicModuleType.exams) ...[
                              const SizedBox(height: 14),
                              Center(
                                child: ElevatedButton.icon(
                                  onPressed: _openWebPortal,
                                  icon: const Icon(Icons.language_rounded),
                                  label: const Text('Buka Portal SyafiiyahCBT'),
                                ),
                              ),
                            ],
                          ],
                        )
                      : ListView(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 32),
                          children: [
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
                                    ChoiceChip(
                                      label: Text(o,
                                          style: const TextStyle(fontSize: 11)),
                                      selected: _filter == o,
                                      onSelected: (_) =>
                                          setState(() => _filter = o),
                                      selectedColor: AppColors.emeraldDeep,
                                      labelStyle: TextStyle(
                                          color: _filter == o
                                              ? Colors.white
                                              : AppColors.textSecondary,
                                          fontWeight: FontWeight.w800),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                ]),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text('${_shown.length} data',
                                style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textMuted)),
                            const SizedBox(height: 6),
                            if (_shown.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 40),
                                child: Text('Tidak ada data yang cocok.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        color: AppColors.textSecondary)),
                              )
                            else
                              for (final it in _shown) ...[
                                _buildItemCard(it),
                                const SizedBox(height: 8),
                              ],
                          ],
                        ),
        ),
      ),
    );
  }

  Widget _buildItemCard(dynamic raw) {
    final item =
        raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

    final title = cleanField(
        item,
        ['title', 'teacher_name', 'nama_guru', 'judul_materi', 'nama_mapel',
         'subject_name', 'materi'],
        'Item');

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

    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_iconForType(), color: AppColors.emeraldDeep, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (subtitleParts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitleParts.take(3).join(' • '),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 10.6, color: AppColors.textSecondary),
                  ),
                ],
                if (item['nilai'] != null || item['akhir'] != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Pengetahuan: ${item['nilai'] ?? '-'}  |  Akhir: ${item['akhir'] ?? '-'}',
                    style: const TextStyle(
                      fontSize: 10.6,
                      fontWeight: FontWeight.w700,
                      color: AppColors.emeraldMain,
                    ),
                  ),
                ],
                if (widget.type == AcademicModuleType.tasks ||
                    widget.type == AcademicModuleType.agenda) ...[
                  if (stripHtmlInline(item['description'] ?? item['body'] ?? item['isi']).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(stripHtml(item['description'] ?? item['body'] ?? item['isi']),
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ],
                  if (item['deadline'] != null) ...[
                    const SizedBox(height: 5),
                    Text('Tenggat: ${fmtDateId(item['deadline'])}',
                        style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppColors.goldDark)),
                  ],
                  if (item['score'] != null) ...[
                    const SizedBox(height: 3),
                    Text('Nilai: ${item['score']}',
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldMain)),
                  ],
                  if ((item['teacher_note'] ?? '').toString().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text('Catatan guru: ${stripHtmlInline(item['teacher_note'])}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary)),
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
                                content:
                                    Text('Tidak bisa membuka tautan.')));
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.goldLight),
                ),
                child: Text(
                  badge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 9.8,
                    fontWeight: FontWeight.w800,
                    color: AppColors.goldDark,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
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
      'logs'
    ]) {
      if (response[key] is List && (response[key] as List).isNotEmpty) {
        return response[key] as List;
      }
    }
    // Semua daftar kosong: jujur kosong, bukan satu kartu mentah.
    // Map ringkasan (kehadiran/nilai) juga bukan kartu "Item".
    final hasList = response.values.any((v) => v is List);
    final looksSummary = response.keys.any((k) => const {
          'hadir','izin','sakit','alpa','alpha','present','absent',
          'attendance_percent','average','rata_rata','total'
        }.contains(k.toString().toLowerCase()));
    return (hasList || looksSummary) ? [] : [response];
  }
  return [];
}
