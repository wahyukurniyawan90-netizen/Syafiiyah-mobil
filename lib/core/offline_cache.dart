import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Cache offline sederhana: data terakhir dari server disimpan di HP
/// (shared_preferences) agar jadwal, dashboard, dan kartu pelajar tetap
/// bisa dibuka saat internet mati. Data ditandai waktu simpan agar UI
/// bisa menampilkan label "Offline • data terakhir ...".
class OfflineCache {
  OfflineCache._();

  static const _prefix = 'offline_cache_';
  static const _timeSuffix = '_saved_at';

  /// Simpan satu bagian data (Map/List) sebagai JSON.
  static Future<void> save(String key, dynamic data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefix$key', jsonEncode(data));
      await prefs.setString(
        '$_prefix$key$_timeSuffix',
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
      final raw = prefs.getString('$_prefix$key');
      if (raw == null || raw.isEmpty) return null;
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  /// Waktu data terakhir disimpan.
  static Future<DateTime?> savedAt(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$key$_timeSuffix');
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
      await prefs.remove('$_prefix$key');
      await prefs.remove('$_prefix$key$_timeSuffix');
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> loadMap(String key) async {
    final data = await load(key);
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }
}
