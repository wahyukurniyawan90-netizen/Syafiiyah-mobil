import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/phone_number.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Pusat Wawasan per peran (ide Sandi 2026-12-19), dihitung dari
/// data/API yang sudah ada — bukan data palsu:
/// siswa: tugas belum kumpul, target belajar, lencana rajin.
/// guru: siswa belum lengkap/belum kumpul + ingatkan.
/// wali kelas: terlambat/alfa + rekap WA orang tua.
/// orang tua: ringkasan anak 7 hari terakhir.
/// kepsek: guru belum jurnal + kelas paling rajin.
/// admin: data belum lengkap, akun belum aktif, foto/WA kosong.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  bool _loading = true;
  final List<String> _failed = [];
  final List<_Section> _sections = [];
  int _targetMinutes = 30;
  int _doneMinutes = 0;

  String get _role => ApiClient.instance.currentRole;
  bool get _isHomeroom =>
      ApiClient.instance.currentUser?['is_homeroom'] == true ||
      ApiClient.instance.currentUser?['homeroom_class_id'] != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Map<String, dynamic> _m(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : {};
  List<dynamic> _l(dynamic v) {
    if (v is List) return v;
    if (v is Map) {
      for (final k in ['items', 'records', 'logs', 'data', 'students', 'users']) {
        if (v[k] is List) return v[k] as List;
      }
    }
    return [];
  }

  String _s(Map<String, dynamic> m, List<String> keys) {
    for (final k in keys) {
      final v = stripHtmlInline(m[k]);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  Future<T> _safe<T>(String name, Future<T> f, T fb) async {
    try {
      return await f;
    } catch (_) {
      _failed.add(name);
      return fb;
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed.clear();
      _sections.clear();
    });
    final api = ApiClient.instance;
    try {
      if (_role == 'siswa') {
        await _student(api);
      } else if (_role == 'admin') {
        await _admin(api);
      } else if (_role == 'kepala_sekolah' || _role == 'kepsek') {
        await _principal(api);
      } else if (api.isParent) {
        await _parent(api);
      } else if (_role == 'guru') {
        if (_isHomeroom) await _homeroom(api);
        await _teacher(api);
      } else {
        await _student(api);
      }
    } catch (_) {
      _failed.add('wawasan');
    }
    if (mounted) setState(() => _loading = false);
  }

  // ---------- SISWA ----------
  Future<void> _student(ApiClient api) async {
    final prefs = await SharedPreferences.getInstance();
    _targetMinutes = prefs.getInt('smk_study_target') ?? 30;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _doneMinutes = prefs.getInt('smk_study_done_$today') ?? 0;
    final tasks = await _safe('tugas', api.getTasks(), <dynamic>[]);
    final att = await _safe('kehadiran', api.getAttendance(), null);
    final grades = await _safe('nilai', api.getGrades(), <dynamic>[]);
    bool done(Map<String, dynamic> t) {
      final s = _s(t, ['status']).toLowerCase();
      return s.contains('submitted') || s.contains('graded') || s == 'selesai';
    }

    final pending = tasks.map(_m).where((t) => !done(t)).toList();
    final submitted = tasks.length - pending.length;
    final items = _l(att).map(_m).toList();
    final present = items.where((a) {
      final s = _s(a, ['status', 'keterangan']).toLowerCase();
      return s.contains('hadir') || s.contains('present') || s == 'h';
    }).length;
    final attPct = items.isEmpty ? 0 : (present * 100 ~/ items.length);
    final scores = grades
        .map(_m)
        .map((g) => num.tryParse(_s(g, ['score', 'nilai', 'final_grade'])))
        .whereType<num>()
        .toList();
    final avg = scores.isEmpty
        ? 0
        : scores.reduce((a, b) => a + b) / scores.length;
    _sections.add(_Section(
      icon: Icons.assignment_late_rounded,
      title: 'Tugas Belum Dikumpul',
      subtitle: pending.isEmpty
          ? 'Semua tugas sudah dikumpul. Hebat!'
          : '${pending.length} tugas menunggu, kerjakan yang paling dekat tenggatnya.',
      rows: [
        for (final t in pending.take(8))
          _Row(_s(t, ['title', 'judul', 'name']).isEmpty
              ? 'Tugas'
              : _s(t, ['title', 'judul', 'name']),
              _s(t, ['subject_name', 'mapel', 'deadline', 'due_date'])),
      ],
    ));
    _sections.add(_Section(
      icon: Icons.emoji_events_rounded,
      title: 'Lencana Rajin',
      subtitle: 'Dari kehadiran, tugas, dan nilai aslimu.',
      rows: [
        _Row(attPct >= 90 ? '🏆 Rajin Hadir' : 'Rajin Hadir',
            'kehadiran $attPct%${attPct >= 90 ? ' — lencana diraih' : ' — capai 90%'}'),
        _Row(
            tasks.isNotEmpty && pending.isEmpty
                ? '🏆 Tugas Tuntas'
                : 'Tugas Tuntas',
            '$submitted/${tasks.length} tugas terkumpul'),
        _Row(avg >= 85 ? '🏆 Bintang Nilai' : 'Bintang Nilai',
            scores.isEmpty ? 'belum ada nilai' : 'rata-rata ${avg.toStringAsFixed(1)}'),
      ],
    ));
  }

  Future<void> _saveTarget() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('smk_study_target', _targetMinutes);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setInt('smk_study_done_$today', _doneMinutes);
  }

  // ---------- GURU ----------
  Future<void> _teacher(ApiClient api) async {
    final classes = await _safe('kelas', api.getTeacherClasses(), <dynamic>[]);
    final rows = <_Row>[];
    var missing = 0;
    for (final raw in classes.take(6)) {
      final c = _m(raw);
      final g = await _safe('nilai kelas',
          api.getTeacherClassGrades(c['id'], c['subject_id']),
          <String, dynamic>{});
      for (final sRaw in _l(g['students'])) {
        final s = _m(sRaw);
        final fin = _m(s['scores'])['final_grade'];
        if (fin == null) {
          missing++;
          if (rows.length < 10) {
            rows.add(_Row(_s(s, ['name', 'nama']),
                '${_s(c, ['class_name'])} • ${_s(c, ['subject_name'])} • nilai/tugas belum lengkap'));
          }
        }
      }
    }
    _sections.add(_Section(
      icon: Icons.assignment_ind_rounded,
      title: 'Siswa Belum Lengkap',
      subtitle: missing == 0
          ? 'Semua siswa kelasmu sudah lengkap.'
          : '$missing siswa nilai/tugasnya belum lengkap.',
      rows: rows,
      actionLabel: missing == 0 ? null : 'Ingatkan Siswa',
      onAction: missing == 0
          ? null
          : () => _remind(
              'Assalamualaikum, mohon segera lengkapi tugas/nilai yang belum selesai ya. Terima kasih.'),
    ));
  }

  Future<void> _remind(String message) async {
    try {
      await ApiClient.instance.remindStudents(message);
      if (mounted) _snack('Pengingat terkirim ke siswa.');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: message));
      if (mounted) {
        _snack('Server pengingat belum siap — pesan disalin, tempel ke WA/grup kelas.');
      }
    }
  }

  // ---------- WALI KELAS ----------
  Future<void> _homeroom(ApiClient api) async {
    final att = await _safe('kehadiran kelas', api.getHomeroomAttendance(), <dynamic>[]);
    final contacts =
        await _safe('kontak orang tua', api.getHomeroomParentContacts(), <dynamic>[]);
    final students = await _safe('siswa kelas', api.getHomeroomStudents(), <dynamic>[]);
    final late = <_Row>[];
    for (final raw in _l(att)) {
      final a = _m(raw);
      final s = _s(a, ['status', 'keterangan']).toLowerCase();
      if (s.contains('late') || s.contains('terlambat') ||
          s.contains('alpa') || s.contains('absent') || s.contains('alpha')) {
        late.add(_Row(_s(a, ['student_name', 'name', 'nama']),
            s.contains('late') || s.contains('terlambat') ? 'Terlambat' : 'Alfa'));
      }
    }
    final withWa = contacts.map(_m).where((c) =>
        _s(c, ['parent_phone', 'phone', 'whatsapp', 'wa']).isNotEmpty).length;
    final total = students.isNotEmpty ? students.length : contacts.length;
    _sections.add(_Section(
      icon: Icons.warning_amber_rounded,
      title: 'Terlambat & Alfa',
      subtitle: late.isEmpty
          ? 'Tidak ada catatan terlambat/alfa pada data terakhir.'
          : '${late.length} catatan perlu ditindaklanjuti.',
      rows: late.take(10).toList(),
    ));
    _sections.add(_Section(
      icon: Icons.chat_rounded,
      title: 'Rekap WA Orang Tua',
      subtitle: total == 0
          ? 'Data kontak belum terbaca dari server.'
          : 'WA terisi $withWa dari $total siswa.',
      rows: [
        for (final c in contacts.map(_m).where((c) =>
            _s(c, ['parent_phone', 'phone', 'whatsapp', 'wa']).isNotEmpty).take(6))
          _Row(_s(c, ['student_name', 'name', 'nama']),
              'Chat WA orang tua',
              onTap: () => _chatWa(_s(c, ['parent_phone', 'phone', 'whatsapp', 'wa']))),
      ],
    ));
  }

  Future<void> _chatWa(String phone) async {
    final normalized = PhoneNumber.normalize(phone);
    if (normalized == null) return _snack('Nomor WA tidak valid.');
    final uri = Uri.parse('https://wa.me/$normalized');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      _snack('WhatsApp tidak bisa dibuka.');
    }
  }

  // ---------- ORANG TUA ----------
  Future<void> _parent(ApiClient api) async {
    final kids = await _safe('anak', api.getParentChildren(), <Map<String, dynamic>>[]);
    for (final kid in kids) {
      final id = kid['id'] ?? kid['student_id'];
      final att = await _safe('kehadiran anak', api.getParentChildAttendance(id), <dynamic>[]);
      final tasks = await _safe('tugas anak', api.getParentChildTasks(id), <dynamic>[]);
      final grades = await _safe('nilai anak', api.getParentChildGrades(id), <dynamic>[]);
      final since = DateTime.now().subtract(const Duration(days: 7));
      bool recent(Map<String, dynamic> m) {
        final d = DateTime.tryParse(_s(m, ['date', 'tanggal', 'created_at']));
        return d == null || d.isAfter(since);
      }

      final attWeek = _l(att).map(_m).where(recent).toList();
      final present = attWeek.where((a) {
        final s = _s(a, ['status', 'keterangan']).toLowerCase();
        return s.contains('hadir') || s.contains('present');
      }).length;
      final pending = tasks.map(_m).where((t) {
        final s = _s(t, ['status']).toLowerCase();
        return !s.contains('submitted') && !s.contains('graded');
      }).length;
      final scores = grades
          .map(_m)
          .map((g) => num.tryParse(_s(g, ['score', 'nilai', 'final_grade'])))
          .whereType<num>()
          .toList();
      _sections.add(_Section(
        icon: Icons.family_restroom_rounded,
        title: 'Ringkasan ${_s(kid, ['name', 'nama'])} Minggu Ini',
        subtitle: '7 hari terakhir dari data sekolah.',
        rows: [
          _Row('Kehadiran', attWeek.isEmpty ? 'belum ada catatan' : 'hadir $present dari ${attWeek.length} catatan'),
          _Row('Tugas belum dikumpul', '$pending tugas'),
          _Row('Rata-rata nilai',
              scores.isEmpty ? 'belum ada nilai' : (scores.reduce((a, b) => a + b) / scores.length).toStringAsFixed(1)),
        ],
      ));
    }
    if (kids.isEmpty) {
      _sections.add(const _Section(
        icon: Icons.family_restroom_rounded,
        title: 'Ringkasan Anak Minggu Ini',
        subtitle: 'Data anak belum terbaca dari server.',
        rows: [],
      ));
    }
  }

  // ---------- KEPALA SEKOLAH ----------
  Future<void> _principal(ApiClient api) async {
    final journals = await _safe('jurnal', api.getPrincipalJournals(), <dynamic>[]);
    final att = await _safe('kehadiran', api.getPrincipalAttendance(), null);
    final noJournal = <_Row>[];
    for (final raw in _l(journals)) {
      final j = _m(raw);
      final filled = j['filled'] == true ||
          _s(j, ['journal', 'judul', 'title']).isNotEmpty;
      if (!filled) {
        noJournal.add(_Row(_s(j, ['teacher_name', 'teacher', 'name']),
            '${_s(j, ['class_name'])} • ${_s(j, ['subject_name'])} • jurnal belum diisi'));
      }
    }
    final classRows = <({String name, double pct})>[];
    void scan(dynamic v) {
      if (v is Map) {
        final m = _m(v);
        final name = _s(m, ['class_name', 'name']);
        final present = num.tryParse(_s(m, ['present', 'hadir'])) ?? 0;
        final total = num.tryParse(_s(m, ['total', 'students_total', 'total_roster'])) ?? 0;
        if (name.isNotEmpty && total > 0) {
          classRows.add((name: name, pct: present * 100 / total));
        }
        for (final x in m.values) {
          scan(x);
        }
      } else if (v is List) {
        for (final x in v) {
          scan(x);
        }
      }
    }

    scan(att);
    classRows.sort((a, b) => b.pct.compareTo(a.pct));
    _sections.add(_Section(
      icon: Icons.menu_book_rounded,
      title: 'Guru Belum Isi Jurnal',
      subtitle: noJournal.isEmpty
          ? 'Semua jurnal terbaca sudah terisi.'
          : '${noJournal.length} sesi jurnalnya belum terisi.',
      rows: noJournal.take(10).toList(),
    ));
    _sections.add(_Section(
      icon: Icons.emoji_events_rounded,
      title: 'Kelas Paling Rajin',
      subtitle: classRows.isEmpty
          ? 'Data kehadiran per kelas belum terbaca.'
          : 'Urutan kehadiran tertinggi.',
      rows: [
        for (final c in classRows.take(5))
          _Row(c.name, 'kehadiran ${c.pct.toStringAsFixed(0)}%'),
      ],
    ));
  }

  // ---------- ADMIN ----------
  Future<void> _admin(ApiClient api) async {
    final users = await _safe('pengguna', api.getAdminUsers(perPage: 200), <dynamic>[]);
    final students = await _safe('siswa', api.getAdminList('/admin/students'), <dynamic>[]);
    bool empty(Map<String, dynamic> m, List<String> keys) => _s(m, keys).isEmpty;
    final inactive = users.map(_m).where((u) {
      final v = u['is_active'] ?? u['active'];
      return v == false || v == 0 || '$v' == '0';
    }).toList();
    final noPhoto = students.map(_m).where((s) => empty(s, ['photo_url', 'photo', 'foto'])).toList();
    final noWa = students
        .map(_m)
        .where((s) => empty(s, ['parent_phone', 'phone', 'whatsapp', 'wa', 'no_hp']))
        .toList();
    _sections.add(_Section(
      icon: Icons.admin_panel_settings_rounded,
      title: 'Data Belum Lengkap',
      subtitle: 'Dari ${students.length} siswa dan ${users.length} akun terbaca.',
      rows: [
        _Row('Akun belum aktif', '${inactive.length} akun'),
        _Row('Foto siswa kosong', '${noPhoto.length} siswa'),
        _Row('WA/HP kosong', '${noWa.length} siswa'),
        for (final s in noPhoto.take(5))
          _Row(_s(s, ['name', 'nama']), 'foto belum ada'),
        for (final u in inactive.take(5))
          _Row(_s(u, ['name', 'nama', 'username']), 'akun belum aktif'),
      ],
    ));
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Pusat Wawasan')),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _load,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: AppResponsive.pagePadding(context, bottom: 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [
                          AppColors.emeraldDeep,
                          AppColors.emeraldMain,
                        ]),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.goldMain, width: 0.8),
                      ),
                      child: const Row(children: [
                        Icon(Icons.insights_rounded, color: AppColors.goldLight, size: 30),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Wawasan dari data asli sekolah, khusus peranmu.',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                        ),
                      ]),
                    ),
                    if (_failed.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('Sebagian data gagal dimuat: ${_failed.toSet().join(', ')}.',
                          style: const TextStyle(fontSize: 11, color: AppColors.goldDark)),
                    ],
                    if (_role == 'siswa') ...[
                      const SizedBox(height: 10),
                      _targetCard(dark),
                    ],
                    for (final s in _sections) ...[
                      const SizedBox(height: 10),
                      _sectionCard(s, dark),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _targetCard(bool dark) {
    final pct = _targetMinutes == 0
        ? 0.0
        : (_doneMinutes / _targetMinutes).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.track_changes_rounded, color: AppColors.emeraldMain),
            SizedBox(width: 8),
            Expanded(child: Text('Target Belajar Hari Ini',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5))),
          ]),
          const SizedBox(height: 6),
          Text('Sudah $_doneMinutes dari $_targetMinutes menit.',
              style: const TextStyle(fontSize: 11.5)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
              value: pct, minHeight: 8, borderRadius: BorderRadius.circular(99),
              color: AppColors.goldMain, backgroundColor: AppColors.emeraldSoft),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in [15, 30, 45, 60])
              ChoiceChip(
                label: Text('$m mnt'),
                selected: _targetMinutes == m,
                onSelected: (_) async {
                  setState(() => _targetMinutes = m);
                  await _saveTarget();
                },
              ),
            FilledButton.icon(
              onPressed: () async {
                setState(() => _doneMinutes += 15);
                await _saveTarget();
                if (mounted) _snack('Bagus! +15 menit belajar tercatat.');
              },
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('+15 menit'),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _sectionCard(_Section s, bool dark) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.emeraldDeep, AppColors.emeraldLight]),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(s.icon, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.title,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                Text(s.subtitle,
                    style: TextStyle(fontSize: 11,
                        color: dark ? Colors.white70 : AppColors.textSecondary)),
              ]),
            ),
          ]),
          if (s.rows.isNotEmpty) const SizedBox(height: 8),
          for (final r in s.rows)
            InkWell(
              onTap: r.onTap,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                child: Row(children: [
                  const Icon(Icons.circle, size: 6, color: AppColors.goldMain),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r.title.isEmpty ? '-' : r.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                  const SizedBox(width: 8),
                  Flexible(child: Text(r.subtitle,
                      maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end,
                      style: TextStyle(fontSize: 11,
                          color: dark ? Colors.white70 : AppColors.textSecondary))),
                  if (r.onTap != null)
                    const Icon(Icons.chevron_right_rounded, size: 17),
                ]),
              ),
            ),
          if (s.actionLabel != null) ...[
            const SizedBox(height: 10),
            PremiumPrimaryButton(
              label: s.actionLabel!,
              icon: Icons.notifications_active_rounded,
              onPressed: s.onAction,
            ),
          ],
        ]),
      ),
    );
  }
}

class _Section {
  const _Section({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.rows,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final List<_Row> rows;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class _Row {
  const _Row(this.title, this.subtitle, {this.onTap});
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
}
