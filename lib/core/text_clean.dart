import 'package:intl/intl.dart';

/// Pembersih teks bersama (perintah Sandi 2026-12-19): isi
/// pengumuman/agenda/berita dari server bisa berupa HTML
/// (`<p style=...><strong>...`) dan TIDAK boleh tampil mentah
/// di peran mana pun. Semua layar memakai helper ini.

const _entities = {
  'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'",
  'nbsp': ' ', 'hellip': '…', 'mdash': '—', 'ndash': '–',
  'lsquo': '‘', 'rsquo': '’', 'ldquo': '“', 'rdquo': '”',
  'laquo': '«', 'raquo': '»', 'copy': '©', 'reg': '®',
  'deg': '°', 'middot': '·', 'bull': '•', 'eacute': 'é',
  'egrave': 'è', 'agrave': 'à', 'ccedil': 'ç', 'uuml': 'ü',
  'ouml': 'ö', 'auml': 'ä', 'szlig': 'ß',
};

String _decodeEntities(String s) {
  return s.replaceAllMapped(
    RegExp(r'&(#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z][a-zA-Z0-9]+);'),
    (m) {
      final body = m.group(1)!;
      if (body.startsWith('#x') || body.startsWith('#X')) {
        final code = int.tryParse(body.substring(2), radix: 16);
        return code == null ? m.group(0)! : String.fromCharCode(code);
      }
      if (body.startsWith('#')) {
        final code = int.tryParse(body.substring(1));
        return code == null ? m.group(0)! : String.fromCharCode(code);
      }
      return _entities[body.toLowerCase()] ?? m.group(0)!;
    },
  );
}

/// HTML -> teks rapi: paragraf/baris baru dipertahankan,
/// daftar jadi butir "•", tag lain dibuang, entitas diterjemahkan.
String stripHtml(dynamic raw) {
  var s = (raw ?? '').toString();
  if (s.trim().isEmpty || s.trim() == 'null') return '';
  s = s.replaceAll(
      RegExp(r'<(script|style)[^>]*>.*?</\1>',
          caseSensitive: false, dotAll: true),
      ' ');
  s = s.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n');
  // Sel tabel dipisah spasi, baris tabel jadi baris baru —
  // tanpa ini "A</td><td>B" menyatu jadi "AB".
  s = s.replaceAll(RegExp(r'</t[dh]>', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'</tr>', caseSensitive: false), '\n');
  s = s.replaceAll(
      RegExp(r'</(p|div|h[1-6]|blockquote|section|article)>',
          caseSensitive: false),
      '\n\n');
  s = s.replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n• ');
  s = s.replaceAll(RegExp(r'</li>', caseSensitive: false), '');
  s = s.replaceAll(RegExp(r'<[^>]+>'), '');
  s = _decodeEntities(s);
  // Rapikan spasi: per baris trim, maks 1 baris kosong berurutan.
  final lines = s
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
      .toList();
  final out = <String>[];
  for (final l in lines) {
    if (l.isEmpty && (out.isEmpty || out.last.isEmpty)) continue;
    out.add(l);
  }
  while (out.isNotEmpty && out.last.isEmpty) {
    out.removeLast();
  }
  return out.join('\n').trim();
}

/// Versi 1 baris untuk kartu/daftar (paragraf digabung spasi).
String stripHtmlInline(dynamic raw) =>
    stripHtml(raw).replaceAll(RegExp(r'\s*\n\s*'), ' ').trim();

/// Ambil teks bersih pertama yang terisi dari beberapa field.
String cleanField(Map m, List<String> keys, [String fallback = '']) {
  for (final k in keys) {
    final v = stripHtmlInline(m[k]);
    if (v.isNotEmpty) return v;
  }
  return fallback;
}

/// Parse tanggal server apa adanya: ISO / "yyyy-MM-dd HH:mm:ss",
/// "dd/MM/yyyy" (boleh + jam), dan epoch detik/milidetik
/// (angka atau string angka panjang).
DateTime? parseServerDate(dynamic raw) {
  if (raw is num) return _epochDate(raw);
  final s = (raw ?? '').toString().trim();
  if (s.isEmpty || s == 'null') return null;
  // Epoch murni angka: >= 12 digit = milidetik, 9-11 = detik.
  if (RegExp(r'^\d{9,}$').hasMatch(s)) {
    final n = int.tryParse(s);
    if (n != null) return _epochDate(n);
  }
  final iso = DateTime.tryParse(s.replaceFirst(' ', 'T'));
  if (iso != null) return iso.toLocal();
  final m = RegExp(
          r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})(?:[ T](\d{1,2}):(\d{2})(?::(\d{2}))?)?$')
      .firstMatch(s);
  if (m != null) {
    final day = int.parse(m.group(1)!);
    final month = int.parse(m.group(2)!);
    final year = int.parse(m.group(3)!);
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final d = DateTime(year, month, day, int.tryParse(m.group(4) ?? '') ?? 0,
        int.tryParse(m.group(5) ?? '') ?? 0,
        int.tryParse(m.group(6) ?? '') ?? 0);
    // Tolak tanggal mustahil yang "digeser" DateTime (31/02).
    if (d.day != day || d.month != month) return null;
    return d;
  }
  return null;
}

