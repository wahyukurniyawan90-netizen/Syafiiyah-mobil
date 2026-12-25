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

Widget _card(Widget child) => PremiumCard(
      padding: const EdgeInsets.all(11),
      child: child,
    );

Widget _statusChip(String label, Color fg, Color bg) => Builder(
      builder: (context) {
        final dark = context.isDark;
        final fg2 = dark ? Color.lerp(fg, Colors.white, 0.45)! : fg;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: fg.withValues(alpha: dark ? 0.28 : 0.12),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: fg.withValues(alpha: 0.45)),
          ),
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 9.8, fontWeight: FontWeight.w900, color: fg2)),
        );
      },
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
      return (
        'Status belum ada',
        AppColors.textSecondary,
        const Color(0xFFF3F4F6)
      );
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
    final n =
        cleanField(Map<String, dynamic>.from(nested), ['name', 'student_name']);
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
      ok =
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lampiran tidak bisa dibuka di HP ini.')));
  }
}

bool _hasAttachment(Map<String, dynamic> it) => cleanField(
        it, ['attachment_url', 'file_url', 'url', 'lampiran', 'attachment'])
    .isNotEmpty;

Widget _emptyState(IconData icon, String text,
        {String? actionLabel, VoidCallback? onAction}) =>
    ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 96),
      children: [
        PremiumEmptyState(
          icon: icon,
          title: text.split('\n').first,
          message: text.contains('\n')
              ? text.split('\n').skip(1).join(' ')
              : 'Data dari server akan tampil di sini.',
          actionLabel: actionLabel,
          actionIcon: Icons.add_rounded,
          onAction: onAction,
        ),
      ],
    );

