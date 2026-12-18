import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';

/// Layar fitur API baru Sandi (terverifikasi hidup 2026-12-18):
/// perizinan siswa, SPP/pembayaran, persetujuan izin guru, dan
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

String fmtRupiah(dynamic raw) {
  final n = raw is num ? raw.round() : int.tryParse('$raw') ?? 0;
  final s = n.abs().toString();
  final buf = StringBuffer(n < 0 ? '-Rp' : 'Rp');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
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
          style:
              TextStyle(fontSize: 9.8, fontWeight: FontWeight.w900, color: fg)),
    );

(String, Color, Color) _permStatus(dynamic s) {
  switch ((s ?? '').toString()) {
    case 'approved':
      return ('Disetujui', AppColors.emeraldMain, AppColors.emeraldSoft);
    case 'rejected':
      return ('Ditolak', const Color(0xFFDC2626), const Color(0xFFFEF2F2));
    default:
      return ('Menunggu', AppColors.goldDark, AppColors.goldSoft);
  }
}

String _permType(dynamic t) {
  switch ((t ?? '').toString()) {
    case 'sick':
      return 'Sakit';
    case 'permit':
      return 'Izin keperluan';
    default:
      return 'Lainnya';
  }
}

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

AppBar _appBar(String title) => AppBar(
      title: Text(title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
    );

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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getStudentPermissions();
      if (!mounted) return;
      setState(() {
        _items = res;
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
              : _error != null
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
                                    _statusChip(label, fg, bg),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text((it['reason'] ?? '-').toString(),
                                    style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary)),
                                if ((it['review_note'] ?? '')
                                    .toString()
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Catatan guru: ${it['review_note']}'
                                    '${(it['reviewer_name'] ?? '').toString().isNotEmpty ? ' (${it['reviewer_name']})' : ''}',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.emeraldMain),
                                  ),
                                ],
                                if ((it['attachment_url'] ?? '')
                                    .toString()
                                    .isNotEmpty)
                                  InkWell(
                                    onTap: () => launchUrl(
                                        Uri.parse(ApiClient.resolveMediaUrl(
                                            it['attachment_url'].toString())),
                                        mode: LaunchMode.externalApplication),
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
              decoration: const InputDecoration(
                labelText: 'Alasan',
                hintText: 'Contoh: Demam, istirahat di rumah',
                border: OutlineInputBorder(),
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
// SPP / pembayaran siswa
// ---------------------------------------------------------------------------

class StudentPaymentsScreen extends StatefulWidget {
  const StudentPaymentsScreen({super.key});
  @override
  State<StudentPaymentsScreen> createState() => _StudentPaymentsState();
}

class _StudentPaymentsState extends State<StudentPaymentsScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};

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
      final res = await ApiClient.instance.getStudentPayments();
      if (!mounted) return;
      setState(() {
        _data = res;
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

  (String, Color, Color) _payStatus(dynamic s) {
    switch ((s ?? '').toString()) {
      case 'paid':
        return ('Lunas', AppColors.emeraldMain, AppColors.emeraldSoft);
      case 'partial':
        return ('Sebagian', AppColors.goldDark, AppColors.goldSoft);
      case 'overdue':
        return (
          'Lewat jatuh tempo',
          const Color(0xFFDC2626),
          const Color(0xFFFEF2F2)
        );
      default:
        return (
          'Belum bayar',
          const Color(0xFFB45309),
          const Color(0xFFFFFBEB)
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _m(_data['summary']);
    final items = _data['items'] is List ? _data['items'] as List : const [];
    final billed = (summary['total_billed'] as num?)?.toDouble() ?? 0;
    final paid = (summary['total_paid'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      appBar: _appBar('SPP & Pembayaran'),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: _loading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldDeep))
              : _error != null
                  ? _errorState(_error!, _load)
                  : ListView(
                      padding: AppResponsive.pagePadding(context, bottom: 24),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [
                              AppColors.emeraldDark,
                              AppColors.emeraldMain,
                            ]),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: AppColors.goldLight
                                    .withValues(alpha: 0.55)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Sisa tagihan',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 11)),
                              Text(fmtRupiah(summary['total_remaining']),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: billed > 0
                                      ? (paid / billed).clamp(0, 1)
                                      : 0,
                                  minHeight: 8,
                                  backgroundColor: Colors.white24,
                                  valueColor: const AlwaysStoppedAnimation(
                                      AppColors.goldMain),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                'Terbayar ${fmtRupiah(summary['total_paid'])} dari ${fmtRupiah(summary['total_billed'])}',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (items.isEmpty)
                          _card(const Row(
                            children: [
                              Icon(Icons.receipt_long_rounded,
                                  color: AppColors.emeraldMain, size: 20),
                              SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  'Belum ada tagihan dari server. Bila sekolah sudah menerbitkan tagihan, rinciannya tampil di sini.',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      height: 1.45,
                                      color: AppColors.textSecondary),
                                ),
                              ),
                            ],
                          ))
                        else
                          for (final raw in items) ...[
                            Builder(builder: (_) {
                              final it = _m(raw);
                              final (label, fg, bg) = _payStatus(it['status']);
                              return _card(Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            (it['title'] ?? 'Tagihan')
                                                .toString(),
                                            style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w900)),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Jatuh tempo ${fmtDateId(it['due_date'])}'
                                          '${it['paid_at'] != null ? ' • dibayar ${fmtDateId(it['paid_at'])}' : ''}',
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary),
                                        ),
                                        if ((it['receipt_url'] ?? '')
                                            .toString()
                                            .isNotEmpty)
                                          InkWell(
                                            onTap: () => launchUrl(
                                                Uri.parse(
                                                    ApiClient.resolveMediaUrl(
                                                        it['receipt_url']
                                                            .toString())),
                                                mode: LaunchMode
                                                    .externalApplication),
                                            child: Container(
                                              constraints: const BoxConstraints(
                                                  minHeight: 48),
                                              alignment: Alignment.centerLeft,
                                              child: const Text(
                                                  'Lihat bukti bayar →',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: AppColors
                                                          .emeraldMain)),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(fmtRupiah(it['amount']),
                                          style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w900,
                                              color: AppColors.emeraldDeep)),
                                      const SizedBox(height: 4),
                                      _statusChip(label, fg, bg),
                                    ],
                                  ),
                                ],
                              ));
                            }),
                            const SizedBox(height: 8),
                          ],
                      ],
                    ),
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
      final res =
          await ApiClient.instance.getTeacherPermissions(status: _filter);
      if (!mounted) return;
      setState(() {
        _items = res;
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

  Future<void> _review(Map<String, dynamic> it, bool approve) async {
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Setujui izin?' : 'Tolak izin?',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${it['student_name'] ?? 'Siswa'} • ${_permType(it['type'])}\n${fmtDateId(it['start_date'])} – ${fmtDateId(it['end_date'])}\n${it['reason'] ?? ''}',
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: approve
                    ? 'Catatan (boleh kosong)'
                    : 'Alasan menolak (wajib)',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              if (!approve && noteCtrl.text.trim().isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                    content: Text('Alasan menolak wajib diisi.')));
                return;
              }
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  approve ? AppColors.emeraldDeep : const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            child: Text(approve ? 'Setujui' : 'Tolak'),
          ),
        ],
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
                        setState(() => _filter = value);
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
                    : _error != null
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
                                  final pending = it['status'] == 'pending';
                                  return _card(Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${it['student_name'] ?? 'Siswa'}'
                                              '${(it['class_name'] ?? '').toString().isNotEmpty ? ' • ${it['class_name']}' : ''}',
                                              style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w900),
                                            ),
                                          ),
                                          _statusChip(label, fg, bg),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${_permType(it['type'])} • ${fmtDateId(it['start_date'])} – ${fmtDateId(it['end_date'])}\n${it['reason'] ?? '-'}',
                                        style: const TextStyle(
                                            fontSize: 11.5,
                                            height: 1.45,
                                            color: AppColors.textSecondary),
                                      ),
                                      if ((it['attachment_url'] ?? '')
                                          .toString()
                                          .isNotEmpty)
                                        InkWell(
                                          onTap: () => launchUrl(
                                              Uri.parse(
                                                  ApiClient.resolveMediaUrl(
                                                      it['attachment_url']
                                                          .toString())),
                                              mode: LaunchMode
                                                  .externalApplication),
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
                                                onPressed: () =>
                                                    _review(it, false),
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
                                                onPressed: () =>
                                                    _review(it, true),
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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getTeacherClasses();
      if (!mounted) return;
      setState(() {
        _classes = res;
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
              : _error != null
                  ? _errorState(_error!, _load)
                  : _classes.isEmpty
                      ? _emptyState(Icons.groups_rounded,
                          'Belum ada kelas yang terhubung dengan akun ini.')
                      : ListView.separated(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 24),
                          itemCount: _classes.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final c = _m(_classes[i]);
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
                                          '${c['class_name'] ?? 'Kelas'}'
                                          '${c['is_homeroom'] == true ? ' • Wali kelas' : ''}',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w900),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${c['subject_name'] ?? '-'} • ${c['student_count'] ?? 0} siswa',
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
  String? _error;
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiClient.instance
            .getTeacherClassGrades(widget.cls['id'], widget.cls['subject_id']),
        ApiClient.instance
            .getTeacherClassAttendance(widget.cls['id'], _isoDate),
      ]);
      if (!mounted) return;
      setState(() {
        _grades = results[0];
        _attendance = results[1];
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

  String _score(dynamic v) {
    if (v == null) return '—';
    final n = v is num ? v : num.tryParse('$v');
    if (n == null) return '$v';
    return n == n.roundToDouble() ? '${n.round()}' : n.toStringAsFixed(1);
  }

  (String, Color, Color) _attStatus(dynamic s) {
    switch ((s ?? '').toString()) {
      case 'present':
        return ('Hadir', AppColors.emeraldMain, AppColors.emeraldSoft);
      case 'sick':
        return ('Sakit', const Color(0xFF7C3AED), const Color(0xFFF5F3FF));
      case 'permit':
        return ('Izin', AppColors.goldDark, AppColors.goldSoft);
      case 'late':
        return ('Terlambat', const Color(0xFFB45309), const Color(0xFFFFFBEB));
      case 'absent':
        return ('Alpa', const Color(0xFFDC2626), const Color(0xFFFEF2F2));
      default:
        return ('Belum ada', AppColors.textSecondary, const Color(0xFFF3F4F6));
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradeStudents =
        _grades['students'] is List ? _grades['students'] as List : const [];
    final attStudents = _attendance['students'] is List
        ? _attendance['students'] as List
        : const [];
    final summary = _m(_attendance['summary']);
    // Rata-rata nilai akhir yang sudah terisi (jujur: hanya yang ada).
    final finals = gradeStudents
        .map((s) => _m(_m(s)['scores'])['final_grade'])
        .whereType<num>()
        .toList();
    final avg =
        finals.isEmpty ? null : finals.reduce((a, b) => a + b) / finals.length;

    return Scaffold(
      appBar: _appBar('${widget.cls['class_name'] ?? 'Kelas'}'),
      body: ResponsiveContent(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((widget.cls['subject_name'] ?? '-').toString(),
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
                    : _error != null
                        ? _errorState(_error!, _load)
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
                                      final sc = _m(s['scores']);
                                      return _card(Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                    (s['student_name'] ?? '-')
                                                        .toString(),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w900)),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Tugas ${_score(sc['assignment_avg'])} • UTS ${_score(sc['midterm'])} • UAS ${_score(sc['final'])}',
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
                                              Text(_score(sc['final_grade']),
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
                                      for (final (label, key) in [
                                        ('Hadir', 'present'),
                                        ('Sakit', 'sick'),
                                        ('Izin', 'permit'),
                                        ('Terlambat', 'late'),
                                        ('Alpa', 'absent'),
                                      ])
                                        _statusChip(
                                          '$label ${summary[key] ?? 0}',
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
                                            Expanded(
                                              child: Text(
                                                  (s['student_name'] ?? '-')
                                                      .toString(),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w800)),
                                            ),
                                            _statusChip(label, fg, bg),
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
