import 'package:file_picker/file_picker.dart';
import '../core/json_value.dart';
import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import 'academic_module_screen.dart' show academicItems;
import 'api_features_screen.dart' show fmtDateId;
import 'material_picker_screen.dart';
import '../widgets/premium_form.dart';

/// Titip KBM: guru menitipkan jam mengajarnya ke guru pengganti.
/// Alur: tombol Titip KBM -> pilih jadwal mengajar sendiri ->
/// pilih/tulis guru pengganti -> alasan -> tugas/pesan siswa ->
/// POST /teacher/kbm-delegations -> daftar tampil statusnya.
class KbmDelegationScreen extends StatefulWidget {
  const KbmDelegationScreen({super.key});

  @override
  State<KbmDelegationScreen> createState() => _KbmDelegationScreenState();
}

class _KbmDelegationScreenState extends State<KbmDelegationScreen> {
  bool _loading = true;
  String? _error;
  List<dynamic> _items = [];
  List<Map<String, dynamic>> _teachers = [];
  bool _sessionsLoading = false;
  dynamic _decidingId;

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
      final res = await ApiClient.instance.getKbmDelegations();
      if (!mounted) return;
      setState(() {
        _items = academicItems(res);
        _teachers = kbmTeacherOptions(res);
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

  /// Muat sesi 7 hari PARALEL. Hasil: (sesi, adaHariGagal) agar
  /// form bisa membedakan "gagal memuat" vs "memang tak ada jadwal".
  /// Sesi hari ini yang sudah lewat dibuang.
  Future<(List<Map<String, dynamic>>, bool)> _loadMySessions() async {
    final now = DateTime.now();
    String fmt(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    bool alreadyPassed(Map<String, dynamic> m, DateTime day) {
      if (day.year != now.year ||
          day.month != now.month ||
          day.day != now.day) {
        return false;
      }
      final raw = (m['end_time'] ??
              m['jam_selesai'] ??
              m['start_time'] ??
              m['jam_mulai'] ??
              '')
          .toString();
      final parts = raw.split(':');
      if (parts.length < 2) return false;
      final h = int.tryParse(parts[0]);
      final min = int.tryParse(parts[1].substring(0, 2));
      if (h == null || min == null) return false;
      return !DateTime(now.year, now.month, now.day, h, min).isAfter(now);
    }

    final perDay = await Future.wait([
      for (var i = 0; i < 7; i++)
        () async {
          final d = now.add(Duration(days: i));
          try {
            final res =
                await ApiClient.instance.getTeacherSessions(date: fmt(d));
            final rows = <Map<String, dynamic>>[];
            for (final raw in academicItems(res)) {
              if (raw is! Map) continue;
              final m = Map<String, dynamic>.from(raw);
              if (jsonBool(m['is_break']) || m['type'] == 'break') continue;
              if (alreadyPassed(m, d)) continue;
              m['_date'] = (m['date'] ?? m['tanggal'] ?? fmt(d)).toString();
              rows.add(m);
            }
            return (rows, false);
          } catch (_) {
            return (<Map<String, dynamic>>[], true);
          }
        }(),
    ]);
    return (
      [for (final r in perDay) ...r.$1],
      perDay.any((r) => r.$2),
    );
  }

  Future<void> _openForm() async {
    if (_sessionsLoading) return;
    setState(() => _sessionsLoading = true);
    final (sessions, sessionsFailed) = await _loadMySessions();
    Map<int, List<Map<String, dynamic>>> duty = {};
    try {
      duty = kbmDutyByWeekday(await ApiClient.instance.getTeacherDuty());
    } catch (_) {
      duty = {};
    }
    if (!mounted) return;
    setState(() => _sessionsLoading = false);
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KbmDelegationForm(
        sessions: sessions,
        sessionsLoadFailed: sessionsFailed,
        teachers: _teachers,
        dutyByWeekday: duty,
        dutyLoaded: true,
        onSubmit: (body, {attachmentBytes, attachmentName}) =>
            ApiClient.instance.createKbmDelegation(body,
                attachmentBytes: attachmentBytes,
                attachmentName: attachmentName),
      ),
    );
    if (sent == true) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Titip KBM terkirim. Statusnya tampil di daftar.')));
      _load();
    }
  }

  /// Titip MASUK: saya guru penggantinya (bukan penitipnya),
  /// atau server menandai direction/is_incoming/can_respond.
  bool _isIncoming(dynamic raw) {
    if (raw is! Map) return false;
    final m = Map<String, dynamic>.from(raw);
    final dir = (m['direction'] ?? m['type'] ?? '').toString().toLowerCase();
    if (dir.contains('outgoing') || dir.contains('keluar')) return false;
    if (dir.contains('incoming') || dir.contains('masuk')) return true;
    if (jsonBool(m['is_incoming']) || jsonBool(m['can_respond'])) return true;
    final user = ApiClient.instance.currentUser ?? {};
    final teacher = user['teacher'] is Map
        ? Map<String, dynamic>.from(user['teacher'] as Map)
        : const <String, dynamic>{};
    final myIds = {
      '${user['id'] ?? ''}',
      '${teacher['id'] ?? ''}',
      '${user['teacher_id'] ?? ''}',
      '${user['username'] ?? ''}',
    }..remove('');
    String nestedId(dynamic v) =>
        v is Map ? '${v['id'] ?? v['teacher_id'] ?? v['username'] ?? ''}' : '';
    final subIds = {
      '${m['substitute_teacher_id'] ?? ''}',
      '${m['substitute_id'] ?? ''}',
      '${m['substitute_username'] ?? ''}',
      nestedId(m['substitute_teacher']),
      nestedId(m['substitute']),
    }..remove('');
    final fromIds = {
      '${m['teacher_id'] ?? ''}',
      '${m['from_teacher_id'] ?? ''}',
      '${m['requester_id'] ?? ''}',
      nestedId(m['from_teacher']),
      nestedId(m['teacher']),
    }..remove('');
    return subIds.any(myIds.contains) && !fromIds.any(myIds.contains);
  }

  /// Terima/Tolak titip masuk: dialog catatan premium, lalu
  /// POST /teacher/kbm-delegations/{id}/decision. Endpoint belum
  /// terbukti ada: 404/405/501 ditampilkan jujur menunggu server,
  /// status daftar tidak diubah pura-pura.
  Future<void> _decide(dynamic raw, bool accept) async {
    if (raw is! Map || _decidingId != null) return;
    final item = Map<String, dynamic>.from(raw);
    final id = item['id'] ?? item['delegation_id'];
    if (id == null) return;
    final noteCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => PremiumDialog(
        icon: accept ? Icons.check_circle_rounded : Icons.cancel_rounded,
        title: accept ? 'Terima Titip KBM?' : 'Tolak Titip KBM?',
        subtitle: kbmSessionLabel(item),
        primaryLabel: accept ? 'Ya, Terima' : 'Ya, Tolak',
        primaryIcon: accept ? Icons.check_rounded : Icons.close_rounded,
        danger: !accept,
        onPrimary: () => Navigator.pop(context, true),
        child: TextField(
          controller: noteCtrl,
          maxLines: 2,
          maxLength: 300,
          decoration: premiumFieldDecoration(
            label: 'Catatan (boleh kosong)',
            icon: Icons.sticky_note_2_rounded,
            hint: accept
                ? 'Contoh: siap, tugas siswa saya kerjakan'
                : 'Contoh: bentrok dengan jam mengajar saya',
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _decidingId = id);
    try {
      await ApiClient.instance
          .decideKbmDelegation(id, accept: accept, note: noteCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(accept
              ? 'Titip KBM diterima. Terima kasih sudah membantu.'
              : 'Titip KBM ditolak. Guru penitip perlu mencari pengganti lain.')));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      final waitingServer =
          e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 501;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(waitingServer
              ? 'Keputusan belum terkirim: server belum menyediakan endpoint Terima/Tolak Titip KBM. Status belum berubah — konfirmasi manual ke guru penitip/admin dulu.'
              : 'Keputusan gagal terkirim: ${e.message}')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Keputusan gagal terkirim: $e')));
    } finally {
      noteCtrl.dispose();
      if (mounted) setState(() => _decidingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Titip KBM'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _loading || _sessionsLoading ? null : _openForm,
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        icon: _sessionsLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: Colors.white))
            : const Icon(Icons.forward_to_inbox_rounded, size: 20),
        label: Text(_sessionsLoading ? 'Memuat jadwal…' : 'Titip KBM',
            style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.emeraldDeep,
          child: _loading
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AppResponsive.pagePadding(context, top: 24),
                  children: [
                    PremiumCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 22),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const CircularProgressIndicator(
                            color: AppColors.emeraldMain),
                        const SizedBox(height: 10),
                        Text('Memuat titip KBM…',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: AppSizes.fontBody,
                                fontWeight: FontWeight.w800,
                                color: context.premium.onSurface)),
                      ]),
                    ),
                  ],
                )
              : _error != null
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: AppResponsive.pagePadding(context, top: 24),
                      children: [
                        PremiumEmptyState(
                          icon: Icons.cloud_off_rounded,
                          title: 'Titip KBM belum bisa dimuat',
                          message: _error!,
                          color: const Color(0xFFDC2626),
                          actionLabel: 'Muat Ulang',
                          actionIcon: Icons.refresh_rounded,
                          onAction: _load,
                        ),
                      ],
                    )
                  : _items.isEmpty
                      ? ListView(padding: const EdgeInsets.all(14), children: [
                          const SizedBox(height: 18),
                          const PremiumEmptyState(
                            icon: Icons.forward_to_inbox_rounded,
                            title: 'Belum ada titip KBM',
                            message:
                                'Tekan tombol Titip KBM di bawah untuk menitipkan jam mengajar ke guru pengganti.',
                          ),
                        ])
                      : ListView.separated(
                          padding:
                              AppResponsive.pagePadding(context, bottom: 96),
                          itemCount: _items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, i) => kbmDelegationCard(
                            _items[i],
                            incoming: _isIncoming(_items[i]),
                            deciding: _decidingId != null &&
                                _decidingId ==
                                    (_items[i] is Map
                                        ? (_items[i]['id'] ??
                                            _items[i]['delegation_id'])
                                        : null),
                            onDecision: (accept) => _decide(_items[i], accept),
                          ),
                        ),
        ),
      )),
    );
  }
}

