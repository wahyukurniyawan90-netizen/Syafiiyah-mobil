import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Layar fitur API baru Sandi (terverifikasi hidup 2026-12-18):
/// perizinan siswa, persetujuan izin guru, dan
/// laporan nilai + kehadiran per kelas untuk guru/kepala sekolah.
/// Semua data asli dari server; kosong ditampilkan jujur.

const _months = [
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
  'Des',
];

String fmtDateId(dynamic raw) {
  final d = DateTime.tryParse((raw ?? '').toString());
  if (d == null) return (raw ?? '-').toString();
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

Widget _card(Widget child) => Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0D053D2E), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: child,
    );

Widget _statusChip(String label, Color fg, Color bg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              TextStyle(fontSize: 9.8, fontWeight: FontWeight.w900, color: fg)),
    );

/// Status izin: terima alias Inggris + Indonesia; status tak
/// dikenal ditampilkan apa adanya (bukan ditebak Menunggu).
(String, Color, Color) _permStatus(dynamic s) {
  final raw = (s ?? '').toString().trim();
  switch (raw.toLowerCase().replaceAll(' ', '_')) {
    case 'approved':
    case 'approve':
    case 'disetujui':
    case 'diterima':
    case 'setuju':
      return ('Disetujui', AppColors.emeraldMain, AppColors.emeraldSoft);
    case 'rejected':
    case 'reject':
    case 'ditolak':
    case 'tolak':
      return ('Ditolak', const Color(0xFFDC2626), const Color(0xFFFEF2F2));
    case 'pending':
    case 'menunggu':
    case 'menunggu_persetujuan':
    case 'diajukan':
    case 'proses':
      return ('Menunggu', AppColors.goldDark, AppColors.goldSoft);
    case '':
      return ('Status belum ada', AppColors.textSecondary,
          const Color(0xFFF3F4F6));
    default:
      return (raw, AppColors.textSecondary, const Color(0xFFF3F4F6));
  }
}

bool _isPendingPerm(dynamic s) => const {
      'pending',
      'menunggu',
      'menunggu_persetujuan',
      'diajukan',
      'proses'
    }.contains((s ?? '').toString().trim().toLowerCase().replaceAll(' ', '_'));

/// Jenis izin: alias Inggris + Indonesia; tak dikenal apa adanya.
String _permType(dynamic t) {
  final raw = (t ?? '').toString().trim();
  switch (raw.toLowerCase().replaceAll(' ', '_')) {
    case 'sick':
    case 'sakit':
      return 'Sakit';
    case 'permit':
    case 'izin':
    case 'keperluan':
    case 'izin_keperluan':
      return 'Izin keperluan';
    case 'other':
    case 'lainnya':
    case 'lain':
      return 'Lainnya';
    case '':
      return 'Izin';
    default:
      return raw;
  }
}

/// Nama orang dari field datar maupun bersarang student/user.
String _personName(Map<String, dynamic> x, [String fallback = '-']) {
  final v = cleanField(x, ['student_name', 'name', 'full_name']);
  if (v.isNotEmpty) return v;
  final nested = x['student'] ?? x['user'];
  if (nested is Map) {
    final n = cleanField(
        Map<String, dynamic>.from(nested), ['name', 'student_name']);
    if (n.isNotEmpty) return n;
  }
  return fallback;
}

String _classNameOf(Map<String, dynamic> x) {
  final c = x['class'] ?? x['school_class'] ?? x['kelas'];
  if (c is Map) {
    final n = cleanField(Map<String, dynamic>.from(c), ['name', 'class_name']);
    if (n.isNotEmpty) return n;
  }
  return cleanField(x, ['class_name', 'kelas']);
}

