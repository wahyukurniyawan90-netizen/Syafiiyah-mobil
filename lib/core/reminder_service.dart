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
    this.kind = 'pelajaran',
    this.payload,
  });

  final int id;
  final String title;
  final String body;
  final DateTime when;

  /// Jenis pengingat: jadwal_pagi, pelajaran, mengajar, ujian, jurnal, tugas.
  /// Menentukan bunyi notifikasi kustomnya.
  final String kind;

  /// Data sesi yang dibawa notifikasi (mis. 'lesson:12:prep').
  /// Diketuk -> aplikasi dibuka -> pop-up persiapan/selesai
  /// sesi itu tampil. Android tidak mengizinkan pop-up di atas
  /// aplikasi lain tanpa izin khusus, jadi ini jalurnya.
  final String? payload;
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
  static const _kSoundEnabled = 'reminder_sound_enabled';
  static const _kPendingPayload = 'reminder_pending_payload';

  /// Payload notifikasi terakhir yang diketuk (sekali pakai).
  /// Beranda guru membacanya untuk menampilkan pop-up sesi itu.
  static Future<String?> consumePendingPayload() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_kPendingPayload);
    if (v != null) await prefs.remove(_kPendingPayload);
    return v;
  }

  static Future<void> _storePendingPayload(String? payload) async {
    if (payload == null || payload.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPendingPayload, payload);
  }

  /// Kanal push server. Server WAJIB mengirim channel_id ini.
  static const pushChannelId = 'syafiiyah_default_v12';
  static const pushSoundName = 'bunyi_push';

  /// Semua kanal (id, nama, file bunyi) dibuat eksplisit berbunyi
  /// Importance.high di _init. Jangan mengandalkan pembuatan
  /// implisit saat notifikasi pertama: kanal yang pertama terbuat
  /// tanpa bunyi terkunci senyap selamanya di HP itu.
  static const channelSpecs = <(String, String, String)>[
    (pushChannelId, 'Notifikasi Sekolah', pushSoundName),
    ('pengingat_pelajaran_v12', 'Pengingat Pelajaran', 'bunyi_pelajaran'),
    ('pengingat_ujian_v12', 'Pengingat Ujian', 'bunyi_ujian'),
    ('pengingat_jurnal_v12', 'Pengingat Jurnal', 'bunyi_jurnal'),
    ('pengingat_tugas_v12', 'Pengingat Tugas', 'bunyi_tugas'),
    (
      'pengingat_siap_mengajar_v12',
      'Siap-siap Mengajar',
      'bunyi_siap_mengajar'
    ),
    (
      'pengingat_saatnya_mengajar_v12',
      'Saatnya Mengajar',
      'bunyi_saatnya_mengajar'
    ),
    (
      'pengingat_selesai_mengajar_v12',
      'Pelajaran Selesai',
      'bunyi_selesai_mengajar'
    ),
    ('pengingat_wali_v12', 'Pengingat Wali Kelas', 'bunyi_wali'),
    ('pengingat_istirahat_v12', 'Istirahat', 'bunyi_istirahat'),
    ('pengingat_masuk_lagi_v12', 'Masuk Lagi', 'bunyi_masuk_lagi'),
  ];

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

  /// Tiga notifikasi satu pelajaran: pengingat sebelum mulai,
  /// tepat saat mulai, dan tepat saat selesai.
  /// Guru (perintah Sandi 2026-12-18): selalu 15 menit sebelum
  /// bunyi vokal 'Siap-siap mengajar!' (siapkan materi/kelas),
  /// tepat mulai vokal 'Saatnya mengajar!', tepat selesai vokal
  /// 'Pelajaran selesai!' + ingat isi jurnal bila belum terisi.
  /// Siswa tetap memakai pilihan menit dan vokal Pelajaran.
  /// Saklar pengingat/bunyi tetap dihormati scheduleAll/_detailsFor.
  static List<ReminderItem> lessonItems({
    required int idStart,
    required DateTime? start,
    required DateTime? end,
    required int minutesBefore,
    required String subject,
    required String className,
    String teacherName = '',
    required bool isTeacher,
    bool journalFilled = false,
    bool? attendanceFilled,
    String? payloadBase,
    DateTime? now,
  }) {
    if (start == null) return const [];
    final current = now ?? DateTime.now();
    final place =
        className.trim().isNotEmpty ? className.trim() : teacherName.trim();
    final detail = place.isEmpty ? subject : '$subject • $place';
    final items = <ReminderItem>[];

    final before =
        start.subtract(Duration(minutes: isTeacher ? 15 : minutesBefore));
    if (before.isAfter(current)) {
      items.add(ReminderItem(
        id: idStart,
        title: isTeacher
            ? 'Siap-siap mengajar: $subject'
            : 'Sebentar lagi: $subject',
        body: isTeacher
            ? '15 menit lagi${place.isEmpty ? '' : ' di $place'} • siapkan materi dan kelas'
            : place.isEmpty
                ? 'Pelajaran akan segera dimulai'
                : '$place • pelajaran akan segera dimulai',
        when: before,
        kind: isTeacher ? 'siap_mengajar' : 'pelajaran',
        payload: payloadBase == null ? null : '$payloadBase:prep',
      ));
    }
    if (start.isAfter(current)) {
      items.add(ReminderItem(
        id: idStart + 1,
        title: isTeacher
            ? 'Saatnya mengajar: $subject'
            : 'Saatnya masuk kelas: $subject',
        body: detail,
        when: start,
        kind: isTeacher ? 'saatnya_mengajar' : 'pelajaran',
        payload: payloadBase == null ? null : '$payloadBase:prep',
      ));
    }
    if (end != null && end.isAfter(current)) {
      items.add(ReminderItem(
        id: idStart + 2,
        title: 'Pelajaran selesai: $subject',
        body: isTeacher
            ? journalFilled && attendanceFilled != false
                ? '$detail • pelajaran sudah selesai'
                : '$detail • ${!journalFilled ? 'jangan lupa isi jurnal' : 'belum absensi siswa'}'
                    '${!journalFilled && attendanceFilled == false ? ' & absensi siswa' : ''}'
            : '$detail • pelajaran sudah selesai',
        when: end,
        kind: isTeacher ? 'selesai_mengajar' : 'pelajaran',
        payload: payloadBase == null ? null : '$payloadBase:done',
      ));
    }
    return items;
  }

  /// Ringkasan pagi guru (permintaan Sandi 2026-12-24): satu
  /// notifikasi jam 06.00 pada hari yang ada jadwal mengajar,
  /// berisi semua sesi hari itu. Hari tanpa sesi = tidak ada
  /// notifikasi. Bila sesi pertama sangat pagi, dimajukan agar
  /// tetap 45 menit sebelum sesi pertama (paling pagi 05.00).
  /// Bunyi memakai jingle Siap-siap Mengajar yang sudah ada.
  static ReminderItem? morningTeachingItem({
    required int id,
    required DateTime day,
    required List<({DateTime start, String subject, String className})>
        sessions,
    DateTime? now,
  }) {
    if (sessions.isEmpty) return null;
    final sorted = [...sessions]..sort((a, b) => a.start.compareTo(b.start));
    var when = DateTime(day.year, day.month, day.day, 6);
    final early = sorted.first.start.subtract(const Duration(minutes: 45));
    if (early.isBefore(when)) {
      final floor = DateTime(day.year, day.month, day.day, 5);
      when = early.isBefore(floor) ? floor : early;
    }
    if (!when.isAfter(now ?? DateTime.now())) return null;
    String shortSubject(String value) {
      final match = RegExp(r'\(([^()]{2,10})\)\s*$').firstMatch(value.trim());
      return match?.group(1)?.trim() ?? value.trim();
    }

    String jam(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
    final lines = [
      for (final s in sorted)
        '${jam(s.start)} ${shortSubject(s.subject)}'
            '${s.className.trim().isEmpty ? '' : ' • ${s.className.trim()}'}',
    ];
    final date =
        '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    return ReminderItem(
      id: id,
      title: 'Hari ini Anda mengajar ${sorted.length} sesi',
      body: '${lines.join('; ')}. Jangan lupa absen masuk.',
      when: when,
      kind: 'jadwal_pagi',
      payload: 'morning:teaching:$date',
    );
  }

  /// Istirahat dari data jadwal asli (is_break): tepat mulai
  /// istirahat vokal 'Istirahat!', tepat selesai vokal
  /// 'Masuk lagi!' — melodi beda dari semua jenis lain.
  static List<ReminderItem> breakItems({
    required int idStart,
    required DateTime? start,
    required DateTime? end,
    DateTime? now,
  }) {
    if (start == null) return const [];
    final current = now ?? DateTime.now();
    final items = <ReminderItem>[];
    if (start.isAfter(current)) {
      items.add(ReminderItem(
        id: idStart,
        title: 'Istirahat',
        body: 'Waktunya istirahat',
        when: start,
        kind: 'istirahat',
      ));
    }
    if (end != null && end.isAfter(current)) {
      items.add(ReminderItem(
        id: idStart + 1,
        title: 'Masuk lagi',
        body: 'Istirahat selesai, kembali ke kelas',
        when: end,
        kind: 'masuk_lagi',
      ));
    }
    return items;
  }

  /// Bunyi kustom notifikasi pengingat (diatur di halaman Profil).
  static Future<bool> soundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kSoundEnabled) ?? true;
  }

  static Future<void> setSoundEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSoundEnabled, value);
  }

  /// Kanal + bunyi per jenis pengingat. File bunyi ada di
  /// android/app/src/main/res/raw/bunyi_*.wav (jingle vokal ceria: suara perempuan menyebut berirama jenisnya
  /// (push: 'Syafiiyah Mobile') di atas musik synth pop + marimba orisinal gaya aplikasi bank, beda per jenis). ID kanal berakhiran _v12: Android mengunci bunyi/tingkat
  /// penting kanal yang sudah terbuat di HP dan tidak bisa diubah
  /// aplikasi. Kanal v11 di HP Sandi tampil tapi senyap (2026-12-20,
  /// volume aman) karena kanal tidak pernah dibuat eksplisit, jadi
  /// pertama terbuat bisa tanpa bunyi. Kanal baru WAJIB dibuat
  /// eksplisit berbunyi di _init sebelum push/pengingat pertama.
  static NotificationDetails _detailsFor(String kind, bool sound,
      {String? title, String? body}) {
    final (channelId, channelName, soundName) = switch (kind) {
      'ujian' => ('pengingat_ujian_v12', 'Pengingat Ujian', 'bunyi_ujian'),
      'jurnal' => ('pengingat_jurnal_v12', 'Pengingat Jurnal', 'bunyi_jurnal'),
      'tugas' => ('pengingat_tugas_v12', 'Pengingat Tugas', 'bunyi_tugas'),
      'siap_mengajar' || 'jadwal_pagi' => (
          'pengingat_siap_mengajar_v12',
          'Siap-siap Mengajar',
          'bunyi_siap_mengajar'
        ),
      'saatnya_mengajar' => (
          'pengingat_saatnya_mengajar_v12',
          'Saatnya Mengajar',
          'bunyi_saatnya_mengajar'
        ),
      'selesai_mengajar' => (
          'pengingat_selesai_mengajar_v12',
          'Pelajaran Selesai',
          'bunyi_selesai_mengajar'
        ),
      'mengajar' => (
          'pengingat_saatnya_mengajar_v12',
          'Saatnya Mengajar',
          'bunyi_saatnya_mengajar'
        ),
      'wali' => ('pengingat_wali_v12', 'Pengingat Wali Kelas', 'bunyi_wali'),
      'istirahat' => (
          'pengingat_istirahat_v12',
          'Istirahat',
          'bunyi_istirahat'
        ),
      'masuk_lagi' => (
          'pengingat_masuk_lagi_v12',
          'Masuk Lagi',
          'bunyi_masuk_lagi'
        ),
      _ => (
          'pengingat_pelajaran_v12',
          'Pengingat Pelajaran',
          'bunyi_pelajaran'
        ),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Pengingat $channelName Syafiiyah Mobile',
        importance: Importance.high,
        priority: Priority.high,
        playSound: sound,
        sound: sound ? RawResourceAndroidNotificationSound(soundName) : null,
        enableVibration: true,
        // Ringkasan pagi berisi beberapa sesi: tampil utuh saat
        // notifikasi ditarik/diperluas di HP.
        styleInformation: kind == 'jadwal_pagi' && body != null
            ? BigTextStyleInformation(body,
                contentTitle: title,
                summaryText: 'Jadwal Mengajar Hari Ini')
            : null,
      ),
      iOS: DarwinNotificationDetails(presentSound: sound),
    );
  }

  /// Tampilkan satu notifikasi sekarang (tombol Tes Bunyi di Profil).
  /// Mengembalikan false di web (tidak ada notifikasi HP).
  static Future<bool> showTest() => showTestKind('pelajaran', 'Pelajaran');

  /// Tes bunyi satu jenis pengingat dari halaman Pengingat, memakai
  /// kanal + jingle vokal jenis itu persis seperti pengingat aslinya.
  static Future<bool> showTestKind(String kind, String label) async {
    if (kIsWeb) return false;
    await requestPermission();
    await _init();
    await _plugin.show(
      999001,
      'Tes Bunyi: $label',
      'Begini bunyi pengingat $label di HP Anda.',
      _detailsFor(kind, true),
    );
    return true;
  }

  /// Tampilkan notifikasi push server saat aplikasi terbuka
  /// (Android tidak menampilkannya sendiri di foreground).
  /// Channel sama dengan server: syafiiyah_default_v12 (nada push
  /// jingle vokal 'Syafiiyah Mobile' bunyi_push; server wajib mengirim channel_id ini,
  /// lihat API_REQUEST.md).
  static Future<void> showPush(String title, String body) async {
    if (kIsWeb) return;
    await _init();
    final sound = await soundEnabled();
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          pushChannelId,
          'Notifikasi Sekolah',
          channelDescription: 'Pengumuman dan info Syafiiyah Mobile',
          importance: Importance.high,
          priority: Priority.high,
          playSound: sound,
          sound: sound
              ? const RawResourceAndroidNotificationSound(pushSoundName)
              : null,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(presentSound: sound),
      ),
    );
  }

  /// Buat semua kanal eksplisit berbunyi. Dipanggil FcmService
  /// saat aplikasi dibuka/login, SEBELUM push pertama bisa masuk,
  /// agar kanal push tidak pertama terbuat senyap oleh sistem.
  static Future<void> ensureChannels() async {
    if (kIsWeb) return;
    await _init();
  }

  static Future<void> _createChannels() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;
    for (final (id, name, soundName) in channelSpecs) {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          id,
          name,
          description: '$name Syafiiyah Mobile',
          importance: Importance.high,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(soundName),
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.notification,
        ),
      );
    }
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
      onDidReceiveNotificationResponse: (response) =>
          _storePendingPayload(response.payload),
    );
    // Aplikasi dibuka dari ketukan notifikasi saat tertutup.
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        await _storePendingPayload(launch?.notificationResponse?.payload);
      }
    } catch (_) {}
    await _createChannels();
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

  /// Jadwalkan SATU pengingat tambahan (mis. tindak lanjut wali kelas)
  /// tanpa menghapus pengingat pelajaran/jurnal yang sudah terpasang.
  /// Mengembalikan false di web / pengingat dimatikan / waktu sudah lewat.
  static Future<bool> scheduleOne(ReminderItem item) async {
    if (kIsWeb) return false;
    if (!await isEnabled()) return false;
    if (!item.when.isAfter(DateTime.now())) return false;
    await _init();
    try {
      await _plugin.zonedSchedule(
        item.id,
        item.title,
        item.body,
        tz.TZDateTime.from(item.when, tz.local),
        _detailsFor(item.kind, await soundEnabled(),
            title: item.title, body: item.body),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: item.payload,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Jadwalkan ulang semua pengingat (yang lama dihapus dulu agar tidak dobel).
  /// Hanya pengingat di masa depan yang dipasang.
  static Future<int> scheduleAll(List<ReminderItem> items) async {
    if (kIsWeb) return 0;
    if (!await isEnabled()) return 0;
    await _init();
    await _plugin.cancelAll();
    final sound = await soundEnabled();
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
          _detailsFor(item.kind, sound, title: item.title, body: item.body),
          // Inexact: tidak perlu izin alarm persis, cukup untuk pengingat.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: item.payload,
        );
        count++;
      } catch (_) {
        // Satu pengingat gagal tidak boleh menggagalkan yang lain.
      }
    }
    return count;
  }
}