/// Pilihan guru pengganti bila server mengirimnya di respons GET
/// (teachers / substitute_teachers / options.teachers).
List<Map<String, dynamic>> kbmTeacherOptions(dynamic res) {
  if (res is! Map) return [];
  dynamic list = res['teachers'] ?? res['substitute_teachers'];
  final options = res['options'];
  if (list == null && options is Map) list = options['teachers'];
  if (list is! List) return [];
  // Dedupe: id kosong/null dibuang (dropdown tak bisa nilai null
  // berulang), id sama hanya satu — sisanya form nama manual.
  final seen = <String>{};
  final out = <Map<String, dynamic>>[];
  for (final m in list.whereType<Map>()) {
    final row = Map<String, dynamic>.from(m);
    final id = row['id'] ?? row['teacher_id'];
    if (id == null || '$id'.trim().isEmpty || '$id' == 'null') continue;
    if (!seen.add('$id')) continue;
    out.add(row);
  }
  return out;
}

/// Guru piket + pendamping per hari (Senin=1..Minggu=7) dari
/// respons /teacher/duty (roster/today_team/assignments).
/// Pengganti Titip KBM HANYA dari daftar ini pada hari sesi
/// (keputusan Sandi), bukan semua guru.
Map<int, List<Map<String, dynamic>>> kbmDutyByWeekday(dynamic res) {
  final out = <int, List<Map<String, dynamic>>>{};
  if (res is! Map) return out;
  void addPerson(int day, Map raw, String roleHint) {
    final m = Map<String, dynamic>.from(raw);
    final nested = m['teacher'] ?? m['user'] ?? m['guru'];
    final base = nested is Map ? Map<String, dynamic>.from(nested) : m;
    final name = (base['name'] ??
            base['nama'] ??
            m['teacher_name'] ??
            m['nama_guru'] ??
            m['name'] ??
            '')
        .toString()
        .trim();
    if (name.isEmpty) return;
    final roleRaw =
        '${m['duty_role'] ?? m['role'] ?? m['type'] ?? m['jenis'] ?? roleHint}'
            .toLowerCase();
    final role =
        (roleRaw.contains('pendamping') || roleRaw.contains('companion'))
            ? 'Pendamping'
            : 'Piket';
    final id = base['teacher_id'] ??
        base['id'] ??
        m['teacher_id'] ??
        m['user_id'] ??
        m['id'];
    final list = out.putIfAbsent(day, () => []);
    if (list.any(
        (e) => (id != null && '${e['id']}' == '$id') || e['name'] == name)) {
      return;
    }
    list.add({'id': id, 'name': name, 'duty_role': role});
  }

  void scan(dynamic node, int? day, String roleHint) {
    if (node is List) {
      for (final e in node) {
        scan(e, day, roleHint);
      }
      return;
    }
    if (node is! Map) return;
    final d = int.tryParse(
            '${node['day'] ?? node['day_id'] ?? node['id_hari'] ?? ''}') ??
        day;
    var foundNested = false;
    for (final k in [
      'teachers',
      'members',
      'team',
      'duty_teachers',
      'piket',
      'pendamping',
      'companions',
      'today_team',
      'roster',
      'assignments'
    ]) {
      if (node[k] is List) {
        foundNested = true;
        scan(node[k], d,
            k == 'pendamping' || k == 'companions' ? 'pendamping' : roleHint);
      }
    }
    if (d != null && d >= 1 && d <= 7 && !foundNested) {
      addPerson(d, node, roleHint);
    } else if (d != null &&
        d >= 1 &&
        d <= 7 &&
        (node['teacher_name'] != null || node['nama_guru'] != null)) {
      addPerson(d, node, roleHint);
    }
  }

  final today = int.tryParse('${res['day'] ?? ''}');
  scan(res['roster'], null, 'piket');
  scan(res['assignments'], null, 'piket');
  if (today != null) scan(res['today_team'], today, 'piket');
  return out;
}

