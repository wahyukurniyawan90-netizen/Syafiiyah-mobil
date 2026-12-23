import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';

/// Tugas Tambahan Guru — admin/kepala sekolah mengisi tugas
/// tambahan tiap guru (kesiswaan, BK, kurikulum, pembina OSIS,
/// dll). Isian tersimpan di data guru yang sama dengan web
/// (kolom tugas tambahan), dan langsung dipakai laporan alfa/
/// bolos jam: laporan ke kesiswaan/BK/pembina OSIS terkirim ke
/// guru yang ditandai di sini.
class TeacherDutiesScreen extends StatefulWidget {
  final Map<String, dynamic>? previewData;
  const TeacherDutiesScreen({super.key, this.previewData});

  static const options = [
    'Kesiswaan',
    'BK',
    'Kurikulum',
    'Pembina OSIS',
    'Wakil Kepala Sekolah',
    'Kepala Lab',
    'Pembina Ekstrakurikuler',
    'TIM IT',
    'Guru Piket',
    'Sarana Prasarana',
    'Humas',
    'Bendahara',
  ];

  @override
  State<TeacherDutiesScreen> createState() => _TeacherDutiesScreenState();
}

class _TeacherDutiesScreenState extends State<TeacherDutiesScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _teachers = [];
  String _query = '';
  String _filter = 'semua';
  TextEditingController? _customCtrl;

  bool get _preview => widget.previewData != null;

  static List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : [];

  static List<String> dutiesOf(Map<String, dynamic> t) {
    final raw = t['duties'];
    if (raw is List) {
      return raw.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();
    }
    return '${t['tgs_tambahan'] ?? ''}'
        .split(RegExp(r'[,;]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    if (_preview) {
      _teachers = _list(widget.previewData!['items']);
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.getTeacherDuties();
      if (!mounted) return;
      setState(() {
        _teachers = _list(res['items']);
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

  List<Map<String, dynamic>> get _visible {
    return _teachers.where((t) {
      final duties = dutiesOf(t);
      if (_filter == 'belum' && duties.isNotEmpty) return false;
      if (_filter != 'semua' &&
          _filter != 'belum' &&
          !duties.any((d) => d.toLowerCase() == _filter.toLowerCase())) {
        return false;
      }
      if (_query.isNotEmpty &&
          !'${t['name'] ?? ''}'.toLowerCase().contains(_query)) {
        return false;
      }
      return true;
    }).toList();
  }

  int get _filled => _teachers.where((t) => dutiesOf(t).isNotEmpty).length;

  @override
  void dispose() {
    _customCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      appBar: AppBar(
        backgroundColor: AppColors.emeraldDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Tugas Tambahan Guru',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: Container(height: 3, color: AppColors.goldMain),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _preview ? () async {} : _load,
        color: AppColors.emeraldDeep,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            _summary(),
            const SizedBox(height: 10),
            _search(),
            const SizedBox(height: 8),
            _filters(),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.emeraldDeep)),
              )
            else if (_error != null)
              _empty(Icons.cloud_off_rounded,
                  'Daftar guru belum bisa dimuat.\n$_error')
            else if (_visible.isEmpty)
              _empty(Icons.person_search_rounded,
                  'Tidak ada guru yang cocok.')
            else
              Container(
                decoration: BoxDecoration(
                  color: AppColors.cardWhite,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _visible.length; i++) ...[
                      if (i > 0)
                        const Divider(
                            height: 1,
                            indent: 62,
                            color: AppColors.borderLight),
                      _row(_visible[i]),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 10),
            const Text(
              'Ketuk nama guru untuk memilih tugasnya. Laporan alfa dan '
              'bolos jam otomatis terkirim ke guru Kesiswaan, BK, dan '
              'Pembina OSIS yang ditandai di sini.',
              style: TextStyle(
                  fontSize: 12, color: AppColors.textSecondary, height: 1.35),
            ),
            if (_preview)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Render data contoh — bukan data asli HP.',
                    style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textMuted)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.emeraldDark, AppColors.emeraldMain],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldMain.withOpacity(0.55)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.goldMain.withOpacity(0.18),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.goldMain.withOpacity(0.7)),
            ),
            child: const Icon(Icons.assignment_ind_rounded,
                color: AppColors.goldLight, size: 22),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Siapa jadi apa di sekolah',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  '${_teachers.length} guru • $_filled sudah ada tugas • '
                  '${_teachers.length - _filled} belum diisi',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.85), fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _search() {
    return TextField(
      onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
      decoration: InputDecoration(
        hintText: 'Cari nama guru',
        prefixIcon: const Icon(Icons.search_rounded,
            color: AppColors.emeraldMain, size: 20),
        filled: true,
        fillColor: AppColors.cardWhite,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppColors.emeraldMain, width: 1.4),
        ),
      ),
    );
  }

  Widget _filters() {
    const items = [
      ('semua', 'Semua'),
      ('belum', 'Belum diisi'),
      ('Kesiswaan', 'Kesiswaan'),
      ('BK', 'BK'),
      ('Kurikulum', 'Kurikulum'),
      ('Pembina OSIS', 'Pembina OSIS'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (value, label) in items) ...[
            _chip(label, _filter == value,
                () => setState(() => _filter = value)),
            const SizedBox(width: 6),
          ],
        ],
      ),
    );
  }

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.emeraldDeep : AppColors.emeraldSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: active
                  ? AppColors.goldMain.withOpacity(0.7)
                  : AppColors.borderLight),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: active ? Colors.white : AppColors.emeraldDeep)),
      ),
    );
  }

  Widget _row(Map<String, dynamic> t) {
    final name = '${t['name'] ?? ''}';
    final duties = dutiesOf(t);
    final sub = [
      if ('${t['code'] ?? ''}'.isNotEmpty) 'Kode ${t['code']}',
      if ('${t['position'] ?? ''}'.isNotEmpty) '${t['position']}',
    ].join(' • ');
    return InkWell(
      onTap: () => _edit(t),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: AppColors.emeraldSoft,
              child: Text(_initials(name),
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emeraldDeep)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary)),
                  if (sub.isNotEmpty)
                    Text(sub,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.textMuted)),
                  const SizedBox(height: 5),
                  if (duties.isEmpty)
                    const Text('Belum ada tugas tambahan',
                        style: TextStyle(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textMuted))
                  else
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [for (final d in duties) _dutyChip(d)],
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _dutyChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.goldSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.goldMain.withOpacity(0.55)),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: AppColors.goldDark)),
    );
  }

  static String _initials(String name) {
    final parts =
        name.replaceAll(RegExp(r'[^A-Za-z ]'), ' ').trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    return (parts.first[0] +
            (parts.length > 1 && parts[1].isNotEmpty ? parts[1][0] : ''))
        .toUpperCase();
  }

  Widget _empty(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 50),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.textMuted),
          const SizedBox(height: 10),
          Text(text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary, height: 1.4)),
        ],
      ),
    );
  }

  Future<void> _edit(Map<String, dynamic> t) async {
    final current = dutiesOf(t);
    final selected = <String>{
      for (final o in TeacherDutiesScreen.options)
        if (current.any((d) => d.toLowerCase() == o.toLowerCase())) o,
    };
    final custom = current
        .where((d) => !TeacherDutiesScreen.options
            .any((o) => o.toLowerCase() == d.toLowerCase()))
        .join(', ');
    _customCtrl?.dispose();
    final customCtrl = TextEditingController(text: custom);
    _customCtrl = customCtrl;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheet) {
            return Container(
              margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              padding: EdgeInsets.fromLTRB(
                  16, 14, 16, 14 + MediaQuery.of(sheetCtx).viewInsets.bottom),
              decoration: BoxDecoration(
                color: AppColors.cardWhite,
                borderRadius: BorderRadius.circular(22),
                border:
                    Border.all(color: AppColors.goldMain.withOpacity(0.55)),
              ),
              child: SingleChildScrollView(
                child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.assignment_ind_rounded,
                          color: AppColors.emeraldMain, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text('${t['name'] ?? ''}',
                            style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  const Text('Ketuk tugasnya, boleh lebih dari satu.',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondary)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final o in TeacherDutiesScreen.options)
                        _optionChip(o, selected.contains(o), () {
                          setSheet(() {
                            if (selected.contains(o)) {
                              selected.remove(o);
                            } else {
                              selected.add(o);
                            }
                          });
                        }),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: customCtrl,
                    decoration: InputDecoration(
                      labelText: 'Tugas lain (tulis sendiri, bila ada)',
                      hintText: 'Contoh: Pembina Pramuka',
                      filled: true,
                      fillColor: AppColors.surfaceBg,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppColors.borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                            color: AppColors.emeraldMain, width: 1.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              setSheet(() => saving = true);
                              final duties = [
                                for (final o in TeacherDutiesScreen.options)
                                  if (selected.contains(o)) o,
                              ];
                              final customText = customCtrl.text.trim();
                              try {
                                if (!_preview) {
                                  await ApiClient.instance.saveTeacherDuties(
                                    t['teacher_id'],
                                    duties: duties,
                                    custom: customText,
                                  );
                                }
                                if (!mounted) return;
                                setState(() {
                                  t['duties'] = [
                                    ...duties,
                                    if (customText.isNotEmpty) customText,
                                  ];
                                });
                                Navigator.of(sheetCtx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Tugas tambahan ${t['name']} tersimpan.'),
                                    backgroundColor: AppColors.emeraldDeep,
                                  ),
                                );
                              } catch (e) {
                                setSheet(() => saving = false);
                                if (!sheetCtx.mounted) return;
                                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                                  SnackBar(
                                    content: Text('Gagal menyimpan: $e'),
                                    backgroundColor: Colors.red.shade700,
                                  ),
                                );
                              }
                            },
                      icon: saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(saving ? 'Menyimpan…' : 'Simpan Tugas',
                          style: const TextStyle(fontFamily: 'Roboto')),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.emeraldDeep,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                  ),
                ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _optionChip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.emeraldDeep : AppColors.emeraldSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: active
                  ? AppColors.goldMain.withOpacity(0.8)
                  : AppColors.borderLight),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (active) ...[
              const Icon(Icons.check_rounded,
                  size: 15, color: AppColors.goldLight),
              const SizedBox(width: 4),
            ],
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : AppColors.emeraldDeep)),
          ],
        ),
      ),
    );
  }
}
