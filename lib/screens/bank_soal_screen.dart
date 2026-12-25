import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

/// Bank Soal CBT premium (Sandi 2026-12-23): pantau, preview soal,
/// analisis dari data nyata API, tambah/edit/hapus + bantuan AI.
/// Endpoint tulis/detail/AI disiapkan di patch server lokal
/// (server/); sebelum server diperbarui UI jujur menampilkan
/// pesan menunggu, tidak pura-pura tersimpan.
///
/// Aturan ampunan (Sandi 2026-12-23): guru biasa hanya melihat
/// bank mapel yang diampunya (PPJ/TJKN/AIJ untuk Sandi; PAI bukan
/// ampunannya). Admin/kepala sekolah melihat semua. Saringan di
/// aplikasi ini lapisan kedua; patch server menolak 403 juga.

int bankInt(dynamic v) =>
    v is num ? v.toInt() : int.tryParse('${v ?? ''}'.trim()) ?? 0;

String _norm(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

/// Kode mapel dari field server, atau dari kurung di nama mapel
/// ("Pendidikan Agama Islam (PAI)" -> "PAI").
String bankSubjectCode(Map item) {
  for (final k in ['subject_code', 'kode_mapel', 'kode', 'bank_kode_mapel']) {
    final v = stripHtmlInline(item[k]);
    if (v.isNotEmpty && v.length <= 8) return v.toUpperCase();
  }
  final name = cleanField(item, ['nama_mapel', 'subject_name'], '');
  final m = RegExp(r'\(([A-Za-z0-9]{2,8})\)\s*$').firstMatch(name);
  if (m != null) return m.group(1)!.toUpperCase();
  if (name.isNotEmpty && name.length <= 8 && !name.contains(' ')) {
    return name.toUpperCase();
  }
  final words = name
      .replaceAll(RegExp(r'\(.*?\)'), '')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return 'CBT';
  return words.take(4).map((w) => w[0].toUpperCase()).join();
}

/// Nama mapel tanpa kode kurung di ujung.
String bankSubjectName(Map item) {
  final name = cleanField(item, ['nama_mapel', 'subject_name'], '');
  return name.replaceAll(RegExp(r'\s*\([A-Za-z0-9]{2,8}\)\s*$'), '').trim();
}

/// Judul bank utuh; bila kosong pakai nama mapel.
String bankTitle(Map item) {
  final t = cleanField(item, ['title', 'bank_nama', 'nama_bank'], '');
  if (t.isNotEmpty) return t;
  final s = cleanField(item, ['nama_mapel', 'subject_name'], '');
  return s.isNotEmpty ? s : 'Bank Soal CBT';
}

int bankQuestionCount(Map item) {
  for (final k in ['total_questions', 'jml_soal', 'question_count']) {
    if (item[k] != null && bankInt(item[k]) > 0) return bankInt(item[k]);
  }
  final q = item['questions'];
  return q is List ? q.length : 0;
}

/// Mapel yang diampu dari pasangan kelas-mapel (contexts API
/// teacher/material-workspace): id, kode, dan nama ternormalisasi.
class TaughtSubjects {
  final Set<int> ids;
  final Set<String> codes;
  final Set<String> names;
  const TaughtSubjects(this.ids, this.codes, this.names);

  factory TaughtSubjects.fromContexts(List<Map<String, dynamic>> contexts) {
    final ids = <int>{};
    final codes = <String>{};
    final names = <String>{};
    for (final c in contexts) {
      final id = bankInt(c['subject_id'] ?? c['id_mapel']);
      if (id > 0) ids.add(id);
      final name =
          cleanField(c, ['subject_name', 'nama_mapel', 'subject_code'], '');
      if (name.isEmpty) continue;
      codes.add(bankSubjectCode({'nama_mapel': name}));
      names.add(_norm(bankSubjectName({'nama_mapel': name})));
      names.add(_norm(name));
    }
    return TaughtSubjects(ids, codes, names);
  }

  bool get isEmpty => ids.isEmpty && codes.isEmpty && names.isEmpty;

  bool teaches(Map item) {
    final id = bankInt(
        item['subject_id'] ?? item['bank_mapel_id'] ?? item['id_mapel']);
    if (id > 0 && ids.contains(id)) return true;
    if (codes.contains(bankSubjectCode(item))) return true;
    final name = _norm(bankSubjectName(item));
    return name.isNotEmpty && names.contains(name);
  }
}

/// Saring daftar bank: guru biasa hanya mapel ampuannya;
/// admin/kepala sekolah (seeAll) semua tampil.
List<Map<String, dynamic>> filterBankSoal(
  List<Map<String, dynamic>> items, {
  required TaughtSubjects taught,
  required bool seeAll,
}) {
  if (seeAll) return items;
  return items.where(taught.teaches).toList();
}

/// Analisis daftar dari angka yang benar-benar dikirim API.
Map<String, dynamic> bankListAnalysis(List<Map<String, dynamic>> items) {
  var soal = 0, pg = 0, esai = 0, jadwal = 0;
  final perMapel = <String, int>{};
  for (final it in items) {
    soal += bankQuestionCount(it);
    pg += bankInt(it['tampil_pg']);
    esai += bankInt(it['tampil_esai']);
    jadwal += bankInt(it['total_schedules']);
    final code = bankSubjectCode(it);
    perMapel[code] = (perMapel[code] ?? 0) + 1;
  }
  return {
    'banks': items.length,
    'questions': soal,
    'pg': pg,
    'essay': esai,
    'schedules': jadwal,
    'per_subject': perMapel,
  };
}

String difficultyLabel(dynamic v) {
  switch ('$v'.trim()) {
    case '1':
      return 'Mudah';
    case '2':
      return 'Sedang';
    case '3':
      return 'Sulit';
    default:
      return stripHtmlInline(v);
  }
}

String questionTypeLabel(dynamic jenis) {
  switch ('$jenis'.trim()) {
    case '1':
      return 'Pilihan Ganda';
    case '2':
      return 'Esai';
    default:
      final s = stripHtmlInline(jenis);
      return s.isEmpty ? 'Soal' : 'Jenis $s';
  }
}

/// Analisis isi bank dari daftar soal nyata (jenis + kesulitan
/// apa adanya dari server, tidak dikarang).
Map<String, Map<String, int>> questionAnalysis(List<dynamic> questions) {
  final jenis = <String, int>{};
  final sulit = <String, int>{};
  for (final raw in questions.whereType<Map>()) {
    final t = questionTypeLabel(raw['jenis'] ?? raw['type']);
    jenis[t] = (jenis[t] ?? 0) + 1;
    final d = difficultyLabel(raw['kesulitan'] ?? raw['difficulty']);
    if (d.isNotEmpty) sulit[d] = (sulit[d] ?? 0) + 1;
  }
  return {'jenis': jenis, 'kesulitan': sulit};
}

Widget bankChip(IconData icon, String label, Color bg, Color fg) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withOpacity(0.28))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 11, color: fg),
      const SizedBox(width: 3),
      Flexible(
        child: Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: AppSizes.fontBadge, fontWeight: FontWeight.w800, color: fg)),
      ),
    ]),
  );
}

