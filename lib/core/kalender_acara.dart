import 'package:flutter/material.dart';

import 'reminder_service.dart';

/// Kategori acara Kalender Sekolah yang ditandai admin/kepala sekolah.
/// Warna + ikonnya satu keluarga di semua peran: guru, siswa, orang tua
/// melihat tanda yang sama, pengingat H-1 dan hari H dipasang di HP.
class KalenderKategori {
  const KalenderKategori(this.key, this.label, this.color, this.icon);

  final String key;
  final String label;
  final Color color;
  final IconData icon;

  static const semua = <KalenderKategori>[
    KalenderKategori('ujian', 'Ujian', Color(0xFF7C3AED), Icons.quiz_rounded),
    KalenderKategori(
        'ulangan', 'Ulangan', Color(0xFF2563EB), Icons.fact_check_rounded),
    KalenderKategori(
        'rekreasi', 'Rekreasi', Color(0xFF0891B2), Icons.celebration_rounded),
    KalenderKategori(
        'religi', 'Religi', Color(0xFF0B5D47), Icons.mosque_rounded),
    KalenderKategori('libur', 'Libur', Color(0xFFDC2626), Icons.weekend_rounded),
    KalenderKategori(
        'kegiatan', 'Kegiatan', Color(0xFFB45309), Icons.event_note_rounded),
  ];

  static KalenderKategori dari(String? key) {
    final k = (key ?? '').trim().toLowerCase();
    for (final c in semua) {
      if (c.key == k || c.label.toLowerCase() == k) return c;
    }
    return semua.last;
  }

  /// Acara yang pantas dihitung mundur di atas kalender.
  bool get penting => key != 'kegiatan';
}

/// Id agenda dari server bisa angka atau teks ("12") tergantung
/// database/PHP; jangan pernah cast paksa `as num` karena layar merah.
/// Mengembalikan null bila tidak terbaca sebagai bilangan bulat.
int? kalenderIdDari(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}'.trim());
}

/// Label hitung mundur sederhana: Hari ini / Besok / 3 hari lagi.
String kalenderHitungMundur(DateTime start, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final hari = DateTime(start.year, start.month, start.day)
      .difference(DateTime(n.year, n.month, n.day))
      .inDays;
  if (hari < 0) return 'Sudah lewat';
  if (hari == 0) return 'Hari ini';
  if (hari == 1) return 'Besok';
  return '$hari hari lagi';
}

/// Pengingat lokal acara kalender: H-1 jam 19.00 dan hari H jam 06.00
/// (atau 1 jam sebelum acara bila acara mulai pagi sekali).
/// [idStart] harus unik per acara agar tidak menimpa pengingat lain.
List<ReminderItem> kalenderReminderItems({
  required int idStart,
  required String title,
  required String categoryLabel,
  required DateTime start,
  String location = '',
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final detail = [
    categoryLabel,
    if (location.trim().isNotEmpty) location.trim(),
  ].join(' • ');
  final items = <ReminderItem>[];
  final hMinus1 =
      DateTime(start.year, start.month, start.day - 1, 19);
  if (hMinus1.isAfter(current)) {
    items.add(ReminderItem(
      id: idStart,
      title: 'Besok: $title',
      body: '$detail • siapkan dari malam ini',
      when: hMinus1,
      kind: 'ujian',
    ));
  }
  var hariH = DateTime(start.year, start.month, start.day, 6);
  if (!hariH.isBefore(start)) {
    hariH = start.subtract(const Duration(hours: 1));
  }
  if (hariH.isAfter(current)) {
    items.add(ReminderItem(
      id: idStart + 1,
      title: 'Hari ini: $title',
      body: detail,
      when: hariH,
      kind: 'ujian',
    ));
  }
  return items;
}
