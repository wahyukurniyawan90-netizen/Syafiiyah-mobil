import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/app_sizes.dart';
import '../core/parent_contact_policy.dart';
import '../core/phone_number.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Lengkapi Data Orang Tua — wali kelas mengisi nomor WhatsApp +
/// biodata orang tua/wali murid KELASNYA SENDIRI (perintah Sandi
/// 2026-12-19) agar bisa menghubungi via WA.
///
/// Berfungsi nyata: daftar dari /homeroom/parent-contacts (bila
/// server sudah menyediakan) atau /homeroom/students, simpan lewat
/// PUT /homeroom/students/{id}/parent-contact, tandai terakhir
/// dihubungi, setujui/tolak usulan ubah data dari orang tua.
/// Selama endpoint simpan belum ada di server, aplikasi jujur
/// "menunggu server" — tidak pura-pura tersimpan
/// (API_REQUEST.md butir 1). Nomor hanya untuk wali kelasnya;
/// tidak ditampilkan ke siswa/orang tua lain.

String _s(Map<String, dynamic> m, List<String> keys, [String fb = '']) {
  for (final k in keys) {
    final v = (m[k] ?? '').toString().trim();
    if (v.isNotEmpty && v != 'null') return v;
  }
  return fb;
}

/// Nomor yang bisa dihubungi: utama, cadangan, lalu wali —
/// semuanya dihitung "kontak ada" (selaras dashboard wali).
String _waOf(Map<String, dynamic> s) => _s(s, [
      'parent_phone',
      'parent_phone_alt',
      'guardian_phone',
      'guardian_phone_alt',
      'father_phone',
      'mother_phone',
      'phone_parent',
    ]);

String _classOf(Map<String, dynamic> s) {
  final direct = _s(s, ['class_name', 'nama_kelas', 'kelas']);
  if (direct.isNotEmpty) return direct;
  final nested = s['class'] ?? s['school_class'];
  if (nested is Map) {
    return _s(Map<String, dynamic>.from(nested), ['name', 'nama']);
  }
  return '';
}

/// "Terakhir diubah oleh X • 19 Des 2026" dari updated_by/at.
String _updatedText(Map<String, dynamic> s) {
  var by = _s(s, ['updated_by_name', 'last_updated_by']);
  if (by.isEmpty && s['updated_by'] is Map) {
    by = _s(Map<String, dynamic>.from(s['updated_by'] as Map),
        ['name', 'nama', 'username']);
  }
  if (by.isEmpty) by = _s(s, ['updated_by']);
  final at = _s(s, ['updated_at', 'last_updated_at']);
  final date = at.isEmpty ? '' : at.split('T').first.split(' ').first;
  if (by.isEmpty && date.isEmpty) return '';
  return [
    if (by.isNotEmpty) 'Diubah oleh $by',
    if (date.isNotEmpty) date,
  ].join(' • ');
}

String _parentName(Map<String, dynamic> s) =>
    _s(s, ['parent_name', 'father_name', 'mother_name', 'guardian_name']);

bool _hasWa(Map<String, dynamic> s) => PhoneNumber.isValid(_waOf(s));

/// Lengkap = WA utama valid + nama orang tua/wali + alamat.
bool _isComplete(Map<String, dynamic> s) =>
    _hasWa(s) &&
    _parentName(s).isNotEmpty &&
    _s(s, ['parent_address', 'address']).isNotEmpty;

Map<String, String> _templates(Map<String, dynamic> s, String className) {
  final name = _s(s, ['student_name', 'name'], 'Siswa');
  final parent = _parentName(s);
  final greet = parent.isEmpty
      ? 'Assalamu’alaikum warahmatullahi wabarakatuh Bapak/Ibu,'
      : 'Assalamu’alaikum warahmatullahi wabarakatuh Bapak/Ibu $parent,';
  final me = className.isEmpty
      ? 'saya wali kelas ananda $name'
      : 'saya wali kelas $className, wali kelas ananda $name';
  final pct = _s(s, ['attendance_percent']);
  final grade = _s(s, ['average_final_grade', 'average_grade']);
  return {
    'Kehadiran':
        '$greet $me. Kehadiran ananda $name semester ini ${pct.isEmpty ? 'perlu kami pantau bersama' : '$pct%'}. Mohon bantuan Bapak/Ibu agar ananda rajin masuk dan tepat waktu. Terima kasih.',
    'Nilai':
        '$greet $me. Rata-rata nilai ananda $name saat ini ${grade.isEmpty ? 'sedang kami rekap' : grade}. Mohon dukungan Bapak/Ibu di rumah agar ananda terus semangat belajar. Terima kasih.',
    'Undangan':
        '$greet $me. Kami mengundang Bapak/Ibu untuk hadir ke sekolah terkait perkembangan ananda $name. Waktu pastinya akan kami kabari menyusul. Terima kasih atas perhatiannya.',
    'Umum':
        '$greet $me. Ada hal yang ingin saya sampaikan terkait ananda $name di sekolah. Terima kasih.',
  };
}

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

/// Tombol aksi lembut hijau-emas (bukan putih polos), sentuh >=48dp.
ButtonStyle _aksiLembut(BuildContext context, {bool gold = false}) {
  final pal = context.premium;
  return OutlinedButton.styleFrom(
    minimumSize: const Size(0, 48),
    backgroundColor: gold ? pal.softGold : pal.softGreen,
    foregroundColor: pal.dark ? AppColors.goldLight : AppColors.emeraldDeep,
    side: BorderSide(
        color: (gold ? AppColors.goldMain : AppColors.emeraldMain)
            .withValues(alpha: 0.55)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
  );
}

ButtonStyle _aksiUtama() => FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      backgroundColor: AppColors.emeraldDeep,
      foregroundColor: Colors.white,
      side: const BorderSide(color: AppColors.goldMain),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
    );

class HomeroomParentContactsScreen extends StatefulWidget {
  final bool previewSample;

  /// Admin mengisi/edit semua kelas; wali kelas hanya kelasnya.
  /// Siswa/orang tua tidak pernah sampai layar ini (penjaga di
  /// build + ParentContactPolicy + server wajib 403).
  final bool adminMode;
  const HomeroomParentContactsScreen(
      {super.key, this.previewSample = false, this.adminMode = false});