/// Buka lampiran; hasil launch dicek, gagal diberi pesan jujur.
Future<void> _openAttachment(
    BuildContext context, Map<String, dynamic> it) async {
  final raw = cleanField(
      it, ['attachment_url', 'file_url', 'url', 'lampiran', 'attachment']);
  final url = ApiClient.resolveMediaUrl(raw);
  var ok = false;
  if (url.isNotEmpty) {
    try {
      ok = await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Lampiran tidak bisa dibuka di HP ini.')));
  }
}

bool _hasAttachment(Map<String, dynamic> it) => cleanField(
        it, ['attachment_url', 'file_url', 'url', 'lampiran', 'attachment'])
    .isNotEmpty;

Widget _emptyState(IconData icon, String text) => ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 64),
        Icon(icon, size: 52, color: AppColors.textMuted),
        const SizedBox(height: 10),
        Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12.5)),
      ],
    );

Widget _errorState(String error, VoidCallback retry) => ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 56),
        const Icon(Icons.cloud_off_rounded,
            size: 50, color: AppColors.textMuted),
        const SizedBox(height: 10),
        Text(error, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        Center(
            child: ElevatedButton(
                onPressed: retry, child: const Text('Muat Ulang'))),
      ],
    );

PreferredSizeWidget _appBar(String title) => premiumAppBar(title: title);

// ---------------------------------------------------------------------------
// Perizinan siswa
// ---------------------------------------------------------------------------

class StudentPermissionsScreen extends StatefulWidget {
  const StudentPermissionsScreen({super.key});
  @override
  State<StudentPermissionsScreen> createState() => _StudentPermissionsState();
}

class _StudentPermissionsState extends State<StudentPermissionsScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Refresh: data lama tetap tampil, tidak diganti layar kosong.
    if (_items.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res = await ApiClient.instance.getStudentPermissions();
      if (!mounted) return;
      setState(() {
        _items = res;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
      if (_items.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Pembaruan gagal, data terakhir tetap ditampilkan.')));
      }
    }
  }

  Future<void> _openForm() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const _PermissionFormScreen()),
    );
    if (done == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Perizinan Saya'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan Izin',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
      ),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep))
              : _error != null && _items.isEmpty
                  ? _errorState(_error!, _load)
                  : _items.isEmpty
                      ? _emptyState(Icons.event_busy_rounded,
                          'Belum ada pengajuan izin.\nKetuk "Ajukan Izin" bila kamu sakit atau ada keperluan.')
                      : ListView.separated(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 96),
                          itemCount: _items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final it = _m(_items[i]);
                            final (label, fg, bg) = _permStatus(it['status']);
                            return _card(Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${_permType(it['type'])} • ${fmtDateId(it['start_date'])} – ${fmtDateId(it['end_date'])}',
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.textPrimary),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(child: _statusChip(label, fg, bg)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                    stripHtml(it['reason']).isEmpty
                                        ? '-'
                                        : stripHtml(it['reason']),
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary)),
                                if (stripHtml(it['review_note']).isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Catatan guru: ${stripHtml(it['review_note'])}'
                                    '${cleanField(it, ['reviewer_name']).isNotEmpty ? ' (${cleanField(it, ['reviewer_name'])})' : ''}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.emeraldMain),
                                  ),
                                ],
                                if (_hasAttachment(it))
                                  InkWell(
                                    onTap: () => _openAttachment(context, it),
                                    child: Container(
                                      constraints:
                                          const BoxConstraints(minHeight: 48),
                                      alignment: Alignment.centerLeft,
                                      child: const Text('Lihat lampiran →',
                                          style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.emeraldMain)),
                                    ),
                                  ),
                              ],
                            ));
                          },
                        ),
        ),
      ),
    );
  }
}

class _PermissionFormScreen extends StatefulWidget {
  const _PermissionFormScreen();
  @override
  State<_PermissionFormScreen> createState() => _PermissionFormState();
}

class _PermissionFormState extends State<_PermissionFormScreen> {
  String _type = 'sick';
  final _reason = TextEditingController();
  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now();
  XFile? _attachment;
  bool _sending = false;

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate(bool start) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _start : _end,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _pickAttachment() async {
    final img = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (img != null) setState(() => _attachment = img);
  }