String kbmStatusLabel(dynamic status) {
  final label = statusLabelId(status);
  if (label != (status ?? '').toString().trim()) return label;
  switch ((status ?? '').toString().toLowerCase()) {
    case 'pending':
    case 'waiting':
    case 'menunggu':
    case 'requested':
      return 'Menunggu';
    case 'approved':
    case 'disetujui':
    case 'accepted':
      return 'Disetujui';
    case 'rejected':
    case 'ditolak':
      return 'Ditolak';
    case 'completed':
    case 'done':
    case 'selesai':
      return 'Selesai';
    case 'cancelled':
    case 'canceled':
    case 'dibatalkan':
      return 'Dibatalkan';
    default:
      final s = (status ?? '').toString().trim();
      // Status kosong = '-', bukan dikarang "Menunggu".
      return s.isEmpty || s == 'null' ? '-' : s;
  }
}

String _kbmNestedName(dynamic v) {
  if (v is Map) {
    return (v['name'] ?? v['nama'] ?? v['title'] ?? '').toString().trim();
  }
  return (v ?? '').toString().trim();
}

Widget kbmDelegationCard(
  dynamic raw, {
  bool incoming = false,

  /// Dipanggil saat Terima (true) / Tolak (false) ditekan.
  /// Null = tombol tidak tampil (mis. pratinjau/tes lama).
  void Function(bool accept)? onDecision,

  /// Keputusan item ini sedang dikirim: tombol nonaktif.
  bool deciding = false,
}) {
  final item =
      raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  // Field bersarang subject.name/class.name/substitute.name didukung.
  final subject = [
    item['subject_name'],
    item['nama_mapel'],
    _kbmNestedName(item['subject']),
    item['title'],
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => 'Titip KBM');
  final cls = [
    item['class_name'],
    item['nama_kelas'],
    _kbmNestedName(item['class']),
    _kbmNestedName(item['school_class']),
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => '');
  final substitute = [
    item['substitute_teacher_name'],
    item['substitute_name'],
    _kbmNestedName(item['substitute_teacher']),
    _kbmNestedName(item['substitute']),
    item['nama_guru_pengganti'],
    if (!incoming) item['teacher_name'],
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => '');
  final fromTeacher = [
    item['from_teacher_name'],
    item['requester_name'],
    _kbmNestedName(item['from_teacher']),
    if (incoming) item['teacher_name'],
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => '');
  final reason = stripHtml(item['reason'] ?? item['alasan']);
  final task = stripHtml(item['task_for_students'] ??
      item['student_task'] ??
      item['message'] ??
      item['pesan']);
  final isPending = const {'pending', 'menunggu', 'requested'}
      .contains((item['status'] ?? '').toString().toLowerCase());
  final when = item['date'] ?? item['tanggal'] ?? item['created_at'];
  final time = [item['start_time'], item['end_time']]
      .where((v) => v != null && v.toString().isNotEmpty)
      .join('–');
  final status = kbmStatusLabel(item['status']);
  final statusColor = status == 'Disetujui' || status == 'Selesai'
      ? AppColors.emeraldMain
      : status == 'Ditolak' || status == 'Dibatalkan'
          ? const Color(0xFFB91C1C)
          : AppColors.goldDark;

  return Builder(builder: (context) {
    final pal = context.premium;
    return PremiumCard(
      padding: const EdgeInsets.all(11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(Icons.forward_to_inbox_rounded,
              color: Colors.white, size: 20),
        ),
        const SizedBox(width: 9),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(cls.isEmpty ? subject : '$subject • $cls',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: AppSizes.buttonFont,
                    color: pal.onSurface)),
            const SizedBox(height: 3),
            Text(
              [
                if (when != null) fmtDateId(when),
                if (time.isNotEmpty) time,
                if (incoming && fromTeacher.isNotEmpty) 'Dari: $fromTeacher',
                if (!incoming && substitute.isNotEmpty)
                  'Pengganti: $substitute',
              ].join(' • '),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style:
                  TextStyle(fontSize: AppSizes.fontCaption, color: pal.muted),
            ),
            if (reason.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Alasan: $reason',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontCaption, color: pal.muted)),
            ],
            if (task.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Tugas/pesan siswa: $task',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: AppSizes.fontCaption,
                      fontWeight: FontWeight.w700,
                      color: pal.iconFg)),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: pal.softGold,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.goldLight),
            ),
            child: Text(status,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: AppSizes.fontSmall,
                    fontWeight: FontWeight.w900,
                    color: statusColor)),
          ),
        ),
      ]),
      if (incoming && isPending) ...[
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: pal.softGold,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.goldLight),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Titip masuk ini menunggu keputusan Anda.',
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    fontWeight: FontWeight.w900,
                    color: pal.dark ? AppColors.goldLight : AppColors.goldDark),
              ),
              if (onDecision != null &&
                  (item['id'] ?? item['delegation_id']) != null) ...[
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: PremiumPrimaryButton(
                      label: 'Terima',
                      icon: Icons.check_rounded,
                      loading: deciding,
                      onPressed: deciding ? null : () => onDecision(true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PremiumPrimaryButton(
                      label: 'Tolak',
                      icon: Icons.close_rounded,
                      danger: true,
                      onPressed: deciding ? null : () => onDecision(false),
                    ),
                  ),
                ]),
              ] else ...[
                const SizedBox(height: 4),
                const Text(
                  'Konfirmasi manual ke guru penitip/admin dulu.',
                  style: TextStyle(fontSize: AppSizes.fontCaption, height: 1.4),
                ),
              ],
            ],
          ),
        ),
      ],
      ]),
    );
  });
}