bool bankIsActive(Map item) {
  final s = '${item['status'] ?? ''}'.trim().toLowerCase();
  return s == '1' || s == 'aktif' || s == 'active' || s == 'published';
}

/// Kartu bank soal premium kompak: lencana kode mapel, judul utuh
/// (tidak diulang di baris bawah), jumlah soal, chip PG/esai/KKM.
class BankSoalCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool canManage;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  const BankSoalCard({
    super.key,
    required this.item,
    required this.canManage,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final title = bankTitle(item);
    final code = bankSubjectCode(item);
    final subject = bankSubjectName(item);
    // Nama mapel hanya bila belum tertulis di judul (anti dobel).
    final showSubject = subject.isNotEmpty &&
        !_norm(title).contains(_norm(subject)) &&
        _norm(title) != _norm(code);
    final count = bankQuestionCount(item);
    final pg = bankInt(item['tampil_pg']);
    final esai = bankInt(item['tampil_esai']);
    final kkm = bankInt(item['kkm']);
    final level = bankInt(item['bank_level'] ?? item['level']);
    final jadwal = bankInt(item['total_schedules']);
    final statusUjian = stripHtmlInline(item['status_ujian']);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
          decoration: context.premium.cardDecoration(radius: 20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                constraints: const BoxConstraints(minWidth: 44),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.emeraldDeep, Color(0xFF0B7A55)]),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.goldLight),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.quiz_rounded,
                      size: 15, color: Color(0xFFFDE68A)),
                  const SizedBox(height: 2),
                  Text(code,
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: AppSizes.fontCaption,
                          fontWeight: FontWeight.w900,
                          color: Colors.white)),
                ]),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: AppSizes.fontCardTitle,
                              height: 1.18,
                              color: context.premium.onSurface)),
                      if (showSubject) ...[
                        const SizedBox(height: 2),
                        Text(subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: AppSizes.fontCaption,
                                fontWeight: FontWeight.w700,
                                color: context.premium.muted)),
                      ],
                    ]),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  size: 20,
                  color: context.isDark
                      ? AppColors.goldLight
                      : AppColors.goldDark),
            ]),
            const SizedBox(height: 7),
            Wrap(spacing: 5, runSpacing: 5, children: [
              bankChip(
                  Icons.format_list_numbered_rounded,
                  count > 0 ? '$count soal' : 'Belum ada soal',
                  count > 0 ? context.premium.softGreen : context.premium.softGold,
                  count > 0 ? context.premium.iconFg : (context.isDark ? AppColors.goldLight : AppColors.goldDark)),
              if (pg > 0)
                bankChip(Icons.check_circle_outline_rounded, '$pg PG tampil',
                    context.premium.surfaceAlt, context.premium.muted),
              if (esai > 0)
                bankChip(Icons.edit_note_rounded, '$esai esai tampil',
                    context.premium.surfaceAlt, context.premium.muted),
              if (kkm > 0)
                bankChip(Icons.flag_rounded, 'KKM $kkm',
                    context.premium.softGold, context.isDark ? AppColors.goldLight : AppColors.goldDark),
              if (level > 0)
                bankChip(Icons.school_rounded, 'Kelas $level',
                    context.premium.surfaceAlt, context.premium.muted),
              if (jadwal > 0)
                bankChip(Icons.event_available_rounded, '$jadwal jadwal ujian',
                    context.premium.surfaceAlt, context.premium.muted),
              if (statusUjian.isNotEmpty)
                bankChip(Icons.info_outline_rounded, statusUjian,
                    context.premium.softGreen, context.premium.iconFg)
              else if (canManage)
                bankChip(
                    bankIsActive(item)
                        ? Icons.check_circle_rounded
                        : Icons.pause_circle_rounded,
                    bankIsActive(item) ? 'Aktif' : 'Belum aktif',
                    bankIsActive(item)
                        ? context.premium.softGreen
                        : context.premium.softGold,
                    bankIsActive(item)
                        ? context.premium.iconFg
                        : (context.isDark
                            ? AppColors.goldLight
                            : AppColors.goldDark)),
              if (canManage && onEdit != null)
                InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(999),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(
                      widthFactor: 1,
                      child: bankChip(Icons.edit_rounded, 'Edit',
                          AppColors.emeraldDeep, Colors.white),
                    ),
                  ),
                ),
              if (canManage && onDelete != null)
                InkWell(
                  onTap: onDelete,
                  borderRadius: BorderRadius.circular(999),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(
                      widthFactor: 1,
                      child: bankChip(
                          Icons.delete_outline_rounded,
                          'Hapus',
                          const Color(0xFFDC2626).withValues(
                              alpha: context.isDark ? 0.22 : 0.10),
                          context.isDark
                              ? const Color(0xFFFCA5A5)
                              : const Color(0xFFB91C1C)),
                    ),
                  ),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}