  @override
  State<HomeroomParentContactsScreen> createState() =>
      _HomeroomParentContactsState();
}

class _HomeroomParentContactsState extends State<HomeroomParentContactsScreen> {
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _proposals = [];
  List<Map<String, dynamic>> _announcements = [];
  String? _announcementsError;
  bool _announcementsExpanded = false;
  String _className = '';
  bool _loading = true;
  bool _waitingSave = false;
  bool _proposalsWaiting = false;
  String? _proposalsError;
  String _classFilter = '';
  final Set<String> _decidingProposals = {};
  String? _error;
  String _filter = 'semua'; // semua | belum_wa | lengkap
  final _search = TextEditingController();

  static final _sample = <Map<String, dynamic>>[
    {
      'student_id': 1,
      'student_name': 'Contoh Siswa Satu',
      'nis': '1001',
      'attendance_percent': 96.2,
      'average_final_grade': 88,
      'father_name': 'Contoh Ayah Satu',
      'mother_name': 'Contoh Ibu Satu',
      'parent_phone': '081234567890',
      'parent_address': 'Desa Contoh, Rubaru, Sumenep',
      'father_job': 'Petani',
      'last_contacted_at': '2026-12-15T08:00:00',
    },
    {
      'student_id': 2,
      'student_name': 'Contoh Siswa Dua',
      'nis': '1002',
      'attendance_percent': 82.5,
      'average_final_grade': 76,
      'mother_name': 'Contoh Ibu Dua',
    },
    {
      'student_id': 3,
      'student_name': 'Contoh Siswa Tiga',
      'nis': '1003',
      'attendance_percent': 91.0,
      'guardian_name': 'Contoh Wali Tiga',
      'guardian_relation': 'Paman',
      'guardian_phone': '+62 813-9876-5432',
    },
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.previewSample) {
      setState(() {
        _students = _sample.map((e) => Map<String, dynamic>.from(e)).toList();
        _className = 'TKJ XI (Contoh)';
        _proposals = [
          {
            'id': 91,
            'student_name': 'Contoh Siswa Dua',
            'parent_name': 'Contoh Ibu Dua',
            'parent_phone': '085712345678',
            'status': 'pending',
          }
        ];
        _announcements = [
          {
            'title': 'Contoh pengumuman kelas',
            'body': 'Orang tua diharap memeriksa jadwal kelas anak.',
            'audience': 'kelas',
            'created_at': '2026-12-24T07:00:00',
          }
        ];
        _loading = false;
      });
      return;
    }
    if (!ParentContactPolicy.canEditDirect(ApiClient.instance.currentUser)) {
      setState(() {
        _loading = false;
        _error = 'Menu ini hanya untuk wali kelas dan admin. '
            'Siswa tidak boleh mengubah/menghapus data orang tua; '
            'orang tua hanya bisa mengusulkan perubahan.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    bool isWaitingCode(int code) => code == 404 || code == 405 || code == 200;
    Future<void> loadProposals() async {
      try {
        final rows =
            await ApiClient.instance.getHomeroomParentContactProposals();
        _proposals = rows
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .where(
                (p) => _s(p, ['status'], 'pending').toLowerCase() == 'pending')
            .toList();
        _proposalsWaiting = false;
        _proposalsError = null;
      } on ApiException catch (e) {
        _proposals = [];
        // Banner "menunggu server" HANYA 404/405/portal(200);
        // kegagalan lain ditampilkan apa adanya.
        _proposalsWaiting = isWaitingCode(e.statusCode);
        _proposalsError = _proposalsWaiting ? null : e.message;
      } catch (e) {
        _proposals = [];
        _proposalsWaiting = false;
        _proposalsError = '$e';
      }
    }

    // Pengumuman kelas dari API pengumuman yang sudah ada.
    // API edit/hapus pengumuman kelas belum ada di ApiClient,
    // jadi daftarnya hanya untuk dilihat (keterangan jujur di UI).
    Future<void> loadAnnouncements() async {
      try {
        final rows = await ApiClient.instance.getAnnouncements();
        _announcements = rows
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _announcementsError = null;
      } catch (e) {
        _announcements = [];
        _announcementsError = '$e';
      }
    }

    // Usulan perubahan dimuat BERSAMA daftar siswa, bukan sesudahnya
    // (audit kecepatan 2026-12-20).
    final proposalsFuture = loadProposals();
    final announcementsFuture = loadAnnouncements();
    try {
      if (widget.adminMode) {
        _className = 'Semua Kelas (Admin)';
        final rows = await ApiClient.instance.getAdminList('/admin/students');
        _students = rows
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        // Admin TIDAK hardcoded "menunggu server": simpan dicoba
        // sungguhan, gagalnya jujur saat menyimpan.
        _waitingSave = false;
        await proposalsFuture;
        await announcementsFuture;
        return;
      }
      // Nama kelas bersama daftar kontak di bawah.
      final classFuture = ApiClient.instance
          .getHomeroomClass()
          .then((cls) => _className = _s(cls, ['class_name', 'name']))
          .catchError((_) {
        // Nama kelas gagal tidak membatalkan daftar siswa.
        return '';
      });
      try {
        final rows = await ApiClient.instance.getHomeroomParentContacts();
        _students = rows
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _waitingSave = false;
      } catch (e) {
        // Fallback daftar siswa untuk SEMUA kegagalan kecuali 401
        // (sesi habis harus login lagi, bukan ditutupi fallback).
        if (e is ApiException && e.statusCode == 401) rethrow;
        final rows = await ApiClient.instance.getHomeroomStudents();
        _students = rows
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _waitingSave = e is ApiException && isWaitingCode(e.statusCode);
        if (!_waitingSave) {
          _error =
              'Daftar kontak gagal dimuat (${e is ApiException ? e.message : e}). '
              'Menampilkan daftar siswa kelas Anda; data kontak mungkin belum lengkap.';
        }
      }
      await classFuture;
      await proposalsFuture;
      await announcementsFuture;
    } catch (e) {
      _error = '$e';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _open(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _snack('Tidak bisa membuka aplikasi tujuan');
    }
  }

  List<String> get _classes =>
      _students.map(_classOf).where((c) => c.isNotEmpty).toSet().toList()
        ..sort();

  int get _waCount => _students.where(_hasWa).length;
  int get _completeCount => _students.where(_isComplete).length;

  List<Map<String, dynamic>> get _shown {
    final q = _search.text.trim().toLowerCase();
    return _students.where((s) {
      if (_classFilter.isNotEmpty && _classOf(s) != _classFilter) {
        return false;
      }
      if (_filter == 'belum_wa' && _hasWa(s)) return false;
      if (_filter == 'lengkap' && !_isComplete(s)) return false;
      if (q.isEmpty) return true;
      return _s(s, ['student_name', 'name']).toLowerCase().contains(q) ||
          _s(s, ['nis']).contains(q) ||
          _parentName(s).toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => _s(a, ['student_name', 'name'])
          .compareTo(_s(b, ['student_name', 'name'])));
  }

  Future<void> _editForm(Map<String, dynamic> s) async {
    final updated = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => ParentContactFormScreen(
          student: s,
          className: _className,
          previewSample: widget.previewSample,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      final i = _students.indexWhere((x) =>
          '${x['student_id'] ?? x['id']}' == '${s['student_id'] ?? s['id']}');
      if (i >= 0) _students[i] = {..._students[i], ...updated};
      _waitingSave = false;
    });
    _snack(widget.previewSample
        ? 'Pratinjau: data contoh diperbarui di layar ini'
        : 'Data orang tua tersimpan');
  }

  Future<void> _markContacted(Map<String, dynamic> s) async {
    final noteCtl =
        TextEditingController(text: _s(s, ['contact_note', 'follow_up_note']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: Icons.mark_chat_read_rounded,
        title: 'Tandai Terakhir Dihubungi',
        subtitle: 'Orang tua ${_s(s, [
              'student_name',
              'name'
            ], 'siswa')} dicatat sudah dihubungi hari ini.',
        primaryLabel: 'Simpan Catatan',
        primaryIcon: Icons.check_rounded,
        onPrimary: () => Navigator.of(ctx).pop(true),
        child: TextField(
          controller: noteCtl,
          maxLines: 3,
          decoration: premiumFieldDecoration(
            label: 'Catatan tindak lanjut',
            hint: 'Mis. sudah WA, orang tua berjanji mengantar besok',
            icon: Icons.note_alt_rounded,
          ),
        ),
      ),
    );
    if (ok != true) {
      noteCtl.dispose();
      return;
    }
    if (widget.previewSample) {
      setState(() {
        s['last_contacted_at'] = DateTime.now().toIso8601String();
        s['contact_note'] = noteCtl.text.trim();
      });
      _snack('Pratinjau: tercatat di layar ini');
      noteCtl.dispose();
      return;
    }
    try {
      final r = await ApiClient.instance.markHomeroomParentContacted(
          s['student_id'] ?? s['id'],
          note: noteCtl.text);
      setState(() {
        s['last_contacted_at'] =
            r['last_contacted_at'] ?? DateTime.now().toIso8601String();
        s['contact_note'] = noteCtl.text.trim();
      });
      _snack('Tercatat: terakhir dihubungi hari ini');
    } on ApiException catch (e) {
      _snack(e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 200
          ? 'Menunggu server: catatan terakhir dihubungi belum bisa disimpan (butir 1 MD)'
          : 'Gagal menyimpan catatan: ${e.message}');
    } catch (e) {
      // Error jaringan/lainnya juga wajib ada pesan, jangan diam.
      _snack('Gagal menyimpan catatan: $e');
    } finally {
      noteCtl.dispose();
    }
  }