  Future<void> _submit() async {
    if (_reason.text.trim().length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Alasan izin diisi dulu ya (minimal 5 huruf).')));
      return;
    }
    setState(() => _sending = true);
    try {
      await ApiClient.instance.createStudentPermission(
        type: _type,
        reason: _reason.text.trim(),
        startDate: _iso(_start),
        endDate: _iso(_end),
        attachmentBytes:
            _attachment == null ? null : await _attachment!.readAsBytes(),
        attachmentName: _attachment?.name,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Izin terkirim, menunggu persetujuan guru.')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget dateTile(String label, DateTime value, VoidCallback onTap) =>
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_month_rounded,
                    size: 18, color: AppColors.emeraldMain),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(label,
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.textSecondary)),
                    Text(fmtDateId(_iso(value)),
                        style: const TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w900)),
                  ],
                ),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: _appBar('Ajukan Izin'),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 24),
          children: [
            const Text('Jenis izin',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final (value, label) in [
                  ('sick', 'Sakit'),
                  ('permit', 'Izin keperluan'),
                  ('other', 'Lainnya'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _type == value,
                    onSelected: (_) => setState(() => _type = value),
                    selectedColor: AppColors.emeraldSoft,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _type == value
                          ? AppColors.emeraldDeep
                          : AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                    child: dateTile('Mulai', _start, () => _pickDate(true))),
                const SizedBox(width: 8),
                Expanded(
                    child: dateTile('Selesai', _end, () => _pickDate(false))),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reason,
              maxLines: 4,
              maxLength: 500,
              decoration: premiumFieldDecoration(
                label: 'Alasan',
                hint: 'Contoh: Demam, istirahat di rumah',
                icon: Icons.edit_note_rounded,
              ),
            ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: _pickAttachment,
              icon: const Icon(Icons.attach_file_rounded, size: 18),
              label: Text(
                _attachment == null
                    ? 'Lampirkan foto surat (tidak wajib)'
                    : 'Lampiran: ${_attachment!.name}',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50)),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _sending ? null : _submit,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, size: 18),
              label: const Text('Kirim Pengajuan',
                  style: TextStyle(fontWeight: FontWeight.w900)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.emeraldDeep,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Persetujuan izin (guru / kepala sekolah)
// ---------------------------------------------------------------------------

class TeacherPermissionsScreen extends StatefulWidget {
  const TeacherPermissionsScreen({super.key});
  @override
  State<TeacherPermissionsScreen> createState() => _TeacherPermissionsState();
}

class _TeacherPermissionsState extends State<TeacherPermissionsScreen> {
  bool _loading = true;
  String? _error;
  String? _filter; // null=semua
  List<dynamic> _items = [];
  final Set<String> _reviewing = {}; // kunci ketuk ganda per izin

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_items.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final res =
          await ApiClient.instance.getTeacherPermissions(status: _filter);
      if (!mounted) return;
      setState(() {
        _items = res;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
      if (_items.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Pembaruan gagal, data terakhir tetap ditampilkan.')));
      }
    }
  }

  Future<void> _review(Map<String, dynamic> it, bool approve) async {
    final key = '${it['id']}';
    if (_reviewing.contains(key)) return; // ketuk ganda diabaikan
    setState(() => _reviewing.add(key));
    try {
      await _reviewInner(it, approve);
    } finally {
      if (mounted) setState(() => _reviewing.remove(key));
    }
  }

  Future<void> _reviewInner(Map<String, dynamic> it, bool approve) async {
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: approve ? Icons.check_circle_rounded : Icons.cancel_rounded,
        title: approve ? 'Setujui izin?' : 'Tolak izin?',
        subtitle:
            '${_personName(it, 'Siswa')} • ${_permType(it['type'])} • ${fmtDateId(it['start_date'])} – ${fmtDateId(it['end_date'])}',
        primaryLabel: approve ? 'Setujui Izin' : 'Tolak Izin',
        primaryIcon: approve ? Icons.check_rounded : Icons.close_rounded,
        danger: !approve,
        onPrimary: () {
          if (!approve && noteCtrl.text.trim().isEmpty) {
            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                content: Text('Alasan menolak wajib diisi.')));
            return;
          }
          Navigator.pop(ctx, true);
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (stripHtml(it['reason']).isNotEmpty)
              Text('Alasan siswa: ${stripHtml(it['reason'])}',
                  style: const TextStyle(fontSize: 12.5, height: 1.4)),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: premiumFieldDecoration(
                label: approve
                    ? 'Catatan (boleh kosong)'
                    : 'Alasan menolak (wajib)',
                icon: Icons.edit_note_rounded,
              ),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await ApiClient.instance
          .reviewTeacherPermission(it['id'], approve, noteCtrl.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(approve ? 'Izin disetujui.' : 'Izin ditolak.')));
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Izin Siswa'),
      body: ResponsiveContent(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final (value, label) in <(String?, String)>[
                    (null, 'Semua'),
                    ('pending', 'Menunggu'),
                    ('approved', 'Disetujui'),
                    ('rejected', 'Ditolak'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _filter == value,
                      onSelected: (_) {
                        // Ganti saringan: data saringan lama tidak
                        // boleh tampil seolah hasil saringan baru.
                        setState(() {
                          _filter = value;
                          _items = [];
                        });
                        _load();
                      },
                      selectedColor: AppColors.emeraldSoft,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _filter == value
                            ? AppColors.emeraldDeep
                            : AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                color: AppColors.emeraldDeep,
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.emeraldDeep))
                    : _error != null && _items.isEmpty
                        ? _errorState(_error!, _load)
                        : _items.isEmpty
                            ? _emptyState(Icons.event_available_rounded,
                                'Belum ada pengajuan izin siswa.')
                            : ListView.separated(
                                padding: AppResponsive.pagePadding(context,
                                    bottom: 24),
                                itemCount: _items.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final it = _m(_items[i]);
                                  final (label, fg, bg) =
                                      _permStatus(it['status']);
                                  final pending = _isPendingPerm(it['status']);
                                  final reviewing =
                                      _reviewing.contains('${it['id']}');
                                  return _card(Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          PersonAvatar(
                                              name: _personName(it, 'Siswa'),
                                              photo: PersonAvatar.photoOf(it),
                                              size: 38),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Text(
                                              _personName(it, 'Siswa') +
                                                  (_classNameOf(it).isEmpty
                                                      ? ''
                                                      : ' • ${_classNameOf(it)}'),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w900),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                              child: _statusChip(label, fg, bg)),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${_permType(it['type'])} • ${fmtDateId(it['start_date'])} – ${fmtDateId(it['end_date'])}\n${stripHtml(it['reason']).isEmpty ? '-' : stripHtml(it['reason'])}',
                                        style: const TextStyle(
                                            fontSize: 11.5,
                                            height: 1.45,
                                            color: AppColors.textSecondary),
                                      ),
                                      if (_hasAttachment(it))
                                        InkWell(
                                          onTap: () =>
                                              _openAttachment(context, it),
                                          child: Container(
                                            constraints: const BoxConstraints(
                                                minHeight: 48),
                                            alignment: Alignment.centerLeft,
                                            child: const Text(
                                                'Lihat lampiran →',
                                                style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        AppColors.emeraldMain)),
                                          ),
                                        ),
                                      if (pending) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: reviewing
                                                    ? null
                                                    : () => _review(it, false),
                                                icon: const Icon(
                                                    Icons.close_rounded,
                                                    size: 17),
                                                label: const Text('Tolak'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      const Color(0xFFDC2626),
                                                  minimumSize:
                                                      const Size.fromHeight(48),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                onPressed: reviewing
                                                    ? null
                                                    : () => _review(it, true),
                                                icon: const Icon(
                                                    Icons.check_rounded,
                                                    size: 17),
                                                label: const Text('Setujui'),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.emeraldDeep,
                                                  foregroundColor: Colors.white,
                                                  minimumSize:
                                                      const Size.fromHeight(48),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ));
                                },
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Laporan kelas guru: nilai + kehadiran per kelas
// ---------------------------------------------------------------------------