DateTime? _epochDate(num n) {
  if (n <= 0) return null;
  final ms = n >= 100000000000 ? n.toInt() : (n * 1000).toInt();
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  // Buang epoch tak masuk akal (di luar 2000-2100).
  if (d.year < 2000 || d.year > 2100) return null;
  return d;
}

DateTime? dateOfFields(Map m, List<String> keys) {
  for (final k in keys) {
    final d = parseServerDate(m[k]);
    if (d != null) return d;
  }
  return null;
}

/// Tanggal Indonesia, mis. "Sab, 31 Okt 2026 • 07.00".
/// Jam 00.00 (tanggal saja) tidak ditampilkan.
String formatDateId(dynamic raw, {bool withTime = true}) {
  final d = raw is DateTime ? raw : parseServerDate(raw);
  if (d == null) return '';
  try {
    final base = DateFormat('EEE, d MMM yyyy', 'id_ID').format(d);
    if (!withTime || (d.hour == 0 && d.minute == 0)) return base;
    return '$base • ${DateFormat('HH.mm', 'id_ID').format(d)}';
  } catch (_) {
    // Locale id_ID belum diinisialisasi (tes/pratinjau): jangan
    // layar merah, tampilkan tanggal angka yang tetap jelas.
    final base = '${d.day}/${d.month}/${d.year}';
    if (!withTime || (d.hour == 0 && d.minute == 0)) return base;
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$base • $hh.$mm';
  }
}

const agendaDateKeys = [
  'start_at', 'date', 'tanggal', 'start_date', 'event_date', 'tgl',
  'scheduled_at', 'starts_at', 'begin_at', 'waktu_mulai',
];

const agendaEndKeys = [
  'end_at', 'end_date', 'tanggal_selesai', 'ends_at', 'finish_at',
  'selesai_at',
];

/// Agenda dashboard: HANYA mendatang (tanggal >= hari ini),
/// urut terdekat dulu. Agenda tanpa tanggal tidak ditampilkan
/// di dashboard (tetap bisa dilihat di kalender/daftar agenda).
List<Map<String, dynamic>> upcomingAgenda(List<dynamic> items,
    {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final list = items
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .where((m) {
        final d = dateOfFields(m, agendaDateKeys);
        if (d == null) return false;
        if (!DateTime(d.year, d.month, d.day).isBefore(today)) return true;
        // Acara multi-hari yang SEDANG berlangsung (mulai kemarin,
        // selesai besok) tetap tampil, bukan hilang dari dashboard.
        final end = dateOfFields(m, agendaEndKeys);
        return end != null &&
            !DateTime(end.year, end.month, end.day).isBefore(today);
      })
      .toList()
    ..sort((a, b) => dateOfFields(a, agendaDateKeys)!
        .compareTo(dateOfFields(b, agendaDateKeys)!));
  return list;
}

/// Nilai akhir dari semua kunci yang pernah dipakai server.
/// Satu helper bersama agar dashboard/modul/laporan/orang tua
/// tidak beda kesimpulan "belum ada nilai".
num? gradeValueOf(Map m) {
  for (final k in ['akhir', 'final_grade', 'nilai', 'score', 'value']) {
    final v = m[k];
    if (v is num) return v;
    final parsed = num.tryParse((v ?? '').toString().replaceAll(',', '.'));
    if (parsed != null) return parsed;
  }
  return null;
}

/// Label status/jenis Inggris server -> Indonesia (tes Vivo
/// 2026-12-25: "waiting", "permit", "pending" tampil mentah).
/// Tak dikenal: tampil apa adanya, tidak dikarang.
String statusLabelId(dynamic raw) {
  final s = (raw ?? '').toString().trim();
  switch (s.toLowerCase().replaceAll(' ', '_')) {
    case 'waiting':
    case 'pending':
    case 'requested':
    case 'menunggu':
      return 'Menunggu';
    case 'permit':
    case 'izin_keperluan':
      return 'Izin keperluan';
    case 'sick':
      return 'Sakit';
    case 'present':
      return 'Hadir';
    case 'absent':
    case 'alpha':
      return 'Alpa';
    case 'late':
      return 'Terlambat';
    case 'approved':
    case 'accepted':
      return 'Disetujui';
    case 'rejected':
      return 'Ditolak';
    case 'cancelled':
    case 'canceled':
      return 'Dibatalkan';
    case 'completed':
    case 'done':
      return 'Selesai';
    case 'draft':
      return 'Draf';
    case 'other':
      return 'Lainnya';
    case '':
    case 'null':
      return '-';
    default:
      return s;
  }
}

/// Nama mapel + kode tanpa dobel: server kadang mengirim
/// nama "TJKN (TJKN)" atau nama=kode, lalu aplikasi menambah
/// "(TJKN)" lagi. Hasil satu kode saja.
String subjectLabelNoDup(String name, String code) {
  var n = name.trim();
  final c = code.trim();
  if (c.isEmpty) return n;
  // Buang "(KODE)" di ujung nama bila sama dengan kode.
  final m = RegExp(r'\s*\(([^)]+)\)\s*$').firstMatch(n);
  if (m != null && m.group(1)!.trim().toUpperCase() == c.toUpperCase()) {
    n = n.substring(0, m.start).trim();
  }
  if (n.isEmpty || n.toUpperCase() == c.toUpperCase()) return c;
  return '$n ($c)';
}
