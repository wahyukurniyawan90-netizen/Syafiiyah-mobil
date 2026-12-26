import 'dart:async';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fcm_service.dart';
import 'json_value.dart';
import 'bk_policy.dart';
import 'osis_policy.dart';
import 'parent_contact_policy.dart';
import 'offline_queue.dart';
import 'role_markers.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, {this.statusCode = 0});

  @override
  String toString() => message;
}

class ApiClient {
  static const String baseUrl =
      'https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1';
  static const String webCbtUrl = 'https://cbt.smksalafiyahsyafiiyah.sch.id';
  static const String schoolWebUrl = 'https://smksalafiyahsyafiiyah.sch.id';

  /// Normalisasi URL media dari API: path relatif digabung domain CBT,
  /// URL absolut dibiarkan apa adanya. Kosong/null menjadi ''.
  static String resolveMediaUrl(String? raw) {
    final url = (raw ?? '').trim();
    if (url.isEmpty) return '';
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (url.startsWith('//')) return 'https:$url';
    return '$webCbtUrl/${url.replaceFirst(RegExp(r'^/+'), '')}';
  }

  static final ApiClient instance = ApiClient._internal();
  ApiClient._internal();

  static const _vault = MethodChannel('safiyah/session');
  static const _kAccessToken = 'smk_access_token';
  static const _kRefreshToken = 'smk_refresh_token';
  static const _kUserJson = 'smk_user_json';
  static const _kDeviceId = 'smk_device_id';
  static const _kBiometricLocked = 'smk_biometric_locked';

  String? _accessToken;
  String? _refreshToken;

  /// Cache GET singkat + dedupe request sama (Sandi 2026-12-20:
  /// pindah menu lambat/delay). Pindah menu dalam 60 detik tidak
  /// menembak server lagi; request GET sama yang bersamaan hanya
  /// satu yang jalan. Data sensitif BK TIDAK dicache. Cache
  /// dibersihkan saat login/logout/ganti sesi dan sesudah
  /// POST/PUT/DELETE berhasil, jadi data tidak basi sesudah ubah.
  static const Duration getCacheTtl = Duration(seconds: 60);
  final http.Client _http = http.Client();
  final _getCache = <String, _GetCacheEntry>{};
  final _inFlightGets = <String, Future<dynamic>>{};

  @visibleForTesting
  static bool shouldCacheGetPath(String path) => !path.startsWith('/bk');

  /// Registrasi perangkat/auth bukan ubahan data tampilan; jangan
  /// menghapus cache GET Beranda/OSIS yang baru termuat.
  @visibleForTesting
  static bool shouldClearGetCacheAfterWrite(String path) =>
      path != '/devices' && !path.startsWith('/auth/');

  void _clearGetCache() {
    _getCache.clear();
    _inFlightGets.clear();
  }

  static dynamic _cloneJson(dynamic v) =>
      v == null ? null : jsonDecode(jsonEncode(v));

  Map<String, dynamic>? _cachedUser;
  Future<bool>? _refreshing;
  int _session = 0;
  bool _biometricLocked = false;
  bool get biometricLocked => _biometricLocked;

  Map<String, dynamic>? get currentUser => _cachedUser;
  String get currentRole {
    final r = (_cachedUser?['role'] ?? 'siswa').toString().toLowerCase();
    // Alias peran orang tua dari server disamakan jadi satu nama.
    if (r == 'wali_murid' || r == 'parent' || r == 'orangtua') {
      return 'orang_tua';
    }
    if (r == 'peserta_ppl' || r == 'magang' || r == 'intern') {
      return 'ppl';
    }
    if (r == 'wali_kelas' || r == 'teacher' || r == 'guru_kelas') {
      return 'guru';
    }
    if (r == 'student' || r == 'murid') return 'siswa';
    if (r == 'principal' || r == 'kepsek') return 'kepala_sekolah';
    return r;
  }

  bool get isParent => currentRole == 'orang_tua';

  /// Admin atau kepala sekolah (school_role kepala_sekolah pada
  /// akun guru, atau role kepala_sekolah langsung dari server).
  bool get isAdminOrPrincipal =>
      currentRole == 'admin' || RoleMarkers.isPrincipal(_cachedUser);

  /// Data orang tua: siswa tidak boleh edit/hapus; orang tua hanya
  /// usul; wali kelas kelasnya + admin yang isi/edit langsung.
  bool get canEditParentContact =>
      ParentContactPolicy.canEditDirect(_cachedUser);
  bool get canProposeParentContact =>
      ParentContactPolicy.canPropose(_cachedUser);

  /// Guru yang ditunjuk guru pamong/pendamping PPL: menu Guru
  /// Pamong muncul otomatis hanya untuk akun ini.
  bool get isPplMentor => RoleMarkers.isPplMentor(_cachedUser);
  int get pplMenteeCount => RoleMarkers.pplMenteeCount(_cachedUser);
  int get pplPendingCount => RoleMarkers.pplPendingCount(_cachedUser);

  /// Siswa pengurus OSIS (penanda lama, khusus siswa).
  bool get isOsisStudent => RoleMarkers.isOsisStudent(_cachedUser, currentRole);

  /// Hak OSIS per jabatan (audit 2026-12-20): siswa berpenanda,
  /// guru pembina berpenanda, admin berpenanda/admin_sistem.
  /// Bukan OSIS = tidak ada menu; hak tambah mengikuti jabatan
  /// (lihat OsisPolicy), bukan biner semua pengurus bisa semua.
  OsisAccess get osisAccess => OsisPolicy.access(_cachedUser, currentRole);
  bool get canAccessOsis => osisAccess.canView;
  String get osisRoleLabel {
    final access = osisAccess;
    return access.canView
        ? access.label
        : RoleMarkers.osisRoleLabel(_cachedUser);
  }

