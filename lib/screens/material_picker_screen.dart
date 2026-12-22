import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Pemilih Materi Ajar untuk Titip KBM (sambungan aman, tanpa
/// mengubah layar Titip KBM milik Lisa).
///
/// Hasil yang dikembalikan lewat Navigator.pop:
/// - {'source': 'material', 'material_id': int, 'title': String,
///    'subject_name': String, 'class_name': String}
/// - {'source': 'upload'} bila guru memilih upload file seperti
///   sebelumnya (form Titip KBM menampilkan pemilih berkasnya).
/// - null bila batal.
class MaterialPickerScreen extends StatefulWidget {
  /// Saring materi sesuai sesi Titip KBM terpilih bila diketahui.
  final String? subjectName;
  final String? className;

  /// Data contoh hanya untuk screenshot/tes, berlabel di layar.
  final List<dynamic>? previewItems;

  const MaterialPickerScreen({
    super.key,
    this.subjectName,
    this.className,
    this.previewItems,
  });

  @override
  State<MaterialPickerScreen> createState() => _MaterialPickerScreenState();
}

class _MaterialPickerScreenState extends State<MaterialPickerScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.previewItems != null) {
      setState(() {
        _items = widget.previewItems!
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await ApiClient.instance.getMaterials();
      if (!mounted) return;
      setState(() {
        _items = raw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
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

  bool _matchesSession(Map<String, dynamic> it) {
    final subj = cleanField(it, ['nama_mapel', 'subject_name'], '');
    final cls = cleanField(it, ['nama_kelas', 'class_name'], '');
    final wantSubj = (widget.subjectName ?? '').trim();
    final wantCls = (widget.className ?? '').trim();
    if (wantSubj.isEmpty && wantCls.isEmpty) return true;
    final subjOk = wantSubj.isEmpty ||
        subj.toLowerCase().contains(wantSubj.toLowerCase()) ||
        wantSubj.toLowerCase().contains(subj.toLowerCase());
    final clsOk = wantCls.isEmpty || cls == wantCls;
    return subjOk && clsOk;
  }

  List<Map<String, dynamic>> get _shown {
    final q = _query.toLowerCase();
    final list = _items.where((it) {
      if (q.isEmpty) return true;
      return it.toString().toLowerCase().contains(q);
    }).toList();
    // Materi sesi ini di atas, sisanya tetap bisa dipilih.
    list.sort((a, b) =>
        (_matchesSession(b) ? 1 : 0).compareTo(_matchesSession(a) ? 1 : 0));
    return list;
  }

  void _pick(Map<String, dynamic> it) {
    Navigator.of(context).pop(<String, dynamic>{
      'source': 'material',
      'material_id': int.tryParse('${it['id'] ?? it['id_materi'] ?? ''}') ?? 0,
      'title': cleanField(it, ['title', 'judul_materi'], 'Materi'),
      'subject_name': cleanField(it, ['nama_mapel', 'subject_name'], ''),
      'class_name': cleanField(it, ['nama_kelas', 'class_name'], ''),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Pilih Materi Ajar'),
      body: ResponsiveContent(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                    color: AppColors.emeraldDeep))
            : ListView(
                padding: AppResponsive.pagePadding(context, bottom: 32),
                children: [
                  if (widget.previewItems != null) ...[
                    const Text('PRATINJAU DATA CONTOH',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppColors.goldDark)),
                    const SizedBox(height: 6),
                  ],
                  const PremiumSheetHeader(
                    icon: Icons.menu_book_rounded,
                    title: 'Lampirkan materi untuk guru pengganti',
                    subtitle:
                        'Pilih satu Materi Ajar yang sudah Anda buat, atau upload file seperti sebelumnya.',
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context)
                          .pop(<String, dynamic>{'source': 'upload'}),
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: const Text('Upload file saja',
                          style: TextStyle(fontWeight: FontWeight.w900)),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: AppColors.emeraldDeep,
                        side: const BorderSide(color: AppColors.goldLight),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: premiumFieldDecoration(
                      label: 'Cari materi ajar',
                      hint: 'Ketik judul, mapel, kelas…',
                      icon: Icons.search_rounded,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_error != null)
                    Text(_error!,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary))
                  else if (_shown.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: Text(
                          'Belum ada Materi Ajar. Buat dulu di menu Materi Ajar, atau upload file saja.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary)),
                    )
                  else
                    for (final it in _shown) ...[
                      _card(it),
                      const SizedBox(height: 8),
                    ],
                ],
              ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> it) {
    final title =
        cleanField(it, ['title', 'judul_materi', 'materi'], 'Materi');
    final subj = cleanField(it, ['nama_mapel', 'subject_name'], '');
    final cls = cleanField(it, ['nama_kelas', 'class_name'], '');
    final match = _matchesSession(it) &&
        ((widget.subjectName ?? '').isNotEmpty ||
            (widget.className ?? '').isNotEmpty);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _pick(it),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF2FAF5),
              Color(0xFFFFFBEB)
            ]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: match ? AppColors.goldMain : AppColors.goldLight,
                width: match ? 1.4 : 1),
          ),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.goldLight)),
              child: const Icon(Icons.menu_book_rounded,
                  color: AppColors.emeraldDeep, size: 18),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 12.5,
                            height: 1.18,
                            color: AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                        [
                          if (subj.isNotEmpty) subj,
                          if (cls.isNotEmpty) cls,
                          if (match) 'Sesuai sesi ini',
                        ].join('  •  '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 10.4,
                            fontWeight: FontWeight.w800,
                            color: match
                                ? AppColors.goldDark
                                : AppColors.textSecondary)),
                  ]),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 20, color: AppColors.goldDark),
          ]),
        ),
      ),
    );
  }
}