Future<bool> confirmDeleteBank(BuildContext context, Map item) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => PremiumDialog(
      icon: Icons.delete_outline_rounded,
      title: 'Hapus bank soal ini?',
      subtitle: 'Tindakan ini tidak bisa dibatalkan.',
      primaryLabel: 'Hapus',
      primaryIcon: Icons.delete_outline_rounded,
      danger: true,
      onPrimary: () => Navigator.of(ctx).pop(true),
      child: Text(
          '"${bankTitle(item)}" akan dihapus dari Bank Soal CBT. '
          'Bank yang sudah dipakai jadwal ujian tidak bisa dihapus server.',
          style: TextStyle(
              fontSize: AppSizes.fontCardTitle,
              height: 1.45,
              color: ctx.premium.onSurface)),
    ),
  );
  return ok == true;
}

const bankWaitingServer =
    'Fitur ini menunggu server diperbarui (patch Bank Soal belum '
    'diterapkan). Data lama tetap aman, belum ada yang berubah.';

/// Detail/preview bank: analisis + daftar soal (guru). Bila
/// endpoint detail belum ada di server, tampil analisis dari
/// daftar + pesan jujur, bukan soal karangan.
class BankSoalDetailScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final bool canManage;
  final bool preview;
  final List<Map<String, dynamic>> contexts;
  const BankSoalDetailScreen({
    super.key,
    required this.item,
    required this.canManage,
    this.preview = false,
    this.contexts = const [],
  });

  @override
  State<BankSoalDetailScreen> createState() => _BankSoalDetailScreenState();
}

class _BankSoalDetailScreenState extends State<BankSoalDetailScreen> {
  late Map<String, dynamic> _item;
  bool _loading = false;
  String? _note;

