import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'reminder_service.dart';

/// Handler pesan FCM saat aplikasi di latar belakang / tertutup.
/// Wajib fungsi top-level + @pragma agar tidak dibuang tree-shaking.
/// Notifikasi berisi judul/isi ditampilkan sistem sendiri di channel
/// syafiiyah_default_v11 (meta-data AndroidManifest); di sini cukup
/// inisialisasi Firebase agar handler tidak error.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Tanpa google-services.json Firebase memang tidak bisa init;
    // jangan sampai handler latar belakang membuat aplikasi crash.
  }
}

/// Notifikasi dorong (push) dari server sekolah lewat Firebase (FCM).
///
/// Aman bila `android/app/google-services.json` BELUM ada (mis. build
/// di komputer lain / web): inisialisasi gagal ditangkap, aplikasi
/// tetap jalan normal, status tampil jujur di Profil. File itu ada di
/// laptop Sandi untuk package
/// id.sch.smksalafiyahsyafiiyah.safiyahmobile — jangan dibuat palsu.
class FcmService {
  FcmService._();

  static const channelId = 'syafiiyah_default_v11';

  static bool _ready = false;
  static bool _starting = false;
  static String _status = 'belum dicek';
  static StreamSubscription<String>? _tokenSub;
  static StreamSubscription<RemoteMessage>? _messageSub;

  /// Status jujur untuk ditampilkan di Profil > Notifikasi.
  static String get status => _status;
  static bool get isReady => _ready;

  /// Panggil saat aplikasi dibuka (sudah login) dan sesudah login.
  /// Minta izin, ambil token, daftarkan ke POST /devices, dengarkan
  /// token baru + pesan saat aplikasi terbuka. Semua kegagalan
  /// ditelan: push tidak boleh menggagalkan login/aplikasi.
  static Future<void> start() async {
    if (kIsWeb) {
      _status = 'push hanya di HP Android/iPhone, bukan web';
      return;
    }
    if (_starting) return;
    _starting = true;
    try {
      await Firebase.initializeApp();
    } catch (_) {
      _ready = false;
      _status = 'Firebase belum terpasang di build ini '
          '(google-services.json belum ada)';
      _starting = false;
      return;
    }
    try {
      FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        _status = 'izin notifikasi ditolak di HP ini';
        _starting = false;
        return;
      }
      // iOS: tampilkan juga saat aplikasi terbuka.
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      _messageSub ??= FirebaseMessaging.onMessage.listen((message) {
        final n = message.notification;
        final title = n?.title ?? message.data['title']?.toString() ?? '';
        final body = n?.body ?? message.data['body']?.toString() ?? '';
        if (title.isEmpty && body.isEmpty) return;
        // Android tidak menampilkan notifikasi FCM saat aplikasi
        // terbuka; tampilkan sendiri lewat notifikasi lokal.
        ReminderService.showPush(
          title.isEmpty ? 'Syafiiyah Mobile' : title,
          body,
        );
      });
      _tokenSub ??= messaging.onTokenRefresh.listen((token) {
        _register(token);
      });
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _register(token);
      } else {
        _status = 'token push belum didapat dari Firebase';
      }
      _ready = true;
    } catch (_) {
      _status = 'push belum aktif di HP ini, coba buka lagi aplikasinya';
    } finally {
      _starting = false;
    }
  }

  static Future<void> _register(String token) async {
    if (!ApiClient.instance.isLoggedIn) {
      _status = 'siap, token didaftarkan sesudah login';
      return;
    }
    try {
      await ApiClient.instance.registerDevice(fcmToken: token);
      _status = 'aktif, HP ini terdaftar menerima notifikasi sekolah';
    } catch (_) {
      _status = 'token ada, tetapi belum terdaftar ke server sekolah';
    }
  }
}