String kbmSessionLabel(Map<String, dynamic> s) {
  final subject = [
    s['subject_name'],
    s['nama_mapel'],
    _kbmNestedName(s['subject']),
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => 'Pelajaran');
  final cls = [
    s['class_name'],
    s['nama_kelas'],
    _kbmNestedName(s['class']),
  ]
      .map((e) => (e ?? '').toString().trim())
      .firstWhere((e) => e.isNotEmpty, orElse: () => '');
  final time = [
    s['start_time'] ?? s['jam_mulai'],
    s['end_time'] ?? s['jam_selesai']
  ].where((v) => v != null && v.toString().isNotEmpty).join('–');
  final date = fmtDateId(s['_date'] ?? s['date'] ?? s['tanggal']);
  return [
    if (date.isNotEmpty) date,
    if (time.isNotEmpty) time,
    cls.isEmpty ? subject : '$subject $cls',
  ].join(' • ');
}

/// Ekstensi lampiran Titip KBM yang diterima pemilih berkas.
/// Batas ukuran klien 30 MB; berkas lebih besar pakai tautan.
const kbmAttachmentExtensions = <String>[
  'pdf',
  'jpg',
  'jpeg',
  'png',
  'webp',
  'gif',
  'doc',
  'docx',
  'xls',
  'xlsx',
  'ppt',
  'pptx',
  'txt',
  'csv',
  'odt',
  'ods',
  'odp',
  'zip',
  'mp3',
  'mp4',
];
const kbmAttachmentMaxBytes = 30 * 1024 * 1024;

String kbmFileSizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

IconData kbmFileIcon(String name) {
  final ext = name.split('.').last.toLowerCase();
  if (ext == 'pdf') return Icons.picture_as_pdf_rounded;
  if (const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(ext)) {
    return Icons.image_rounded;
  }
  if (const {'xls', 'xlsx', 'csv', 'ods'}.contains(ext)) {
    return Icons.table_chart_rounded;
  }
  if (const {'ppt', 'pptx', 'odp'}.contains(ext)) {
    return Icons.slideshow_rounded;
  }
  if (ext == 'zip') return Icons.folder_zip_rounded;
  if (ext == 'mp3') return Icons.audiotrack_rounded;
  if (ext == 'mp4') return Icons.movie_rounded;
  return Icons.description_rounded;
}

/// Form Titip KBM (sheet bawah). Dipisah agar bisa dites tampilannya.
/// Jenis titipan: guru_pengganti | titip_materi | titip_tugas.
/// Bagian guru pengganti hanya tampil untuk guru_pengganti.
class KbmDelegationForm extends StatefulWidget {
  final List<Map<String, dynamic>> sessions;
  final List<Map<String, dynamic>> teachers;

  /// Piket/pendamping per hari; bila [dutyLoaded], pengganti
  /// hanya dari daftar hari sesi (kosong = tidak bisa pilih).
  final Map<int, List<Map<String, dynamic>>> dutyByWeekday;
  final bool dutyLoaded;
  final Future<void> Function(Map<String, dynamic> body,
      {List<int>? attachmentBytes, String? attachmentName}) onSubmit;

