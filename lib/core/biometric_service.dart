import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kunci sidik jari / Face ID untuk membuka aplikasi.
///
/// Diaktifkan per akun dari halaman Profil (harus lolos sidik jari dulu
/// saat mengaktifkan). Sesudah aktif, aplikasi yang dibuka lagi meminta
/// sidik jari/wajah sebelum masuk dashboard; sesi login tetap yang lama,
/// jadi tidak perlu ketik kata sandi tiap membuka aplikasi.
/// Di web fitur ini tidak tersedia (tidak ada sensor).
enum BiometricKind { none, fingerprint, face, both }

extension BiometricKindLabel on BiometricKind {
  String get label => switch (this) {
        BiometricKind.fingerprint => 'Sidik Jari',
        BiometricKind.face => 'Face ID',
        BiometricKind.both => 'Sidik Jari / Face ID',
        BiometricKind.none => 'Biometrik',
      };
  String get prompt => switch (this) {
        BiometricKind.fingerprint => 'Tempelkan sidik jari',
        BiometricKind.face => 'Hadapkan wajah ke kamera',
        BiometricKind.both => 'Tempelkan sidik jari atau hadapkan wajah',
        BiometricKind.none => 'Verifikasi biometrik',
      };
}

class BiometricService {
  BiometricService._();

  static final LocalAuthentication _auth = LocalAuthentication();

  static String _key(String username) => 'biometric_enabled_$username';
  static const _kLastEnabled = 'biometric_last_enabled_username';
  static String _offeredKey(String username) =>
      'biometric_offered_$username';

  static BiometricKind kindFromTypes(List<BiometricType> types) {
    final finger = types.contains(BiometricType.fingerprint);
    final face = types.contains(BiometricType.face);
    if (finger && face) return BiometricKind.both;
    if (face) return BiometricKind.face;
    if (finger) return BiometricKind.fingerprint;
    // Android kadang hanya melaporkan strong/weak tanpa jenisnya;
    // label gabungan jujur untuk keadaan itu.
    if (types.contains(BiometricType.strong) ||
        types.contains(BiometricType.weak) ||
        types.contains(BiometricType.iris)) {
      return BiometricKind.both;
    }
    return BiometricKind.none;
  }

  /// Tombol login hanya bila sensor ada, akun pernah mengaktifkan,
  /// dan sesi terkunci akun itu masih tersimpan di HP ini.
  static bool shouldShowLoginButton({
    required BiometricKind kind,
    required bool enabled,
    required bool hasLockedSession,
  }) =>
      kind != BiometricKind.none && enabled && hasLockedSession;

  static Future<String> lastEnabledUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kLastEnabled) ?? '';
  }

  static Future<bool> wasOffered(String username) async {
    if (username.isEmpty) return true;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_offeredKey(username)) ?? false;
  }

  static Future<void> markOffered(String username) async {
    if (username.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_offeredKey(username), true);
  }

  static Future<bool> isEnabledFor(String username) async {
    if (username.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(username)) ?? false;
  }

  static Future<void> setEnabledFor(String username, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(username), value);
    if (value) {
      await prefs.setString(_kLastEnabled, username);
      await prefs.setBool(_offeredKey(username), true);
    } else if (prefs.getString(_kLastEnabled) == username) {
      await prefs.remove(_kLastEnabled);
    }
  }

  /// Pindahkan kunci biometrik sesudah username diganti, agar sidik
  /// jari tetap aktif untuk username baru dan kunci lama bersih.
  static Future<void> renameUser(String oldUsername, String newUsername) async {
    if (oldUsername.isEmpty || oldUsername == newUsername) return;
    final prefs = await SharedPreferences.getInstance();
    final wasOn = prefs.getBool(_key(oldUsername)) ?? false;
    await prefs.remove(_key(oldUsername));
    if (wasOn) {
      await prefs.setBool(_key(newUsername), true);
      await prefs.setString(_kLastEnabled, newUsername);
    }
  }

  /// Jenis biometrik yang benar-benar terdaftar di HP ini.
  static Future<BiometricKind> availableKind() async {
    if (kIsWeb) return BiometricKind.none;
    try {
      if (!await _auth.isDeviceSupported()) return BiometricKind.none;
      if (!await _auth.canCheckBiometrics) return BiometricKind.none;
      return kindFromTypes(await _auth.getAvailableBiometrics());
    } catch (_) {
      return BiometricKind.none;
    }
  }

  /// HP punya sensor biometrik dan sudah ada sidik jari/wajah terdaftar?
  static Future<bool> canUse() async =>
      await availableKind() != BiometricKind.none;

  /// Minta sidik jari/wajah. true bila lolos.
  static Future<bool> authenticate(String reason) async {
    if (kIsWeb) return false;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