  /// Rekam Siswa Bermasalah/BK: hanya guru BK, wali kelas,
  /// kepala sekolah, admin. Siswa/orang tua tidak pernah.
  bool get canAccessBk => BkPolicy.canAccess(_cachedUser, currentRole);
  String get bkRoleLabel => BkPolicy.roleLabel(_cachedUser, currentRole);
  bool get isLoggedIn => _accessToken != null && _accessToken!.isNotEmpty;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _biometricLocked = prefs.getBool(_kBiometricLocked) ?? false;
    try {
      final saved = await _vault.invokeMethod<String>('read');
      if (saved != null) {
        final tokens = jsonDecode(saved);
        _accessToken = tokens[0];
        _refreshToken = tokens[1];
      } else {
        _accessToken = prefs.getString(_kAccessToken);
        _refreshToken = prefs.getString(_kRefreshToken);
        if (_accessToken != null)
          await _vault.invokeMethod<void>(
              'write', jsonEncode([_accessToken, _refreshToken]));
      }
      await prefs.remove(_kAccessToken);
      await prefs.remove(_kRefreshToken);
    } catch (_) {
      _accessToken = null;
      _refreshToken = null;
      return;
    }
    final rawUser = prefs.getString(_kUserJson);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        _cachedUser = Map<String, dynamic>.from(jsonDecode(rawUser));
      } catch (_) {
        _cachedUser = null;
      }
    }
  }

  Future<String> _getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString(_kDeviceId);
    if (id == null || id.isEmpty) {
      final rand = Random.secure();
      final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
      id =
          'safiyah-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
      await prefs.setString(_kDeviceId, id);
    }
    return id;
  }

  Future<String> getAppVersionString() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version}+${info.buildNumber}';
    } catch (_) {
      return '2.5.0+250';
    }
  }

  Future<int> getBuildNumber() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return int.tryParse(info.buildNumber) ?? 250;
    } catch (_) {
      return 250;
    }
  }

  Future<void> _saveSession({
    required String accessToken,
    required String refreshToken,
    Map<String, dynamic>? user,
  }) async {
    _clearGetCache();
    await _vault.invokeMethod<void>(
        'write', jsonEncode([accessToken, refreshToken]));
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    final prefs = await SharedPreferences.getInstance();
    _biometricLocked = false;
    await prefs.remove(_kBiometricLocked);
    // Cache offline per-akun tidak boleh terbaca akun berikutnya
    // di HP yang sama (kartu pelajar/draf saran/kontak lama).
    for (final k in prefs
        .getKeys()
        .where((k) => k.startsWith('offline_cache_'))
        .toList()) {
      await prefs.remove(k);
    }

    if (user != null) {
      _cachedUser = user;
      await prefs.setString(_kUserJson, jsonEncode(user));
    }
  }

  Future<void> clearSession() async {
    _clearGetCache();
    _session++;
    _refreshing = null;
    _accessToken = null;
    _refreshToken = null;
    _cachedUser = null;
    await _vault.invokeMethod<void>("clear");
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccessToken);
    await prefs.remove(_kRefreshToken);
    await prefs.remove(_kUserJson);
    _biometricLocked = false;
    await prefs.remove(_kBiometricLocked);
  }

  /// Kunci sesi yang masih tersimpan: halaman login tampil dengan
  /// tombol sidik jari/Face ID, kata sandi tetap bisa dipakai.
  /// Ini bukan logout penuh (sesi tidak dicabut di server).
  Future<void> lockForBiometricLogin() async {
    _biometricLocked = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricLocked, true);
  }

  Future<void> unlockBiometric() async {
    _biometricLocked = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kBiometricLocked);
  }

  Map<String, String> _headers(
      {bool auth = true, Map<String, String>? extraHeaders}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (extraHeaders != null) ...extraHeaders,
    };
    if (auth && _accessToken != null && _accessToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }
    return headers;
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    bool allowRetry = true,
    int timeoutSeconds = 35,
    Map<String, String>? extraHeaders,
  }) async {
    if (method != 'GET' || !shouldCacheGetPath(path)) {
      final data = await _requestNetwork(method, path,
          body: body,
          query: query,
          auth: auth,
          allowRetry: allowRetry,
          timeoutSeconds: timeoutSeconds,
          extraHeaders: extraHeaders);
      if (method != 'GET' && shouldClearGetCacheAfterWrite(path)) {
        _getCache.clear();
      }
      return data;
    }
    final q = query == null || query.isEmpty
        ? ''
        : (query.keys.toList()..sort()).map((k) => '$k=${query[k]}').join('&');
    final key = '$_session|$auth|$path?$q';
    final hit = _getCache[key];
    if (hit != null && DateTime.now().isBefore(hit.expiresAt)) {
      return _cloneJson(hit.data);
    }
    final running = _inFlightGets[key];
    if (running != null) return _cloneJson(await running);
    final future = _requestNetwork(method, path,
        body: body,
        query: query,
        auth: auth,
        allowRetry: allowRetry,
        timeoutSeconds: timeoutSeconds,
        extraHeaders: extraHeaders);
    _inFlightGets[key] = future;
    try {
      final data = await future;
      _getCache[key] =
          _GetCacheEntry(_cloneJson(data), DateTime.now().add(getCacheTtl));
      return data;
    } finally {
      if (identical(_inFlightGets[key], future)) _inFlightGets.remove(key);
    }
  }

  Future<dynamic> _requestNetwork(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    bool allowRetry = true,
    int timeoutSeconds = 35,
    Map<String, String>? extraHeaders,
  }) async {
    final sentToken = _accessToken;
    final session = _session;
    var uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }

    http.Response res;
    try {
      if (method == 'GET') {
        res = await _http.get(uri, headers: _headers(auth: auth, extraHeaders: extraHeaders))
            .timeout(const Duration(seconds: 25));
      } else if (method == 'POST') {
        res = await _http.post(
              uri,
              headers: _headers(auth: auth, extraHeaders: extraHeaders),
              body: jsonEncode(body ?? <String, dynamic>{}),
            )
            .timeout(Duration(seconds: timeoutSeconds));
      } else if (method == 'PUT') {
        res = await _http.put(uri,
                headers: _headers(auth: auth, extraHeaders: extraHeaders),
                body: jsonEncode(body ?? <String, dynamic>{}))
            .timeout(Duration(seconds: timeoutSeconds));
      } else if (method == 'PATCH') {
        // Aspirasi OSIS mengubah status lewat PATCH; tanpa cabang
        // ini permintaan selalu gagal sebelum sampai server.
        res = await _http.patch(uri,
                headers: _headers(auth: auth, extraHeaders: extraHeaders),
                body: jsonEncode(body ?? <String, dynamic>{}))
            .timeout(Duration(seconds: timeoutSeconds));
      } else if (method == 'DELETE') {
        res = await _http.delete(uri,
                headers: _headers(auth: auth, extraHeaders: extraHeaders))
            .timeout(const Duration(seconds: 25));
      } else {
        throw ApiException('Metode HTTP tidak didukung: $method');
      }
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
          'Koneksi ke server sekolah timeout. Periksa jaringan Anda.');
    } catch (e) {
      throw ApiException('Tidak dapat terhubung ke server sekolah.');
    }

    if (res.statusCode == 401 && auth && allowRetry && _refreshToken != null) {
      final refreshed = sentToken != _accessToken || await _tryRefreshToken();
      if (refreshed && session == _session && isLoggedIn) {
        return _requestNetwork(
          method,
          path,
          body: body,
          query: query,
          auth: auth,
          allowRetry: false,
          timeoutSeconds: timeoutSeconds,
          extraHeaders: extraHeaders,
        );
      }
    }

    Map<String, dynamic> decoded;
    try {
      var rawBody = res.body.trim();
      if (!rawBody.startsWith('{') && !rawBody.startsWith('[')) {
        final start = rawBody.indexOf('{');
        final end = rawBody.lastIndexOf('}');
        if (start >= 0 && end > start)
          rawBody = rawBody.substring(start, end + 1);
      }
      final parsed = jsonDecode(rawBody);
      decoded = parsed is Map<String, dynamic>
          ? parsed
          : <String, dynamic>{'success': res.statusCode < 300, 'data': parsed};
    } catch (_) {
      throw ApiException(
        'Respons server tidak valid (HTTP ${res.statusCode})',
        statusCode: res.statusCode,
      );
    }

    final ok = jsonBool(decoded['success']) ||
        (res.statusCode >= 200 &&
            res.statusCode < 300 &&
            decoded['success'] == null);

    if (!ok) {
      var msg = (decoded['message'] ?? decoded['error'] ?? 'Permintaan gagal')
          .toString();
      // Sudah login tapi server menolak peran ini (mis. PPL
      // membuka endpoint siswa): jangan tampil "Tidak
      // terautentikasi" yang membingungkan (tes Vivo PPL).
      if ((res.statusCode == 401 || res.statusCode == 403) &&
          auth &&
          isLoggedIn &&
          !path.startsWith('/auth/')) {
        msg = 'Menu ini belum dibuka server untuk peran Anda. '
            'Bukan salah kata sandi — bila menu ini seharusnya '
            'bisa Anda pakai, hubungi admin sekolah. ($msg)';
      }
      throw ApiException(msg, statusCode: res.statusCode);
    }

    return decoded['data'];
  }

  Future<bool> _tryRefreshToken() => _refreshing ??= _refresh(_session);

  Future<bool> _refresh(int session) async {
    try {
      final uri = Uri.parse('$baseUrl/auth/refresh');
      final res = await _http.post(
            uri,
            headers: _headers(auth: false),
            body: jsonEncode({'refresh_token': _refreshToken}),
          )
          .timeout(const Duration(seconds: 15));
      if (session != _session) return false;
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map &&
            jsonBool(decoded['success']) &&
            decoded['data'] is Map) {
          final data = Map<String, dynamic>.from(decoded['data']);
          final newAccess = data['access_token']?.toString();
          final newRefresh =
              data['refresh_token']?.toString() ?? _refreshToken!;
          if (newAccess != null && newAccess.isNotEmpty) {
            await _saveSession(
              accessToken: newAccess,
              refreshToken: newRefresh,
              user: data['user'] is Map
                  ? Map<String, dynamic>.from(data['user'])
                  : null,
            );
            return true;
          }
        }
      }
    } catch (_) {
      // Ignore refresh failure
    } finally {
      if (session == _session) _refreshing = null;
    }
    return false;
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    final deviceId = await _getOrCreateDeviceId();
    final appVersion = await getAppVersionString();
    final data = await _request(
      'POST',
      '/auth/login',
      auth: false,
      body: {
        'username': username.trim(),
        'password': password,
        'device_name': defaultTargetPlatform == TargetPlatform.android
            ? 'Android Device'
            : 'Syafiiyah Mobile Client',
        'device_id': deviceId,
        'app_version': appVersion,
      },
    );

    final map = Map<String, dynamic>.from(data as Map);
    await _saveSession(
      accessToken: map['access_token'].toString(),
      refreshToken: map['refresh_token'].toString(),
      user: map['user'] is Map ? Map<String, dynamic>.from(map['user']) : null,
    );
    // Daftarkan token push HP ini ke server; gagal push tidak
    // boleh menggagalkan login.
    FcmService.start();
    return map;
  }

  Future<Map<String, dynamic>> fetchMe() async {
    final data = await _request('GET', '/auth/me');
    final map = Map<String, dynamic>.from(data as Map);
    _cachedUser = map;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUserJson, jsonEncode(map));
    return map;
  }

  Future<void> logout() async {
    try {
      if (_refreshToken != null) {
        await _request(
          'POST',
          '/auth/logout',
          body: {'refresh_token': _refreshToken},
          allowRetry: false,
        );
      }
    } catch (_) {
      // Always clear local session even if offline
    } finally {
      await clearSession();
      FcmService.resetForLogout();
    }
  }

  Future<Map<String, dynamic>> getDashboard() async {
    final data = await _request('GET', '/dashboard');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<dynamic>> getAnnouncements() async {
    final data = await _request('GET', '/announcements');
    return _listOf(data);
  }

  Future<List<dynamic>> getAgenda() async {
    final data = await _request('GET', '/agenda');
    return _listOf(data);
  }

  /// Tandai tanggal Kalender Sekolah (admin/kepala sekolah saja,
  /// server penegak 403). Kategori: ujian, ulangan, rekreasi,
  /// religi, libur, kegiatan. Rentang tanggal didukung.
  Future<void> saveKalenderAcara({
    int? id,
    required String title,
    required String eventCategory,
    required DateTime startAt,
    required DateTime endAt,
    String location = '',
    String description = '',
  }) async {
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:00';
    await _request('POST', '/kalender-acara', body: {
      if (id != null) 'id': id,
      'title': title,
      'event_category': eventCategory,
      'start_at': fmt(startAt),
      'end_at': fmt(endAt),
      'location': location,
      'description': description,
    });
  }

  Future<void> deleteKalenderAcara(int id) async {
    await _request('POST', '/kalender-acara/$id/hapus');
  }

  /// Modul Ajar guru (keputusan Sandi 2026-12-21).
  Future<Map<String, dynamic>> getModulAjar() async {
    final data = await _request('GET', '/modul-ajar');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<int> saveModulAjar(Map<String, dynamic> body) async {
    final data = await _request('POST', '/modul-ajar', body: body);
    return int.tryParse('${(data as Map)['id']}') ?? 0;
  }

  /// Draf Modul Ajar dari Gemini AI di server sekolah.
  Future<Map<String, dynamic>> modulAjarDrafAi({
    required int idMapel,
    required int idKelas,
    required String namaMapel,
    required String kelas,
    required String topik,
    String tujuan = '',
  }) async {
    final data = await _request('POST', '/modul-ajar/draf-ai', body: {
      'id_mapel': idMapel,
      'id_kelas': idKelas,
      'nama_mapel': namaMapel,
      'kelas': kelas,
      'topik': topik,
      'tujuan': tujuan,
    });
    return Map<String, dynamic>.from((data as Map)['draft'] as Map);
  }

  /// Saran topik Modul Ajar dari Gemini AI di server: urutan bab
  /// sesuai mapel+kelas, modul yang sudah ada, dan jurnal terakhir.
  Future<List<Map<String, dynamic>>> modulAjarSaranTopik({
    required int idMapel,
    required int idKelas,
    required String namaMapel,
    required String kelas,
  }) async {
    final data = await _request('POST', '/modul-ajar/saran-topik', body: {
      'id_mapel': idMapel,
      'id_kelas': idKelas,
      'nama_mapel': namaMapel,
      'kelas': kelas,
    });
    final list = (data as Map)['suggestions'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> deleteModulAjar(int id) async {
    await _request('POST', '/modul-ajar/$id/hapus', body: const {});
  }

  /// HTML cetak modul (sampul buku) diambil dengan token login,
  /// lalu dibagikan/disimpan sebagai berkas HTML siap cetak PDF.
  Future<String> getModulAjarPrintHtml(int id) async {
    final res = await _http.get(Uri.parse('$baseUrl/modul-ajar/$id/cetak'),
            headers: _headers(auth: true))
        .timeout(const Duration(seconds: 25));
    if (res.statusCode >= 300) {
      throw ApiException('Gagal mengambil berkas cetak modul',
          statusCode: res.statusCode);
    }
    return res.body;
  }

  Future<Map<String, dynamic>> getSchoolSchedule({String? date}) async {
    final data = await _request(
      'GET',
      '/school-schedule',
      query: date != null ? {'date': date} : null,
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<dynamic>> getSchedule() async {
    final data = await _request('GET', '/schedule');
    return _listOf(data);
  }

  Future<List<dynamic>> getGrades() async {
    final data = await _request('GET', '/grades');
    return _listOf(data);
  }

  Future<List<dynamic>> getMaterials() async {
    final data = await _request('GET', '/materials');
    return _listOf(data);
  }

  /// Ruang kerja Materi Ajar guru: pasangan kelas-mapel yang
  /// diampu + materi milik guru (GET /teacher/material-workspace).
  Future<Map<String, dynamic>> getTeacherMaterialWorkspace() async {
    final data = await _request('GET', '/teacher/material-workspace');
    return Map<String, dynamic>.from(data as Map);
  }

  /// Buat materi baru (POST /teacher/materials).
  Future<int> createTeacherMaterial(Map<String, dynamic> body) async {
    final data = await _request('POST', '/teacher/materials', body: body);
    if (data is Map) {
      return int.tryParse('${data['id'] ?? data['id_materi']}') ?? 0;
    }
    return 0;
  }

  /// Edit materi milik sendiri (POST /teacher/materials/{id}).
  Future<void> updateTeacherMaterial(
      int id, Map<String, dynamic> body) async {
    await _request('POST', '/teacher/materials/$id', body: body);
  }

  /// Buat Tugas & PR guru (POST /teacher/tasks). Server hanya
  /// menerima pasangan kelas-mapel ampuan guru itu.
  Future<int> createTeacherTask(Map<String, dynamic> body) async {
    final data = await _request('POST', '/teacher/tasks', body: body);
    if (data is Map) return int.tryParse('${data['id']}') ?? 0;
    return 0;
  }

  Future<List<dynamic>> getTasks() async {
    final data = await _request('GET', '/tasks');
    return _listOf(data);
  }

  Future<dynamic> getAttendance() async {
    return _request('GET', '/attendance');
  }

  Future<List<dynamic>> getExams() async {
    final data = await _request('GET', '/exams');
    return _listOf(data);
  }

  /// Bank Soal CBT (patch server lokal 2026-12-23, belum deploy):
  /// detail+preview soal, tambah/edit, hapus, draf AI Gemini.
  /// Server menolak 403 bank di luar mapel ampunan guru biasa;
  /// admin/kepala sekolah semua. Sebelum patch diterapkan,
  /// panggilan ini gagal dan UI menampilkan pesan jujur menunggu.
  Future<Map<String, dynamic>> getBankSoalDetail(int id) async {
    final data = await _request('GET', '/bank-soal/$id');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<int> saveBankSoal(Map<String, dynamic> body) async {
    final data = await _request('POST', '/bank-soal', body: body);
    return int.tryParse('${(data as Map)['id']}') ?? 0;
  }

  Future<void> deleteBankSoal(int id) async {
    await _request('POST', '/bank-soal/$id/hapus', body: const {});
  }

  Future<Map<String, dynamic>> bankSoalDrafAi({
    required int idMapel,
    required String namaMapel,
    required String topik,
    int jumlah = 10,
  }) async {
    final data = await _request('POST', '/bank-soal/draf-ai', body: {
      'id_mapel': idMapel,
      'nama_mapel': namaMapel,
      'topik': topik,
      'jumlah': jumlah,
    });
    return Map<String, dynamic>.from((data as Map)['draft'] as Map);
  }

  /// ==========================================================
  /// BELAJAR MANDIRI (bab berurutan + materi + kuis per mapel)
  /// ==========================================================
  /// Siswa belajar bab demi bab: baca materi, tandai selesai,
  /// kerjakan kuis, lulus KKM membuka bab berikutnya (mode
  /// kunci berurutan). Guru membuat bab/materi/soal untuk
  /// kelas-mapel ampuannya, dibantu draf AI, dan memantau
  /// kemajuan tiap anak. Semua bacaan memakai jsonMap/
  /// jsonMapList agar bentuk angka/flag server (1/"1") aman.

  /// Katalog mapel siswa + kemajuan tiap mapel.
  /// GET /belajar-mandiri/catalog -> data list
  /// {subject_id, subject_name, subject_code, teacher_name,
  ///  total_bab, bab_selesai, progress_pct}.
  Future<List<Map<String, dynamic>>> getBelajarMandiriCatalog() async {
    final data = await _request('GET', '/belajar-mandiri/catalog');
    return jsonMapList(_listOf(data));
  }

  /// Bab-bab satu mapel untuk siswa (soal TANPA kunci jawaban).
  /// GET /belajar-mandiri/subjects/{id}/chapters -> data
  /// {subject:{...}, chapters:[{id, title, description, order,
  /// kkm, lock_mode, unlocked, lock_reason, is_passed,
  /// best_score, attempt_count, materials:[...], questions:[...]}]}.
  Future<Map<String, dynamic>> getBelajarMandiriChapters(int subjectId) async {
    final data =
        await _request('GET', '/belajar-mandiri/subjects/$subjectId/chapters');
    return jsonMap(data);
  }

  /// Tandai satu materi selesai dibaca siswa.
  /// POST /belajar-mandiri/progress {material_id}.
  Future<Map<String, dynamic>> markBelajarMandiriMaterialDone(
      int materialId) async {
    final data = await _request('POST', '/belajar-mandiri/progress',
        body: {'material_id': materialId});
    return jsonMap(data);
  }

  /// Kirim jawaban kuis satu bab; server yang menilai.
  /// POST /belajar-mandiri/chapters/{id}/quiz/submit
  /// {answers:{soal_id:'a'}} -> {score, correct, total, kkm,
  /// passed, attempt}.
  Future<Map<String, dynamic>> submitBelajarMandiriQuiz(
      int chapterId, Map<String, String> answers) async {
    final data = await _request(
        'POST', '/belajar-mandiri/chapters/$chapterId/quiz/submit',
        body: {'answers': answers});
    return jsonMap(data);
  }

  /// Ruang kerja guru: pasangan kelas-mapel ampunan + semua bab
  /// beserta materi & soal (dengan kunci) milik guru.
  /// GET /teacher/belajar-mandiri/workspace -> data
  /// {pairs:[...], chapters:[...]}.
  Future<Map<String, dynamic>> getTeacherBelajarMandiriWorkspace() async {
    final data = await _request('GET', '/teacher/belajar-mandiri/workspace');
    return jsonMap(data);
  }

  /// Buat/edit bab. Body {id?, class_id, subject_id, title,
  /// description, kkm, lock_mode}; id kosong = bab baru.
  Future<Map<String, dynamic>> saveTeacherBelajarMandiriChapter(
      Map<String, dynamic> body) async {
    final data =
        await _request('POST', '/teacher/belajar-mandiri/chapters', body: body);
    return jsonMap(data);
  }

  Future<void> deleteTeacherBelajarMandiriChapter(int id) async {
    await _request('POST', '/teacher/belajar-mandiri/chapters/$id/delete',
        body: const {});
  }

  /// Buat/edit materi bab. Body {id?, chapter_id, title, body}.
  Future<Map<String, dynamic>> saveTeacherBelajarMandiriMaterial(
      Map<String, dynamic> body) async {
    final data = await _request('POST', '/teacher/belajar-mandiri/materials',
        body: body);
    return jsonMap(data);
  }

  Future<void> deleteTeacherBelajarMandiriMaterial(int id) async {
    await _request('POST', '/teacher/belajar-mandiri/materials/$id/delete',
        body: const {});
  }

  /// Buat/edit soal kuis. Body {id?, chapter_id, question,
  /// options:{a,b,c,d}, answer, explanation}.
  Future<Map<String, dynamic>> saveTeacherBelajarMandiriQuestion(
      Map<String, dynamic> body) async {
    final data = await _request('POST', '/teacher/belajar-mandiri/questions',
        body: body);
    return jsonMap(data);
  }

  Future<void> deleteTeacherBelajarMandiriQuestion(int id) async {
    await _request('POST', '/teacher/belajar-mandiri/questions/$id/delete',
        body: const {});
  }

  /// Pantauan kemajuan anak satu kelas-mapel.
  /// GET /teacher/belajar-mandiri/monitor?class_id&subject_id
  /// -> data {summary:{students, avg_progress, passed_bab},
  /// chapters:[{id,title,order}], students:[{id, name, nis,
  /// progress_pct, chapters:[{chapter_id, material_done,
  /// material_total, best_score, passed, attempts}]}]}.
  Future<Map<String, dynamic>> getTeacherBelajarMandiriMonitor({
    required int classId,
    required int subjectId,
  }) async {
    final data = await _request('GET', '/teacher/belajar-mandiri/monitor',
        query: {'class_id': '$classId', 'subject_id': '$subjectId'});
    return jsonMap(data);
  }

  /// Draf AI untuk mengisi form guru (bab/materi/soal); guru
  /// memeriksa dan mengubah dulu sebelum menyimpan, draf tidak
  /// pernah tersimpan sendiri.
  /// POST /teacher/belajar-mandiri/ai-draft
  /// {kind: 'bab'|'materi'|'soal', class_id, subject_id,
  /// topic, chapter_id?}
  /// -> data draf sesuai kind.
  Future<Map<String, dynamic>> belajarMandiriAiDraft({
    required String kind,
    required int classId,
    required int subjectId,
    required String topic,
    int? chapterId,
  }) async {
    final data = await _request('POST', '/teacher/belajar-mandiri/ai-draft',
        body: {
          'kind': kind,
          'class_id': classId,
          'subject_id': subjectId,
          'topic': topic,
          if (chapterId != null && chapterId > 0) 'chapter_id': chapterId,
        },
        timeoutSeconds: 90);
    final map = jsonMap(data);
    // Sebagian endpoint AI membungkus hasil di kunci 'draft';
    // terima dua-duanya agar form tetap terisi.
    final draft = map['draft'];
    if (draft is Map) return jsonMap(draft);
    if (draft is String && draft.trim().isNotEmpty) {
      return {'body': draft, 'description': draft};
    }
    return map;
  }

  /// Kotak Saran (API_REQUEST butir 20, menunggu server):
  /// POST /suggestions {category, body, is_anonymous}.
  Future<dynamic> createSuggestion({
    required String category,
    required String body,
    required bool isAnonymous,
  }) async {
    return _request('POST', '/suggestions', body: {
      'category': category,
      'body': body.trim(),
      'is_anonymous': isAnonymous,
    });
  }

  /// Daftar saran untuk admin/kepala sekolah saja (butir 20).
  Future<List<dynamic>> getSuggestions() async {
    final data = await _request('GET', '/suggestions');
    return _listOf(data);
  }

  /// Kontak penting sekolah (API_REQUEST butir 21, menunggu server):
  /// GET /school-contacts -> [{name, role_label, phone, whatsapp}].
  Future<List<dynamic>> getSchoolContacts() async {
    final data = await _request('GET', '/school-contacts');
    return _listOf(data);
  }

  Future<Map<String, dynamic>> getStudentDigitalCard() async {
    final data = await _request('GET', '/student/digital-card');
    return Map<String, dynamic>.from(data as Map);
  }

  /// Kartu Guru: jabatan, mapel diampu, foto, dan QR verifikasi
  /// bertanda tangan server (GET /teacher/digital-card).
  Future<Map<String, dynamic>> getTeacherDigitalCard() async {
    final data = await _request('GET', '/teacher/digital-card');
    return Map<String, dynamic>.from(data as Map);
  }

  /// Pantauan Arah Mengajar: rencana Modul Ajar vs bukti Jurnal
  /// per mapel-kelas (GET /teacher/teaching-progress).
  Future<Map<String, dynamic>> getTeachingProgress() async {
    final data = await _request('GET', '/teacher/teaching-progress');
    return Map<String, dynamic>.from(data as Map);
  }

  /// Absensi guru hari ini (simulasi guru Sandi 2026-12-23):
  /// GET /teacher/attendance/today -> {date, me:{check_in_at,
  /// check_out_at}, rekap:[...] khusus admin/kepala sekolah}.
  /// Guru biasa hanya dirinya; peran lain 403 dari server.
  Future<Map<String, dynamic>> getTeacherAttendanceToday() async {
    final data = await _request('GET', '/teacher/attendance/today');
    return Map<String, dynamic>.from(data as Map);
  }

  /// Absen masuk guru (jam server, sekali per hari, idempoten).
  Future<Map<String, dynamic>> teacherCheckIn() async {
    final data =
        await _request('POST', '/teacher/attendance/check-in', body: const {});
    return Map<String, dynamic>.from(data as Map);
  }

  /// Absen pulang guru (harus sudah absen masuk).
  Future<Map<String, dynamic>> teacherCheckOut() async {
    final data = await _request('POST', '/teacher/attendance/check-out',
        body: const {});
    return Map<String, dynamic>.from(data as Map);
  }

  /// Persiapan mengajar satu sesi guru sendiri:
  /// GET /teacher/lesson-prep?schedule_id=&class_id=&subject_id=
  /// -> {last_meeting:{tanggal,materi,tugas,journal_filled}|null,
  /// modul_ajar:{title}|null, today_journal_filled,
  /// today_presensi_done}. Sesi guru lain 403 dari server.
  Future<Map<String, dynamic>> getLessonPrep({
    int scheduleId = 0,
    int classId = 0,
    int subjectId = 0,
  }) async {
    final data = await _request('GET', '/teacher/lesson-prep', query: {
      if (scheduleId > 0) 'schedule_id': '$scheduleId',
      if (classId > 0) 'class_id': '$classId',
      if (subjectId > 0) 'subject_id': '$subjectId',
    });
    return Map<String, dynamic>.from(data as Map);
  }

  Future<dynamic> getTeacherSessions({String? date}) async {
    return _request(
      'GET',
      '/teacher/sessions',
      query: date != null ? {'date': date} : null,
    );
  }

  Future<dynamic> getTeacherDuty() async {
    return _request('GET', '/teacher/duty');
  }

  Future<dynamic> getKbmDelegations() async {
    return _request('GET', '/teacher/kbm-delegations');
  }

  /// Titip KBM: POST /teacher/kbm-delegations (rute terdeteksi ada
  /// 2026-12-18, 401 JSON tanpa token). Body: schedule_id/session_id,
  /// date, start/end, subject/class, substitute_teacher_id|name,
  /// reason, task_for_students.
  /// Bila ada lampiran, kirim multipart field `attachment`
  /// (PDF/gambar/dokumen); tanpa lampiran tetap JSON seperti lama.
  /// Dukungan lampiran di server BELUM terbukti (spesifikasi lama
  /// hanya field teks): balasan penolakan server diteruskan apa
  /// adanya ke pemanggil, jangan pura-pura terkirim.
  Future<dynamic> createKbmDelegation(Map<String, dynamic> body,
      {List<int>? attachmentBytes, String? attachmentName}) async {
    if (attachmentBytes == null) {
      return _request('POST', '/teacher/kbm-delegations', body: body);
    }
    return _multipart('/teacher/kbm-delegations',
        fields: {
          for (final e in body.entries)
            e.key: e.value is bool ? (e.value ? '1' : '0') : '${e.value}',
        },
        fileField: 'attachment',
        fileBytes: attachmentBytes,
        fileName: attachmentName);
  }

  /// Keputusan titip KBM MASUK (saya guru penggantinya):
  /// POST /teacher/kbm-delegations/{id}/decision
  /// {decision: accepted|rejected, note}. Endpoint ini BELUM
  /// terbukti ada di server (API_REQUEST.md butir 8); pemanggil
  /// wajib menampilkan balasan server apa adanya (404/405/501 =
  /// jujur menunggu server, status tidak berubah), jangan
  /// pura-pura berhasil.
  Future<dynamic> decideKbmDelegation(
    dynamic id, {
    required bool accept,
    String note = '',
  }) async {
    return _request('POST', '/teacher/kbm-delegations/$id/decision', body: {
      'decision': accept ? 'accepted' : 'rejected',
      if (note.trim().isNotEmpty) 'note': note.trim(),
    });
  }

  /// Isi jurnal guru langsung dari aplikasi:
  /// POST /teacher/journals {session_id, schedule_id, date,
  /// class_id, class_name, subject_id, subject_name, material,
  /// activities, note, status, idempotency_key} + header
  /// Idempotency-Key. Endpoint simpan ini BELUM terbukti ada
  /// (yang terbukti: GET /teacher/sessions + status jurnal di
  /// dashboard, GET /principal/journals untuk kepsek). Layar
  /// mengantre lewat OfflineQueue: 404/405/501 = status
  /// menunggu_server, bukan sukses palsu.
  Future<dynamic> createTeacherJournal(
    Map<String, dynamic> body, {
    required String idempotencyKey,
  }) async {
    return _request(
      'POST',
      '/teacher/journals',
      body: {...body, 'idempotency_key': idempotencyKey},
      extraHeaders: {'Idempotency-Key': idempotencyKey},
    );
  }

  /// Simpan presensi kelas oleh guru:
  /// POST /teacher/classes/{id}/attendance {date,
  /// records: [{student_id, status}], idempotency_key} + header
  /// Idempotency-Key. Status: present|permit|sick|absent|late.
  /// GET endpoint yang sama SUDAH hidup (daftar siswa + status);
  /// POST simpan BELUM terbukti — antre offline + jujur
  /// menunggu server bila 404/405/501.
  Future<dynamic> saveTeacherClassAttendance(
    dynamic classId, {
    required String date,
    required List<Map<String, dynamic>> records,
    required String idempotencyKey,
  }) async {
    return _request(
      'POST',
      '/teacher/classes/$classId/attendance',
      body: {
        'date': date,
        'records': records,
        'idempotency_key': idempotencyKey,
      },
      extraHeaders: {'Idempotency-Key': idempotencyKey},
    );
  }

  /// Daftar siswa satu kelas guru (cadangan bila GET attendance
  /// belum memuat siswa): GET /teacher/classes/{id}/students.
  /// Belum terbukti; pemanggil mencoba attendance dulu.
  Future<List<dynamic>> getTeacherClassStudents(dynamic classId) async {
    final data = await _request('GET', '/teacher/classes/$classId/students');
    return _listOf(data);
  }

  /// Penanda akun untuk antrean offline per akun.
  String get offlineAccountKey => OfflineQueue.accountKeyForUser(_cachedUser);

  /// Antrean offline akun yang sedang login, pengirimnya API ini.
  /// Antrean TIDAK dibersihkan saat logout (per akun, agar jurnal/
  /// presensi yang belum terkirim tidak hilang); akun lain di HP
  /// yang sama tidak bisa melihat/mengirim antrean akun ini.
  OfflineQueue offlineQueue() => OfflineQueue(
        accountKey: offlineAccountKey,
        sender: sendQueuedOfflineItem,
      );

  /// Pengirim generik antrean offline: POST endpoint item dengan
  /// header Idempotency-Key + field idempotency_key di body.
  /// BK ditolak di OfflineQueue sebelum sampai sini; penjaga
  /// kedua di sini agar tidak ada jalur pintas.
  Future<void> sendQueuedOfflineItem(OfflineQueueItem item) async {
    if (OfflineQueue.isBk(kind: item.kind, endpoint: item.endpoint)) {
      throw const OfflineQueueSendException(
          'Catatan BK tidak boleh dikirim lewat antrean offline.',
          statusCode: 403);
    }
    try {
      await _request(
        'POST',
        item.endpoint,
        body: {...item.body, 'idempotency_key': item.idempotencyKey},
        extraHeaders: {'Idempotency-Key': item.idempotencyKey},
      );
    } on ApiException catch (e) {
      throw OfflineQueueSendException(e.message, statusCode: e.statusCode);
    }
  }

  /// Ingatkan siswa yang belum lengkap (Pusat Wawasan guru).
  /// Endpoint diminta di API_REQUEST butir wawasan; bila server belum
  /// siap, pemanggil menyalin pesan untuk WA/grup (jujur, tidak pura-pura).
  Future<void> remindStudents(String message) async {
    await _request('POST', '/teacher/reminders',
        body: {'message': message, 'channel_id': 'syafiiyah_default_v12'});
  }

  Future<String> askAiAssistant(String message) async {
    final user = _cachedUser ?? {};
    dynamic data;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        data = await _request(
          'POST',
          '/ai/chat',
          timeoutSeconds: 90,
          body: {
            'message': message,
            'context': {
              'role': currentRole,
              'student_name': user['name'] ?? '',
            },
          },
        );
        break;
      } on ApiException catch (e) {
        final transient = e.statusCode == 0 ||
            e.statusCode == 502 ||
            e.statusCode == 503 ||
            e.statusCode == 504;
        if (!transient || attempt == 1) rethrow;
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }
    if (data is Map) {
      return (data['answer'] ?? data['reply'] ?? data['message'] ?? '')
          .toString();
    }
    return data.toString();
  }

  Future<Map<String, dynamic>?> checkAppVersion() async {
    try {
      final data = await _request('GET', '/app-version', auth: false);
      return data is Map ? Map<String, dynamic>.from(data) : null;
    } catch (_) {
      return null;
    }
  }

  Future<List<dynamic>> getDevices() async {
    final data = await _request('GET', '/devices');
    return _listOf(data);
  }

  /// Daftarkan token push FCM HP ini ke server (POST /devices).
  Future<void> registerDevice({required String fcmToken}) async {
    await _request('POST', '/devices', body: {
      'device_id': await _getOrCreateDeviceId(),
      'device_name': defaultTargetPlatform == TargetPlatform.android
          ? 'Android Device'
          : 'Syafiiyah Mobile Client',
      'platform': defaultTargetPlatform == TargetPlatform.android
          ? 'android'
          : defaultTargetPlatform.name,
      'fcm_token': fcmToken,
      'app_version': await getAppVersionString(),
    });
  }

  Future<void> updateCredentials({
    required String currentPassword,
    required String newPassword,
  }) async {
    await _request(
      'POST',
      '/auth/credentials',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'confirm_password': newPassword,
      },
    );
  }

  /// Ganti username sendiri (semua peran). Dikirim ke endpoint
  /// kredensial yang sama (POST /auth/credentials, terdeteksi ada
  /// 2026-12-18) dengan konfirmasi kata sandi saat ini, lalu
  /// diverifikasi lewat /auth/me: bila server belum mendukung dan
  /// username tidak berubah, jujur gagal (tidak pura-pura sukses).
  /// Sukses: sesi lokal (cached user) diperbarui username barunya.
  Future<String> changeUsername({
    required String newUsername,
    required String currentPassword,
  }) async {
    final username = newUsername.trim();
    await _request(
      'POST',
      '/auth/credentials',
      body: {
        'username': username,
        'new_username': username,
        'current_password': currentPassword,
      },
    );
    final me = await fetchMe();
    final actual = (me['username'] ?? '').toString();
    if (actual != username) {
      throw ApiException(
          'Server belum mendukung ganti username. Username masih $actual.');
    }
    return actual;
  }

  Future<Map<String, dynamic>> scanQrAttendance(String qrPayload) async {
    final data = await _request(
      'POST',
      '/attendance/qr-scan',
      body: {'qr_payload': qrPayload},
    );
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> uploadProfilePhoto(String filePath) async {
    final uri = Uri.parse('$baseUrl/profile/photo');
    final request = http.MultipartRequest('POST', uri);
    if (_accessToken != null && _accessToken!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $_accessToken';
    }
    request.headers['Accept'] = 'application/json';
    request.files.add(await http.MultipartFile.fromPath('photo', filePath));

    final streamed = await _http.send(request).timeout(Duration(seconds: 35));
    final res = await http.Response.fromStream(streamed);
    final decoded = jsonDecode(res.body);
    if (res.statusCode >= 200 &&
        res.statusCode < 300 &&
        decoded is Map &&
        jsonBool(decoded['success'])) {
      _getCache.clear();
      if (decoded['data'] is Map) {
        final userMap = Map<String, dynamic>.from(decoded['data']);
        _cachedUser = userMap;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kUserJson, jsonEncode(userMap));
        return userMap;
      }
      return _cachedUser ?? <String, dynamic>{};
    }
    final msg =
        (decoded is Map ? (decoded['message'] ?? decoded['error']) : null)
                ?.toString() ??
            'Gagal mengunggah foto profil';
    throw ApiException(msg, statusCode: res.statusCode);
  }

  /// Edit data diri yang boleh diubah pengguna sendiri (email, no HP).
  /// `POST /profile` terverifikasi hidup 2026-12-18 (validasi 422
  /// untuk email/no HP salah; field resmi sekolah diabaikan server).
  /// Field resmi sekolah (nama, NUPTK, kode guru, kelas, NIS) TIDAK
  /// dikirim dari aplikasi.
  Future<Map<String, dynamic>> updateProfile({
    required String email,
    required String phone,
  }) async {
    final data = await _request(
      'POST',
      '/profile',
      body: {'email': email.trim(), 'phone': phone.trim()},
    );
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      // Server boleh membalas objek user lengkap atau hanya field berubah.
      if (map.containsKey('username') || map.containsKey('role')) {
        _cachedUser = map;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_kUserJson, jsonEncode(map));
        return map;
      }
    }
    return fetchMe();
  }

  // ---- API baru dari Sandi (terverifikasi hidup 2026-12-18) ----

  Future<List<dynamic>> getStudentDocuments() async {
    final data = await _request('GET', '/student/documents');
    return _listOf(data);
  }

  Future<List<dynamic>> getStudentPermissions() async {
    final data = await _request('GET', '/student/permissions');
    return _listOf(data);
  }

  Future<List<dynamic>> getTeacherPermissions({String? status}) async {
    final data = await _request('GET', '/teacher/permissions',
        query: status != null ? {'status': status} : null);
    return _listOf(data);
  }

  Future<void> reviewTeacherPermission(
      dynamic id, bool approve, String note) async {
    await _request(
      'POST',
      '/teacher/permissions/$id/${approve ? 'approve' : 'reject'}',
      body: {'review_note': note},
    );
  }

  Future<List<dynamic>> getTeacherClasses() async {
    final data = await _request('GET', '/teacher/classes');
    return _listOf(data);
  }

  Future<Map<String, dynamic>> getTeacherClassGrades(
      dynamic classId, dynamic subjectId) async {
    final data = await _request(
      'GET',
      '/teacher/classes/$classId/grades',
      query: subjectId != null ? {'subject_id': '$subjectId'} : null,
    );
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// Simpan nilai satu kelas+mapel yang diampu guru ini:
  /// POST /teacher/classes/{id}/grades {subject_id, type, title,
  /// date, records: [{student_id, score}]}. Jenis: harian, tugas,
  /// praktik, uts, uas. Endpoint simpan BELUM terbukti di server
  /// (yang terbukti GET nilai kelas); balasan penolakan diteruskan
  /// apa adanya, pemanggil tidak boleh pura-pura berhasil.
  Future<dynamic> saveTeacherClassGrades(
    dynamic classId, {
    required dynamic subjectId,
    required String type,
    required String title,
    required String date,
    required List<Map<String, dynamic>> records,
  }) async {
    return _request('POST', '/teacher/classes/$classId/grades', body: {
      if (subjectId != null) 'subject_id': subjectId,
      'type': type,
      if (title.isNotEmpty) 'title': title,
      'date': date,
      'records': records,
    });
  }

  Future<Map<String, dynamic>> getTeacherClassAttendance(
      dynamic classId, String date) async {
    final data = await _request(
      'GET',
      '/teacher/classes/$classId/attendance',
      query: {'date': date},
    );
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// POST multipart (submit tugas / ajukan izin). File dikirim sebagai
  /// bytes agar jalan di Android dan web.
  Future<dynamic> _multipart(
    String path, {
    Map<String, String> fields = const {},
    String? fileField,
    List<int>? fileBytes,
    String? fileName,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$path'));
    if (_accessToken != null && _accessToken!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $_accessToken';
    }
    request.headers['Accept'] = 'application/json';
    request.fields.addAll(fields);
    if (fileField != null && fileBytes != null) {
      request.files.add(http.MultipartFile.fromBytes(fileField, fileBytes,
          filename: fileName ?? 'lampiran.jpg'));
    }
    http.Response res;
    try {
      final streamed =
          await _http.send(request).timeout(const Duration(seconds: 60));
      res = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException(
          'Koneksi ke server sekolah timeout. Periksa jaringan Anda.');
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server sekolah.');
    }
    Map<String, dynamic> decoded;
    try {
      var rawBody = res.body.trim();
      if (!rawBody.startsWith('{')) {
        final start = rawBody.indexOf('{');
        final end = rawBody.lastIndexOf('}');
        if (start >= 0 && end > start)
          rawBody = rawBody.substring(start, end + 1);
      }
      final parsed = jsonDecode(rawBody);
      decoded = parsed is Map<String, dynamic>
          ? parsed
          : <String, dynamic>{'success': res.statusCode < 300, 'data': parsed};
    } catch (_) {
      throw ApiException('Respons server tidak valid (HTTP ${res.statusCode})',
          statusCode: res.statusCode);
    }
    final ok = jsonBool(decoded['success']) ||
        (res.statusCode >= 200 &&
            res.statusCode < 300 &&
            decoded['success'] == null);
    if (!ok) {
      // Pesan validasi server (422) bisa berisi rincian field.
      var msg = (decoded['message'] ?? 'Permintaan gagal').toString();
      final errors = decoded['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        final detail = first is List && first.isNotEmpty ? first.first : first;
        if (detail != null) msg = detail.toString();
      }
      throw ApiException(msg, statusCode: res.statusCode);
    }
    _getCache.clear();
    return decoded['data'];
  }

  Future<void> submitTask(dynamic taskId,
      {required List<int> fileBytes,
      String? fileName,
      String note = ''}) async {
    await _multipart('/tasks/$taskId/submit',
        fields: note.isEmpty ? const {} : {'note': note},
        fileField: 'file',
        fileBytes: fileBytes,
        fileName: fileName);
  }

  Future<void> createStudentPermission({
    required String type,
    required String reason,
    required String startDate,
    required String endDate,
    List<int>? attachmentBytes,
    String? attachmentName,
  }) async {
    await _multipart('/student/permissions',
        fields: {
          'type': type,
          'reason': reason,
          'start_date': startDate,
          'end_date': endDate,
        },
        fileField: attachmentBytes != null ? 'attachment' : null,
        fileBytes: attachmentBytes,
        fileName: attachmentName);
  }

  // ---- Kepala sekolah / wali kelas / admin (hidup 2026-12-18) ----
  // Dicek nyata: peran salah 403 JSON, tanpa token 401, POST kosong
  // 422. Jalur positif wali kelas terverifikasi 2026-12-18 termasuk
  // API baru Antigravity: data orang tua/wali, attendance_today
  // cocok (16 hadir), grades (rata-rata kelas 77,1), notes semua,
  // pengumuman kelas (POST kosong 422), edit/hapus
  // catatan (id tidak ada 404). Endpoint admin kontrol baru ada
  // (wali kelas 403, tanpa token 401; rute tidak dikenal membalas
  // HTML portal) tetapi jalur positif admin belum teruji: akun
  // admin contoh belum diberikan Sandi.

  Future<Map<String, dynamic>> getPrincipalSummary({String? date}) async {
    final data = await _request('GET', '/principal/summary',
        query: date != null ? {'date': date} : null);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<List<dynamic>> getPrincipalJournals(
      {String? date, String? startDate, String? endDate}) async {
    final data = await _request('GET', '/principal/journals', query: {
      if (date != null) 'date': date,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
    });
    return _listOf(data);
  }

  Future<dynamic> getPrincipalAttendance(
      {String? date, String? startDate, String? endDate}) {
    return _request('GET', '/principal/attendance', query: {
      if (date != null) 'date': date,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
    });
  }

  Future<void> createPrincipalAnnouncement({
    required String title,
    required String body,
    String audience = 'semua',
    String? expiresAt,
  }) async {
    await _request('POST', '/principal/announcements', body: {
      'title': title.trim(),
      'body': body.trim(),
      'audience': audience,
      'expires_at': expiresAt,
    });
  }

  Future<Map<String, dynamic>> getHomeroomClass() async {
    final data = await _request('GET', '/homeroom/class');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<List<dynamic>> getHomeroomStudents() async {
    final data = await _request('GET', '/homeroom/students');
    return _listOf(data);
  }

  // --- Data orang tua/wali kelasnya (perintah Sandi 2026-12-19).
  // Kebutuhan server gabung API_REQUEST.md butir 1 (jangan dobel):
  // wali hanya kelasnya sendiri (403 kelas lain), audit siapa
  // mengubah, nomor tidak tampil ke siswa/orang tua lain.
  // Selama endpoint belum ada, layar memakai /homeroom/students
  // untuk daftar + jujur "menunggu server" saat menyimpan.

  /// Daftar kontak orang tua siswa kelas wali (bila server sudah
  /// menyediakan). Bentuk tiap baris sama seperti siswa homeroom
  /// + field kontak lengkap.
  Future<List<dynamic>> getHomeroomParentContacts() async {
    if (!canEditParentContact) {
      throw ApiException('Tidak berhak mengakses data orang tua',
          statusCode: 403);
    }
    final data = await _request('GET', '/homeroom/parent-contacts');
    return _listOf(data);
  }

  /// Simpan biodata + WA orang tua satu siswa kelas wali.
  /// [fields] kunci: father_name, mother_name, guardian_name,
  /// guardian_relation, parent_phone (WA utama baku 628...),
  /// parent_phone_alt (cadangan), parent_address, father_job,
  /// mother_job, guardian_job, contact_note.
  Future<Map<String, dynamic>> updateHomeroomParentContact(
      dynamic studentId, Map<String, dynamic> fields) async {
    if (!canEditParentContact) {
      throw ApiException(
          'Siswa/orang tua tidak boleh mengubah langsung '
          'data orang tua',
          statusCode: 403);
    }
    final data = await _request(
        'PUT', '/homeroom/students/$studentId/parent-contact',
        body: fields);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// Tandai terakhir dihubungi + catatan tindak lanjut.
  Future<Map<String, dynamic>> markHomeroomParentContacted(dynamic studentId,
      {String? note, String channel = 'whatsapp'}) async {
    if (!canEditParentContact) {
      throw ApiException('Tidak berhak', statusCode: 403);
    }
    final data = await _request(
        'POST', '/homeroom/students/$studentId/parent-contact/contacted',
        body: {'channel': channel, if (note != null) 'note': note.trim()});
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// Usulan ubah data dari orang tua yang menunggu persetujuan wali.
  Future<List<dynamic>> getHomeroomParentContactProposals() async {
    if (!canEditParentContact) {
      throw ApiException('Tidak berhak', statusCode: 403);
    }
    final data = await _request('GET', '/homeroom/parent-contact-proposals');
    return _listOf(data);
  }

  /// Setujui/tolak usulan orang tua. decision: approved|rejected.
  Future<void> decideHomeroomParentContactProposal(
      dynamic proposalId, String decision,
      {String? note}) async {
    if (!canEditParentContact) {
      throw ApiException('Tidak berhak', statusCode: 403);
    }
    await _request(
        'POST', '/homeroom/parent-contact-proposals/$proposalId/decision',
        body: {
          'decision': decision,
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        });
  }

  /// Orang tua mengusulkan perubahan data kontaknya sendiri
  /// (anaknya saja; berlaku setelah wali kelas menyetujui).
  Future<Map<String, dynamic>> submitParentContactProposal(
      dynamic childId, Map<String, dynamic> fields) async {
    if (!canProposeParentContact) {
      throw ApiException(
          'Hanya orang tua yang bisa mengusulkan '
          'perubahan data kontak',
          statusCode: 403);
    }
    final data = await _request(
        'POST', '/parent/children/$childId/parent-contact-proposal',
        body: fields);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<List<dynamic>> getHomeroomStudentNotes(dynamic studentId) async {
    final data = await _request('GET', '/homeroom/students/$studentId/notes');
    return _listOf(data);
  }

  Future<void> createHomeroomStudentNote(
      dynamic studentId, String type, String note) async {
    await _request('POST', '/homeroom/students/$studentId/notes',
        body: {'type': type, 'note': note.trim()});
  }

  Future<List<dynamic>> getHomeroomAttendance(
      {String? startDate, String? endDate}) async {
    final data = await _request('GET', '/homeroom/attendance', query: {
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
    });
    return _listOf(data);
  }

  Future<Map<String, dynamic>> getAdminSummary() async {
    final data = await _request('GET', '/admin/summary');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<List<dynamic>> getAdminUsers(
      {String? role, String? search, int page = 1, int perPage = 200}) async {
    final data = await _request('GET', '/admin/users', query: {
      if (role != null && role.isNotEmpty) 'role': role,
      if (search != null && search.isNotEmpty) 'search': search,
      'page': '$page',
      'per_page': '$perPage',
    });
    return _listOf(data);
  }

  Future<void> createAdminAnnouncement({
    required String title,
    required String body,
    String audience = 'semua',
    dynamic classId,
    String? expiresAt,
    String category = 'pengumuman',
  }) async {
    // audience: semua | guru | siswa | orang_tua | kelas (+ class_id).
    // category: pengumuman | berita (berita = kategori pengumuman).
    // Target kelas diminta di API_REQUEST.md; balasan server
    // ditampilkan apa adanya bila belum didukung.
    await _request('POST', '/admin/announcements', body: {
      'title': title.trim(),
      'body': body.trim(),
      'audience': audience,
      'category': category,
      if (classId != null) 'class_id': classId,
      'expires_at': expiresAt,
    });
  }

  /// Kenaikan kelas massal — API diminta di API_REQUEST.md.
  Future<void> promoteAdminClass({
    required dynamic fromClassId,
    required dynamic toClassId,
    required String academicYear,
  }) async {
    await _request('POST', '/admin/classes/promote', body: {
      'from_class_id': fromClassId,
      'to_class_id': toClassId,
      'academic_year': academicYear,
    });
  }

  /// Impor akun massal dari CSV — API diminta di API_REQUEST.md.
  Future<void> importAdminUsers({
    required String role,
    required List<Map<String, String>> rows,
  }) async {
    await _request('POST', '/admin/users/import',
        body: {'role': role, 'rows': rows});
  }

  Future<void> createAdminAgenda({
    required String title,
    required String location,
    required String startAt,
    required String endAt,
    String description = '',
    String audience = 'semua',
  }) async {
    await _request('POST', '/admin/agenda', body: {
      'audience': audience,
      'title': title.trim(),
      'location': location.trim(),
      'start_at': startAt,
      'end_at': endAt,
      'description': description.trim(),
    });
  }

  Future<List<dynamic>> getAdminDocuments() async {
    final data = await _request('GET', '/admin/documents');
    return _listOf(data);
  }

  Future<void> uploadAdminDocument({
    required dynamic studentId,
    required String title,
    required String type,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    await _multipart('/admin/documents',
        fields: {
          'student_id': '$studentId',
          'title': title.trim(),
          'type': type,
        },
        fileField: 'file',
        fileBytes: fileBytes,
        fileName: fileName);
  }

  Future<Map<String, dynamic>> getAdminAppVersion() async {
    final data = await _request('GET', '/admin/app-version');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<void> updateAdminAppVersion({
    required String latestVersion,
    required String minVersion,
    required String updateMessage,
    required bool forceUpdate,
  }) async {
    await _request('POST', '/admin/app-version', body: {
      'latest_version': latestVersion.trim(),
      'min_version': minVersion.trim(),
      'update_message': updateMessage.trim(),
      'force_update': forceUpdate,
    });
  }

  Future<List<dynamic>> getAdminCrashReports(
      {int page = 1, int perPage = 50}) async {
    final data = await _request('GET', '/admin/crash-reports',
        query: {'page': '$page', 'per_page': '$perPage'});
    return _listOf(data);
  }

  Future<Map<String, dynamic>> getHomeroomGrades() async {
    final data = await _request('GET', '/homeroom/grades');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<List<dynamic>> getHomeroomAllNotes() async {
    final data = await _request('GET', '/homeroom/notes');
    return _listOf(data);
  }

  Future<void> createHomeroomAnnouncement({
    required String title,
    required String body,
    String? expiresAt,
  }) async {
    await _request('POST', '/homeroom/announcements', body: {
      'title': title.trim(),
      'body': body.trim(),
      'expires_at': expiresAt,
    });
  }

  Future<void> updateHomeroomStudentNote(
      dynamic studentId, dynamic noteId, String type, String note) async {
    await _request('PUT', '/homeroom/students/$studentId/notes/$noteId',
        body: {'type': type, 'note': note.trim()});
  }

  Future<void> deleteHomeroomStudentNote(
      dynamic studentId, dynamic noteId) async {
    await _request('DELETE', '/homeroom/students/$studentId/notes/$noteId');
  }

  // ---- Admin kontrol (ada 2026-12-18, positif belum teruji) ----

  Future<List<dynamic>> getAdminList(String path) async {
    // per_page besar: bawaan server 20, total siswa 58 (2026-12-18)
    // sehingga daftar terpotong tanpa ini.
    final data = await _request('GET', path, query: {'per_page': '500'});
    return _listOf(data);
  }

  Future<Map<String, dynamic>> getAdminSystem() async {
    final data = await _request('GET', '/admin/system');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// Buat akun baru (POST /admin/users, ada 2026-12-18; jalur
  /// positif admin belum teruji sampai akun admin contoh ada).
  /// Payload disusun form Tambah Akun: name, username, password,
  /// password_confirmation, role (siswa/guru/admin), school_role
  /// (guru/wali_kelas/kepala_sekolah untuk guru), email, phone,
  /// nis + class_id (siswa), teacher_code + nuptk +
  /// homeroom_class_id/is_homeroom (guru). Field kosong dibuang
  /// agar server tidak menolak nilai kosong.
  Future<Map<String, dynamic>> createAdminUser(
      Map<String, dynamic> payload) async {
    final body = Map<String, dynamic>.from(payload)
      ..removeWhere((_, v) => v == null || (v is String && v.trim().isEmpty));
    final data = await _request('POST', '/admin/users', body: body);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// Ubah akun (PUT /admin/users/{id}); password hanya dikirim
  /// bila admin mengisi kata sandi baru di form.
  Future<Map<String, dynamic>> updateAdminUser(
      dynamic userId, Map<String, dynamic> payload) async {
    final body = Map<String, dynamic>.from(payload)
      ..removeWhere((_, v) => v == null || (v is String && v.trim().isEmpty));
    final data = await _request('PUT', '/admin/users/$userId', body: body);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<Map<String, dynamic>> adminUserAction(
      dynamic userId, String action) async {
    // action: activate | deactivate | reset-password.
    // Respons dikembalikan: reset-password bisa memuat kata
    // sandi baru sementara yang wajib ditampilkan ke admin.
    final data = await _request('POST', '/admin/users/$userId/$action');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<void> resolveAdminCrashReport(dynamic id) async {
    await _request('POST', '/admin/crash-reports/$id/resolve');
  }

  // ===== Orang Tua / Wali Murid (/parent/*, diminta 2026-12-18) =====
  // Spesifikasi lengkap di API_REQUEST.md bagian 4. Server wajib
  // hanya mengeluarkan anak yang terhubung ke akun ini (403 bila
  // bukan anaknya). Bentuk respons fleksibel: list langsung atau
  // map berisi data/children/items.
  List<dynamic> _listOf(dynamic data) => jsonList(data);

  Future<List<Map<String, dynamic>>> getParentChildren() async {
    final data = await _request('GET', '/parent/children');
    return _listOf(data)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> getParentChildSummary(dynamic childId) async {
    final data = await _request('GET', '/parent/children/$childId/summary');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<List<dynamic>> getParentChildAttendance(dynamic childId,
      {String? startDate, String? endDate}) async {
    final data =
        await _request('GET', '/parent/children/$childId/attendance', query: {
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
    });
    return _listOf(data);
  }

  Future<List<dynamic>> getParentChildSchedule(dynamic childId,
      {String? date}) async {
    final data = await _request('GET', '/parent/children/$childId/schedule',
        query: {if (date != null) 'date': date});
    return _listOf(data);
  }

  Future<List<dynamic>> getParentChildGrades(dynamic childId) async {
    final data = await _request('GET', '/parent/children/$childId/grades');
    return _listOf(data);
  }

  Future<List<dynamic>> getParentChildTasks(dynamic childId) async {
    final data = await _request('GET', '/parent/children/$childId/tasks');
    return _listOf(data);
  }

  Future<List<dynamic>> getParentChildPermissions(dynamic childId) async {
    final data = await _request('GET', '/parent/children/$childId/permissions');
    return _listOf(data);
  }

  Future<Map<String, dynamic>> createParentPermission(
    dynamic childId, {
    required String type,
    required String date,
    required String reason,
  }) async {
    final data = await _request('POST', '/parent/children/$childId/permissions',
        body: {'type': type, 'date': date, 'reason': reason});
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<List<dynamic>> getParentAnnouncements() async {
    final data = await _request('GET', '/parent/announcements');
    return _listOf(data);
  }

  // ---- Peserta PPL (dashboard website sudah ada; mobile API
  // BELUM ada per cek 2026-12-19: semua rute /ppl* membalas HTML
  // portal, bukan 401 JSON. Spesifikasi lengkap API_REQUEST.md
  // butir 10. Metode ini siap pakai begitu server menyambungkan
  // dashboard PPL website ke mobile API; layar menampilkan
  // keadaan jujur menunggu server selama belum ada.) ----

  /// Dashboard PPL sesuai peran pemanggil: peserta = datanya
  /// sendiri, guru pembimbing = peserta bimbingannya, kepala
  /// sekolah/admin = semua peserta, siswa/orang tua = daftar
  /// peserta aktif (info sekolah, tanpa data pribadi).
  Future<Map<String, dynamic>> getPplDashboard() async {
    final data = await _request('GET', '/ppl/dashboard');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<List<Map<String, dynamic>>> getPplParticipants(
      {String? status, String? query}) async {
    final data = await _request('GET', '/ppl/participants', query: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (query != null && query.isNotEmpty) 'q': query,
    });
    return _listOf(data)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// Modul PPL peserta: schedule|attendance|journals|documents|
  /// guidance|assessment|certificate. [participantId] hanya untuk
  /// pembimbing/kepala sekolah/admin melihat peserta tertentu.
  Future<List<Map<String, dynamic>>> getPplModule(String module,
      {dynamic participantId}) async {
    final path = participantId == null
        ? '/ppl/$module'
        : '/ppl/participants/$participantId/$module';
    final data = await _request('GET', path);
    if (data is Map && data[module] is List) {
      return (data[module] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final list = _listOf(data)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (list.isNotEmpty) return list;
    // Ada kunci daftar walau kosong = memang kosong, bukan 1 item
    // palsu. Map tunggal hanya untuk modul sertifikat/detail.
    final hasListKey = data is Map && data.values.any((v) => v is List);
    if (hasListKey) return [];
    return data is Map && data.isNotEmpty
        ? [Map<String, dynamic>.from(data)]
        : [];
  }

  Future<void> pplCheckIn({String note = ''}) async {
    await _request('POST', '/ppl/attendance/check-in', body: {'note': note});
  }

  Future<void> createPplJournal({
    required String weekLabel,
    required String activities,
    String reflection = '',
    String obstacles = '',
  }) async {
    await _request('POST', '/ppl/journals', body: {
      'week_label': weekLabel,
      'activities': activities,
      'reflection': reflection,
      'obstacles': obstacles,
    });
  }

  /// Unggah RPP/tugas/materi/laporan/dokumentasi peserta PPL.
  Future<void> uploadPplDocument({
    required String type,
    required String title,
    String description = '',
    List<int>? fileBytes,
    String? fileName,
  }) async {
    await _multipart('/ppl/documents',
        fields: {
          'type': type,
          'title': title,
          'description': description,
        },
        fileField: fileBytes != null ? 'file' : null,
        fileBytes: fileBytes,
        fileName: fileName);
  }

  /// Guru pamong memberi/mengatur tugas PPL untuk peserta
  /// bimbingannya (judul, keterangan, tenggat). Hanya pamong
  /// peserta itu; peserta lain wajib 403 dari server.
  Future<void> createPplTask(dynamic participantId,
      {required String title,
      String description = '',
      String deadline = ''}) async {
    await _request('POST', '/ppl/participants/$participantId/tasks', body: {
      'title': title,
      'description': description,
      'deadline': deadline,
    });
  }

  Future<void> updatePplTask(dynamic taskId,
      {required String title,
      String description = '',
      String deadline = ''}) async {
    await _request('PUT', '/ppl/tasks/$taskId', body: {
      'title': title,
      'description': description,
      'deadline': deadline,
    });
  }

  Future<void> deletePplTask(dynamic taskId) async {
    await _request('DELETE', '/ppl/tasks/$taskId');
  }

  /// Peserta mengumpulkan tugas PPL dari guru pamongnya.
  Future<void> submitPplTask(dynamic taskId,
      {String note = '', List<int>? fileBytes, String? fileName}) async {
    await _multipart('/ppl/tasks/$taskId/submit',
        fields: {'note': note},
        fileField: fileBytes != null ? 'file' : null,
        fileBytes: fileBytes,
        fileName: fileName);
  }

  /// Guru pamong menilai pengumpulan tugas peserta bimbingannya.
  Future<void> gradePplTask(dynamic participantId, dynamic taskId,
      {required num score, String note = ''}) async {
    await _request(
        'POST', '/ppl/participants/$participantId/tasks/$taskId/grade',
        body: {'score': score, 'note': note});
  }

  /// Guru pembimbing memberi bimbingan/catatan ke peserta.
  Future<void> createPplGuidance(dynamic participantId,
      {required String note, String topic = ''}) async {
    await _request('POST', '/ppl/participants/$participantId/guidance',
        body: {'note': note, 'topic': topic});
  }

  /// Guru pembimbing/kepala sekolah memberi penilaian peserta.
  Future<void> createPplAssessment(dynamic participantId,
      {required num score, String note = '', String aspect = 'akhir'}) async {
    await _request('POST', '/ppl/participants/$participantId/assessment',
        body: {'score': score, 'note': note, 'aspect': aspect});
  }

  /// Admin kelola peserta + tunjuk guru pembimbing.
  Future<Map<String, dynamic>> saveAdminPplParticipant(
      Map<String, dynamic> body,
      {dynamic id}) async {
    final data = id == null
        ? await _request('POST', '/admin/ppl/participants', body: body)
        : await _request('PUT', '/admin/ppl/participants/$id', body: body);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<void> assignPplMentor(dynamic participantId,
      {required dynamic mentorTeacherId}) async {
    await _request('POST', '/admin/ppl/participants/$participantId/mentor',
        body: {'mentor_teacher_id': mentorTeacherId});
  }

  Future<void> deleteAdminPplParticipant(dynamic id) async {
    await _request('DELETE', '/admin/ppl/participants/$id');
  }

  /// Guru pamong menyetujui kelulusan peserta bimbingannya.
  /// Syarat sertifikat: masa selesai + jurnal/laporan lengkap +
  /// penilaian sudah ada; server wajib menolak (422) bila belum.
  /// Sesudah ini sertifikat menunggu pengesahan kepala sekolah.
  Future<void> approvePplCertificateAsMentor(dynamic participantId,
      {String note = ''}) async {
    await _request(
        'POST', '/ppl/participants/$participantId/certificate/mentor-approval',
        body: {'note': note});
  }

  /// Kepala sekolah mengesahkan sertifikat peserta. Hanya boleh
  /// sesudah persetujuan guru pamong; server wajib menolak (422)
  /// bila pamong belum menyetujui. Sesudah ini peserta bisa
  /// melihat/mencetak/mengunduh sertifikat.
  Future<void> approvePplCertificateAsPrincipal(dynamic participantId,
      {String note = ''}) async {
    await _request('POST',
        '/ppl/participants/$participantId/certificate/principal-approval',
        body: {'note': note});
  }

  /// Bypass resmi bila kepala sekolah sibuk — BUKAN bypass
  /// diam-diam. Guru pamong mengajukan bypass dengan alasan
  /// wajib; server mencatat audit log + push notifikasi ke
  /// kepala sekolah. Pengajuan saja TIDAK membuka sertifikat.
  Future<void> requestPplCertificateBypass(dynamic participantId,
      {required String reason}) async {
    await _request(
        'POST', '/ppl/participants/$participantId/certificate/bypass-request',
        body: {'reason': reason});
  }

  /// Kepala sekolah memutuskan pengajuan bypass: setujui
  /// (= memberi delegasi pengesahan ke pemohon/pamong) atau
  /// tolak. Tercatat audit log + push ke pamong + peserta.
  Future<void> decidePplCertificateBypass(dynamic participantId,
      {required bool approve, String note = ''}) async {
    await _request(
        'POST', '/ppl/participants/$participantId/certificate/bypass-approval',
        body: {'decision': approve ? 'approve' : 'reject', 'note': note});
  }

  /// Kepala sekolah mendelegasikan pengesahan sertifikat ke
  /// guru pamong/admin tertentu (per peserta, atau global bila
  /// [participantId] kosong lewat endpoint delegasi umum).
  /// Penerima delegasi mengesahkan ATAS NAMA kepala sekolah dan
  /// itu tertulis di sertifikat. Tercatat + notifikasi.
  Future<void> delegatePplCertificateApproval(
      {dynamic participantId,
      required dynamic delegateUserId,
      String note = ''}) async {
    final path = participantId == null
        ? '/ppl/certificate/delegation'
        : '/ppl/participants/$participantId/certificate/delegate';
    await _request('POST', path,
        body: {'delegate_user_id': delegateUserId, 'note': note});
  }

  /// Cabut delegasi pengesahan (hanya kepala sekolah).
  Future<void> revokePplCertificateDelegation({dynamic participantId}) async {
    final path = participantId == null
        ? '/ppl/certificate/delegation'
        : '/ppl/participants/$participantId/certificate/delegate';
    await _request('DELETE', path);
  }

  /// Penerima delegasi (pamong/admin) mengesahkan sertifikat
  /// atas nama kepala sekolah. Server wajib 403 bila tidak ada
  /// delegasi aktif untuk pemanggil + audit log + push ke
  /// peserta dan kepala sekolah.
  Future<void> approvePplCertificateAsDelegate(dynamic participantId,
      {String note = ''}) async {
    await _request('POST',
        '/ppl/participants/$participantId/certificate/delegated-approval',
        body: {'note': note});
  }

  // ---- OSIS (menu otomatis siswa pengurus OSIS) ----
  // Cek live 2026-12-19 23.08 WIB: GET /osis 200 (portal_url,
  // divisions 12 seksi + koordinator, announcements, events)
  // TETAPI tanpa officers/members; /osis/members|programs|
  // agenda|announcements|documentation 401 JSON tanpa token
  // (rute ada, positif login OSIS belum dibuktikan Icol).
  // Tab Pengurus menggabung members + koordinator seksi +
  // akun login (mergeOsisOfficers); kebutuhan server lengkap
  // API_REQUEST.md butir 11.

  /// Data OSIS asli: {portal_url, divisions, announcements,
  /// events} (+ officers/programs bila server menambahkannya).
  Future<Map<String, dynamic>> getOsisDashboard() async {
    final data = await _request('GET', '/osis');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  void _guardOsisCreate(String module, String label) {
    if (!osisAccess.canCreate(module)) {
      throw ApiException(
          'Jabatan ${osisAccess.label.isEmpty ? 'OSIS' : osisAccess.label} '
          'tidak berhak menambah $label. ${osisAccess.rightsSummary}.',
          statusCode: 403);
    }
  }

  /// Modul OSIS: members|programs|agenda|announcements|
  /// documentation.
  Future<List<Map<String, dynamic>>> getOsisModule(String module) async {
    final data = await _request('GET', '/osis/$module');
    // Bentuk respons fleksibel: list langsung, atau map berisi
    // <modul>/items/data/results/officers/members. Map tanpa
    // daftar = kosong jujur, jangan dibungkus jadi 1 item palsu.
    if (data is Map) {
      for (final k in [
        module,
        'items',
        'data',
        'results',
        'officers',
        'members'
      ]) {
        if (data[k] is List) {
          return (data[k] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      return [];
    }
    return _listOf(data)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// Pengurus OSIS membuat program/agenda/pengumuman OSIS
  /// sesuai hak jabatannya (OsisPolicy). Server wajib menolak
  /// (403) yang bukan pengurus / di luar hak jabatannya.
  Future<void> createOsisItem(String module,
      {required String title,
      String description = '',
      String date = ''}) async {
    _guardOsisCreate(module, module);
    await _request('POST', '/osis/$module',
        body: osisCreateBody(module,
            title: title, description: description, date: date));
  }

  /// Badan kirim modul OSIS sesuai field server: pengumuman
  /// wajib `content` (bukan description, ditolak 422), program
  /// dan agenda memakai description (+date untuk agenda).
  @visibleForTesting
  static Map<String, dynamic> osisCreateBody(String module,
      {required String title, String description = '', String date = ''}) {
    if (module == 'announcements') {
      return {'title': title, 'content': description};
    }
    return {
      'title': title,
      'description': description,
      if (date.isNotEmpty) 'date': date,
    };
  }

  /// OSIS diperluas: aspirasi/pengajuan/absensi/surat.
  /// Server wajib 403 sesuai matriks jabatan OsisPolicy;
  /// siswa biasa hanya boleh POST aspirasi + GET miliknya.
  Future<dynamic> createOsisExpansionItem(
      String module, Map<String, dynamic> body) async {
    return _request('POST', '/osis/$module', body: body);
  }

  Future<dynamic> actOsisExpansionItem(
      String module, dynamic id, Map<String, dynamic> body) async {
    if (module == 'activity-proposals') {
      final ok = body['status'] == 'disetujui';
      return _request(
          'POST', '/osis/activity-proposals/$id/${ok ? 'approve' : 'reject'}',
          body: body);
    }
    return _request('PATCH', '/osis/$module/$id', body: body);
  }

  /// Titip KBM semua guru untuk kepala sekolah (API_REQUEST
  /// butir 27; layar rekap jujur menunggu server bila 403/404).
  Future<List<dynamic>> getPrincipalKbmDelegations({String? date}) async {
    final data = await _request('GET', '/principal/kbm-delegations',
        query: date != null ? {'date': date} : null);
    return _listOf(data);
  }

  /// Unggah dokumentasi kegiatan OSIS (foto/berkas).
  Future<void> uploadOsisDocumentation({
    required String title,
    String description = '',
    List<int>? fileBytes,
    String? fileName,
  }) async {
    _guardOsisCreate('documentation', 'dokumentasi');
    await _multipart('/osis/documentation',
        fields: {'title': title, 'description': description},
        fileField: fileBytes != null ? 'file' : null,
        fileBytes: fileBytes,
        fileName: fileName);
  }

  // ---- Rekam Siswa Bermasalah / BK (butir 23) ----
  // Sensitif: server wajib 403 siswa/orang tua/PPL/guru biasa,
  // wali kelas hanya kelasnya. Penjaga lokal menolak duluan.
  void _guardBk() {
    if (!canAccessBk) {
      throw ApiException(
          'Catatan BK hanya untuk guru BK, wali kelas, kepala '
          'sekolah, dan admin.',
          statusCode: 403);
    }
  }

  Future<List<Map<String, dynamic>>> getBkRecords(
      {String query = '', String status = ''}) async {
    _guardBk();
    final data = await _request('GET', '/bk/records', query: {
      if (query.isNotEmpty) 'q': query,
      if (status.isNotEmpty) 'status': status,
      'per_page': '500',
    });
    final raw = data is Map ? (data['data'] ?? data['records']) : data;
    return raw is List
        ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : [];
  }

  Future<Map<String, dynamic>> getBkRecord(dynamic id) async {
    _guardBk();
    final data = await _request('GET', '/bk/records/$id');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<Map<String, dynamic>> createBkRecord(Map<String, dynamic> body) async {
    _guardBk();
    final data = await _request('POST', '/bk/records', body: body);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<Map<String, dynamic>> updateBkRecord(
      dynamic id, Map<String, dynamic> body) async {
    _guardBk();
    final data = await _request('PUT', '/bk/records/$id', body: body);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// Siswa untuk pemilih form (BK semua, wali kelas kelasnya).
  Future<List<Map<String, dynamic>>> getBkStudents({String query = ''}) async {
    _guardBk();
    final data = await _request('GET', '/bk/students',
        query: {if (query.isNotEmpty) 'q': query, 'per_page': '500'});
    final raw = data is Map ? (data['data'] ?? data['students']) : data;
    return raw is List
        ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : [];
  }

  /// Peringatan alfa: wali kelas (kelasnya), BK/kepsek/admin
  /// (semua), pengurus OSIS ketua/wakil/sekretaris/kedisiplinan/
  /// keamanan (semua). Server menegakkan 403 peran lain.
  Future<List<Map<String, dynamic>>> getAlfaWarnings() async {
    if (!canAccessBk && !canAccessOsis) {
      throw ApiException(
          'Peringatan alfa khusus wali kelas, BK, kepala sekolah, '
          'admin, dan pengurus OSIS.',
          statusCode: 403);
    }
    final data = await _request('GET', '/bk/alfa-warnings');
    final raw = data is Map ? (data['items'] ?? data['data']) : data;
    return raw is List
        ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : [];
  }

  /// Laporkan siswa alfa ke pembina OSIS / guru kesiswaan.
  Future<Map<String, dynamic>> reportAlfaWarning(dynamic studentId,
      {required String target, String note = ''}) async {
    final data = await _request(
        'POST', '/bk/alfa-warnings/$studentId/report',
        body: {'target': target, if (note.isNotEmpty) 'note': note});
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// Pantauan bolos jam: hadir jam awal, alfa jam berikutnya.
  /// Sesi guru belum presensi = belum dicek, bukan alfa.
  Future<Map<String, dynamic>> getBolosJam({String? date}) async {
    // Guru mapel biasa boleh: server membatasi ke jamnya sendiri
    // (tampilan simple). Wali/BK/OSIS melihat pantauan penuh.
    if (!canAccessBk && !canAccessOsis && currentRole != 'guru') {
      throw ApiException(
          'Pantauan bolos jam khusus guru, wali kelas, BK, kepala '
          'sekolah, admin, dan pengurus OSIS.',
          statusCode: 403);
    }
    final data = await _request('GET', '/bk/bolos-jam',
        query: {if (date != null) 'date': date});
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<Map<String, dynamic>> reportBolosJam(dynamic studentId,
      {required String target, String note = '', String? date}) async {
    final data = await _request(
        'POST', '/bk/bolos-jam/$studentId/report',
        body: {
          'target': target,
          if (note.isNotEmpty) 'note': note,
          if (date != null) 'date': date,
        });
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// Tugas tambahan guru (kesiswaan/BK/kurikulum/pembina OSIS):
  /// khusus admin & kepala sekolah, server menegakkan 403.
  Future<Map<String, dynamic>> getTeacherDuties() async {
    if (!isAdminOrPrincipal) {
      throw ApiException(
          'Tugas tambahan guru khusus admin dan kepala sekolah.',
          statusCode: 403);
    }
    final data = await _request('GET', '/bk/teacher-duties');
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<Map<String, dynamic>> saveTeacherDuties(dynamic teacherId,
      {required List<String> duties, String custom = ''}) async {
    final data = await _request(
        'POST', '/bk/teacher-duties/$teacherId',
        body: {'duties': duties, if (custom.isNotEmpty) 'custom': custom});
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  Future<void> reportCrash({
    required String errorType,
    required String message,
    String? stackTrace,
    String page = 'Flutter framework',
  }) async {
    try {
      if (!isLoggedIn) return;
      final appVersion = await getAppVersionString();
      final build = await getBuildNumber();
      await _request(
        'POST',
        '/crash-report',
        allowRetry: false,
        body: {
          'app_version': appVersion,
          'build_number': build,
          'page': page,
          'error_type': errorType,
          'message': message,
          'stack_trace': stackTrace ?? '',
        },
      );
    } catch (_) {
      // Never throw from crash reporter
    }
  }
}

class _GetCacheEntry {
  final dynamic data;
  final DateTime expiresAt;
  const _GetCacheEntry(this.data, this.expiresAt);
}