  Future<void> _decideProposal(Map<String, dynamic> p, String decision) async {
    final key = '${p['id'] ?? p.hashCode}';
    if (_decidingProposals.contains(key)) return; // kunci ketuk ganda
    final approve = decision == 'approved';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: approve ? Icons.check_circle_rounded : Icons.cancel_rounded,
        title: approve ? 'Setujui Usulan?' : 'Tolak Usulan?',
        subtitle: 'Usulan data orang tua ${_s(p, [
              'student_name'
            ], 'siswa')} akan ${approve ? 'diterapkan menggantikan data lama' : 'ditolak, data lama tetap dipakai'}. Periksa perbandingan lama vs baru di kartu usulan dulu.',
        primaryLabel: approve ? 'Ya, Setujui' : 'Ya, Tolak',
        primaryIcon: approve ? Icons.check_rounded : Icons.close_rounded,
        onPrimary: () => Navigator.of(ctx).pop(true),
        child: const SizedBox.shrink(),
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _decidingProposals.add(key));
    try {
      if (widget.previewSample) {
        setState(() => _proposals.remove(p));
        _snack(approve
            ? 'Pratinjau: usulan disetujui'
            : 'Pratinjau: usulan ditolak');
        return;
      }
      await ApiClient.instance
          .decideHomeroomParentContactProposal(p['id'], decision);
      if (!mounted) return;
      setState(() => _proposals.remove(p));
      _snack(approve
          ? 'Usulan disetujui, data orang tua diperbarui'
          : 'Usulan ditolak');
      _load();
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _decidingProposals.remove(key));
    }
  }

  void _detailSheet(Map<String, dynamic> s) {
    final templates = _templates(s, _className);
    var selected = 'Kehadiran';
    final phone = _waOf(s);
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                flex: 2,
                child: Text(label,
                    style:
                        TextStyle(fontSize: 11, color: context.premium.muted))),
            Expanded(
                flex: 3,
                child: Text(value.isEmpty ? 'belum terisi' : value,
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: context.premium.onSurface))),
          ]),
        );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              16, 14, 16, 18 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumSheetHeader(
                    icon: Icons.family_restroom_rounded,
                    title:
                        'Orang Tua ${_s(s, ['student_name', 'name'], 'Siswa')}',
                    subtitle: _className.isEmpty
                        ? 'Data kontak kelas wali Anda'
                        : 'Kelas $_className • hanya wali kelas yang melihat nomor ini',
                  ),
                  const SizedBox(height: 12),
                  row('Ayah', _s(s, ['father_name'])),
                  row('Ibu', _s(s, ['mother_name'])),
                  if (_s(s, ['guardian_name']).isNotEmpty)
                    row(
                        'Wali',
                        '${_s(s, ['guardian_name'])}${_s(s, [
                              'guardian_relation'
                            ]).isEmpty ? '' : ' (${_s(s, [
                                'guardian_relation'
                              ])})'}'),
                  row('WA utama',
                      phone.isEmpty ? '' : PhoneNumber.format(phone)),
                  if (_s(s, ['parent_phone_alt']).isNotEmpty)
                    row('WA cadangan',
                        PhoneNumber.format(_s(s, ['parent_phone_alt']))),
                  row('Alamat', _s(s, ['parent_address', 'address'])),
                  if (_s(s, ['father_job']).isNotEmpty)
                    row('Pekerjaan ayah', _s(s, ['father_job'])),
                  if (_s(s, ['mother_job']).isNotEmpty)
                    row('Pekerjaan ibu', _s(s, ['mother_job'])),
                  if (_s(s, ['guardian_job']).isNotEmpty)
                    row('Pekerjaan wali', _s(s, ['guardian_job'])),
                  if (_updatedText(s).isNotEmpty)
                    row('Terakhir diubah', _updatedText(s)),
                  if (_s(s, ['last_contacted_at']).isNotEmpty)
                    row('Terakhir dihubungi',
                        _s(s, ['last_contacted_at']).split('T').first),
                  if (_s(s, ['contact_note', 'follow_up_note']).isNotEmpty)
                    row('Catatan tindak lanjut',
                        _s(s, ['contact_note', 'follow_up_note'])),
                  const SizedBox(height: 8),
                  Wrap(spacing: 7, runSpacing: 7, children: [
                    for (final t in templates.keys)
                      _chipSentuh(
                        label: t,
                        selected: selected == t,
                        onTap: () => setSheet(() => selected = t),
                      ),
                  ]),
                  const SizedBox(height: 9),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: context.premium.softGreen,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: AppColors.goldMain.withValues(alpha: 0.45)),
                    ),
                    child: Text(templates[selected]!,
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: context.premium.onSurface)),
                  ),
                  if (!_hasWa(s)) ...[
                    const SizedBox(height: 8),
                    Text(
                        'Nomor WA belum terisi. Isi dulu lewat tombol Isi/Edit Data, atau salin pesannya.',
                        style: TextStyle(
                            fontSize: 11, color: context.premium.muted)),
                  ],
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(
                      style: _aksiUtama(),
                      onPressed: _hasWa(s)
                          ? () => _open(Uri.parse(PhoneNumber.waLink(phone,
                              message: templates[selected])!))
                          : null,
                      icon: const Icon(Icons.chat_rounded, size: 16),
                      label: const Text('Chat WA'),
                    ),
                    OutlinedButton.icon(
                      style: _aksiLembut(context),
                      onPressed: _hasWa(s)
                          ? () => _open(
                              Uri.parse('tel:+${PhoneNumber.normalize(phone)}'))
                          : null,
                      icon: const Icon(Icons.call_rounded, size: 16),
                      label: const Text('Telepon'),
                    ),
                    OutlinedButton.icon(
                      style: _aksiLembut(context),
                      onPressed: () async {
                        await Clipboard.setData(
                            ClipboardData(text: templates[selected]!));
                        _snack('Pesan disalin');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Salin Pesan'),
                    ),
                    if (phone.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                              ClipboardData(text: PhoneNumber.format(phone)));
                          _snack('Nomor disalin');
                        },
                        icon: const Icon(Icons.contact_phone_rounded, size: 16),
                        label: const Text('Salin Nomor'),
                      ),
                    OutlinedButton.icon(
                      style: _aksiLembut(context),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _markContacted(s);
                      },
                      icon: const Icon(Icons.mark_chat_read_rounded, size: 16),
                      label: const Text('Tandai Dihubungi'),
                    ),
                    OutlinedButton.icon(
                      style: _aksiLembut(context),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _editForm(s);
                      },
                      icon: const Icon(Icons.edit_note_rounded, size: 16),
                      label: const Text('Isi/Edit Data'),
                    ),
                  ]),
                ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _students.length;
    return Scaffold(
      appBar: premiumAppBar(title: 'Lengkapi Data Orang Tua'),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.emeraldMain))
            : _error != null && _students.isEmpty
                ? ListView(padding: const EdgeInsets.all(16), children: [
                    const SizedBox(height: 36),
                    PremiumEmptyState(
                      icon: Icons.cloud_off_rounded,
                      title: 'Data belum bisa dimuat',
                      message: _error,
                      actionLabel: 'Muat Ulang',
                      actionIcon: Icons.refresh_rounded,
                      onAction: _load,
                    ),
                  ])
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: AppResponsive.pagePadding(context)
                          .copyWith(bottom: 32),
                      children: [
                        if (widget.previewSample) ...[
                          _banner(
                              Icons.visibility_rounded,
                              'PRATINJAU DATA CONTOH — bukan data orang tua asli.',
                              const Color(0xFFFFF7ED),
                              const Color(0xFF9A3412)),
                          const SizedBox(height: 9),
                        ],
                        if (_error != null && _students.isNotEmpty) ...[
                          _banner(Icons.cloud_off_rounded, _error!,
                              const Color(0xFFFFF7ED), const Color(0xFF9A3412)),
                          const SizedBox(height: 9),
                        ],
                        _progressCard(total),
                        const SizedBox(height: AppSizes.sectionGap),
                        _announcementsCard(),
                        if (_waitingSave) ...[
                          const SizedBox(height: 9),
                          _banner(
                              Icons.hourglass_top_rounded,
                              'Daftar siswa kelas Anda sudah tampil. Penyimpanan data orang tua menunggu server (butir 1 MD) — isian belum bisa disimpan permanen, tombol WA/telepon/salin tetap jalan untuk nomor yang sudah ada.',
                              AppColors.goldSoft,
                              AppColors.goldDark),
                        ],
                        if (_proposals.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const PremiumSectionTitle(
                              icon: Icons.mark_email_unread_rounded,
                              title: 'Usulan Ubah Data dari Orang Tua',
                              subtitle: 'Setujui atau tolak usulan orang tua'),
                          const SizedBox(height: 7),
                          for (final p in _proposals) _proposalCard(p),
                        ] else if (_proposalsError != null &&
                            !widget.previewSample) ...[
                          const SizedBox(height: 9),
                          _banner(
                              Icons.cloud_off_rounded,
                              'Usulan orang tua gagal dimuat: $_proposalsError',
                              const Color(0xFFFFF7ED),
                              const Color(0xFF9A3412)),
                        ] else if (_proposalsWaiting &&
                            !widget.previewSample) ...[
                          const SizedBox(height: 9),
                          _banner(
                              Icons.hourglass_top_rounded,
                              'Usulan ubah data dari orang tua menunggu server (butir 1 MD).',
                              AppColors.goldSoft,
                              AppColors.goldDark),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          decoration: premiumFieldDecoration(
                            label: 'Cari siswa / NIS / orang tua',
                            icon: Icons.search_rounded,
                          ),
                        ),
                        if (widget.adminMode && _classes.length > 1) ...[
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _classFilter,
                            isExpanded: true,
                            decoration: premiumFieldDecoration(
                              label: 'Saring kelas',
                              icon: Icons.groups_rounded,
                            ),
                            items: [
                              const DropdownMenuItem(
                                  value: '', child: Text('Semua kelas')),
                              for (final c in _classes)
                                DropdownMenuItem(value: c, child: Text(c)),
                            ],
                            onChanged: (v) =>
                                setState(() => _classFilter = v ?? ''),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Wrap(spacing: 7, runSpacing: 4, children: [
                          _chipSentuh(
                            label: 'Semua ($total)',
                            selected: _filter == 'semua',
                            onTap: () => setState(() => _filter = 'semua'),
                          ),
                          _chipSentuh(
                            label: 'Belum Ada WA (${total - _waCount})',
                            icon: Icons.chat_bubble_outline_rounded,
                            selected: _filter == 'belum_wa',
                            onTap: () => setState(() => _filter = 'belum_wa'),
                          ),
                          _chipSentuh(
                            label: 'Sudah Lengkap ($_completeCount)',
                            icon: Icons.verified_rounded,
                            selected: _filter == 'lengkap',
                            onTap: () => setState(() => _filter = 'lengkap'),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        if (_shown.isEmpty)
                          const PremiumEmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'Tidak ada siswa cocok',
                            message:
                                'Tidak ada siswa yang cocok dengan pencarian/saringan.',
                          )
                        else
                          for (final s in _shown) ...[
                            _studentCard(s),
                            const SizedBox(height: 8),
                          ],
                      ],
                    ),
                  ),
      )),
    );
  }

  Widget _banner(IconData icon, String text, Color bg, Color fg) {
    final pal = context.premium;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: pal.dark ? 0.20 : 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: fg.withValues(alpha: 0.40)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PremiumSoftIcon(icon: icon, size: 34, color: fg),
        const SizedBox(width: 9),
        Expanded(
            child: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(text,
              style:
                  TextStyle(fontSize: 11.5, height: 1.4, color: pal.onSurface)),
        )),
      ]),
    );
  }

  Widget _progressCard(int total) {
    final pct = total == 0 ? 0.0 : _completeCount / total;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [AppColors.emeraldDark, AppColors.emeraldMain]),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.goldLight),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.family_restroom_rounded,
              color: AppColors.goldLight, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
                _className.isEmpty
                    ? 'Kelengkapan Data Orang Tua'
                    : 'Kelengkapan Data Orang Tua — $_className',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900)),
          ),
        ]),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 10,
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            valueColor: const AlwaysStoppedAnimation(AppColors.goldMain),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          _progressStat('WA terisi', '$_waCount/$total'),
          const SizedBox(width: 7),
          _progressStat('Lengkap', '$_completeCount/$total'),
          const SizedBox(width: 7),
          _progressStat('Belum WA', '${total - _waCount}'),
        ]),
        const SizedBox(height: 4),
        const Text(
            'Lengkap = nomor WA + nama orang tua/wali + alamat. Nomor hanya terlihat wali kelasnya.',
            style: TextStyle(color: Colors.white70, fontSize: 10.5)),
      ]),
    );
  }

  Widget _progressStat(String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: AppColors.goldLight.withValues(alpha: 0.4)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900)),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(color: AppColors.goldLight, fontSize: 9.5)),
          ]),
        ),
      );

  /// Pengumuman yang relevan kelas wali dari daftar pengumuman
  /// server: sasaran kelas/semua/siswa/orang tua, atau nama kelas
  /// cocok. Sasaran guru saja tidak ditampilkan di sini.
  List<Map<String, dynamic>> get _classAnnouncements {
    final cls = _className.toLowerCase();
    final rows = _announcements.where((a) {
      final audience = _s(a, ['audience', 'target', 'sasaran']).toLowerCase();
      final annClass = _s(a, ['class_name', 'nama_kelas', 'kelas']);
      if (annClass.isNotEmpty) {
        return cls.isEmpty || annClass.toLowerCase() == cls;
      }
      return audience.isEmpty ||
          audience.contains('kelas') ||
          audience == 'semua' ||
          audience == 'siswa' ||
          audience == 'orang_tua';
    }).toList();
    rows.sort((a, b) => _s(b, ['created_at', 'published_at', 'date'])
        .compareTo(_s(a, ['created_at', 'published_at', 'date'])));
    return rows;
  }

  Widget _announcementsCard() {
    final rows = _classAnnouncements;
    final shown = _announcementsExpanded ? rows : rows.take(5).toList();
    return PremiumCard(
      padding: const EdgeInsets.all(AppSizes.cardPadding),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(
            child: PremiumSectionTitle(
                icon: Icons.campaign_rounded,
                title: 'Pengumuman Kelas',
                subtitle: 'Info terbaru untuk kelas Anda'),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.goldMain.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border:
                  Border.all(color: AppColors.goldMain.withValues(alpha: 0.5)),
            ),
            child: Text('${rows.length}',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: context.isDark
                        ? AppColors.goldLight
                        : AppColors.goldDark)),
          ),
        ]),
        const SizedBox(height: 5),
        if (_announcementsError != null)
          Text('Pengumuman gagal dimuat: $_announcementsError',
              style: TextStyle(
                  fontSize: 11,
                  color: context.isDark
                      ? AppColors.goldLight
                      : AppColors.goldDark))
        else if (rows.isEmpty)
          Text('Belum ada pengumuman kelas dari server.',
              style: TextStyle(fontSize: 11, color: context.premium.muted))
        else
          for (final a in shown)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: context.premium.surfaceAlt,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.premium.border),
              ),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const PremiumSoftIcon(
                    icon: Icons.campaign_rounded,
                    size: 32,
                    color: AppColors.goldDark),
                const SizedBox(width: 8),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(
                          stripHtmlInline(a['title'] ?? a['judul']).isEmpty
                              ? 'Pengumuman'
                              : stripHtmlInline(a['title'] ?? a['judul']),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      if (stripHtmlInline(a['body'] ?? a['isi']).isNotEmpty)
                        Text(stripHtmlInline(a['body'] ?? a['isi']),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11,
                                height: 1.35,
                                color: context.premium.muted)),
                      if (_s(a, ['created_at', 'published_at', 'date'])
                          .isNotEmpty)
                        Text(
                            _s(a, ['created_at', 'published_at', 'date'])
                                .split('T')
                                .first,
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: context.isDark
                                    ? AppColors.goldLight
                                    : AppColors.goldDark)),
                    ])),
              ]),
            ),
        if (rows.length > 5)
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () => setState(
                () => _announcementsExpanded = !_announcementsExpanded),
            child: Text(_announcementsExpanded
                ? 'Tutup'
                : 'Lihat semua pengumuman (${rows.length})'),
          ),
        const SizedBox(height: 2),
        Text(
            'Edit/hapus pengumuman kelas belum tersedia dari server, daftar ini hanya untuk dilihat. Buat pengumuman baru lewat menu Pengumuman Kelas Saya.',
            style: TextStyle(
                fontSize: 10.5, height: 1.35, color: context.premium.muted)),
      ]),
    );
  }

  Widget _proposalCard(Map<String, dynamic> p) {
    // Semua field usulan: lama vs baru. Bentuk server bisa flat,
    // {proposed/new_data/changes:{...}}, lama dari {current/old_data}
    // atau data siswa yang sedang tampil.
    Map<String, dynamic> mapOf(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : const {};
    final proposed = {
      ...p,
      ...mapOf(p['proposed']),
      ...mapOf(p['new_data']),
      ...mapOf(p['changes']),
      ...mapOf(p['data']),
    };
    var current = {
      ...mapOf(p['current']),
      ...mapOf(p['old_data']),
      ...mapOf(p['previous']),
    };
    if (current.isEmpty) {
      final sid = '${p['student_id'] ?? ''}';
      final match = _students.where((x) =>
          (sid.isNotEmpty && '${x['student_id'] ?? x['id']}' == sid) ||
          _s(x, ['student_name', 'name']) == _s(p, ['student_name']));
      if (match.isNotEmpty) current = match.first;
    }
    const labels = {
      'father_name': 'Nama ayah',
      'mother_name': 'Nama ibu',
      'guardian_name': 'Nama wali',
      'guardian_relation': 'Hubungan wali',
      'parent_name': 'Nama orang tua',
      'parent_phone': 'WA utama',
      'parent_phone_alt': 'WA cadangan',
      'guardian_phone': 'WA wali',
      'parent_address': 'Alamat',
      'father_job': 'Pekerjaan ayah',
      'mother_job': 'Pekerjaan ibu',
      'guardian_job': 'Pekerjaan wali',
      'contact_note': 'Catatan',
    };
    String fmtVal(String key, String v) =>
        key.contains('phone') && v.isNotEmpty ? PhoneNumber.format(v) : v;
    final rows = <Widget>[];
    for (final e in labels.entries) {
      final newVal = _s(proposed, [e.key]);
      if (newVal.isEmpty) continue;
      final oldVal = _s(current, [e.key]);
      rows.add(Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 5),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: context.premium.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.premium.border),
        ),
        child: Text(
          '${e.value}: ${oldVal.isEmpty ? '(belum terisi)' : fmtVal(e.key, oldVal)} → ${fmtVal(e.key, newVal)}',
          style: TextStyle(
              fontSize: 11, color: context.premium.muted, height: 1.35),
        ),
      ));
    }
    final deciding = _decidingProposals.contains('${p['id'] ?? p.hashCode}');
    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const PremiumSoftIcon(
              icon: Icons.mark_email_unread_rounded,
              size: 34,
              color: AppColors.goldDark),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  '${_s(p, ['student_name'], 'Siswa')} — ${_s(p, [
                        'parent_name',
                        'father_name',
                        'mother_name',
                        'guardian_name'
                      ], 'Orang tua')}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w900))),
        ]),
        if (rows.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('Isi usulan tidak terbaca dari server.',
                style: TextStyle(fontSize: 11, color: context.premium.muted)),
          )
        else
          ...rows,
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: _aksiLembut(context, gold: true),
              onPressed: deciding ? null : () => _decideProposal(p, 'rejected'),
              icon: const Icon(Icons.close_rounded, size: 16),
              label: const Text('Tolak',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              style: _aksiUtama(),
              onPressed: deciding ? null : () => _decideProposal(p, 'approved'),
              icon: deciding
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check_rounded, size: 16),
              label: Text(deciding ? 'Memproses…' : 'Setujui',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _studentCard(Map<String, dynamic> s) {
    final name = _s(s, ['student_name', 'name'], '-');
    final complete = _isComplete(s);
    final hasWa = _hasWa(s);
    final pal = context.premium;
    return PremiumCard(
      padding: const EdgeInsets.all(11),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => _detailSheet(s),
          borderRadius: BorderRadius.circular(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(children: [
              PersonAvatar(
                  name: name, photo: PersonAvatar.photoOf(s), size: 38),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w900)),
                      Text(
                          'NIS ${_s(s, ['nis'], '-')}'
                          '${_classOf(s).isEmpty ? '' : ' • ${_classOf(s)}'}'
                          ' • ${_parentName(s).isEmpty ? 'orang tua belum terisi' : _parentName(s)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 10.5, color: pal.muted)),
                      Text(
                          hasWa
                              ? 'WA ${PhoneNumber.format(_waOf(s))}'
                              : 'Belum ada nomor WA',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: hasWa
                                  ? (pal.dark
                                      ? AppColors.emeraldLight
                                      : AppColors.emeraldDeep)
                                  : const Color(0xFFDC2626))),
                      if (_updatedText(s).isNotEmpty)
                        Text(_updatedText(s),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10, color: pal.muted)),
                      if (_s(s, ['last_contacted_at']).isNotEmpty)
                        Text(
                            'Terakhir dihubungi ${_s(s, [
                                  'last_contacted_at'
                                ]).split('T').first}',
                            style: TextStyle(fontSize: 10, color: pal.muted)),
                    ]),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: complete ? pal.softGreen : pal.softGold,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: complete
                          ? AppColors.emeraldMain
                          : AppColors.goldMain),
                ),
                child: Text(complete ? 'Lengkap' : 'Belum',
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: 9.8,
                        fontWeight: FontWeight.w900,
                        color: complete
                            ? (pal.dark
                                ? AppColors.emeraldLight
                                : AppColors.emeraldDeep)
                            : (pal.dark
                                ? AppColors.goldLight
                                : AppColors.goldDark))),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: _aksiLembut(context),
              onPressed: hasWa ? () => _detailSheet(s) : null,
              icon: const Icon(Icons.chat_rounded, size: 16),
              label: const Text('Chat WA',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: OutlinedButton.icon(
              style: _aksiLembut(context, gold: true),
              onPressed: hasWa
                  ? () => _open(
                      Uri.parse('tel:+${PhoneNumber.normalize(_waOf(s))}'))
                  : null,
              icon: const Icon(Icons.call_rounded, size: 16),
              label: const Text('Telepon',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: FilledButton.icon(
              style: _aksiUtama(),
              onPressed: () => _editForm(s),
              icon: const Icon(Icons.edit_note_rounded, size: 16),
              label: Text(hasWa ? 'Edit Data' : 'Isi Data',
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// Form premium biodata + WA orang tua satu siswa. Dipakai wali
/// kelas (simpan langsung) dan orang tua (usul ubah, menunggu
/// persetujuan wali kelas) lewat [proposalMode].
class ParentContactFormScreen extends StatefulWidget {
  final Map<String, dynamic> student;
  final String className;
  final bool previewSample;
  final bool proposalMode;
  const ParentContactFormScreen({
    super.key,
    required this.student,
    this.className = '',
    this.previewSample = false,
    this.proposalMode = false,
  });

  @override
  State<ParentContactFormScreen> createState() => _ParentContactFormState();
}

class _ParentContactFormState extends State<ParentContactFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;
  String _relation = '';
  bool _saving = false;

  static const _relations = [
    '',
    'Ayah',
    'Ibu',
    'Paman',
    'Bibi',
    'Kakek',
    'Nenek',
    'Kakak',
    'Wali santri',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    String v(List<String> keys) => _s(s, keys);
    _c = {
      'father_name': TextEditingController(text: v(['father_name'])),
      'mother_name': TextEditingController(text: v(['mother_name'])),
      'guardian_name': TextEditingController(text: v(['guardian_name'])),
      'parent_phone': TextEditingController(
          text: PhoneNumber.format(v(['parent_phone', 'guardian_phone']))),
      'parent_phone_alt': TextEditingController(
          text: PhoneNumber.format(v(['parent_phone_alt']))),
      'parent_address':
          TextEditingController(text: v(['parent_address', 'address'])),
      'father_job': TextEditingController(text: v(['father_job'])),
      'mother_job': TextEditingController(text: v(['mother_job'])),
      'guardian_job': TextEditingController(text: v(['guardian_job'])),
      'contact_note':
          TextEditingController(text: v(['contact_note', 'follow_up_note'])),
    };
    final rel = v(['guardian_relation']);
    _relation = _relations.contains(rel) ? rel : (rel.isEmpty ? '' : 'Lainnya');
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, dynamic> _fields() => {
        'father_name': _c['father_name']!.text.trim(),
        'mother_name': _c['mother_name']!.text.trim(),
        'guardian_name': _c['guardian_name']!.text.trim(),
        'guardian_relation': _relation,
        'parent_name': _c['father_name']!.text.trim().isNotEmpty
            ? _c['father_name']!.text.trim()
            : _c['mother_name']!.text.trim().isNotEmpty
                ? _c['mother_name']!.text.trim()
                : _c['guardian_name']!.text.trim(),
        'parent_phone': PhoneNumber.normalize(_c['parent_phone']!.text),
        'parent_phone_alt': PhoneNumber.normalize(_c['parent_phone_alt']!.text),
        'parent_address': _c['parent_address']!.text.trim(),
        'father_job': _c['father_job']!.text.trim(),
        'mother_job': _c['mother_job']!.text.trim(),
        'guardian_job': _c['guardian_job']!.text.trim(),
        'contact_note': _c['contact_note']!.text.trim(),
      };

  void _formSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      _formSnack('Periksa isian yang ditandai, lalu simpan lagi.');
      return;
    }
    final fields = _fields();
    if (widget.previewSample) {
      _formSnack('Pratinjau: data contoh diperbarui di layar ini');
      Navigator.of(context).pop(fields);
      return;
    }
    setState(() => _saving = true);
    try {
      final id = widget.student['student_id'] ?? widget.student['id'];
      if (widget.proposalMode) {
        await ApiClient.instance.submitParentContactProposal(id, fields);
      } else {
        await ApiClient.instance.updateHomeroomParentContact(id, fields);
      }
      if (!mounted) return;
      _formSnack(widget.proposalMode
          ? 'Usulan terkirim, menunggu persetujuan wali kelas'
          : 'Data orang tua & catatan tersimpan');
      Navigator.of(context).pop(fields);
    } on ApiException catch (e) {
      if (!mounted) return;
      final waiting =
          e.statusCode == 404 || e.statusCode == 405 || e.statusCode == 200;
      await showDialog<void>(
        context: context,
        builder: (ctx) => PremiumDialog(
          icon: waiting
              ? Icons.hourglass_top_rounded
              : Icons.error_outline_rounded,
          title: waiting ? 'Menunggu Server' : 'Belum Tersimpan',
          subtitle: waiting
              ? 'Endpoint data orang tua belum ada di server (butir 1 MD). Isian Anda belum tersimpan permanen — jangan dianggap sudah masuk. Tombol WA/telepon/salin tetap bisa dipakai.'
              : e.message,
          primaryLabel: 'Mengerti',
          primaryIcon: Icons.check_rounded,
          onPrimary: () => Navigator.of(ctx).pop(),
          child: const SizedBox.shrink(),
        ),
      );
    } catch (e) {
      _formSnack('Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(String key, String label, IconData icon,
      {String? hint,
      TextInputType? keyboard,
      int maxLines = 1,
      String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: TextFormField(
        controller: _c[key],
        keyboardType: keyboard,
        maxLines: maxLines,
        textInputAction:
            maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
        decoration:
            premiumFieldDecoration(label: label, hint: hint, icon: icon),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _s(widget.student, ['student_name', 'name'], 'Siswa');
    final allowed = widget.previewSample ||
        (widget.proposalMode
            ? ParentContactPolicy.canPropose(ApiClient.instance.currentUser)
            : ParentContactPolicy.canEditDirect(
                ApiClient.instance.currentUser));
    if (!allowed) {
      return Scaffold(
        appBar: premiumAppBar(title: 'Data Orang Tua'),
        body: PremiumPageBackground(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: PremiumEmptyState(
                icon: Icons.lock_rounded,
                title: 'Tidak berhak',
                message: 'Siswa tidak boleh mengubah/menghapus data orang tua. '
                    'Orang tua hanya bisa mengusulkan perubahan; wali kelas/admin yang menyimpan.',
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: premiumAppBar(
          title: widget.proposalMode
              ? 'Usul Ubah Data Orang Tua'
              : 'Data Orang Tua — $name'),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: Form(
          key: _form,
          child: ListView(
            padding: AppResponsive.pagePadding(context).copyWith(bottom: 32),
            children: [
              PremiumFormHeader(
                icon: Icons.family_restroom_rounded,
                title: widget.proposalMode
                    ? 'Usulkan data kontak Anda'
                    : 'Biodata orang tua $name',
                subtitle: widget.proposalMode
                    ? 'Usulan berlaku setelah wali kelas menyetujui. Nomor hanya untuk wali kelas anak Anda.'
                    : 'Kelas ${widget.className.isEmpty ? 'wali Anda' : widget.className}. Nomor hanya terlihat wali kelasnya, tercatat siapa yang mengubah.',
              ),
              const SizedBox(height: 12),
              PremiumCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PremiumSectionTitle(
                          icon: Icons.family_restroom_rounded,
                          title: 'Keluarga',
                          subtitle: 'Ayah, ibu, dan wali bila ada'),
                      const SizedBox(height: 10),
                      _field('father_name', 'Nama ayah', Icons.man_rounded,
                          hint: 'Nama lengkap ayah'),
                      _field('mother_name', 'Nama ibu', Icons.woman_rounded,
                          hint: 'Nama lengkap ibu'),
                      _field('guardian_name', 'Nama wali (bila ada)',
                          Icons.supervisor_account_rounded,
                          hint: 'Bila anak diasuh wali, bukan orang tua'),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: DropdownButtonFormField<String>(
                          value: _relation,
                          isExpanded: true,
                          decoration: premiumFieldDecoration(
                            label: 'Hubungan wali dengan anak',
                            icon: Icons.people_rounded,
                          ),
                          items: [
                            for (final r in _relations)
                              DropdownMenuItem(
                                  value: r,
                                  child: Text(
                                      r.isEmpty ? '— pilih bila ada wali —' : r,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: (v) => setState(() => _relation = v ?? ''),
                        ),
                      ),
                    ]),
              ),
              const SizedBox(height: 9),
              PremiumCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PremiumSectionTitle(
                          icon: Icons.contact_phone_rounded,
                          title: 'Kontak & Alamat',
                          subtitle: 'Nomor WA untuk wali kelas'),
                      const SizedBox(height: 10),
                      _field('parent_phone', 'Nomor WhatsApp utama *',
                          Icons.chat_rounded,
                          hint: '0812-3456-7890',
                          keyboard: TextInputType.phone,
                          validator: (v) =>
                              PhoneNumber.validate(v, required: true)),
                      _field('parent_phone_alt', 'Nomor WA cadangan',
                          Icons.phone_iphone_rounded,
                          hint: 'Boleh kosong',
                          keyboard: TextInputType.phone, validator: (v) {
                        final err = PhoneNumber.validate(v);
                        if (err != null) return err;
                        final a = PhoneNumber.normalize(v);
                        final b =
                            PhoneNumber.normalize(_c['parent_phone']!.text);
                        if (a != null && a == b) {
                          return 'Nomor cadangan sama dengan nomor utama';
                        }
                        return null;
                      }),
                      _field('parent_address', 'Alamat orang tua/wali',
                          Icons.home_rounded,
                          hint: 'Dusun/desa, kecamatan, kabupaten',
                          maxLines: 2),
                    ]),
              ),
              const SizedBox(height: 9),
              PremiumCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PremiumSectionTitle(
                          icon: Icons.work_rounded,
                          title: 'Pekerjaan & Catatan',
                          subtitle: 'Boleh dilengkapi bertahap'),
                      const SizedBox(height: 10),
                      _field(
                          'father_job', 'Pekerjaan ayah', Icons.work_rounded),
                      _field('mother_job', 'Pekerjaan ibu', Icons.work_rounded),
                      _field('guardian_job', 'Pekerjaan wali (bila ada)',
                          Icons.work_rounded),
                      _field('contact_note', 'Catatan tindak lanjut',
                          Icons.note_alt_rounded,
                          hint: 'Mis. lebih mudah dihubungi sore hari',
                          maxLines: 2),
                    ]),
              ),
              const SizedBox(height: 10),
              Text(
                  '* Wajib. Nomor 08… otomatis disimpan baku 628… untuk WhatsApp. Isi minimal satu nama ayah/ibu/wali.',
                  style: TextStyle(
                      fontSize: 11, height: 1.4, color: context.premium.muted)),
              const SizedBox(height: 14),
              Row(children: [
                PremiumCancelButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop()),
                const SizedBox(width: 8),
                Expanded(
                  child: PremiumPrimaryButton(
                    label: widget.proposalMode
                        ? 'Kirim Usulan'
                        : 'Simpan Data Orang Tua',
                    icon: Icons.save_rounded,
                    loading: _saving,
                    onPressed: _saving
                        ? null
                        : () {
                            final anyName = [
                              'father_name',
                              'mother_name',
                              'guardian_name'
                            ].any((k) => _c[k]!.text.trim().isNotEmpty);
                            if (!anyName) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Isi minimal satu nama ayah/ibu/wali')));
                              return;
                            }
                            _save();
                          },
                  ),
                ),
              ]),
            ],
          ),
        ),
      )),
    );
  }
}
