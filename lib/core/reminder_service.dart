import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Satu pengingat terjadwal di HP (bukan dari server).
class ReminderItem {
  const ReminderItem({
    required this.id,
    required this.title,
    required this.body,
    required this.when,
  });

  final int id;
  final String title;
  final String body;
  final DateTime when;
}

/// Pengingat lokal: pelajaran/ujian siswa, jam mengajar/jurnal guru.
/// Dijadwalkan di HP sendiri (flutter_local_notifications), jadi tetap
/// bunyi walau internet mati. Di web fitur ini tidak menjadwalkan apa pun
/// (daftar pengingat tetap bisa dilihat di halaman Pengingat).
class ReminderService {
  ReminderService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _kEnabled = 'reminder_enabled';
  static const _kMinutesBefore = 'reminder_minutes_before';

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kEnabled) ?? true;
  }

  static Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, value);
    if (!value) await cancelAll();
  }

  static Future<int> minutesBefore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kMinutesBefore) ?? 15;
  }

  static Future<void> setMinutesBefore(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kMinutesBefore, value);
  }

  static Future<void> _init() async {
    if (_ready || kIsWeb) return;
    tz_data.initializeTimeZones();
    // Zona waktu sekolah (WIB). Jadwal dari server adalah jam dinding WIB.
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {}
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _ready = true;
  }

  /// Minta izin notifikasi Android 13+/iOS. Mengembalikan true bila boleh.
  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
              alert: true, badge: true, sound: true) ??
          false;
    }
    return true;
  }

  static Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _init();
    await _plugin.cancelAll();
  }

  /// Jadwalkan ulang semua pengingat (yang lama dihapus dulu agar tidak dobel).
  /// Hanya pengingat di masa depan yang dipasang.
  static Future<int> scheduleAll(List<ReminderItem> items) async {
    if (kIsWeb) return 0;
    if (!await isEnabled()) return 0;
    await _init();
    await _plugin.cancelAll();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'pengingat_sekolah',
        'Pengingat Sekolah',
        channelDescription:
            'Pengingat pelajaran, ujian, jam mengajar, dan jurnal',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    var count = 0;
    final now = DateTime.now();
    for (final item in items) {
      if (!item.when.isAfter(now)) continue;
      try {
        await _plugin.zonedSchedule(
          item.id,
          item.title,
          item.body,
          tz.TZDateTime.from(item.when, tz.local),
          details,
          // Inexact: tidak perlu izin alarm persis, cukup untuk pengingat.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        count++;
      } catch (_) {
        // Satu pengingat gagal tidak boleh menggagalkan yang lain.
      }
    }
    return count;
  }
}
