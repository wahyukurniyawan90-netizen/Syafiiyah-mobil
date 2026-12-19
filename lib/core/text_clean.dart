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
  s = s.replaceAll(
      RegExp(r'</(p|div|h[1-6]|tr|blockquote|section|article)>',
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

/// Parse tanggal server apa adanya (ISO / "yyyy-MM-dd HH:mm:ss").
DateTime? parseServerDate(dynamic raw) {
  final s = (raw ?? '').toString().trim();
  if (s.isEmpty || s == 'null') return null;
  return DateTime.tryParse(s.replaceFirst(' ', 'T'))?.toLocal();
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
  final base = DateFormat('EEE, d MMM yyyy', 'id_ID').format(d);
  if (!withTime || (d.hour == 0 && d.minute == 0)) return base;
  return '$base • ${DateFormat('HH.mm', 'id_ID').format(d)}';
}

const agendaDateKeys = [
  'start_at', 'date', 'tanggal', 'start_date', 'event_date', 'tgl',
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
        return d != null &&
            !DateTime(d.year, d.month, d.day).isBefore(today);
      })
      .toList()
    ..sort((a, b) => dateOfFields(a, agendaDateKeys)!
        .compareTo(dateOfFields(b, agendaDateKeys)!));
  return list;
}
