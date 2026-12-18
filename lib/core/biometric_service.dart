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
class BiometricService {
  BiometricService._();

  static final LocalAuthentication _auth = LocalAuthentication();

  static String _key(String username) => 'biometric_enabled_$username';

  static Future<bool> isEnabledFor(String username) async {
    if (username.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(username)) ?? false;
  }

  static Future<void> setEnabledFor(String username, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(username), value);
  }

  /// Pindahkan kunci biometrik sesudah username diganti, agar sidik
  /// jari tetap aktif untuk username baru dan kunci lama bersih.
  static Future<void> renameUser(String oldUsername, String newUsername) async {
    if (oldUsername.isEmpty || oldUsername == newUsername) return;
    final prefs = await SharedPreferences.getInstance();
    final wasOn = prefs.getBool(_key(oldUsername)) ?? false;
    await prefs.remove(_key(oldUsername));
    if (wasOn) await prefs.setBool(_key(newUsername), true);
  }

  /// HP punya sensor biometrik dan sudah ada sidik jari/wajah terdaftar?
  static Future<bool> canUse() async {
    if (kIsWeb) return false;
    try {
      if (!await _auth.isDeviceSupported()) return false;
      if (!await _auth.canCheckBiometrics) return false;
      final available = await _auth.getAvailableBiometrics();
      return available.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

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