Widget _errorState(String error, VoidCallback retry) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
      children: [
        PremiumEmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Belum bisa memuat',
          message: error,
          color: const Color(0xFFDC2626),
          actionLabel: 'Muat Ulang',
          actionIcon: Icons.refresh_rounded,
          onAction: retry,
        ),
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
            content:
                Text('Pembaruan gagal, data terakhir tetap ditampilkan.')));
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
      body: PremiumPageBackground(
          child: ResponsiveContent(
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
                          'Belum ada pengajuan izin.\nKetuk "Ajukan Izin" bila kamu sakit atau ada keperluan.',
                          actionLabel: 'Ajukan Izin', onAction: _openForm)
                      : ListView.separated(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 96),
                          itemCount: _items.length + 1,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, idx) {
                            if (idx == 0) {
                              final menunggu = _items
                                  .where((e) => _isPendingPerm(_m(e)['status']))
                                  .length;
                              return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const PremiumSectionTitle(
                                        icon: Icons.event_note_rounded,
                                        title: 'Riwayat Izinmu',
                                        subtitle:
                                            'Status pengajuan dari guru tampil di tiap kartu'),
                                    const SizedBox(height: 8),
                                    Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                              child: PremiumKpiTile(
                                                  icon:
                                                      Icons.assignment_rounded,
                                                  value: '${_items.length}',
                                                  label: 'Pengajuan')),
                                          const SizedBox(width: 8),
                                          Expanded(
                                              child: PremiumKpiTile(
                                                  icon: Icons
                                                      .hourglass_top_rounded,
                                                  value: '$menunggu',
                                                  label: 'Menunggu guru',
                                                  color: AppColors.goldDark)),
                                          const SizedBox(width: 8),
                                          Expanded(
                                              child: PremiumKpiTile(
                                                  icon: Icons
                                                      .check_circle_rounded,
                                                  value:
                                                      '${_items.length - menunggu}',
                                                  label: 'Sudah diproses',
                                                  color:
                                                      const Color(0xFF0F766E))),
                                        ]),
                                  ]);
                            }
                            final i = idx - 1;
                            final it = _m(_items[i]);
                            final (label, fg, bg) = _permStatus(it['status']);
                            return _card(Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    PremiumSoftIcon(
                                        icon: _permType(it['type']) == 'Sakit'
                                            ? Icons.medical_services_rounded
                                            : Icons.event_note_rounded,
                                        color: fg),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(_permType(it['type']),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w900,
                                                    color: context
                                                        .premium.onSurface)),
                                            Text(
                                                '${fmtDateId(it['start_date'])} – ${fmtDateId(it['end_date'])}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    fontSize: 10.8,
                                                    fontWeight: FontWeight.w700,
                                                    color:
                                                        context.premium.muted)),
                                          ]),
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
                                    style: TextStyle(
                                        fontSize: 11.5,
                                        color: context.premium.muted)),
                                if (stripHtml(it['review_note'])
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Catatan guru: ${stripHtml(it['review_note'])}'
                                    '${cleanField(it, [
                                          'reviewer_name'
                                        ]).isNotEmpty ? ' (${cleanField(it, [
                                            'reviewer_name'
                                          ])})' : ''}',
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
      )),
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
      locale: const Locale('id', 'ID'),
      helpText: 'Pilih tanggal',
      cancelText: 'Batal',
      confirmText: 'Pilih',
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
            decoration: context.premium.cardDecoration(radius: 14),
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
                        style: TextStyle(
                            fontSize: 10, color: context.premium.muted)),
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
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 24),
          children: [
            const PremiumSectionTitle(
                icon: Icons.event_note_rounded,
                title: 'Ajukan Izin',
                subtitle: 'Pilih jenis, tanggal, lalu tulis alasannya'),
            const SizedBox(height: 12),
            const Text('Jenis izin',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (value, label, icon) in [
                  ('sick', 'Sakit', Icons.medical_services_rounded),
                  ('permit', 'Izin keperluan', Icons.event_note_rounded),
                  ('other', 'Lainnya', Icons.more_horiz_rounded),
                ])
                  PremiumFilterChip(
                    label: label,
                    icon: icon,
                    selected: _type == value,
                    onTap: () => setState(() => _type = value),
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
              onChanged: (_) => setState(() {}),
              decoration: premiumFieldDecoration(
                label: 'Alasan *',
                hint: 'Contoh: Demam, istirahat di rumah',
                icon: Icons.edit_note_rounded,
              ).copyWith(
                errorText: _reason.text.trim().isEmpty
                    ? null
                    : (_reason.text.trim().length < 5
                        ? 'Alasan minimal 5 huruf ya'
                        : null),
                helperText: _reason.text.trim().isEmpty
                    ? 'Wajib diisi, minimal 5 huruf'
                    : null,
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
              onPressed:
                  (_sending || _reason.text.trim().length < 5) ? null : _submit,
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
      )),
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
            content:
                Text('Pembaruan gagal, data terakhir tetap ditampilkan.')));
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
            ScaffoldMessenger.of(ctx).showSnackBar(
                const SnackBar(content: Text('Alasan menolak wajib diisi.')));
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
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (value, label, icon)
                      in <(String?, String, IconData)>[
                    (null, 'Semua', Icons.list_alt_rounded),
                    ('pending', 'Menunggu', Icons.hourglass_top_rounded),
                    ('approved', 'Disetujui', Icons.check_circle_rounded),
                    ('rejected', 'Ditolak', Icons.cancel_rounded),
                  ])
                    PremiumFilterChip(
                      label: label,
                      icon: icon,
                      selected: _filter == value,
                      onTap: () {
                        // Ganti saringan: data saringan lama tidak
                        // boleh tampil seolah hasil saringan baru.
                        setState(() {
                          _filter = value;
                          _items = [];
                        });
                        _load();
                      },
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
                                              child:
                                                  _statusChip(label, fg, bg)),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${_permType(it['type'])} • ${fmtDateId(it['start_date'])} – ${fmtDateId(it['end_date'])}\n${stripHtml(it['reason']).isEmpty ? '-' : stripHtml(it['reason'])}',
                                        style: TextStyle(
                                            fontSize: 11.5,
                                            height: 1.45,
                                            color: context.premium.muted),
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
      )),
    );
  }
}

// ---------------------------------------------------------------------------
// Laporan kelas guru: nilai + kehadiran per kelas
// ---------------------------------------------------------------------------