  List<dynamic> get _questions =>
      _item['questions'] is List ? _item['questions'] as List : const [];

  @override
  void initState() {
    super.initState();
    _item = Map<String, dynamic>.from(widget.item);
    if (!widget.preview && widget.canManage && _questions.isEmpty) {
      _fetch();
    }
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final detail =
          await ApiClient.instance.getBankSoalDetail(bankInt(_item['id']));
      if (!mounted) return;
      setState(() {
        _item = {..._item, ...detail};
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _note = 'Preview isi soal $bankWaitingServer';
      });
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => BankSoalFormScreen(
              contexts: widget.contexts,
              item: _item,
              preview: widget.preview,
            )));
    if (saved == true && mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    if (!await confirmDeleteBank(context, _item) || !mounted) return;
    if (widget.preview) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pratinjau data contoh: tidak ada yang dihapus.')));
      return;
    }
    try {
      await ApiClient.instance.deleteBankSoal(bankInt(_item['id']));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bank soal berhasil dihapus.')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Belum bisa menghapus. $bankWaitingServer')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final analysis = questionAnalysis(_questions);
    final results = _item['results'] is Map
        ? Map<String, dynamic>.from(_item['results'] as Map)
        : null;
    return Scaffold(
      appBar: premiumAppBar(title: 'Bank Soal CBT'),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 32),
          children: [
            if (widget.preview) ...[
              Text('PRATINJAU DATA CONTOH',
                  style: TextStyle(
                      fontSize: AppSizes.fontSmall,
                      fontWeight: FontWeight.w900,
                      color: context.isDark
                          ? AppColors.goldLight
                          : AppColors.goldDark)),
              const SizedBox(height: 6),
            ],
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                            color: const Color(0x33FDE68A),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFFFDE68A))),
                        child: Text(bankSubjectCode(_item),
                            style: const TextStyle(
                                fontSize: AppSizes.fontCaption,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFFFDE68A))),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                            _norm(bankTitle(_item))
                                    .contains(_norm(bankSubjectName(_item)))
                                ? 'Bank soal ${bankSubjectCode(_item)}'
                                : bankSubjectName(_item),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: AppSizes.fontCaption,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                      ),
                    ]),
                    const SizedBox(height: 7),
                    Text(bankTitle(_item),
                        style: const TextStyle(
                            fontSize: AppSizes.fontTitle,
                            height: 1.25,
                            fontWeight: FontWeight.w900,
                            color: Colors.white)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 5, runSpacing: 5, children: [
                      bankChip(
                          Icons.format_list_numbered_rounded,
                          '${bankQuestionCount(_item)} soal',
                          const Color(0xFFD1FAE5),
                          AppColors.emeraldDeep),
                      if (bankInt(_item['tampil_pg']) > 0)
                        bankChip(
                            Icons.check_circle_outline_rounded,
                            '${bankInt(_item['tampil_pg'])} PG tampil',
                            Colors.white,
                            AppColors.emeraldDeep),
                      if (bankInt(_item['tampil_esai']) > 0)
                        bankChip(
                            Icons.edit_note_rounded,
                            '${bankInt(_item['tampil_esai'])} esai tampil',
                            Colors.white,
                            AppColors.emeraldDeep),
                      if (bankInt(_item['kkm']) > 0)
                        bankChip(
                            Icons.flag_rounded,
                            'KKM ${bankInt(_item['kkm'])}',
                            const Color(0xFFFEF3C7),
                            AppColors.goldDark),
                      if (bankInt(_item['total_schedules']) > 0)
                        bankChip(
                            Icons.event_available_rounded,
                            '${bankInt(_item['total_schedules'])} jadwal ujian',
                            Colors.white,
                            AppColors.emeraldDeep),
                    ]),
                  ]),
            ),
            const SizedBox(height: 10),
            const PremiumSectionTitle(
                icon: Icons.insights_rounded, title: 'Analisis bank soal'),
            const SizedBox(height: 6),
            if (_questions.isNotEmpty) ...[
              Wrap(spacing: 5, runSpacing: 5, children: [
                for (final e in analysis['jenis']!.entries)
                  bankChip(Icons.category_rounded, '${e.key}: ${e.value}',
                      context.premium.softGreen, context.premium.iconFg),
                for (final e in analysis['kesulitan']!.entries)
                  bankChip(
                      Icons.speed_rounded,
                      'Kesulitan ${e.key}: ${e.value}',
                      context.premium.softGold,
                      context.isDark
                          ? AppColors.goldLight
                          : AppColors.goldDark),
              ]),
            ] else
              Text(
                  'Rincian jenis/kesulitan tampil sesudah isi soal termuat.',
                  style: TextStyle(
                      fontSize: AppSizes.chipFont,
                      color: context.premium.muted)),
            const SizedBox(height: 6),
            if (results != null && bankInt(results['students']) > 0)
              Text(
                  'Hasil siswa: ${bankInt(results['students'])} siswa '
                  'sudah ujian, rata-rata ${results['average'] ?? '-'}.',
                  style: TextStyle(
                      fontSize: AppSizes.chipFont,
                      fontWeight: FontWeight.w800,
                      color: context.premium.iconFg))
            else
              Text('Hasil siswa: belum ada nilai ujian dari bank ini.',
                  style: TextStyle(
                      fontSize: AppSizes.chipFont,
                      color: context.premium.muted)),
            if (_note != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                    color: context.premium.softGold,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.goldLight)),
                child: Row(children: [
                  Icon(Icons.hourglass_top_rounded,
                      size: 16,
                      color: context.isDark
                          ? AppColors.goldLight
                          : AppColors.goldDark),
                  const SizedBox(width: 7),
                  Expanded(
                      child: Text(_note!,
                          style: TextStyle(
                              fontSize: AppSizes.fontCaption,
                              fontWeight: FontWeight.w700,
                              color: context.isDark
                                  ? AppColors.goldLight
                                  : AppColors.goldDark))),
                ]),
              ),
            ],
            if (widget.canManage) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _edit,
                    icon: const Icon(Icons.edit_rounded, size: 16),
                    label: const Text('Edit Bank',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                        padding: AppSizes.buttonPadding,
                        foregroundColor: context.premium.iconFg,
                        side: const BorderSide(color: AppColors.goldMain),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSizes.buttonRadius))),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: const Text('Hapus',
                        style: TextStyle(fontWeight: FontWeight.w900)),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                        padding: AppSizes.buttonPadding,
                        foregroundColor: context.isDark
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFB91C1C),
                        side: BorderSide(
                            color: const Color(0xFFDC2626)
                                .withValues(alpha: 0.55)),
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppSizes.buttonRadius))),
                  ),
                ),
              ]),
            ],
            const SizedBox(height: 14),
            PremiumSectionTitle(
                icon: Icons.quiz_rounded,
                title: widget.canManage
                    ? 'Preview soal (${_questions.length})'
                    : 'Soal ujian dibuka lewat Portal CBT saat jadwal ujian.'),
            const SizedBox(height: 6),
            if (_loading)
              PremiumCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(
                      color: AppColors.emeraldMain),
                  const SizedBox(height: 10),
                  Text('Memuat isi soal…',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          fontWeight: FontWeight.w800,
                          color: context.premium.onSurface)),
                ]),
              )
            else if (widget.canManage && _questions.isEmpty)
              const PremiumEmptyState(
                icon: Icons.quiz_rounded,
                title: 'Isi soal belum termuat',
                message:
                    'Isi soal belum termuat dari server. Tarik daftar Bank Soal untuk memuat ulang.',
              )
            else
              for (var i = 0; i < _questions.length; i++) ...[
                _questionCard(i, _questions[i]),
                const SizedBox(height: 7),
              ],
          ],
        ),
      )),
    );
  }

  Widget _questionCard(int i, dynamic raw) {
    final q = raw is Map ? Map<String, dynamic>.from(raw) : {};
    final answer = stripHtmlInline(q['jawaban'] ?? q['answer']).toUpperCase();
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: context.premium.cardDecoration(radius: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: context.premium.softGreen,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.goldLight)),
            child: Text(
                '${bankInt(q['nomor_soal']) > 0 ? bankInt(q['nomor_soal']) : i + 1}',
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    fontWeight: FontWeight.w900,
                    color: context.premium.iconFg)),
          ),
          const SizedBox(width: 7),
          bankChip(
              Icons.category_rounded,
              questionTypeLabel(q['jenis'] ?? q['type']),
              context.premium.softGold,
              context.isDark ? AppColors.goldLight : AppColors.goldDark),
          if (stripHtmlInline(q['kesulitan']).isNotEmpty) ...[
            const SizedBox(width: 5),
            bankChip(Icons.speed_rounded, difficultyLabel(q['kesulitan']),
                context.premium.surfaceAlt, context.premium.muted),
          ],
        ]),
        const SizedBox(height: 7),
        Text(stripHtml(q['soal'] ?? q['question']),
            style: TextStyle(
                fontSize: AppSizes.fontCardTitle,
                height: 1.35,
                fontWeight: FontWeight.w700,
                color: context.premium.onSurface)),
        for (final letter in ['a', 'b', 'c', 'd', 'e'])
          if (stripHtmlInline(q['opsi_$letter']).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(
                    answer == letter.toUpperCase()
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: 15,
                    color: answer == letter.toUpperCase()
                        ? AppColors.emeraldMain
                        : context.premium.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                      '${letter.toUpperCase()}. ${stripHtmlInline(q['opsi_$letter'])}',
                      style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          height: 1.3,
                          fontWeight: answer == letter.toUpperCase()
                              ? FontWeight.w900
                              : FontWeight.w500,
                          color: answer == letter.toUpperCase()
                              ? context.premium.iconFg
                              : context.premium.muted)),
                ),
              ]),
            ),
        if (answer.isNotEmpty && _questions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Kunci jawaban: $answer',
                style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    fontWeight: FontWeight.w900,
                    color: context.isDark
                        ? AppColors.goldLight
                        : AppColors.goldDark)),
          ),
      ]),
    );
  }
}

