import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/kalender_acara.dart';
import 'premium_form.dart';

/// Form tandai tanggal Kalender Sekolah, khusus admin/kepala sekolah
/// (server tetap penegak 403 untuk peran lain). Mengembalikan true
/// bila acara tersimpan/dihapus agar kalender memuat ulang.
Future<bool> showKalenderAcaraForm(
  BuildContext context, {
  int? id,
  String title = '',
  String eventCategory = 'kegiatan',
  DateTime? start,
  DateTime? end,
  String location = '',
  String description = '',
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _KalenderAcaraSheet(
      id: id,
      title: title,
      eventCategory: eventCategory,
      start: start,
      end: end,
      location: location,
      description: description,
    ),
  );
  return result ?? false;
}

class _KalenderAcaraSheet extends StatefulWidget {
  const _KalenderAcaraSheet({
    this.id,
    required this.title,
    required this.eventCategory,
    this.start,
    this.end,
    required this.location,
    required this.description,
  });

  final int? id;
  final String title;
  final String eventCategory;
  final DateTime? start;
  final DateTime? end;
  final String location;
  final String description;

  @override
  State<_KalenderAcaraSheet> createState() => _KalenderAcaraSheetState();
}

class _KalenderAcaraSheetState extends State<_KalenderAcaraSheet> {
  late final _title = TextEditingController(text: widget.title);
  late final _location = TextEditingController(text: widget.location);
  late final _desc = TextEditingController(text: widget.description);
  late String _kategori = KalenderKategori.dari(widget.eventCategory).key;
  late DateTime _start = widget.start ?? DateTime.now();
  late DateTime _end = widget.end ?? widget.start ?? DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _desc.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      DateFormat('EEE, d MMM yyyy • HH.mm', 'id_ID').format(d);

  Future<void> _pick(bool isStart) async {
    final initial = isStart ? _start : _end;
    final date = await showPremiumDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showPremiumTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return;
    final picked = DateTime(date.year, date.month, date.day,
        time?.hour ?? initial.hour, time?.minute ?? initial.minute);
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end.isBefore(_start)) _end = _start;
      } else {
        _end = picked.isBefore(_start) ? _start : picked;
      }
    });
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Judul acara wajib diisi.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ApiClient.instance.saveKalenderAcara(
        id: widget.id,
        title: _title.text.trim(),
        eventCategory: _kategori,
        startAt: _start,
        endAt: _end,
        location: _location.text.trim(),
        description: _desc.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Gagal menyimpan: $e';
        });
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus tanda ini?'),
        content: Text('"${widget.title}" akan hilang dari kalender semua '
            'guru, siswa, dan orang tua.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true || widget.id == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await ApiClient.instance.deleteKalenderAcara(widget.id!);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Gagal menghapus: $e';
        });
      }
    }
  }

  Widget _dateField(String label, DateTime value, bool isStart) {
    return InkWell(
      onTap: () => _pick(isStart),
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: premiumFieldDecoration(
          label: label,
          icon: Icons.calendar_month_rounded,
          suffixIcon: const Icon(Icons.edit_calendar_rounded, size: 18),
        ),
        child: Text(_fmt(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kategori = KalenderKategori.dari(_kategori);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.goldLight),
        ),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            PremiumSheetHeader(
              icon: kategori.icon,
              title: widget.id == null
                  ? 'Tandai Tanggal'
                  : 'Ubah Tanda Kalender',
              subtitle: 'Tampil berwarna di kalender guru, siswa, dan '
                  'orang tua. Pengingat H-1 dan hari H otomatis.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _title,
              maxLength: 200,
              decoration: premiumFieldDecoration(
                label: 'Judul acara',
                hint: 'Mis. Ujian Akhir Semester',
                icon: Icons.title_rounded,
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Kategori',
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary)),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final k in KalenderKategori.semua)
                  ChoiceChip(
                    avatar: Icon(k.icon,
                        size: 15,
                        color: _kategori == k.key ? Colors.white : k.color),
                    label: Text(k.label, style: const TextStyle(fontSize: 11)),
                    selected: _kategori == k.key,
                    selectedColor: k.color,
                    labelStyle: TextStyle(
                        color: _kategori == k.key
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w800),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _kategori = k.key),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _dateField('Mulai', _start, true)),
              const SizedBox(width: 8),
              Expanded(child: _dateField('Selesai', _end, false)),
            ]),
            const SizedBox(height: 10),
            TextField(
              controller: _location,
              decoration: premiumFieldDecoration(
                label: 'Lokasi (boleh kosong)',
                icon: Icons.place_rounded,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _desc,
              maxLines: 3,
              decoration: premiumFieldDecoration(
                label: 'Keterangan (boleh kosong)',
                icon: Icons.notes_rounded,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!,
                  style: const TextStyle(
                      color: Color(0xFFDC2626),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: widget.id == null ? 'Simpan Tanda' : 'Simpan Perubahan',
              icon: Icons.bookmark_added_rounded,
              loading: _saving,
              onPressed: _saving ? null : _save,
            ),
            if (widget.id != null) ...[
              const SizedBox(height: 8),
              PremiumPrimaryButton(
                label: 'Hapus Tanda',
                icon: Icons.delete_outline_rounded,
                danger: true,
                onPressed: _saving ? null : _delete,
              ),
            ],
          ]),
        ),
      ),
    );
  }
}