  /// True bila sebagian hari gagal dimuat: kosong belum tentu
  /// memang tidak ada jadwal.
  final bool sessionsLoadFailed;

  /// Jenis titipan awal (pratinjau/tes).
  final String initialType;

  /// Label jujur pratinjau data contoh (screenshot/tes).
  final bool previewLabel;

  const KbmDelegationForm({
    super.key,
    required this.sessions,
    required this.teachers,
    this.dutyByWeekday = const {},
    this.dutyLoaded = false,
    required this.onSubmit,
    this.sessionsLoadFailed = false,
    this.initialType = 'guru_pengganti',
    this.previewLabel = false,
  });

  @override
  State<KbmDelegationForm> createState() => _KbmDelegationFormState();
}

class _KbmDelegationFormState extends State<KbmDelegationForm> {
  final _formKey = GlobalKey<FormState>();
  final _reasonCtrl = TextEditingController();
  final _taskCtrl = TextEditingController();
  final _substituteNameCtrl = TextEditingController();
  final _companionNameCtrl = TextEditingController();
  final _linkCtrl = TextEditingController();
  int? _sessionIndex;
  dynamic _teacherId;
  dynamic _companionId;
  bool _showCompanion = false;
  bool _notifyStudents = true;
  bool _sending = false;
  String? _error;
  String _type = 'guru_pengganti';
  String? _fileName;
  List<int>? _fileBytes;
  int? _materialId;
  String? _materialTitle;
  String? _fileError;

  static const _types = <(String, String, IconData)>[
    ('guru_pengganti', 'Guru Pengganti', Icons.person_rounded),
    ('titip_materi', 'Titip Materi', Icons.menu_book_rounded),
    ('titip_tugas', 'Titip Tugas', Icons.assignment_turned_in_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    if (widget.sessions.isNotEmpty) _sessionIndex = 0;
  }

  bool get _dirty =>
      _reasonCtrl.text.trim().isNotEmpty ||
      _taskCtrl.text.trim().isNotEmpty ||
      _linkCtrl.text.trim().isNotEmpty ||
      _teacherId != null ||
      _companionId != null ||
      _materialId != null ||
      _fileBytes != null;

  Future<void> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => PremiumDialog(
        icon: Icons.exit_to_app_rounded,
        title: 'Keluar tanpa mengirim?',
        subtitle: 'Isian Titip KBM sudah diubah tetapi belum terkirim. '
            'Kalau keluar sekarang, isian itu hilang.',
        primaryLabel: 'Ya, Keluar',
        primaryIcon: Icons.exit_to_app_rounded,
        danger: true,
        cancelLabel: 'Tetap di Sini',
        onPrimary: () => Navigator.pop(dialogContext, true),
        child: Text(
          'Tekan Tetap di Sini lalu Kirim Permintaan Titip KBM '
          'bila isian ingin dikirim.',
          style: TextStyle(
              fontSize: AppSizes.fontBody, color: context.premium.muted),
        ),
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    _taskCtrl.dispose();
    _substituteNameCtrl.dispose();
    _companionNameCtrl.dispose();
    _linkCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() => _fileError = null);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: kbmAttachmentExtensions,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final f = result.files.single;
      final ext = (f.extension ?? f.name.split('.').last).toLowerCase();
      if (!kbmAttachmentExtensions.contains(ext)) {
        setState(() => _fileError =
            'Jenis berkas .$ext belum didukung. Pakai PDF, gambar, Word, Excel, PowerPoint, teks, atau zip.');
        return;
      }
      if (f.size > kbmAttachmentMaxBytes) {
        setState(() => _fileError =
            'Berkas ${kbmFileSizeLabel(f.size)} melebihi batas 30 MB. Kecilkan berkasnya atau pakai tautan Google Drive di bawah.');
        return;
      }
      final bytes = f.bytes;
      if (bytes == null || bytes.isEmpty) {
        setState(() => _fileError =
            'Berkas tidak terbaca dari HP. Coba pilih berkas lain.');
        return;
      }
      setState(() {
        _fileName = f.name;
        _fileBytes = bytes;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _fileError =
          'Pemilih berkas gagal dibuka. Coba lagi, atau lampirkan lewat tautan.');
    }
  }