class TeacherClassReportScreen extends StatefulWidget {
  const TeacherClassReportScreen({super.key});
  @override
  State<TeacherClassReportScreen> createState() => _TeacherClassReportState();
}

class _TeacherClassReportState extends State<TeacherClassReportScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _classes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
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
        _classes = res;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
      if (_classes.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Pembaruan gagal, data terakhir tetap ditampilkan.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _appBar('Laporan Kelas'),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep))
              : _error != null && _classes.isEmpty
                  ? _errorState(_error!, _load)
                  : _classes.isEmpty
                      ? _emptyState(Icons.groups_rounded,
                          'Belum ada kelas yang terhubung dengan akun ini.')
                      : ListView.separated(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 24),
                          itemCount: _classes.length + 1,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            if (i == 0) {
                              // Jujur: endpoint ini hanya kelas yang
                              // terhubung/diajar akun ini, bukan
                              // semua kelas sekolah.
                              return _card(const Row(children: [
                                Icon(Icons.info_outline_rounded,
                                    size: 18, color: AppColors.emeraldMain),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Daftar ini hanya kelas yang terhubung / Anda ajar, bukan semua kelas sekolah.',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary),
                                  ),
                                ),
                              ]));
                            }
                            final c = _m(_classes[i - 1]);
                            return InkWell(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) =>
                                        _ClassReportDetailScreen(cls: c)),
                              ),
                              borderRadius: BorderRadius.circular(16),
                              child: _card(Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [
                                        AppColors.emeraldDeep,
                                        AppColors.emeraldLight,
                                      ]),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: const Icon(Icons.groups_rounded,
                                        color: Colors.white, size: 21),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${_classNameOf(c).isEmpty ? 'Kelas' : _classNameOf(c)}'
                                          '${c['is_homeroom'] == true || c['is_homeroom'] == 1 || c['is_homeroom'] == '1' ? ' • Wali kelas' : ''}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w900),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${cleanField(c, ['subject_name']).isEmpty ? '-' : cleanField(c, ['subject_name'])} • ${c['student_count'] ?? c['students_count'] ?? '-'} siswa',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded,
                                      color: AppColors.textMuted),
                                ],
                              )),
                            );
                          },
                        ),
        ),
      ),
    );
  }
}