/// Form tambah/edit bank + Buat Soal dengan AI (Gemini server,
/// pola draf Modul Ajar). Mapel hanya yang diampu guru.
class BankSoalFormScreen extends StatefulWidget {
  final List<Map<String, dynamic>> contexts;
  final Map<String, dynamic>? item;
  final bool preview;
  const BankSoalFormScreen({
    super.key,
    required this.contexts,
    this.item,
    this.preview = false,
  });

  @override
  State<BankSoalFormScreen> createState() => _BankSoalFormScreenState();
}

class _BankSoalFormScreenState extends State<BankSoalFormScreen> {
  final _title = TextEditingController();
  final _kkm = TextEditingController(text: '75');
  final _pg = TextEditingController(text: '20');
  final _esai = TextEditingController(text: '5');
  final _topic = TextEditingController();
  final _aiCount = TextEditingController(text: '10');
  int? _subjectId;
  bool _busy = false;
  bool _aiBusy = false;
  List<Map<String, dynamic>> _aiQuestions = [];

  /// Status hasil AI yang SELALU tampil di kartu AI (bukan
  /// hanya SnackBar yang bisa terlewat/tertutup keyboard):
  /// berhasil, kosong, atau gagal — apa pun hasilnya ada
  /// pesan jelas (tes Vivo 2026-12-25).
  String? _aiStatus;
  bool _aiStatusOk = false;

