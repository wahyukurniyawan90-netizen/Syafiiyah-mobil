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

// ===================== TAMPILAN PREMIUM KALENDER =====================
// Satu keluarga hijau-emas di kedua halaman kalender: kartu kaca
// mint-krem bertepi emas, chip gradasi emerald, legenda pil lembut,
// ikon acara gradasi. Dipakai smart_tools + school_calendar agar
// tampilannya sama persis, tidak beda-beda.

/// Warna dasar keluarga premium kalender (selaras AppColors).
abstract final class KalenderWarna {
  static const emeraldGelap = Color(0xFF053D2E);
  static const emeraldDalam = Color(0xFF064E3B);
  static const emeraldUtama = Color(0xFF0B5D47);
  static const emeraldTerang = Color(0xFF10B981);
  static const mint = Color(0xFFE6F4EF);
  static const mintKaca = Color(0xFFF2FAF6);
  static const krem = Color(0xFFFFFBEB);
  static const emas = Color(0xFFF59E0B);
  static const emasMuda = Color(0xFFFDE68A);
  static const emasGelap = Color(0xFFB45309);
  static const tepiEmas = Color(0xFFF2D38A);
}

/// Dekorasi kartu kaca mint-krem bertepi emas.
BoxDecoration kalenderKacaDecoration({double radius = 20}) => BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, KalenderWarna.mintKaca, KalenderWarna.krem],
        stops: [0, 0.55, 1],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: KalenderWarna.tepiEmas, width: 1.1),
      boxShadow: const [
        BoxShadow(
            color: Color(0x14053D2E), blurRadius: 14, offset: Offset(0, 5)),
        BoxShadow(
            color: Color(0x14F59E0B), blurRadius: 8, offset: Offset(0, 2)),
      ],
    );

/// Kartu kaca premium kalender.
class KalenderKacaCard extends StatelessWidget {
  const KalenderKacaCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding ?? const EdgeInsets.all(12),
        decoration: kalenderKacaDecoration(),
        child: child,
      );
}

/// Chip saringan premium: terpilih gradasi emerald bertepi emas,
/// belum terpilih kaca mint-krem.
class KalenderChipPremium extends StatelessWidget {
  const KalenderChipPremium({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      KalenderWarna.emeraldUtama,
                      KalenderWarna.emeraldDalam,
                    ],
                  )
                : const LinearGradient(
                    colors: [Colors.white, KalenderWarna.mint]),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? KalenderWarna.emas
                  : KalenderWarna.tepiEmas.withValues(alpha: 0.8),
              width: selected ? 1.3 : 1,
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                        color: Color(0x33064E3B),
                        blurRadius: 8,
                        offset: Offset(0, 3)),
                  ]
                : null,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (selected) ...[
              const Icon(Icons.check_rounded,
                  size: 13, color: KalenderWarna.emasMuda),
              const SizedBox(width: 4),
            ] else if (icon != null) ...[
              Icon(icon, size: 13, color: KalenderWarna.emeraldUtama),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color:
                    selected ? Colors.white : KalenderWarna.emeraldDalam,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Legenda kategori: pil lembut sewarna kategori, titik bercincin putih.
class KalenderLegenda extends StatelessWidget {
  const KalenderLegenda({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: [
        for (final k in KalenderKategori.semua)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
            decoration: BoxDecoration(
              color: k.color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: k.color.withValues(alpha: 0.28)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: k.color,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.1),
                  boxShadow: [
                    BoxShadow(
                        color: k.color.withValues(alpha: 0.45),
                        blurRadius: 3),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Text(k.label,
                  style: TextStyle(
                      fontSize: 8.8,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: k.color)),
            ]),
          ),
      ],
    );
  }
}

/// Ikon acara gradasi warna kategori menuju emerald, bertepi emas.
class KalenderIkonGradasi extends StatelessWidget {
  const KalenderIkonGradasi({
    super.key,
    required this.icon,
    required this.color,
    this.size = 40,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, KalenderWarna.emeraldDalam],
        ),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: KalenderWarna.emasMuda, width: 1.1),
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.38),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.52),
    );
  }
}

/// Pil kategori kecil di kartu acara.
class KalenderPilKategori extends StatelessWidget {
  const KalenderPilKategori({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.32)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 9.5, fontWeight: FontWeight.w900, color: color)),
      );
}

/// Judul bagian premium: chip ikon gradasi emerald-emas + garis emas memudar.
class KalenderJudulBagian extends StatelessWidget {
  const KalenderJudulBagian({
    super.key,
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [KalenderWarna.emeraldTerang, KalenderWarna.emeraldDalam],
          ),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: KalenderWarna.emasMuda),
          boxShadow: const [
            BoxShadow(
                color: Color(0x2E064E3B), blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 15),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: KalenderWarna.emeraldGelap)),
      ),
      const SizedBox(width: 10),
      Container(
          width: 38,
          height: 1.6,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              KalenderWarna.emas.withValues(alpha: 0.75),
              KalenderWarna.emas.withValues(alpha: 0),
            ]),
            borderRadius: BorderRadius.circular(999),
          ),
      ),
    ]);
  }
}