class _ClassReportDetailScreen extends StatefulWidget {
  final Map<String, dynamic> cls;
  const _ClassReportDetailScreen({required this.cls});
  @override
  State<_ClassReportDetailScreen> createState() => _ClassReportDetailState();
}

class _ClassReportDetailState extends State<_ClassReportDetailScreen> {
  int _tab = 0; // 0 nilai, 1 kehadiran
  bool _loading = true;
  String? _gradesError;
  String? _attendanceError;
  Map<String, dynamic> _grades = {};
  Map<String, dynamic> _attendance = {};
  DateTime _date = DateTime.now();

  String get _isoDate =>
      '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Nilai dan kehadiran dimuat TERPISAH: satu gagal tidak
  /// menjatuhkan yang lain, dan refresh mempertahankan data lama.
  Future<void> _load() async {
    if (_grades.isEmpty && _attendance.isEmpty) {
      setState(() => _loading = true);
    }
    Future<void> grades() async {
      try {
        final r = await ApiClient.instance
            .getTeacherClassGrades(widget.cls['id'], widget.cls['subject_id']);
        if (mounted) {
          setState(() {
            _grades = r;
            _gradesError = null;
          });
        }
      } catch (e) {
        if (mounted) setState(() => _gradesError = e.toString());
      }
    }

    Future<void> attendance() async {
      try {
        final r = await ApiClient.instance
            .getTeacherClassAttendance(widget.cls['id'], _isoDate);
        if (mounted) {
          setState(() {
            _attendance = r;
            _attendanceError = null;
          });
        }
      } catch (e) {
        if (mounted) setState(() => _attendanceError = e.toString());
      }
    }

    await Future.wait([grades(), attendance()]);
    if (mounted) setState(() => _loading = false);
  }