  bool get _editing => widget.item != null;

  List<Map<String, dynamic>> get _subjects {
    final seen = <int>{};
    final out = <Map<String, dynamic>>[];
    for (final c in widget.contexts) {
      final id = bankInt(c['subject_id'] ?? c['id_mapel']);
      if (id > 0 && seen.add(id)) out.add(c);
    }
    return out;
  }

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    if (it != null) {
      _title.text = bankTitle(it);
      _kkm.text = '${bankInt(it['kkm']) > 0 ? bankInt(it['kkm']) : 75}';
      _pg.text = '${bankInt(it['tampil_pg'])}';
      _esai.text = '${bankInt(it['tampil_esai'])}';
      _subjectId =
          bankInt(it['subject_id'] ?? it['bank_mapel_id'] ?? it['id_mapel']);
      if (_subjectId == 0) _subjectId = null;
    }
    if (_subjectId == null && _subjects.isNotEmpty) {
      _subjectId = bankInt(_subjects.first['subject_id']);
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _kkm, _pg, _esai, _topic, _aiCount]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _subjectName {
    for (final s in _subjects) {
      if (bankInt(s['subject_id']) == _subjectId) {
        return cleanField(s, ['subject_name', 'nama_mapel'], '');
      }
    }
    return widget.item == null ? '' : bankSubjectName(widget.item!);
  }

