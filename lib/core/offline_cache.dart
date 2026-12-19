import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

/// Cache offline sederhana: data terakhir dari server disimpan di HP
/// (shared_preferences) agar jadwal, dashboard, dan kartu pelajar tetap
/// bisa dibuka saat internet mati. Data ditandai waktu simpan agar UI
/// bisa menampilkan label "Offline • data terakhir ...".
///
/// PER-AKUN (audit 2026-12-19): kunci di-namespace id/username akun
/// yang sedang login (ApiClient.currentUser) agar data akun A tidak
/// pernah tampil ke akun B di HP yang sama. Cache lama tanpa
/// namespace tidak lagi dibaca (dibersihkan [clearAll]).
/// Logout memanggil [clearAll] dari ApiClient.clearSession.
class OfflineCache {
  OfflineCache._();

  static const _prefix = 'offline_cache_';
  static const _timeSuffix = '_saved_at';

  /// Penanda akun saat ini: id > user_id > username > nis > email.
  static String _namespace() {
    final user = ApiClient.instance.currentUser;
    if (user == null) return '';
    for (final k in ['id', 'user_id', 'username', 'nis', 'nuptk', 'email']) {
      final v = (user[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') {
        return v.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      }
    }
    final student = user['student'];
    if (student is Map) {
      final nis = (student['nis'] ?? '').toString().trim();
      if (nis.isNotEmpty) return nis;
    }
    return '';
  }

  static String _key(String key) {
    final ns = _namespace();
    return ns.isEmpty ? '$_prefix$key' : '${_prefix}u_${ns}_$key';
  }

  /// Simpan satu bagian data (Map/List) sebagai JSON.
  /// Daftar kosong TIDAK menimpa cache non-kosong yang sudah ada:
  /// respons kosong sesaat dari server tidak boleh menghapus
  /// data offline terakhir yang masih berguna.
  static Future<void> save(String key, dynamic data) async {
    try {
      if (data is List && data.isEmpty) {
        final existing = await loadList(key);
        if (existing.isNotEmpty) return;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(key), jsonEncode(data));
      await prefs.setString(
        '${_key(key)}$_timeSuffix',
        DateTime.now().toIso8601String(),
      );
    } catch (_) {
      // Cache gagal tidak boleh mengganggu aplikasi.
    }
  }

  /// Ambil data cache; null bila belum pernah tersimpan/rusak.
  static Future<dynamic> load(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(key));
      if (raw == null || raw.isEmpty) return null;
      final data = jsonDecode(raw);
      // Kartu pelajar: NIS cache harus cocok akun yang login bila
      // keduanya ada — kartu orang lain jangan pernah tampil.
      if (key == 'digital_card' && data is Map && !_cardMatchesAccount(data)) {
        return null;
      }
      return data;
    } catch (_) {
      return null;
    }
  }

  static bool _cardMatchesAccount(Map data) {
    String nisOf(Map? m) {
      if (m == null) return '';
      for (final k in ['nis', 'nisn', 'student_nis', 'nomor_induk']) {
        final v = (m[k] ?? '').toString().trim();
        if (v.isNotEmpty && v != 'null') return v;
      }
      return '';
    }

    String nisDeep(Map? m) {
      final direct = nisOf(m);
      if (direct.isNotEmpty) return direct;
      final student = m?['student'];
      return student is Map
          ? nisOf(Map<String, dynamic>.from(student))
          : '';
    }

    final cardNis = nisDeep(data);
    final accountNis = nisDeep(ApiClient.instance.currentUser);
    if (cardNis.isEmpty || accountNis.isEmpty) return true;
    return cardNis == accountNis;
  }

  /// Waktu data terakhir disimpan.
  static Future<DateTime?> savedAt(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('${_key(key)}$_timeSuffix');
      return raw == null ? null : DateTime.tryParse(raw);
    } catch (_) {
      return null;
    }
  }

  static Future<List<dynamic>> loadList(String key) async {
    final data = await load(key);
    return data is List ? data : <dynamic>[];
  }

  static Future<void> remove(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(key));
      await prefs.remove('${_key(key)}$_timeSuffix');
    } catch (_) {}
  }

  /// Hapus SEMUA cache offline semua akun (dipanggil saat logout/
  /// clearSession) termasuk cache lama tanpa namespace.
  static Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys()) {
        if (k.startsWith(_prefix)) await prefs.remove(k);
      }
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> loadMap(String key) async {
    final data = await load(key);
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }
}