/// Dekorasi sel tanggal premium.
/// Terpilih: gradasi emerald bertepi emas + bayangan.
/// Hari ini: krem-emas bertepi emas. Libur: merah lembut.
BoxDecoration kalenderSelDecoration({
  required bool selected,
  required bool isToday,
  required bool libur,
}) {
  if (selected) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          KalenderWarna.emeraldTerang,
          KalenderWarna.emeraldUtama,
          KalenderWarna.emeraldGelap,
        ],
        stops: [0, 0.45, 1],
      ),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: KalenderWarna.emas, width: 1.6),
      boxShadow: const [
        BoxShadow(
            color: Color(0x40064E3B), blurRadius: 9, offset: Offset(0, 3)),
        BoxShadow(
            color: Color(0x33F59E0B), blurRadius: 6, offset: Offset(0, 1)),
      ],
    );
  }
  if (isToday) {
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF7D6), KalenderWarna.emasMuda],
      ),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: KalenderWarna.emas, width: 1.5),
      boxShadow: const [
        BoxShadow(
            color: Color(0x2EF59E0B), blurRadius: 7, offset: Offset(0, 2)),
      ],
    );
  }
  if (libur) {
    return BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFFFFF1F2), Color(0xFFFEE2E2)],
      ),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFFECACA)),
    );
  }
  return BoxDecoration(borderRadius: BorderRadius.circular(14));
}

/// Titik kategori di sel tanggal: lebih besar, bercincin, bercahaya lembut.
/// Warna kategori dipertahankan walau tanggal terpilih (cincin putih
/// membuatnya tetap terbaca di atas emerald).
Widget kalenderTitikKategori(Color color, {required bool selected}) {
  // Titik hijau emerald di atas sel terpilih yang juga emerald akan
  // hilang; ganti emas agar tetap jelas. Warna kategori lain tetap.
  final hijau = color == KalenderWarna.emeraldUtama ||
      color == KalenderWarna.emeraldDalam ||
      color == KalenderWarna.emeraldGelap;
  final isi = (selected && hijau) ? KalenderWarna.emas : color;
  return Container(
      width: 7,
      height: 7,
      margin: const EdgeInsets.symmetric(horizontal: 1.2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isi,
        border: Border.all(
            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.9),
            width: 1.1),
        boxShadow: [
          BoxShadow(color: isi.withValues(alpha: 0.55), blurRadius: 3),
        ],
      ),
    );
}

/// Kartu hitung mundur emas: gradasi emerald dalam, ikon bercincin emas,
/// pil "x hari lagi" emas.
class KalenderHitungMundurCard extends StatelessWidget {
  const KalenderHitungMundurCard({
    super.key,
    required this.kategori,
    required this.title,
    required this.date,
    required this.dateLabel,
    this.onTap,
  });

  final KalenderKategori kategori;
  final String title;
  final DateTime date;
  final String dateLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                KalenderWarna.emeraldUtama,
                KalenderWarna.emeraldDalam,
                KalenderWarna.emeraldGelap,
              ],
              stops: [0, 0.55, 1],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: KalenderWarna.emas, width: 1.3),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x38053D2E),
                  blurRadius: 14,
                  offset: Offset(0, 5)),
              BoxShadow(
                  color: Color(0x26F59E0B),
                  blurRadius: 9,
                  offset: Offset(0, 2)),
            ],
          ),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [kategori.color, KalenderWarna.emeraldGelap],
                ),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: KalenderWarna.emasMuda, width: 1.3),
                boxShadow: [
                  BoxShadow(
                      color: kategori.color.withValues(alpha: 0.5),
                      blurRadius: 9,
                      offset: const Offset(0, 3)),
                ],
              ),
              child: Icon(kategori.icon, color: Colors.white, size: 25),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                      child: Text(kategori.label.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: KalenderWarna.emasMuda,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7)),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [
                          KalenderWarna.emasMuda,
                          KalenderWarna.emas,
                        ]),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white70),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.hourglass_top_rounded,
                            size: 11, color: KalenderWarna.emeraldGelap),
                        const SizedBox(width: 3),
                        Text(kalenderHitungMundur(date),
                            style: const TextStyle(
                                color: KalenderWarna.emeraldGelap,
                                fontSize: 10,
                                fontWeight: FontWeight.w900)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 3),
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 2),
                  Row(children: [
                    const Icon(Icons.event_rounded,
                        size: 12, color: KalenderWarna.emasMuda),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(dateLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Color(0xFFD1FAE5), fontSize: 11)),
                    ),
                  ]),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