  void _snack(String msg) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
        SnackBar(content: Text(msg), duration: const Duration(seconds: 5)));
  }

  /// Tampilkan hasil AI di banner kartu + SnackBar sekaligus.
  void _aiReport(String msg, {required bool ok}) {
    if (!mounted) return;
    setState(() {
      _aiStatus = msg;
      _aiStatusOk = ok;
    });
    _snack(msg);
  }

  String _aiQuestionText(Map<String, dynamic> q) => stripHtmlInline(
      q['soal'] ?? q['question'] ?? q['pertanyaan'] ?? q['text']);

  Future<void> _makeAi() async {
    if (_aiBusy) return;
    if (_topic.text.trim().isEmpty || _subjectId == null) {
      _aiReport(
          _subjectId == null
              ? 'Pilih mata pelajaran yang diampu dulu, lalu isi '
                  'topik dan ketuk Buat Soal dengan AI.'
              : 'Isi topik/materi dulu, lalu ketuk Buat Soal dengan AI.',
          ok: false);
      return;
    }
    if (widget.preview) {
      _aiReport(
          'Pratinjau data contoh: AI tidak dijalankan di sini. '
          'Di HP, soal dibuat Gemini server lalu guru memeriksa.',
          ok: false);
      return;
    }
    setState(() {
      _aiBusy = true;
      _aiStatus = 'AI sedang membuat soal dari topik '
          '"${_topic.text.trim()}"… tunggu sebentar ya.';
      _aiStatusOk = false;
    });
    try {
      final draft = await ApiClient.instance.bankSoalDrafAi(
        idMapel: _subjectId!,
        namaMapel: _subjectName,
        topik: _topic.text.trim(),
        jumlah: bankInt(_aiCount.text).clamp(1, 50),
      );
      if (!mounted) return;
      // Bentuk draf server bisa questions/soal/items/data;
      // soal tanpa teks tidak dihitung hasil.
      dynamic raw = draft['questions'] ??
          draft['soal'] ??
          draft['items'] ??
          draft['data'];
      if (raw is Map) raw = raw['questions'] ?? raw['soal'] ?? raw['items'];
      final questions = raw is List
          ? raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .where((q) => _aiQuestionText(q).isNotEmpty)
              .toList()
          : <Map<String, dynamic>>[];
      setState(() {
        _aiBusy = false;
        _aiQuestions = questions;
      });
      if (questions.isEmpty) {
        _aiReport(
            'AI belum memberi soal untuk topik itu. Coba topik '
            'yang lebih spesifik, lalu ketuk Buat Soal dengan AI lagi.',
            ok: false);
      } else {
        _aiReport(
            '${questions.length} soal draf AI siap diperiksa di '
            'bawah. Belum tersimpan sebelum Anda menekan Simpan '
            'Bank Soal.',
            ok: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _aiBusy = false);
      _aiReport(
          'Buat Soal AI gagal: $e. Periksa jaringan/topik, lalu '
          'coba lagi. Bantuan AI $bankWaitingServer',
          ok: false);
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _subjectId == null) {
      _snack('Judul bank dan mata pelajaran wajib diisi.');
      return;
    }
    if (widget.preview) {
      _snack('Pratinjau data contoh: tidak ada yang disimpan.');
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _busy = true);
    try {
      await ApiClient.instance.saveBankSoal({
        if (_editing) 'id': bankInt(widget.item!['id']),
        'title': _title.text.trim(),
        'id_mapel': _subjectId,
        'kkm': bankInt(_kkm.text).clamp(0, 100),
        'tampil_pg': bankInt(_pg.text).clamp(0, 200),
        'tampil_esai': bankInt(_esai.text).clamp(0, 100),
        if (_aiQuestions.isNotEmpty) 'questions': _aiQuestions,
      });
      if (!mounted) return;
      _snack('Bank soal tersimpan.');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('Belum bisa menyimpan. $bankWaitingServer');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar:
          premiumAppBar(title: _editing ? 'Edit Bank Soal' : 'Buat Bank Soal'),
      body: PremiumPageBackground(
          child: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 32),
          children: [
            if (widget.preview) ...[
              Text('PRATINJAU DATA CONTOH',
                  style: TextStyle(
                      fontSize: AppSizes.fontSmall,
                      fontWeight: FontWeight.w900,
                      color: context.isDark
                          ? AppColors.goldLight
                          : AppColors.goldDark)),
              const SizedBox(height: 6),
            ],
            PremiumFormHeader(
              icon: Icons.quiz_rounded,
              title: _editing ? 'Edit bank soal' : 'Bank soal baru',
              subtitle: 'Mapel hanya yang Anda ampu. Soal bisa dibuat '
                  'manual di Portal CBT atau dibantu AI di bawah.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              decoration: premiumFieldDecoration(
                label: 'Judul bank soal *',
                hint: 'Contoh: AIJ Bab 1–7 Ujian Semester',
                icon: Icons.title_rounded,
              ),
            ),
            const SizedBox(height: 10),
            if (_subjects.isEmpty)
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                    color: context.premium.softGold,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.goldLight)),
                child: Text(
                    'Daftar mapel ampunan belum termuat. Tarik daftar '
                    'Bank Soal untuk memuat ulang.',
                    style: TextStyle(
                        fontSize: AppSizes.chipFont,
                        fontWeight: FontWeight.w700,
                        color: context.premium.onSurface)),
              )
            else
              PremiumDropdownField<int>(
                value:
                    _subjects.any((s) => bankInt(s['subject_id']) == _subjectId)
                        ? _subjectId
                        : null,
                isExpanded: true,
                decoration: premiumFieldDecoration(
                  label: 'Mata pelajaran yang diampu *',
                  icon: Icons.menu_book_rounded,
                ),
                items: [
                  for (final s in _subjects)
                    DropdownMenuItem<int>(
                      value: bankInt(s['subject_id']),
                      child: Text(
                          cleanField(s, ['subject_name', 'nama_mapel'], '-'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: AppSizes.fontCardTitle)),
                    ),
                ],
                onChanged: (v) => setState(() => _subjectId = v),
              ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _kkm,
                  keyboardType: TextInputType.number,
                  decoration: premiumFieldDecoration(
                      label: 'KKM', icon: Icons.flag_rounded),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _pg,
                  keyboardType: TextInputType.number,
                  decoration: premiumFieldDecoration(
                      label: 'PG', icon: Icons.check_circle_rounded),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _esai,
                  keyboardType: TextInputType.number,
                  decoration: premiumFieldDecoration(
                      label: 'Esai', icon: Icons.edit_note_rounded),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(11, 10, 11, 11),
              decoration: context.premium.cardDecoration(radius: 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 17,
                          color: context.isDark
                              ? AppColors.goldLight
                              : AppColors.goldDark),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('Bantuan AI (Gemini server sekolah)',
                            style: TextStyle(
                                fontSize: AppSizes.fontCardTitle,
                                fontWeight: FontWeight.w900,
                                color: context.premium.onSurface)),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text(
                        'AI membuat draf soal + kunci jawaban. Guru wajib '
                        'memeriksa sebelum disimpan; AI bisa keliru.',
                        style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            color: context.premium.muted)),
                    const SizedBox(height: 9),
                    TextField(
                      controller: _topic,
                      decoration: premiumFieldDecoration(
                        label: 'Topik / materi soal',
                        hint: 'Contoh: Bab 3 routing statis dan VLAN',
                        icon: Icons.topic_rounded,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(children: [
                      SizedBox(
                        width: 92,
                        child: TextField(
                          controller: _aiCount,
                          keyboardType: TextInputType.number,
                          decoration: premiumFieldDecoration(
                              label: 'Jml soal',
                              icon: Icons.format_list_numbered_rounded),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: PremiumPrimaryButton(
                          label: _aiBusy
                              ? 'AI membuat soal…'
                              : 'Buat Soal dengan AI',
                          icon: Icons.auto_awesome_rounded,
                          loading: _aiBusy,
                          onPressed: _aiBusy ? null : _makeAi,
                        ),
                      ),
                    ]),
                    if (_aiStatus != null) ...[
                      const SizedBox(height: 9),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSizes.cardPadding),
                        decoration: BoxDecoration(
                          color: _aiStatusOk
                              ? context.premium.softGreen
                              : context.premium.softGold,
                          borderRadius:
                              BorderRadius.circular(AppSizes.cardRadius),
                          border: Border.all(
                              color: _aiStatusOk
                                  ? AppColors.emeraldMain
                                  : AppColors.goldMain),
                        ),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                  _aiBusy
                                      ? Icons.hourglass_top_rounded
                                      : _aiStatusOk
                                          ? Icons.check_circle_rounded
                                          : Icons.info_rounded,
                                  size: 16,
                                  color: _aiStatusOk
                                      ? context.premium.iconFg
                                      : (context.isDark
                                          ? AppColors.goldLight
                                          : AppColors.goldDark)),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(_aiStatus!,
                                    style: TextStyle(
                                        fontSize: AppSizes.chipFont,
                                        height: 1.4,
                                        fontWeight: FontWeight.w800,
                                        color: context.premium.onSurface)),
                              ),
                            ]),
                      ),
                    ],
                    if (_aiQuestions.isNotEmpty) ...[
                      const SizedBox(height: 9),
                      Text('${_aiQuestions.length} soal draf AI:',
                          style: TextStyle(
                              fontSize: AppSizes.chipFont,
                              fontWeight: FontWeight.w900,
                              color: context.premium.onSurface)),
                      for (var i = 0; i < _aiQuestions.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                              '${i + 1}. ${_aiQuestionText(_aiQuestions[i])}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: AppSizes.chipFont,
                                  color: context.premium.onSurface)),
                        ),
                    ],
                  ]),
            ),
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: _busy ? 'Menyimpan…' : 'Simpan Bank Soal',
              icon: Icons.save_rounded,
              loading: _busy,
              onPressed: _busy ? null : _save,
            ),
          ],
        ),
      )),
    );
  }
}