  String _score(dynamic v) {
    if (v == null) return '—';
    final n = v is num ? v : num.tryParse('$v');
    if (n == null) return '$v';
    return n == n.roundToDouble() ? '${n.round()}' : n.toStringAsFixed(1);
  }

  (String, Color, Color) _attStatus(dynamic s) {
    final raw = (s ?? '').toString().trim();
    switch (raw.toLowerCase()) {
      case 'present':
      case 'hadir':
        return ('Hadir', AppColors.emeraldMain, AppColors.emeraldSoft);
      case 'sick':
      case 'sakit':
        return ('Sakit', const Color(0xFF7C3AED), const Color(0xFFF5F3FF));
      case 'permit':
      case 'izin':
        return ('Izin', AppColors.goldDark, AppColors.goldSoft);
      case 'late':
      case 'terlambat':
        return ('Terlambat', const Color(0xFFB45309), const Color(0xFFFFFBEB));
      case 'absent':
      case 'alpa':
      case 'alpha':
        return ('Alpa', const Color(0xFFDC2626), const Color(0xFFFEF2F2));
      case '':
        return ('Belum ada', AppColors.textSecondary, const Color(0xFFF3F4F6));
      default:
        return (raw, AppColors.textSecondary, const Color(0xFFF3F4F6));
    }
  }

  /// Skor dari field bersarang scores{} maupun datar, angka string
  /// ikut terbaca.
  Map<String, dynamic> _scoresOf(Map<String, dynamic> s) =>
      {...s, ..._m(s['scores'])};

