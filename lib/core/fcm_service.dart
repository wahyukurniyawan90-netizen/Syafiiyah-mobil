import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'reminder_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Push otomatis: dipanggil saat aplikasi dibuka (sudah login),
/// sesudah login, saat aplikasi kembali ke depan, dan saat Profil
/// dibuka. Pengguna tidak perlu mengetuk apa pun; izin sistem hanya
/// diminta sekali bila belum pernah ditentukan. Kegagalan jaringan
/// dicoba lagi otomatis dengan jeda bertahap.
class FcmService {
  FcmService._();

  static const channelId = ReminderService.pushChannelId;
  static const activeStatus =
      'aktif, HP ini terdaftar menerima notifikasi sekolah';
  static const retryDelays = <Duration>[
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 45),
    Duration(minutes: 2),
  ];

  static final ValueNotifier<String> statusListenable =
      ValueNotifier<String>('menyiapkan notifikasi otomatis…');

  static bool _ready = false;
  static bool _starting = false;

  /// Izin ditolak permanen di HP: baris Profil membuka Pengaturan.
  static bool permissionDenied = false;

  /// Izin belum ditentukan: dialog penjelasan premium boleh tampil.
  static bool permissionNotDetermined = false;
  static const explainedKey = 'notif_permission_explained_v1';
  static const deniedStatus =
      'izin ditolak, ketuk untuk membuka Pengaturan Notifikasi';
  static const notDeterminedStatus =
      'izin belum diberikan, ketuk untuk mengizinkan';
  static String? _pendingToken;
  static String? _registeredToken;
  static int _retryIndex = 0;
  static Timer? _retryTimer;
  static StreamSubscription<String>? _tokenSub;
  static StreamSubscription<RemoteMessage>? _messageSub;

  static String get status => statusListenable.value;
  static bool get isReady => _ready;

  static void _setStatus(String value) {
    if (statusListenable.value != value) statusListenable.value = value;
  }

  static Future<void> start() async {
    if (kIsWeb) {
      _setStatus('push hanya di HP Android/iPhone, bukan web');
      return;
    }
    if (_starting) return;
    _starting = true;
    try {
      try {
        await Firebase.initializeApp();
      } catch (_) {
        _ready = false;
        _setStatus('Firebase belum terpasang di build ini '
            '(google-services.json belum ada)');
        return;
      }
      // Kanal v12 dibuat eksplisit berbunyi dulu, sebelum token/
      // pesan apa pun, agar tidak terkunci senyap seperti v11.
      await ReminderService.ensureChannels();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;

      // JANGAN minta izin di sini: start() juga dipanggil dari
      // main() sebelum layar tampil, permintaan saat itu bisa
      // langsung dianggap ditolak HP (foto Sandi 2026-12-20).
      // Izin diminta sesudah dialog penjelasan premium tampil
      // (MainShell) atau saat pengguna mengetuk baris Profil.
      final settings = await messaging.getNotificationSettings();
      permissionDenied =
          settings.authorizationStatus == AuthorizationStatus.denied;
      permissionNotDetermined =
          settings.authorizationStatus == AuthorizationStatus.notDetermined;
      if (permissionDenied) {
        _setStatus(deniedStatus);
        return;
      }
      if (permissionNotDetermined) {
        _setStatus(notDeterminedStatus);
        return;
      }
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
        ReminderService.showPush(
          title.isEmpty ? 'Syafiiyah Mobile' : title,
          body,
        );
      });
      _tokenSub ??= messaging.onTokenRefresh.listen((token) {
        _pendingToken = token;
        _registeredToken = null;
        _retryIndex = 0;
        _register(token);
      });
      final token = _pendingToken ?? await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        _pendingToken = token;
        await _register(token);
      } else {
        _setStatus('menyiapkan token notifikasi otomatis…');
        _scheduleRetry();
      }
      _ready = true;
    } catch (_) {
      _setStatus('menyiapkan notifikasi otomatis…');
      _scheduleRetry();
    } finally {
      _starting = false;
    }
  }

  static Future<void> _register(String token) async {
    if (!ApiClient.instance.isLoggedIn) {
      _pendingToken = token;
      _setStatus('siap, token didaftarkan sesudah login');
      return;
    }
    if (_registeredToken == token) {
      _setStatus(activeStatus);
      return;
    }
    try {
      await ApiClient.instance.registerDevice(fcmToken: token);
      _registeredToken = token;
      _pendingToken = token;
      _retryIndex = 0;
      _retryTimer?.cancel();
      _setStatus(activeStatus);
    } catch (_) {
      _pendingToken = token;
      _setStatus('mendaftarkan HP ini otomatis…');
      _scheduleRetry();
    }
  }

  static void _scheduleRetry() {
    if (_retryTimer?.isActive ?? false) return;
    if (_retryIndex >= retryDelays.length) return;
    final delay = retryDelays[_retryIndex++];
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      start();
    });
  }

  /// Dialog penjelasan hanya sekali: belum pernah dijelaskan DAN
  /// izin HP belum ditentukan. Ditolak permanen tidak ditanya lagi,
  /// jalurnya Pengaturan lewat baris Profil.
  static Future<bool> shouldShowExplanation() async {
    if (kIsWeb) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(explainedKey) ?? false) return false;
      await Firebase.initializeApp();
      final settings =
          await FirebaseMessaging.instance.getNotificationSettings();
      return settings.authorizationStatus ==
          AuthorizationStatus.notDetermined;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markExplained() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(explainedKey, true);
    } catch (_) {}
  }

  /// Minta izin sistem (hanya dari dialog penjelasan / ketuk Profil,
  /// saat layar sudah tampil). true bila diizinkan.
  static Future<bool> requestPermission() async {
    await markExplained();
    try {
      await Firebase.initializeApp();
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      permissionDenied =
          settings.authorizationStatus == AuthorizationStatus.denied;
      permissionNotDetermined =
          settings.authorizationStatus == AuthorizationStatus.notDetermined;
      if (permissionDenied) {
        _setStatus(deniedStatus);
        return false;
      }
      if (permissionNotDetermined) {
        _setStatus(notDeterminedStatus);
        return false;
      }
      await start();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Buka Pengaturan Notifikasi aplikasi di HP (Android/iOS).
  static Future<bool> openNotificationSettings() async {
    try {
      const channel = MethodChannel('safiyah/settings');
      return await channel.invokeMethod<bool>('openNotificationSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Sesudah logout token HP tidak boleh dianggap milik akun lama;
  /// login berikutnya mendaftarkannya lagi otomatis.
  static void resetForLogout() {
    _registeredToken = null;
    _retryIndex = 0;
    _retryTimer?.cancel();
    _setStatus('siap, token didaftarkan sesudah login');
  }
}