String _subjectCode(String name) {
  final m = RegExp(r'\(([A-Za-z]{2,6})\)').firstMatch(name);
  if (m != null) return m.group(1)!.toUpperCase();
  final words = name.trim().split(RegExp(r'\s+'));
  return words.take(3).map((w) => w.isEmpty ? '' : w[0]).join().toUpperCase();
}

String _subjectClean(String name) =>
    name.replaceAll(RegExp(r'\s*\([A-Za-z]{2,6}\)\s*$'), '').trim();

Widget _lkCard(Widget child, {EdgeInsets? padding}) => PremiumCard(
      padding: padding ?? const EdgeInsets.all(9),
      child: child,
    );

Widget _lkChip(IconData icon, String label,
        {Color fg = AppColors.emeraldDeep, Color bg = AppColors.emeraldSoft}) =>
    Builder(
      builder: (context) {
        final dark = context.isDark;
        final fg2 = dark ? Color.lerp(fg, Colors.white, 0.45)! : fg;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
              color: fg.withValues(alpha: dark ? 0.28 : 0.12),
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: fg.withValues(alpha: 0.4))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 11, color: fg2),
            const SizedBox(width: 3),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 9.8, fontWeight: FontWeight.w900, color: fg2)),
            ),
          ]),
        );
      },
    );

class TeacherClassReportScreen extends StatefulWidget {
  final List<dynamic>? previewClasses;
  const TeacherClassReportScreen({super.key, this.previewClasses});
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
    if (widget.previewClasses != null) {
      _classes = widget.previewClasses!;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    if (widget.previewClasses != null) return;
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
            content:
                Text('Pembaruan gagal, data terakhir tetap ditampilkan.')));
      }
    }
  }

  Widget _summary() {
    final maps = _classes.map(_m).toList();
    final kelas = maps.map(_classNameOf).where((e) => e.isNotEmpty).toSet();
    final mapel = maps
        .map((c) => cleanField(c, ['subject_name']))
        .where((e) => e.isNotEmpty)
        .toSet();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.emeraldDark, AppColors.emeraldMain]),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.65)),
      ),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            shape: BoxShape.circle,
            border:
                Border.all(color: AppColors.goldMain.withValues(alpha: 0.75)),
          ),
          child: const Icon(Icons.assessment_rounded,
              size: 18, color: AppColors.goldLight),
        ),
        const SizedBox(width: 9),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Kelas yang Anda Ajar',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
            Text(
                '${maps.length} kelas-mapel \u2022 ${kelas.length} kelas \u2022 ${mapel.length} mata pelajaran',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFCDEBDD))),
          ]),
        ),
        const Icon(Icons.touch_app_rounded, size: 16, color: Color(0xFFCDEBDD)),
      ]),
    );
  }

  Widget _classRow(Map<String, dynamic> c) {
    final subject = cleanField(c, ['subject_name']);
    final code = _subjectCode(subject);
    final count = c['student_count'] ?? c['students_count'];
    final homeroom = c['is_homeroom'] == true ||
        c['is_homeroom'] == 1 ||
        c['is_homeroom'] == '1';
    return InkWell(
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ClassReportDetailScreen(cls: c))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.goldMain.withValues(alpha: 0.7), width: 1.2),
            ),
            child: Text(code,
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
          ),
          const SizedBox(width: 9),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  _subjectClean(subject).isEmpty ? '-' : _subjectClean(subject),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: context.premium.onSurface)),
              const SizedBox(height: 1),
              Text(
                  '${count == null ? 'Siswa belum ada' : '$count siswa'}'
                  '${homeroom ? ' \u2022 Wali kelas' : ''}'
                  ' \u2022 Nilai & kehadiran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: context.premium.muted)),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.goldDark, size: 19),
        ]),
      ),
    );
  }

  Widget _groupCard(String name, List<Map<String, dynamic>> items) {
    return _lkCard(
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Builder(builder: (context) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                context.premium.softGreen,
                context.premium.softGold
              ]),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(children: [
              const PremiumSoftIcon(icon: Icons.groups_rounded, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: context.premium.onSurface)),
              ),
              _statusChip('${items.length} mapel', AppColors.goldDark,
                  AppColors.goldSoft),
            ]),
          );
        }),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            const Divider(
                height: 1, thickness: 1, color: Color(0x33D4A017), indent: 59),
          _classRow(items[i]),
        ],
      ]),
      padding: EdgeInsets.zero,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Kelompokkan per kelas agar mudah dibaca: TKJ XI lalu TKJ XII.
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final raw in _classes) {
      final c = _m(raw);
      final name = _classNameOf(c).isEmpty ? 'Kelas' : _classNameOf(c);
      groups.putIfAbsent(name, () => []).add(c);
    }
    return Scaffold(
      appBar: _appBar('Laporan Kelas'),
      body: PremiumPageBackground(
          child: ResponsiveContent(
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
                      : ListView(
                          padding: AppResponsive.pagePadding(context,
                              top: 8, bottom: 16),
                          children: [
                            _summary(),
                            for (final entry in groups.entries) ...[
                              const SizedBox(height: 8),
                              _groupCard(entry.key, entry.value),
                            ],
                          ],
                        ),
        ),
      )),
    );
  }
}