  num? _numOf(dynamic v) =>
      v is num ? v : num.tryParse('${v ?? ''}'.replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    final gradeStudents =
        _grades['students'] is List ? _grades['students'] as List : const [];
    final attStudents = _attendance['students'] is List
        ? _attendance['students'] as List
        : const [];
    final summary = _m(_attendance['summary']);
    // Ringkasan kehadiran alias Indonesia/Inggris; bila summary
    // kosong, hitung dari daftar siswa apa adanya.
    int attCount(List<String> keys, List<String> statuses) {
      for (final k in keys) {
        final v = _numOf(summary[k]);
        if (v != null) return v.round();
      }
      return attStudents
          .map(_m)
          .where((s) =>
              statuses.contains('${s['status'] ?? ''}'.trim().toLowerCase()))
          .length;
    }

    final attSummary = <(String, String, int)>[
      ('Hadir', 'present',
          attCount(['present', 'hadir'], ['present', 'hadir'])),
      ('Sakit', 'sick', attCount(['sick', 'sakit'], ['sick', 'sakit'])),
      ('Izin', 'permit', attCount(['permit', 'izin'], ['permit', 'izin'])),
      ('Terlambat', 'late',
          attCount(['late', 'terlambat'], ['late', 'terlambat'])),
      ('Alpa', 'absent',
          attCount(['absent', 'alpa', 'alpha'], ['absent', 'alpa', 'alpha'])),
    ];
    // Rata-rata nilai akhir yang sudah terisi (jujur: hanya yang ada,
    // termasuk angka yang dikirim server sebagai string).
    final finals = gradeStudents
        .map((s) => gradeValueOf(_scoresOf(_m(s))))
        .whereType<num>()
        .toList();
    final avg =
        finals.isEmpty ? null : finals.reduce((a, b) => a + b) / finals.length;

    return Scaffold(
      appBar: _appBar(_classNameOf(widget.cls).isEmpty
          ? 'Kelas'
          : _classNameOf(widget.cls)),
      body: ResponsiveContent(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      cleanField(widget.cls, ['subject_name']).isEmpty
                          ? '-'
                          : cleanField(widget.cls, ['subject_name']),
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Nilai'),
                        selected: _tab == 0,
                        onSelected: (_) => setState(() => _tab = 0),
                        selectedColor: AppColors.emeraldSoft,
                        labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _tab == 0
                                ? AppColors.emeraldDeep
                                : AppColors.textSecondary),
                      ),
                      ChoiceChip(
                        label: const Text('Kehadiran'),
                        selected: _tab == 1,
                        onSelected: (_) => setState(() => _tab = 1),
                        selectedColor: AppColors.emeraldSoft,
                        labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _tab == 1
                                ? AppColors.emeraldDeep
                                : AppColors.textSecondary),
                      ),
                      if (_tab == 1)
                        ActionChip(
                          avatar: const Icon(Icons.calendar_month_rounded,
                              size: 16, color: AppColors.emeraldMain),
                          label: Text(fmtDateId(_isoDate)),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _date,
                              firstDate: DateTime.now()
                                  .subtract(const Duration(days: 365)),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setState(() => _date = picked);
                              _load();
                            }
                          },
                          labelStyle: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                color: AppColors.emeraldDeep,
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.emeraldDeep))
                    : _tab == 0 && _gradesError != null && _grades.isEmpty
                        ? _errorState(_gradesError!, _load)
                        : _tab == 1 &&
                                _attendanceError != null &&
                                _attendance.isEmpty
                            ? _errorState(_attendanceError!, _load)
                            : _tab == 0
                            ? ListView(
                                padding: AppResponsive.pagePadding(context,
                                    bottom: 24),
                                children: [
                                  _card(Row(
                                    children: [
                                      const Icon(Icons.stars_rounded,
                                          color: AppColors.goldMain, size: 22),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Text(
                                          avg == null
                                              ? 'Nilai belum terisi dari server untuk kelas ini.'
                                              : 'Rata-rata nilai akhir ${avg.toStringAsFixed(1)} dari ${finals.length} siswa yang sudah dinilai.',
                                          style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textSecondary),
                                        ),
                                      ),
                                    ],
                                  )),
                                  const SizedBox(height: 8),
                                  for (final raw in gradeStudents) ...[
                                    Builder(builder: (_) {
                                      final s = _m(raw);
                                      final sc = _scoresOf(s);
                                      return _card(Row(
                                        children: [
                                          PersonAvatar(
                                              name: _personName(s),
                                              photo: PersonAvatar.photoOf(s),
                                              size: 36),
                                          const SizedBox(width: 9),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(_personName(s),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w900)),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Tugas ${_score(sc['assignment_avg'] ?? sc['tugas'])} • UTS ${_score(sc['midterm'] ?? sc['uts'])} • UAS ${_score(sc['final'] ?? sc['uas'])}',
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 10.8,
                                                      color: AppColors
                                                          .textSecondary),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            children: [
                                              Text(_score(gradeValueOf(sc)),
                                                  style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: AppColors
                                                          .emeraldDeep)),
                                              const Text('akhir',
                                                  style: TextStyle(
                                                      fontSize: 9.5,
                                                      color: AppColors
                                                          .textSecondary)),
                                            ],
                                          ),
                                        ],
                                      ));
                                    }),
                                    const SizedBox(height: 8),
                                  ],
                                ],
                              )
                            : ListView(
                                padding: AppResponsive.pagePadding(context,
                                    bottom: 24),
                                children: [
                                  _card(Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final (label, key, count)
                                          in attSummary)
                                        _statusChip(
                                          '$label $count',
                                          _attStatus(key).$2,
                                          _attStatus(key).$3,
                                        ),
                                    ],
                                  )),
                                  const SizedBox(height: 8),
                                  if (attStudents.isEmpty)
                                    _card(const Text(
                                        'Belum ada data kehadiran pada tanggal ini.',
                                        style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.textSecondary)))
                                  else
                                    for (final raw in attStudents) ...[
                                      Builder(builder: (_) {
                                        final s = _m(raw);
                                        final (label, fg, bg) =
                                            _attStatus(s['status']);
                                        return _card(Row(
                                          children: [
                                            PersonAvatar(
                                                name: _personName(s),
                                                photo:
                                                    PersonAvatar.photoOf(s),
                                                size: 34),
                                            const SizedBox(width: 9),
                                            Expanded(
                                              child: Text(_personName(s),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w800)),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                                child:
                                                    _statusChip(label, fg, bg)),
                                          ],
                                        ));
                                      }),
                                      const SizedBox(height: 8),
                                    ],
                                ],
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
