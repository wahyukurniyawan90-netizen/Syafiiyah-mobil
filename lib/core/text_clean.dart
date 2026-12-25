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
  switch (s.toLowerCase().replaceAll(' ', '_').replaceAll('-', '_')) {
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
    case 'acc':
    case 'approve':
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
    case 'active':
    case 'aktif':
      return 'Aktif';
    case 'inactive':
    case 'nonaktif':
    case 'disabled':
      return 'Tidak aktif';
    case 'published':
    case 'issued':
    case 'terbit':
      return 'Terbit';
    case 'unpublished':
      return 'Belum terbit';
    case 'new':
    case 'baru':
      return 'Baru';
    case 'read':
    case 'dibaca':
      return 'Dibaca';
    case 'in_progress':
    case 'progress':
    case 'diproses':
      return 'Diproses';
    case 'submitted':
      return 'Sudah dikumpulkan';
    case 'graded':
      return 'Sudah dinilai';
    case 'locked':
      return 'Terkunci';
    case 'event':
      return 'Kegiatan';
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

/// Kategori aspirasi -> label Indonesia yang benar (tes Vivo
/// 2026-12-25: memilih "Umum" tampil "saran"). Server memakai
/// "saran" sebagai jenis generik aspirasi, bukan kategori yang
/// dipilih siswa, jadi ditampilkan kembali sebagai Umum.
/// Kategori tak dikenal ditampilkan apa adanya (huruf awal besar).
String categoryLabelId(dynamic raw) {
  final s = stripHtmlInline(raw);
  switch (s.toLowerCase().replaceAll(' ', '_').replaceAll('-', '_')) {
    case '':
    case 'null':
    case 'saran':
    case 'umum':
    case 'general':
    case 'common':
      return 'Umum';
    case 'kegiatan':
    case 'activity':
    case 'event':
      return 'Kegiatan';
    case 'fasilitas':
    case 'facility':
    case 'facilities':
      return 'Fasilitas';
    case 'kedisiplinan':
    case 'disiplin':
    case 'discipline':
      return 'Kedisiplinan';
    case 'kebersihan':
    case 'cleanliness':
    case 'cleaning':
      return 'Kebersihan';
    case 'lainnya':
    case 'other':
      return 'Lainnya';
    case 'akademik':
    case 'academic':
      return 'Akademik';
    case 'keagamaan':
    case 'religious':
      return 'Keagamaan';
    default:
      return s[0].toUpperCase() + s.substring(1);
  }
}

/// Nama tanpa pengulangan: server kadang mengirim nama pengaju
/// dobel ("AMELIA AMELIA", "Amelia Putri Amelia Putri") karena
/// nama + nama pengguna digabung. Kata berurutan yang sama dan
/// pengulangan separuh nama dibuang, ejaan asli dipertahankan.
String dedupeRepeatedName(dynamic raw) {
  var s = stripHtmlInline(raw);
  if (s.isEmpty) return s;
  // "Amelia (Amelia)" -> "Amelia".
  final paren = RegExp(r'^(.+?)\s*\(([^)]+)\)\s*$').firstMatch(s);
  if (paren != null &&
      paren.group(1)!.trim().toLowerCase() ==
          paren.group(2)!.trim().toLowerCase()) {
    s = paren.group(1)!.trim();
  }
  var words = s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  // Pengulangan utuh: separuh pertama == separuh kedua.
  while (words.length >= 2 && words.length.isEven) {
    final half = words.length ~/ 2;
    final a = words.sublist(0, half).join(' ').toLowerCase();
    final b = words.sublist(half).join(' ').toLowerCase();
    if (a != b) break;
    words = words.sublist(0, half);
  }
  // Kata sama berurutan: "AMELIA AMELIA" -> "AMELIA".
  final out = <String>[];
  for (final w in words) {
    if (out.isEmpty || out.last.toLowerCase() != w.toLowerCase()) out.add(w);
  }
  return out.join(' ');
}

/// Ringkasan pendek untuk judul: kalimat/klausa pertama, dipotong
/// di batas kata (tidak pernah di tengah kata).
String shortSummaryTitle(dynamic raw, {int maxWords = 7}) {
  final text = stripHtmlInline(raw);
  if (text.isEmpty) return '';
  var first = text.split(RegExp(r'[.!?\n]')).first.trim();
  if (first.isEmpty) first = text;
  final words = first.split(RegExp(r'\s+'));
  if (words.length <= maxWords) {
    return first.replaceAll(RegExp(r'[,;:]+$'), '').trim();
  }
  return '${words.take(maxWords).join(' ')}…';
}

/// Judul aspirasi yang tidak sama dengan isinya (tes Vivo
/// 2026-12-25: judul tampil sama persis isi). Judul asli server
/// dipakai bila memang beda dari isi; bila kosong/sama, judul
/// dibuat ringkasan pendek dari isi.
String aspirationTitleOf(Map m) {
  final body = cleanField(
      m, ['body', 'isi', 'description', 'content', 'message', 'aspirasi']);
  final title =
      cleanField(m, ['title', 'judul', 'subject', 'perihal', 'judul_aspirasi']);
  String norm(String v) =>
      v.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  if (title.isNotEmpty && norm(title) != norm(body)) return title;
  final summary = shortSummaryTitle(body);
  if (summary.isEmpty) return 'Aspirasi tanpa judul';
  // Isi sangat pendek: ringkasan == isi, beri awalan agar judul
  // tetap beda dari baris isi di bawahnya.
  if (norm(summary.replaceAll('…', '')) == norm(body)) {
    return 'Aspirasi: $summary';
  }
  return summary;
}

/// Cuplikan teks dipotong di batas kata + "…" (bukan ellipsis
/// Flutter yang bisa memotong kata terakhir di tengah).
String excerptAtWordBoundary(dynamic raw, {int maxChars = 140}) {
  final text = stripHtmlInline(raw);
  if (text.length <= maxChars) return text;
  var cut = text.substring(0, maxChars);
  final lastSpace = cut.lastIndexOf(' ');
  if (lastSpace > maxChars ~/ 2) cut = cut.substring(0, lastSpace);
  return '${cut.replaceAll(RegExp(r'[,;:\s]+$'), '')}…';
}

/// Isi materi dirapikan jadi paragraf utuh: baris yang terpotong
/// di tengah kalimat digabung lagi, paragraf panjang dipecah per
/// ±2 kalimat. Tidak ada kata yang dibuang/dipotong.
List<String> materialParagraphs(dynamic raw) {
  final text = stripHtml(raw);
  if (text.isEmpty) return const [];
  final blocks = text.split(RegExp(r'\n\s*\n'));
  final out = <String>[];
  for (final block in blocks) {
    final lines =
        block.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty);
    var para = '';
    for (final line in lines) {
      if (para.isEmpty) {
        para = line;
      } else if (RegExp(r'^[•\-\d]').hasMatch(line) ||
          RegExp(r'[.!?:]$').hasMatch(para)) {
        out.add(para);
        para = line;
      } else {
        // Baris lanjutan kalimat yang sama: gabung dengan spasi.
        para = '$para $line';
      }
    }
    if (para.isNotEmpty) out.add(para);
  }
  // Paragraf sangat panjang tanpa jeda: pecah per 2 kalimat agar
  // nyaman dibaca siswa, tetap utuh semua kalimatnya.
  final result = <String>[];
  for (final para in out) {
    if (para.length <= 320 || para.startsWith('•')) {
      result.add(para);
      continue;
    }
    final sentences = RegExp(r'[^.!?]+[.!?]*')
        .allMatches(para)
        .map((m) => m.group(0)!.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (sentences.length < 3) {
      result.add(para);
      continue;
    }
    for (var i = 0; i < sentences.length; i += 2) {
      result.add(sentences.skip(i).take(2).join(' '));
    }
  }
  return result;
}

/// Kunci data mentah server yang tidak boleh tampil ke pengguna:
/// id mentah, versi PHP/server, token, dsb. (tes Vivo 2026-12-25).
bool isHiddenRawField(String key) {
  final k = key.toLowerCase().trim();
  if (k == 'id' || k.endsWith('_id') || k.endsWith('_ids')) return true;
  const hidden = {
    'php_version', 'laravel_version', 'server_version', 'app_version_raw',
    'token', 'password', 'secret', 'qr_payload', 'created_by',
    'updated_by', 'deleted_at', 'remember_token',
  };
  return hidden.contains(k) ||
      k.contains('token') ||
      k.contains('password') ||
      k.endsWith('_version') && k != 'version';
}

/// Label Indonesia ramah untuk kunci field server.
String fieldLabelId(String key) {
  const labels = {
    'id': 'Nomor',
    'class_id': 'Kelas',
    'class_name': 'Kelas',
    'class': 'Kelas',
    'event': 'Kegiatan',
    'event_name': 'Nama kegiatan',
    'event_date': 'Tanggal kegiatan',
    'category': 'Kategori',
    'kategori': 'Kategori',
    'status': 'Status',
    'type': 'Jenis',
    'jenis': 'Jenis',
    'title': 'Judul',
    'name': 'Nama',
    'description': 'Keterangan',
    'note': 'Catatan',
    'date': 'Tanggal',
    'created_at': 'Dibuat',
    'updated_at': 'Diperbarui',
    'submitted_at': 'Dikumpulkan',
    'deadline': 'Tenggat',
    'score': 'Nilai',
    'final_score': 'Nilai akhir',
    'subject_name': 'Mata pelajaran',
    'teacher_name': 'Guru',
    'student_name': 'Siswa',
    'version': 'Versi',
    'role': 'Peran',
    'school_role': 'Peran',
    'is_active': 'Status aktif',
    'active': 'Status aktif',
    'username': 'Nama pengguna',
    'nis': 'NIS',
    'nisn': 'NISN',
    'phone': 'No. HP',
    'email': 'Email',
  };
  final k = key.toLowerCase().trim();
  final known = labels[k];
  if (known != null) return known;
  final words = k.replaceAll('_', ' ').trim();
  if (words.isEmpty) return key;
  return words[0].toUpperCase() + words.substring(1);
}

/// Nilai field diterjemahkan seperlunya (status/kategori/jenis/
/// peran/aktif), sisanya teks bersih apa adanya.
String fieldValueId(String key, dynamic raw) {
  final k = key.toLowerCase().trim();
  if (raw is bool) {
    if (k.contains('active')) return raw ? 'Aktif' : 'Tidak aktif';
    return raw ? 'Ya' : 'Tidak';
  }
  final text = stripHtmlInline(raw);
  if (text.isEmpty || text == 'null') return '-';
  if (k == 'status' || k.endsWith('_status') || k == 'state') {
    return statusLabelId(text);
  }
  if (k == 'category' || k == 'kategori') return categoryLabelId(text);
  if (k == 'type' || k == 'jenis' || k == 'event') {
    return statusLabelId(text) == text
        ? categoryLabelId(text)
        : statusLabelId(text);
  }
  if (k == 'role' || k == 'school_role') return roleLabelId(text);
  if ((k == 'is_active' || k == 'active') &&
      (text == '1' || text == '0' || text.toLowerCase() == 'true' ||
          text.toLowerCase() == 'false')) {
    return (text == '1' || text.toLowerCase() == 'true')
        ? 'Aktif'
        : 'Tidak aktif';
  }
  return text;
}

/// Peran server -> label Indonesia.
String roleLabelId(dynamic raw) {
  final s = stripHtmlInline(raw);
  switch (s.toLowerCase().replaceAll(' ', '_').replaceAll('-', '_')) {
    case 'student':
    case 'siswa':
      return 'Siswa';
    case 'teacher':
    case 'guru':
      return 'Guru';
    case 'admin':
    case 'administrator':
      return 'Admin';
    case 'principal':
    case 'kepala_sekolah':
    case 'kepsek':
      return 'Kepala Sekolah';
    case 'parent':
    case 'orang_tua':
    case 'wali_murid':
      return 'Orang Tua';
    case 'homeroom':
    case 'wali_kelas':
      return 'Wali Kelas';
    case 'ppl':
      return 'Peserta PPL';
    default:
      return s.isEmpty ? '-' : s;
  }
}
