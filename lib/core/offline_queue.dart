import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Antrean offline sungguhan untuk kiriman guru (jurnal, presensi,
/// catatan generik). Item disimpan di SharedPreferences PER AKUN
/// (kunci memuat [OfflineQueue.accountKey]) agar antrean akun A
/// tidak pernah terlihat/terkirim dari akun B di HP yang sama.
///
/// Aturan penting:
/// - Tiap item punya idempotency key unik dan STABIL (tersimpan,
///   tidak berubah saat dicoba lagi), dikirim ke server sebagai
///   header `Idempotency-Key` + field `idempotency_key` di body
///   agar kirim ulang tidak membuat data dobel di server.
/// - Enqueue dengan key yang sama tidak mendobel: item lama
///   diperbarui isinya (mis. guru mengoreksi jurnal yang masih
///   antre), bukan ditambah baris baru.
/// - Sukses terkirim = item dihapus. Gagal = item tetap antre
///   dengan status + pesan error terakhir, terlihat di UI.
/// - Server belum menyediakan endpoint (404/405/501): status
///   `menunggu_server`, item TIDAK hilang dan TIDAK dicoba ulang
///   otomatis tanpa batas — hanya dikirim lagi saat pengguna
///   menekan "Kirim Sekarang" (flush paksa). Labelnya jujur di UI,
///   tidak pernah diklaim terkirim.
/// - BK DILARANG antre: data sensitif Rekam Siswa Bermasalah
///   tidak boleh tersimpan di HP (aturan AGENTS.md). Jenis `bk`
///   atau endpoint `/bk/...` ditolak mentah-mentah di sini,
///   siapa pun pemanggilnya.
class OfflineQueueKind {
  static const String jurnal = 'jurnal';
  static const String presensi = 'presensi';

  /// Catatan generik: endpoint + body bebas dari pemanggil
  /// (tetap bukan BK).
  static const String catatan = 'catatan';
}

class OfflineQueueStatus {
  /// Menunggu giliran / jaringan (offline, timeout, server 5xx).
  static const String menunggu = 'menunggu';

  /// Sedang dikirim saat ini.
  static const String mengirim = 'mengirim';

  /// Ditolak server (validasi 4xx dsb). Tetap antre, error tampil,
  /// pengguna bisa menghapus atau mengoreksi lalu kirim ulang.
  static const String gagal = 'gagal';

  /// Endpoint belum ada di server (404/405/501). Tersimpan agar
  /// tidak hilang, label jujur "menunggu server".
  static const String menungguServer = 'menunggu_server';

  static String label(String status) {
    switch (status) {
      case mengirim:
        return 'Sedang mengirim';
      case gagal:
        return 'Gagal terkirim';
      case menungguServer:
        return 'Menunggu server';
      default:
        return 'Menunggu terkirim';
    }
  }
}

/// Error kirim dari pengirim (ApiClient) yang membawa kode HTTP
/// agar antrean bisa mengklasifikasi status dengan jujur.
/// statusCode 0 = tidak terhubung/timeout (offline).
class OfflineQueueSendException implements Exception {
  final String message;
  final int statusCode;
  const OfflineQueueSendException(this.message, {this.statusCode = 0});

  @override
  String toString() => message;
}

/// Penolakan antrean (BK / antrean penuh). Bukan kegagalan jaringan.
class OfflineQueueRejected implements Exception {
  final String message;
  const OfflineQueueRejected(this.message);

  @override
  String toString() => message;
}

class OfflineQueueItem {
  final String idempotencyKey;
  final String kind;

  /// Judul manusiawi untuk daftar antrean, mis.
  /// "Jurnal Pemrograman Web • TKJ XI".
  String title;

  /// Path API relatif, mis. `/teacher/journals`.
  String endpoint;
  Map<String, dynamic> body;
  String status;
  final DateTime createdAt;
  DateTime updatedAt;
  int attempts;
  String lastError;

  OfflineQueueItem({
    required this.idempotencyKey,
    required this.kind,
    required this.title,
    required this.endpoint,
    required this.body,
    this.status = OfflineQueueStatus.menunggu,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.attempts = 0,
    this.lastError = '',
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'idempotency_key': idempotencyKey,
        'kind': kind,
        'title': title,
        'endpoint': endpoint,
        'body': body,
        'status': status,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'attempts': attempts,
        'last_error': lastError,
      };

  static OfflineQueueItem? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final m = Map<String, dynamic>.from(raw);
    final key = (m['idempotency_key'] ?? '').toString().trim();
    final kind = (m['kind'] ?? '').toString().trim();
    final endpoint = (m['endpoint'] ?? '').toString().trim();
    if (key.isEmpty || kind.isEmpty || endpoint.isEmpty) return null;
    // Jaring aman: item BK yang entah bagaimana tersimpan tidak
    // pernah dimuat kembali.
    if (OfflineQueue.isBk(kind: kind, endpoint: endpoint)) return null;
    var status = (m['status'] ?? OfflineQueueStatus.menunggu).toString();
    // Aplikasi tertutup saat mengirim: kembalikan ke menunggu agar
    // dicoba lagi (idempotency key sama, server tidak mendobel).
    if (status == OfflineQueueStatus.mengirim) {
      status = OfflineQueueStatus.menunggu;
    }
    return OfflineQueueItem(
      idempotencyKey: key,
      kind: kind,
      title: (m['title'] ?? 'Kiriman').toString(),
      endpoint: endpoint,
      body: m['body'] is Map
          ? Map<String, dynamic>.from(m['body'] as Map)
          : <String, dynamic>{},
      status: status,
      createdAt: DateTime.tryParse('${m['created_at'] ?? ''}'),
      updatedAt: DateTime.tryParse('${m['updated_at'] ?? ''}'),
      attempts: m['attempts'] is num ? (m['attempts'] as num).toInt() : 0,
      lastError: (m['last_error'] ?? '').toString(),
    );
  }
}

/// Hasil enqueue (+ percobaan kirim langsung bila diminta).
class OfflineQueueEnqueueResult {
  final OfflineQueueItem item;

  /// True bila item sudah terkirim dan terhapus dari antrean.
  final bool sent;

  const OfflineQueueEnqueueResult(this.item, {required this.sent});

  bool get waitingServer =>
      !sent && item.status == OfflineQueueStatus.menungguServer;
  bool get failed => !sent && item.status == OfflineQueueStatus.gagal;
}

/// Pengirim satu item ke server. Melempar [OfflineQueueSendException]
/// (atau error lain = dianggap offline/gagal sementara).
typedef OfflineQueueSender = Future<void> Function(OfflineQueueItem item);

class OfflineQueue extends ChangeNotifier {
  /// Penanda akun pemilik antrean (id/username). Kosong = tamu;
  /// layar guru selalu mengisi dari akun login.
  final String accountKey;
  final OfflineQueueSender? _sender;

  /// Batas antrean per akun agar status menunggu_server tidak
  /// menumpuk tanpa batas di HP.
  static const int maxItems = 100;

  final List<OfflineQueueItem> _items = [];
  bool _loaded = false;
  bool _flushing = false;

  OfflineQueue({required this.accountKey, OfflineQueueSender? sender})
      : _sender = sender;

  List<OfflineQueueItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get length => _items.length;
  bool get flushing => _flushing;

  int get waitingServerCount =>
      _items.where((i) => i.status == OfflineQueueStatus.menungguServer).length;

  String get _storageKey {
    final safe = accountKey.trim().isEmpty
        ? 'tamu'
        : accountKey.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return 'offline_queue_v1_$safe';
  }

  /// BK tidak boleh antre dalam bentuk apa pun.
  static bool isBk({required String kind, required String endpoint}) {
    final k = kind.trim().toLowerCase();
    if (k == 'bk' || k.startsWith('bk_') || k.startsWith('bk-')) return true;
    final path = endpoint.trim().toLowerCase();
    return path == '/bk' || path.startsWith('/bk/') || path.contains('/bk/');
  }

  /// Key stabil dari isi: kiriman yang sama persis (retry/ketuk
  /// dua kali) menghasilkan key sama sehingga dedupe; isi yang
  /// dikoreksi menghasilkan key baru. Hash FNV-1a sederhana,
  /// cukup untuk dedupe lokal + idempotency server.
  static String stableKey(String kind, Iterable<Object?> parts) {
    final raw = parts.map((p) => '${p ?? ''}').join('|');
    var hash = 0x811c9dc5;
    for (final unit in raw.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    var hash2 = 0x01000193;
    for (final unit in raw.codeUnits.reversed) {
      hash2 ^= unit;
      hash2 = (hash2 * 0x811c9dc5) & 0xffffffff;
    }
    return '$kind-${hash.toRadixString(16).padLeft(8, '0')}'
        '${hash2.toRadixString(16).padLeft(8, '0')}';
  }

  static String _randomKey(String kind) {
    final rand = Random.secure();
    final bytes = List<int>.generate(12, (_) => rand.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '$kind-${DateTime.now().microsecondsSinceEpoch}-$hex';
  }

  /// Penanda akun dari map user /auth/me: id > user_id > username
  /// > nis > nuptk > email (pola sama OfflineCache).
  static String accountKeyForUser(Map<String, dynamic>? user) {
    if (user == null) return '';
    for (final k in ['id', 'user_id', 'username', 'nis', 'nuptk', 'email']) {
      final v = (user[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return '';
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    _items.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final entry in decoded) {
            final item = OfflineQueueItem.fromJson(entry);
            if (item != null &&
                !_items.any((i) => i.idempotencyKey == item.idempotencyKey)) {
              _items.add(item);
            }
          }
        }
      } catch (_) {
        // Antrean rusak: mulai kosong, jangan menjatuhkan aplikasi.
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_items.map((i) => i.toJson()).toList()),
    );
  }

  bool containsKey(String idempotencyKey) =>
      _items.any((i) => i.idempotencyKey == idempotencyKey);

  /// Masukkan kiriman ke antrean lalu (bila [trySendNow] dan ada
  /// pengirim) langsung coba kirim — online langsung terkirim,
  /// offline tetap antre. Key sama = perbarui item lama, tidak dobel.
  Future<OfflineQueueEnqueueResult> enqueue({
    required String kind,
    required String title,
    required String endpoint,
    required Map<String, dynamic> body,
    String? idempotencyKey,
    bool trySendNow = true,
  }) async {
    if (isBk(kind: kind, endpoint: endpoint)) {
      throw const OfflineQueueRejected(
          'Catatan BK tidak boleh disimpan di antrean offline HP.');
    }
    if (!_loaded) await load();
    final key = (idempotencyKey ?? '').trim().isEmpty
        ? _randomKey(kind)
        : idempotencyKey!.trim();
    OfflineQueueItem item;
    final existingIndex = _items.indexWhere((i) => i.idempotencyKey == key);
    if (existingIndex >= 0) {
      item = _items[existingIndex];
      item.title = title;
      item.endpoint = endpoint;
      item.body = Map<String, dynamic>.from(body);
      item.updatedAt = DateTime.now();
      if (item.status == OfflineQueueStatus.gagal) {
        item.status = OfflineQueueStatus.menunggu;
        item.lastError = '';
      }
    } else {
      if (_items.length >= maxItems) {
        throw const OfflineQueueRejected(
            'Antrean offline penuh (100 kiriman). Kirim atau hapus '
            'antrean lama dulu.');
      }
      item = OfflineQueueItem(
        idempotencyKey: key,
        kind: kind,
        title: title,
        endpoint: endpoint,
        body: Map<String, dynamic>.from(body),
      );
      _items.add(item);
    }
    await _persist();
    notifyListeners();
    if (trySendNow && _sender != null) {
      await flush();
    }
    return OfflineQueueEnqueueResult(item, sent: !containsKey(key));
  }

  /// Coba kirim semua item yang menunggu/gagal. Item
  /// `menunggu_server` hanya dicoba bila [forceWaitingServer]
  /// (tombol Kirim Sekarang pengguna), agar endpoint yang belum
  /// ada tidak ditembak berulang-ulang otomatis.
  /// Mengembalikan jumlah item yang berhasil terkirim.
  Future<int> flush({
    OfflineQueueSender? sender,
    bool forceWaitingServer = false,
  }) async {
    final send = sender ?? _sender;
    if (send == null || _flushing) return 0;
    if (!_loaded) await load();
    _flushing = true;
    var sentCount = 0;
    try {
      for (final item in List<OfflineQueueItem>.from(_items)) {
        if (!_items.contains(item)) continue;
        final retryable = item.status == OfflineQueueStatus.menunggu ||
            item.status == OfflineQueueStatus.gagal ||
            (forceWaitingServer &&
                item.status == OfflineQueueStatus.menungguServer);
        if (!retryable) continue;
        item.status = OfflineQueueStatus.mengirim;
        item.attempts += 1;
        item.updatedAt = DateTime.now();
        await _persist();
        notifyListeners();
        try {
          await send(item);
          _items.remove(item);
          sentCount += 1;
        } on OfflineQueueSendException catch (e) {
          item.lastError = e.message;
          item.updatedAt = DateTime.now();
          if (e.statusCode == 404 ||
              e.statusCode == 405 ||
              e.statusCode == 501) {
            item.status = OfflineQueueStatus.menungguServer;
          } else if (e.statusCode == 0 || e.statusCode >= 500) {
            // Offline/timeout/server sibuk: tetap menunggu,
            // dicoba lagi pada flush berikutnya.
            item.status = OfflineQueueStatus.menunggu;
          } else {
            item.status = OfflineQueueStatus.gagal;
          }
        } catch (e) {
          item.lastError = e.toString();
          item.updatedAt = DateTime.now();
          item.status = OfflineQueueStatus.menunggu;
        }
        await _persist();
        notifyListeners();
      }
    } finally {
      _flushing = false;
      notifyListeners();
    }
    return sentCount;
  }

  /// Hapus satu item atas pilihan pengguna (mis. kiriman gagal
  /// yang sudah tidak relevan).
  Future<void> remove(String idempotencyKey) async {
    if (!_loaded) await load();
    _items.removeWhere((i) => i.idempotencyKey == idempotencyKey);
    await _persist();
    notifyListeners();
  }
}