  Future<void> _pickMaterial() async {
    final s = _sessionIndex == null ? null : widget.sessions[_sessionIndex!];
    final picked = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => MaterialPickerScreen(
          subjectName: (s?['subject_name'] ?? s?['nama_mapel'])?.toString(),
          className: (s?['class_name'] ?? s?['nama_kelas'])?.toString(),
        ),
      ),
    );
    if (!mounted || picked == null) return;
    if (picked['source'] == 'upload') {
      await _pickFile();
      return;
    }
    setState(() {
      _materialId = int.tryParse('${picked['material_id']}');
      _materialTitle = picked['title']?.toString();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_sessionIndex == null) {
      setState(() => _error = 'Pilih jadwal yang dititipkan dulu.');
      return;
    }
    final s = widget.sessions[_sessionIndex!];
    final link = _linkCtrl.text.trim();
    final body = <String, dynamic>{
      'schedule_id': s['schedule_id'] ?? s['id'],
      'session_id': s['id'],
      'date': s['_date'] ?? s['date'] ?? s['tanggal'],
      'start_time': s['start_time'] ?? s['jam_mulai'],
      'end_time': s['end_time'] ?? s['jam_selesai'],
      'subject_name': (s['subject_name'] ?? s['nama_mapel']) ??
          _kbmNestedName(s['subject']),
      'class_name':
          (s['class_name'] ?? s['nama_kelas']) ?? _kbmNestedName(s['class']),
      'class_id': s['class_id'],
      'subject_id': s['subject_id'],
      'delegation_type': _type,
      'type': _type,
      if (_type == 'guru_pengganti' && _teacherId != null)
        'substitute_teacher_id': _teacherId,
      if (_type == 'guru_pengganti' && _teacherId == null)
        'substitute_teacher_name': _substituteNameCtrl.text.trim(),
      if (_showCompanion && _companionId != null)
        'companion_teacher_id': _companionId,
      if (_showCompanion &&
          _companionId == null &&
          _companionNameCtrl.text.trim().isNotEmpty)
        'companion_teacher_name': _companionNameCtrl.text.trim(),
      'reason': _reasonCtrl.text.trim(),
      'task_for_students': _taskCtrl.text.trim(),
      'message': _taskCtrl.text.trim(),
      if (link.isNotEmpty) 'attachment_link': link,
      if (_materialId != null) 'material_id': _materialId,
      'notify_students': _notifyStudents,
    }..removeWhere((_, v) => v == null || (v is String && v.isEmpty));
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSubmit(body,
          attachmentBytes: _fileBytes, attachmentName: _fileName);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = _fileBytes != null
            ? 'Permintaan dengan lampiran belum terkirim: $e\n'
                'Bila server menolak lampirannya, hapus berkas lalu kirim lagi, atau pakai tautan Google Drive.'
            : e.toString();
      });
    }
  }

  List<Map<String, dynamic>> get _uniqueTeachers {
    final seen = <String>{};
    return [
      for (final t in widget.teachers)
        if ((t['id'] ?? t['teacher_id']) != null &&
            seen.add('${t['id'] ?? t['teacher_id']}'))
          t,
    ];
  }

  /// Pengganti sah: piket/pendamping hari sesi terpilih saja.
  List<Map<String, dynamic>> get _pickerTeachers {
    if (!widget.dutyLoaded) return _uniqueTeachers;
    final s = _sessionIndex == null ? null : widget.sessions[_sessionIndex!];
    final date = DateTime.tryParse(
        '${s?['_date'] ?? s?['date'] ?? s?['tanggal'] ?? ''}');
    if (date == null) return const [];
    final myId = '${ApiClient.instance.currentUser?['id'] ?? ''}';
    final myName =
        (ApiClient.instance.currentUser?['name'] ?? '').toString().trim();
    return (widget.dutyByWeekday[date.weekday] ?? const [])
        .where((t) =>
            t['id'] != null &&
            '${t['id']}'.trim().isNotEmpty &&
            '${t['id']}' != 'null' &&
            '${t['id']}' != myId &&
            (t['name'] ?? '').toString().trim() != myName)
        .toList();
  }

  Widget _stepTitle(int n, String text) => Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 6),
        child: Row(children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
              shape: BoxShape.circle,
            ),
            child: Text('$n',
                style: const TextStyle(
                    fontSize: AppSizes.fontSmall,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: AppSizes.fontBody,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface)),
          ),
        ]),
      );

  Widget _sessionCard(int i) {
    final s = widget.sessions[i];
    final selected = _sessionIndex == i;
    final subject = [
      s['subject_name'],
      s['nama_mapel'],
      _kbmNestedName(s['subject']),
    ]
        .map((e) => (e ?? '').toString().trim())
        .firstWhere((e) => e.isNotEmpty, orElse: () => 'Pelajaran');
    final cls = [
      s['class_name'],
      s['nama_kelas'],
      _kbmNestedName(s['class']),
    ]
        .map((e) => (e ?? '').toString().trim())
        .firstWhere((e) => e.isNotEmpty, orElse: () => '');
    final time = [
      s['start_time'] ?? s['jam_mulai'],
      s['end_time'] ?? s['jam_selesai']
    ].where((v) => v != null && v.toString().isNotEmpty).join('–');
    final date = fmtDateId(s['_date'] ?? s['date'] ?? s['tanggal']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? context.premium.softGreen : context.premium.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() {
            _sessionIndex = i;
            _materialId = null;
            _materialTitle = null;
            _teacherId = null;
            _companionId = null;
          }),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: selected
                      ? AppColors.emeraldMain
                      : context.premium.border,
                  width: selected ? 1.6 : 1),
            ),
            child: Row(children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.emeraldMain
                      : context.premium.softGreen,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.calendar_month_rounded,
                    size: 17,
                    color: selected ? Colors.white : context.premium.iconFg),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        [date, if (cls.isNotEmpty) cls].join('  •  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.chipFont,
                            fontWeight: FontWeight.w900,
                            color: context.premium.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [if (time.isNotEmpty) time, subject].join('  •  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            color: context.premium.muted),
                      ),
                    ]),
              ),
              const SizedBox(width: 6),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? AppColors.emeraldMain : context.premium.border,
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _teacherPicker({
    required String label,
    required dynamic value,
    required ValueChanged<dynamic> onChanged,
    required TextEditingController nameCtrl,
    bool requiredField = true,
  }) {
    if (widget.dutyLoaded && _pickerTeachers.isEmpty) {
      return _notice(
          'Belum ada guru piket/pendamping tercatat pada hari sesi ini, '
          'jadi pengganti belum bisa dipilih. Hubungi admin untuk '
          'mengisi jadwal piket hari itu, atau pakai Titip Materi/Tugas.');
    }
    if (_pickerTeachers.isNotEmpty) {
      return PremiumDropdownField<dynamic>(
        value: _pickerTeachers
                .any((t) => '${t['id'] ?? t['teacher_id']}' == '$value')
            ? value
            : null,
        isExpanded: true,
        decoration: premiumFieldDecoration(
            label: label, icon: Icons.person_search_rounded),
        items: [
          for (final t in _pickerTeachers)
            DropdownMenuItem(
              value: t['id'] ?? t['teacher_id'],
              child: Text(
                  '${(t['name'] ?? t['nama'] ?? 'Guru')}'
                  '${t['duty_role'] == null ? '' : ' • ${t['duty_role']} hari sesi'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
        ],
        validator:
            requiredField ? (v) => v == null ? 'Pilih $label' : null : null,
        onChanged: onChanged,
      );
    }
    return TextFormField(
      controller: nameCtrl,
      decoration: premiumFieldDecoration(
          label: label,
          icon: Icons.person_search_rounded,
          hint: 'Contoh: Ust. Ahmad'),
      validator: requiredField
          ? (v) => (v ?? '').trim().isEmpty ? 'Isi $label' : null
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final isSubstitute = _type == 'guru_pengganti';
    return PopScope(
      canPop: !_dirty && !_sending,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _dirty && !_sending) _confirmLeave();
      },
      child: Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.96),
      decoration: BoxDecoration(
        color: context.premium.surface,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Column(children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: context.premium.border,
                    borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    AppColors.emeraldDark,
                    AppColors.emeraldDeep,
                    AppColors.emeraldMain,
                  ]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.goldLight.withValues(alpha: 0.7)),
                ),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.goldSoft,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(Icons.handshake_rounded,
                        size: 20, color: AppColors.goldDark),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Titip KBM & Guru Pengganti',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppSizes.buttonFont,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white)),
                          const SizedBox(height: 2),
                          Text(
                            'Delegasi Amanah KBM • ${widget.sessions.length} sesi aktif'
                            '${widget.previewLabel ? ' • PRATINJAU DATA CONTOH' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: AppSizes.fontSmall, color: Color(0xFFD9EADF)),
                          ),
                        ]),
                  ),
                ]),
              ),
            ]),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.sessionsLoadFailed &&
                      widget.sessions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _notice(
                        'Sebagian hari gagal dimuat, daftar jadwal mungkin belum lengkap.'),
                  ],
                  _stepTitle(1, 'Pilih Jadwal yang Dititipkan'),
                  if (widget.sessions.isEmpty)
                    _notice(widget.sessionsLoadFailed
                        ? 'Jadwal mengajar gagal dimuat dari server. Tutup lalu coba lagi; bila tetap gagal, hubungi admin.'
                        : 'Jadwal mengajar 7 hari ke depan belum ditemukan. Coba lagi nanti, atau hubungi admin bila jadwalmu belum terdaftar.')
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 176),
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (var i = 0; i < widget.sessions.length; i++)
                            _sessionCard(i),
                        ],
                      ),
                    ),
                  _stepTitle(2, 'Jenis Titipan KBM'),
                  Row(children: [
                    for (var i = 0; i < _types.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(child: _typeChip(_types[i])),
                    ],
                  ]),
                  if (isSubstitute) ...[
                    _stepTitle(3, 'Guru Pengganti Utama'),
                    _teacherPicker(
                      label: 'Pilih Guru Pengganti Utama',
                      value: _teacherId,
                      onChanged: (v) => setState(() => _teacherId = v),
                      nameCtrl: _substituteNameCtrl,
                    ),
                    const SizedBox(height: 6),
                    if (!_showCompanion)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            foregroundColor: context.premium.iconFg,
                            side:
                                const BorderSide(color: AppColors.emeraldLight),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13)),
                          ),
                          onPressed: () =>
                              setState(() => _showCompanion = true),
                          icon: const Icon(Icons.add_circle_rounded, size: 18),
                          label: const Text('Tambah Guru Pendamping (Opsional)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppSizes.chipFont, fontWeight: FontWeight.w800)),
                        ),
                      )
                    else
                      _teacherPicker(
                        label: 'Guru Pendamping (Opsional)',
                        value: _companionId,
                        onChanged: (v) => setState(() => _companionId = v),
                        nameCtrl: _companionNameCtrl,
                        requiredField: false,
                      ),
                  ],
                  _stepTitle(isSubstitute ? 4 : 3, 'Pesan & Instruksi KBM'),
                  TextFormField(
                    controller: _reasonCtrl,
                    maxLength: 300,
                    buildCounter: (_,
                            {required currentLength,
                            required isFocused,
                            maxLength}) =>
                        null,
                    decoration: premiumFieldDecoration(
                        label: 'Alasan titip',
                        icon: Icons.info_outline_rounded,
                        hint: 'Contoh: ada keperluan keluarga'),
                    validator: (v) =>
                        (v ?? '').trim().isEmpty ? 'Isi alasan titip' : null,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _taskCtrl,
                    maxLines: 3,
                    minLines: 2,
                    maxLength: 1000,
                    buildCounter: (_,
                            {required currentLength,
                            required isFocused,
                            maxLength}) =>
                        null,
                    decoration: premiumFieldDecoration(
                        label: _type == 'titip_materi'
                            ? 'Instruksi materi untuk santri'
                            : _type == 'titip_tugas'
                                ? 'Tugas untuk santri'
                                : 'Pesan / tugas untuk santri',
                        icon: Icons.assignment_rounded,
                        hint:
                            'Contoh: dampingi kelas, buka modul hal. 45, presensi santri'),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Isi pesan/instruksi KBM'
                        : null,
                  ),
                  _stepTitle(isSubstitute ? 5 : 4, 'Materi Ajar / Lampiran'),
                  _materialBox(),
                  const SizedBox(height: 8),
                  _attachmentBox(),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _linkCtrl,
                    keyboardType: TextInputType.url,
                    decoration: premiumFieldDecoration(
                        label: 'Tautan Google Drive / Cloud (Opsional)',
                        icon: Icons.link_rounded,
                        hint: 'Untuk berkas besar di atas 30 MB'),
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (t.isEmpty) return null;
                      final uri = Uri.tryParse(t);
                      if (uri == null ||
                          !(uri.scheme == 'http' || uri.scheme == 'https')) {
                        return 'Tautan harus diawali http:// atau https://';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: context.premium.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.premium.border),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Beri tahu santri setelah disetujui',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: AppSizes.chipFont,
                                      fontWeight: FontWeight.w900,
                                      color: context.premium.onSurface)),
                              SizedBox(height: 2),
                              Text(
                                  'Notifikasi otomatis dikirim ke HP santri di kelas',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: AppSizes.fontSmall,
                                      color: context.premium.muted)),
                            ]),
                      ),
                      Switch(
                        value: _notifyStudents,
                        activeColor: AppColors.emeraldMain,
                        onChanged: (v) => setState(() => _notifyStudents = v),
                      ),
                    ]),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(
                            alpha: context.isDark ? 0.20 : 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: const Color(0xFFDC2626)
                                .withValues(alpha: 0.45)),
                      ),
                      child: Text(_error!,
                          style: TextStyle(
                              fontSize: AppSizes.fontCaption,
                              height: 1.4,
                              color: context.isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFFB91C1C))),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(12, 8, 12, 12 + bottom),
            decoration: BoxDecoration(
              color: context.premium.surface,
              border:
                  Border(top: BorderSide(color: context.premium.border)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: PremiumPrimaryButton(
                label: 'Kirim Permintaan Titip KBM',
                icon: Icons.send_rounded,
                loading: _sending,
                onPressed: _sending || widget.sessions.isEmpty ? null : _submit,
              ),
            ),
          ),
        ]),
      ),
      ),
    );
  }

  Widget _notice(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.premium.softGold,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.goldLight),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: AppSizes.fontCaption,
                height: 1.4,
                color: context.premium.onSurface)),
      );

  Widget _typeChip((String, String, IconData) t) {
    final selected = _type == t.$1;
    return Material(
      color: selected ? AppColors.emeraldDeep : context.premium.surface,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => setState(() => _type = t.$1),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
                color: selected ? AppColors.goldLight : context.premium.border),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(t.$3,
                size: 19,
                color: selected ? AppColors.goldLight : context.premium.iconFg),
            const SizedBox(height: 3),
            Text(t.$2,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    fontWeight: FontWeight.w900,
                    color: selected ? Colors.white : context.premium.onSurface)),
          ]),
        ),
      ),
    );
  }

  Widget _materialBox() {
    if (_materialId == null) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: context.premium.softGreen,
            foregroundColor: context.premium.iconFg,
            side: const BorderSide(color: AppColors.emeraldLight),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          ),
          onPressed: _pickMaterial,
          icon: const Icon(Icons.menu_book_rounded, size: 19),
          label: const Text('Pilih dari Materi Ajar saya',
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: AppSizes.chipFont, fontWeight: FontWeight.w800)),
        ),
      );
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: context.premium.softGreen,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.emeraldLight),
      ),
      child: Row(children: [
        Icon(Icons.menu_book_rounded,
            size: 20, color: context.premium.iconFg),
        const SizedBox(width: 9),
        Expanded(
          child: Text(_materialTitle ?? 'Materi Ajar terpilih',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: AppSizes.chipFont,
                  fontWeight: FontWeight.w900,
                  color: context.premium.onSurface)),
        ),
        IconButton(
          tooltip: 'Ganti materi',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: _pickMaterial,
          icon: Icon(Icons.swap_horiz_rounded,
              size: 20, color: context.premium.iconFg),
        ),
        IconButton(
          tooltip: 'Hapus materi',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => setState(() {
            _materialId = null;
            _materialTitle = null;
          }),
          icon: const Icon(Icons.delete_outline_rounded,
              size: 20, color: Color(0xFFB91C1C)),
        ),
      ]),
    );
  }

  Widget _attachmentBox() {
    final hasFile = _fileName != null && _fileBytes != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (!hasFile)
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: context.premium.surface,
              foregroundColor: context.premium.iconFg,
              side: const BorderSide(color: AppColors.emeraldLight),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13)),
            ),
            onPressed: _pickFile,
            icon: const Icon(Icons.attach_file_rounded, size: 19),
            label: const Text('Pilih Berkas Lampiran (PDF / Gambar / Doc)',
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: AppSizes.chipFont, fontWeight: FontWeight.w800)),
          ),
        )
      else
        Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: context.premium.softGreen,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.emeraldLight),
          ),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.premium.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(kbmFileIcon(_fileName!),
                  size: 20, color: context.premium.iconFg),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_fileName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.chipFont,
                            fontWeight: FontWeight.w900,
                            color: context.premium.onSurface)),
                    const SizedBox(height: 2),
                    Text(
                        '${_fileName!.split('.').last.toUpperCase()} • ${kbmFileSizeLabel(_fileBytes!.length)} • siap diunggah',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.fontSmall,
                            color: context.premium.muted)),
                  ]),
            ),
            IconButton(
              tooltip: 'Ganti berkas',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _pickFile,
              icon: Icon(Icons.swap_horiz_rounded,
                  size: 20, color: context.premium.iconFg),
            ),
            IconButton(
              tooltip: 'Hapus berkas',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => setState(() {
                _fileName = null;
                _fileBytes = null;
                _fileError = null;
              }),
              icon: const Icon(Icons.delete_outline_rounded,
                  size: 20, color: Color(0xFFB91C1C)),
            ),
          ]),
        ),
      const SizedBox(height: 5),
      Text(
        _fileError ??
            'PDF, gambar, Word, Excel, PowerPoint, teks, zip • maks 30 MB',
        style: TextStyle(
            fontSize: AppSizes.fontSmall,
            height: 1.35,
            color: _fileError != null
                ? const Color(0xFFB91C1C)
                : context.premium.muted,
            fontWeight: _fileError != null ? FontWeight.w800 : FontWeight.w500),
      ),
    ]);
  }
}