class ClassReportDetailScreen extends StatefulWidget {
  final Map<String, dynamic> cls;
  final Map<String, dynamic>? previewGrades;
  final Map<String, dynamic>? previewAttendance;
  const ClassReportDetailScreen(
      {required this.cls, this.previewGrades, this.previewAttendance});
  @override
  State<ClassReportDetailScreen> createState() => _ClassReportDetailState();
}

class _ClassReportDetailState extends State<ClassReportDetailScreen> {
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
    if (widget.previewGrades != null || widget.previewAttendance != null) {
      _grades = widget.previewGrades ?? {};
      _attendance = widget.previewAttendance ?? {};
      _loading = false;
    } else {
      _load();
    }
  }

  /// Nilai dan kehadiran dimuat TERPISAH: satu gagal tidak
  /// menjatuhkan yang lain, dan refresh mempertahankan data lama.
  Future<void> _load() async {
    if (widget.previewGrades != null) return;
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

  Map<String, dynamic> _scoresOf(Map<String, dynamic> s) =>
      {...s, ..._m(s['scores'])};

  num? _numOf(dynamic v) =>
      v is num ? v : num.tryParse('${v ?? ''}'.replaceAll(',', '.'));

  Widget _segment() {
    Widget seg(int i, IconData icon, String label) {
      final active = _tab == i;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _tab = i),
          borderRadius: BorderRadius.circular(13),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              gradient: active
                  ? const LinearGradient(
                      colors: [AppColors.emeraldDeep, AppColors.emeraldMain])
                  : null,
              color: active ? null : context.premium.surfaceAlt,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                  color: active
                      ? AppColors.goldMain.withValues(alpha: 0.7)
                      : context.premium.border),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon,
                  size: 15,
                  color: active ? AppColors.goldLight : AppColors.emeraldMain),
              const SizedBox(width: 5),
              Text(label,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: active ? Colors.white : context.premium.muted)),
            ]),
          ),
        ),
      );
    }

    return Row(children: [
      seg(0, Icons.stars_rounded, 'Nilai'),
      const SizedBox(width: 6),
      seg(1, Icons.fact_check_rounded, 'Kehadiran'),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final gradeStudents =
        _grades['students'] is List ? _grades['students'] as List : const [];
    final attStudents = _attendance['students'] is List
        ? _attendance['students'] as List
        : const [];
    final summary = _m(_attendance['summary']);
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
      (
        'Hadir',
        'present',
        attCount(['present', 'hadir'], ['present', 'hadir'])
      ),
      ('Sakit', 'sick', attCount(['sick', 'sakit'], ['sick', 'sakit'])),
      ('Izin', 'permit', attCount(['permit', 'izin'], ['permit', 'izin'])),
      (
        'Terlambat',
        'late',
        attCount(['late', 'terlambat'], ['late', 'terlambat'])
      ),
      (
        'Alpa',
        'absent',
        attCount(['absent', 'alpa', 'alpha'], ['absent', 'alpa', 'alpha'])
      ),
    ];
    final finals = gradeStudents
        .map((s) => gradeValueOf(_scoresOf(_m(s))))
        .whereType<num>()
        .toList();
    final avg =
        finals.isEmpty ? null : finals.reduce((a, b) => a + b) / finals.length;
    final subject = cleanField(widget.cls, ['subject_name']);
    final className =
        _classNameOf(widget.cls).isEmpty ? 'Kelas' : _classNameOf(widget.cls);
    final count = widget.cls['student_count'] ?? widget.cls['students_count'];

    Widget gradeRow(Map<String, dynamic> s) {
      final sc = _scoresOf(s);
      final fin = gradeValueOf(sc);
      final finColor = fin == null
          ? context.premium.muted
          : fin >= 75
              ? AppColors.emeraldDeep
              : const Color(0xFFB45309);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(children: [
          PersonAvatar(
              name: _personName(s), photo: PersonAvatar.photoOf(s), size: 32),
          const SizedBox(width: 8),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_personName(s),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w900)),
              Text(
                  'Tugas ${_score(sc['assignment_avg'] ?? sc['tugas'])}'
                  ' \u2022 UTS ${_score(sc['midterm'] ?? sc['uts'])}'
                  ' \u2022 UAS ${_score(sc['final'] ?? sc['uas'])}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: context.premium.muted)),
            ]),
          ),
          const SizedBox(width: 6),
          Container(
            width: 42,
            padding: const EdgeInsets.symmetric(vertical: 3),
            decoration: BoxDecoration(
              color: fin == null
                  ? const Color(0xFFF3F4F6)
                  : fin >= 75
                      ? AppColors.emeraldSoft
                      : AppColors.goldSoft,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: finColor.withValues(alpha: 0.4)),
            ),
            child: Column(children: [
              Text(_score(fin),
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: finColor,
                      height: 1.05)),
              Text('akhir',
                  style: TextStyle(
                      fontSize: 8, color: context.premium.muted, height: 1)),
            ]),
          ),
        ]),
      );
    }

    Widget studentCard(List<Widget> rows) => _lkCard(
          Column(children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0)
                const Divider(
                    height: 1,
                    thickness: 1,
                    color: Color(0x33D4A017),
                    indent: 50),
              rows[i],
            ],
          ]),
          padding: EdgeInsets.zero,
        );

    return Scaffold(
      appBar: _appBar(className),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _lkCard(Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [
                      AppColors.emeraldDeep,
                      AppColors.emeraldLight
                    ]),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                        color: AppColors.goldMain.withValues(alpha: 0.7)),
                  ),
                  child: Text(_subjectCode(subject),
                      style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            _subjectClean(subject).isEmpty
                                ? '-'
                                : _subjectClean(subject),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w900)),
                        Text(
                            count == null
                                ? className
                                : '$className \u2022 $count siswa',
                            style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: context.premium.muted)),
                      ]),
                ),
              ])),
              const SizedBox(height: 6),
              _segment(),
            ]),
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
                                      top: 2, bottom: 16),
                                  children: [
                                    _lkCard(Row(children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: const LinearGradient(
                                              colors: [
                                                AppColors.goldMain,
                                                AppColors.goldLight
                                              ]),
                                          border: Border.all(
                                              color: Colors.white, width: 2),
                                        ),
                                        child: Text(
                                            avg == null
                                                ? '—'
                                                : avg.toStringAsFixed(0),
                                            style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.emeraldDark)),
                                      ),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                  'Rata-rata nilai akhir',
                                                  style: TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w900)),
                                              const SizedBox(height: 2),
                                              Text(
                                                avg == null
                                                    ? 'Nilai belum terisi dari server untuk kelas ini.'
                                                    : '${finals.length} dari ${gradeStudents.length} siswa sudah dinilai'
                                                        '${finals.length > 1 ? ' • tertinggi ${_score(finals.reduce((a, b) => a > b ? a : b))} • terendah ${_score(finals.reduce((a, b) => a < b ? a : b))}' : ''}',
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors
                                                        .textSecondary),
                                              ),
                                            ]),
                                      ),
                                    ])),
                                    const SizedBox(height: 6),
                                    if (gradeStudents.isEmpty)
                                      const PremiumEmptyState(
                                          icon: Icons.stars_rounded,
                                          title: 'Belum ada data nilai',
                                          message:
                                              'Nilai siswa dari server akan tampil di sini.')
                                    else
                                      studentCard([
                                        for (final raw in gradeStudents)
                                          gradeRow(_m(raw)),
                                      ]),
                                  ],
                                )
                              : ListView(
                                  padding: AppResponsive.pagePadding(context,
                                      top: 2, bottom: 16),
                                  children: [
                                    _lkCard(Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(children: [
                                            const Icon(Icons.fact_check_rounded,
                                                size: 16,
                                                color: AppColors.emeraldMain),
                                            const SizedBox(width: 6),
                                            const Expanded(
                                              child: Text('Kehadiran siswa',
                                                  style: TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w900)),
                                            ),
                                            InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              onTap: () async {
                                                final picked =
                                                    await showDatePicker(
                                                  context: context,
                                                  initialDate: _date,
                                                  firstDate: DateTime.now()
                                                      .subtract(const Duration(
                                                          days: 365)),
                                                  lastDate: DateTime.now(),
                                                );
                                                if (picked != null) {
                                                  setState(
                                                      () => _date = picked);
                                                  _load();
                                                }
                                              },
                                              child: Container(
                                                  constraints:
                                                      const BoxConstraints(
                                                          minHeight: 48),
                                                  alignment: Alignment.center,
                                                  child: _lkChip(
                                                      Icons
                                                          .calendar_month_rounded,
                                                      fmtDateId(_isoDate),
                                                      fg: AppColors.goldDark,
                                                      bg: AppColors.goldSoft)),
                                            ),
                                          ]),
                                          const SizedBox(height: 6),
                                          Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                for (var ai = 0;
                                                    ai < attSummary.length;
                                                    ai++) ...[
                                                  if (ai > 0)
                                                    const SizedBox(width: 5),
                                                  Expanded(
                                                      child: PremiumKpiTile(
                                                          icon: ai == 0
                                                              ? Icons
                                                                  .check_circle_rounded
                                                              : ai == 1
                                                                  ? Icons
                                                                      .medical_services_rounded
                                                                  : ai == 2
                                                                      ? Icons
                                                                          .event_note_rounded
                                                                      : ai == 3
                                                                          ? Icons
                                                                              .schedule_rounded
                                                                          : Icons
                                                                              .person_off_rounded,
                                                          value:
                                                              '${attSummary[ai].$3}',
                                                          label:
                                                              attSummary[ai].$1,
                                                          color: _attStatus(
                                                                  attSummary[ai]
                                                                      .$2)
                                                              .$2)),
                                                ],
                                              ]),
                                        ])),
                                    const SizedBox(height: 6),
                                    if (attStudents.isEmpty)
                                      const PremiumEmptyState(
                                          icon: Icons.fact_check_rounded,
                                          title: 'Belum ada kehadiran',
                                          message:
                                              'Data kehadiran pada tanggal ini belum ada dari server.')
                                    else
                                      studentCard([
                                        for (final raw in attStudents)
                                          Builder(builder: (_) {
                                            final st = _m(raw);
                                            final (label, fg, bg) =
                                                _attStatus(st['status']);
                                            return Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6),
                                              child: Row(children: [
                                                PersonAvatar(
                                                    name: _personName(st),
                                                    photo: PersonAvatar.photoOf(
                                                        st),
                                                    size: 30),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(_personName(st),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                          fontSize: 12.5,
                                                          fontWeight:
                                                              FontWeight.w800)),
                                                ),
                                                const SizedBox(width: 6),
                                                _statusChip(label, fg, bg),
                                              ]),
                                            );
                                          }),
                                      ]),
                                  ],
                                ),
            ),
          ),
        ]),
      )),
    );
  }
}
