/// Normalisasi nomor HP/WhatsApp Indonesia (perintah Sandi
/// 2026-12-19, data orang tua wali kelas).
///
/// Bentuk yang diterima: `0812-3456-7890`, `+62 812 3456 7890`,
/// `6281234567890`, `81234567890`. Hasil baku untuk server/WA:
/// `6281234567890` (tanpa +, tanpa spasi). Nomor tidak masuk akal
/// (terlalu pendek/panjang, bukan awalan seluler 628) ditolak
/// dengan null agar form bisa memberi pesan yang jelas.
class PhoneNumber {
  const PhoneNumber._();

  /// Kembalikan nomor baku `628...` atau null bila tidak valid.
  static String? normalize(String? raw) {
    var d = (raw ?? '').replaceAll(RegExp(r'\D'), '');
    if (d.isEmpty) return null;
    if (d.startsWith('0')) {
      d = '62${d.substring(1)}';
    } else if (d.startsWith('8')) {
      d = '62$d';
    }
    if (!d.startsWith('628')) return null;
    // Seluler Indonesia: 628 + 7..11 digit (total 10..14).
    if (d.length < 10 || d.length > 14) return null;
    return d;
  }

  static bool isValid(String? raw) => normalize(raw) != null;

  /// Tampilan ramah: `+62 812-3456-7890`. Nomor tidak valid
  /// dikembalikan apa adanya (trim) agar data lama tetap terlihat.
  static String format(String? raw) {
    final n = normalize(raw);
    if (n == null) return (raw ?? '').trim();
    final rest = n.substring(2); // 81234567890
    final buf = StringBuffer('+62 ');
    for (var i = 0; i < rest.length; i++) {
      if (i == 3 || i == 7) buf.write('-');
      buf.write(rest[i]);
    }
    return buf.toString();
  }

  /// Tautan chat WhatsApp, boleh dengan isi pesan sopan.
  static String? waLink(String? raw, {String? message}) {
    final n = normalize(raw);
    if (n == null) return null;
    final base = 'https://wa.me/$n';
    if (message == null || message.trim().isEmpty) return base;
    return '$base?text=${Uri.encodeComponent(message.trim())}';
  }

  /// Pesan kesalahan form, null bila nomor boleh disimpan
  /// (kosong boleh bila [required] false).
  static String? validate(String? raw, {bool required = false}) {
    final v = (raw ?? '').trim();
    if (v.isEmpty) {
      return required ? 'Nomor WhatsApp wajib diisi' : null;
    }
    if (normalize(v) == null) {
      return 'Nomor tidak valid. Contoh: 0812-3456-7890';
    }
    return null;
  }
}
