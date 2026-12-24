import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safiyah_mobile/core/api_client.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/app_tour.dart';
import 'package:safiyah_mobile/screens/main_shell.dart';

// Render Beranda guru data real wahyu9004 dari database server
// 2026-12-21 malam: Senin 0 sesi, materi 2, bank soal 3, tugas 0,
// jurnal 0, besok Selasa TJKN TKJ XI jam 3-4 + AIJ TKJ XII jam 8-9.
// Cache offline disemai data itu; banner Offline muncul karena
// render dari cache, di HP Sandi online tidak muncul.
void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    const dir =
        '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/material_fonts';
    for (final (family, file) in [
      ('Roboto', 'Roboto-Regular.ttf'),
      ('Roboto', 'Roboto-Bold.ttf'),
      ('Roboto', 'Roboto-Black.ttf'),
      ('Roboto', 'Roboto-Medium.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final loader = FontLoader(family)
        ..addFont(Future.value(
            ByteData.sublistView(File('$dir/$file').readAsBytesSync())));
      await loader.load();
    }
    const teacherNames = {
      'E': 'WAHYU KURNIYAWAN, S.Kom',
      'M': 'MELINDA ILDAUS',
      'D': 'DICKY ACHMAD',
      'Y': 'DEDDY IRAWAN',
      'N': 'AFINI FIRDIANI',
      'B': 'NUR JAMIK',
      'H': 'USWATUN HASANAH',
      'G': 'LIA UMAMI',
      'C': 'TAUFIQURRAHMAN',
      'K': 'RINDA WAHYUNI',
    };
    Map<String, dynamic> live(String kelas, String mapel, String kode,
            String mulai, String selesai, List<int> jam) =>
        {
          'nama_kelas': kelas,
          'nama_mapel': mapel,
          'teacher_code': kode,
          'teacher_name': teacherNames[kode] ?? '-',
          'start_time': mulai,
          'end_time': selesai,
          'periods': jam,
        };
    // Slot Berlangsung relatif jam render agar kartu LIVE selalu
    // tampil keadaan berlangsung seperti screenshot Sandi 11:08.
    String hhmm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    final nowT = DateTime.now();
    final liveStart = hhmm(nowT.subtract(const Duration(minutes: 42)));
    final liveEnd = hhmm(nowT.add(const Duration(minutes: 28)));
    final cache = {
      'dashboard': {
        'period': {'tp': '2026/2027', 'semester': 'I'},
        'counts': {'journals': 0},
      },
      'exams': [
        {'title': 'Bank Soal 1'},
        {'title': 'Bank Soal 2'},
        {'title': 'Bank Soal 3'},
      ],
      'tasks': [],
      'materials': [
        {
          'title':
              'Mastering Physical Layer: Standar Internasional Pengkabelan UTP dan Implementasi RJ-45 untuk Profesional TJKT'
        },
        {
          'title':
              'Mastering Network Security: Implementasi Firewall dan Arsitektur Pertahanan Jaringan Industri'
        },
      ],
      'announcements': [
        {
          'title': "OSIS SMK Salafiyah Syafi'iyah Tambaksari Gelar Class Meeting",
          'excerpt': 'OSIS sukses menyelenggarakan kegiatan Class Meeting yang meriah.',
        },
        {
          'title': 'Pembentukan Panitia Pelaksanaan SPMB',
          'excerpt': 'Panitia SPMB tahun ajaran baru resmi dibentuk.',
        },
      ],
      'agenda': [],
      'teacher_sessions': [
        {'subject_name':'Teknologi Jaringan Kabel dan Nirkabel (TJKN)','class_name':'TKJ XI','start_time':'08:40','end_time':'09:50','periods':[3,4]},
        // Sesi sedang berlangsung relatif jam render (seperti
        // screenshot Sandi 11:45, AIJ TKJ XII 11:15-12:25).
        {'subject_name':'Administrasi Infrastruktur Jaringan (AIJ)','class_name':'TKJ XII','start_time':liveStart,'end_time':liveEnd,'periods':[8,9]},
      ],
      'teacher_tomorrow_sessions': [
        {
          'subject_name': 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)',
          'class_name': 'TKJ XI',
          'start_time': '08:40',
          'end_time': '09:50',
          'periods': [3, 4],
        },
        {
          'subject_name': 'Administrasi Infrastruktur Jaringan (AIJ)',
          'class_name': 'TKJ XII',
          'start_time': '11:15',
          'end_time': '12:25',
          'periods': [8, 9],
        },
      ],
      'live_today': [
        live('TKJ X', 'Ekonomi', 'N', '07:30', '08:40', [1, 2]),
        live('TKJ XI', 'Pendidikan Pancasila dan Kewarganegaraan (PKN)', 'B',
            '07:30', '08:40', [1, 2]),
        live('TKJ XII', 'Bahasa Inggris', 'H', '07:30', '08:40', [1, 2]),
        live('TKJ X', 'IPAS', 'G', '08:40', '09:50', [3, 4]),
        live('TKJ XI', 'Produk Kreatif dan Kewirausahaan (PKK)', 'C', '08:40',
            '09:50', [3, 4]),
        live('TKJ XII', 'Ekonomi', 'N', '08:40', '09:50', [3, 4]),
        live('TKJ X', 'Sejarah Indonesia', 'M', liveStart, liveEnd, [6, 7]),
        live('TKJ XI', 'PKPJ', 'D', liveStart, liveEnd, [6, 7]),
        live('TKJ XII', 'Administrasi Infrastruktur Jaringan (AIJ)', 'E', liveStart, liveEnd, [8, 9]),
        live('TKJ X', 'Pendidikan Pancasila dan Kewarganegaraan (PKN)', 'B',
            '11:15', '12:25', [8, 9]),
        live('TKJ XI', 'Bahasa Inggris', 'H', '11:15', '12:25', [8, 9]),
        live('TKJ XII', 'Matematika', 'K', '11:15', '12:25', [8, 9]),
      ],
      'live_tomorrow': [
        live('TKJ XI', 'Teknologi Jaringan Kabel dan Nirkabel (TJKN)', 'E',
            '08:40', '09:50', [3, 4]),
        live('TKJ XII', 'Administrasi Infrastruktur Jaringan (AIJ)', 'E',
            '11:15', '12:25', [8, 9]),
      ],
    };
    final jakarta = FontLoader('PlusJakartaSans')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Bold.ttf'));
    await jakarta.load();
    SharedPreferences.setMockInitialValues({
      'smk_user_json': jsonEncode({
        'username': 'wahyu9004',
        'name': 'WAHYU KURNIYAWAN, S.Kom',
        'role': 'guru',
        'teacher': {
          'code': 'E',
          'subjects_label': 'PPJ • TJKN • AIJ',
          // Contoh render: QR asli diterbitkan server bertanda tangan.
          'verification_url':
              'https://cbt.smksalafiyahsyafiiyah.sch.id/verify/guru/contoh-render',
          'verification_code': 'GURU-SMKSS-CONTOH',
        },
      }),
      'offline_cache_u_wahyu9004_dashboard_guru': jsonEncode(cache),
      'offline_cache_u_wahyu9004_dashboard_guru_saved_at':
          DateTime.now().toIso8601String(),
      'app_tour_seen_v${AppTour.tourVersion}_u_wahyu9004': true,
      'app_tour_whatsnew_v${AppTour.whatsNewVersion}_u_wahyu9004': true,
      'notif_permission_explained_v1': true,
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('safiyah/session'), (call) async => null);
    await ApiClient.instance.init();
  });

  Future<void> shot(WidgetTester tester, String name,
      {double width = 412, double scroll = 0}) async {
    tester.view.physicalSize = Size(width, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'PlusJakartaSans',
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.emeraldDeep,
          primary: AppColors.emeraldDeep,
          secondary: AppColors.goldMain,
          surface: AppColors.cardWhite,
        ),
        scaffoldBackgroundColor: AppColors.surfaceBg,
      ),
      home: const MainShell(),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    if (scroll > 0) {
      await tester.drag(find.byType(ListView).first, Offset(0, -scroll));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      await precacheImage(
          const ResizeImage(AssetImage('assets/images/logo-pondok-al-fadly.png'), width: 240), ctx);
      await precacheImage(
          const ResizeImage(AssetImage('assets/images/logo-smk-salafiyah.png'), width: 240), ctx);
    });
    await tester.ensureVisible(find.byIcon(Icons.badge_outlined));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.badge_outlined), warnIfMissed: false);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('kartu guru dari ikon header', (tester) async {
    await shot(tester, 'kartu-guru');
    expect(find.text('KARTU GURU'), findsOneWidget);
    expect(find.text('Guru TKJ'), findsOneWidget);
    expect(find.text('MAPEL DIAMPU'), findsOneWidget);
    expect(find.text('PPJ • TJKN • AIJ'), findsOneWidget);
    expect(find.text('KODE GURU'), findsNothing);
    expect(find.text('Scan untuk verifikasi'), findsOneWidget);
    expect(find.textContaining('TAHUN'), findsWidgets);
    expect(find.text('Sisi Depan'), findsOneWidget);
    expect(find.text('Sisi Belakang'), findsOneWidget);
    expect(find.textContaining('Aktif'), findsWidgets);
    expect(find.textContaining('MENGAJAR HARI INI'), findsNothing);
    expect(find.textContaining('JURNAL'), findsNothing);
    expect(find.textContaining('SEKOLAH'), findsOneWidget);
    expect(find.textContaining('Kepala Sekolah'), findsOneWidget);
    expect(find.text('Ruang Mengajar'), findsWidgets);
    expect(find.text('Tutup'), findsOneWidget);
  });
  testWidgets('kartu guru 320', (tester) async {
    await shot(tester, 'kartu-guru-320', width: 320);
  });
  testWidgets('kartu guru belakang', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'PlusJakartaSans',
          scaffoldBackgroundColor: AppColors.surfaceBg),
      home: const MainShell(),
    ));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.runAsync(() async {
      final ctx = tester.element(find.byType(MaterialApp));
      await precacheImage(
          const ResizeImage(AssetImage('assets/images/logo-pondok-al-fadly.png'), width: 240), ctx);
      await precacheImage(
          const ResizeImage(AssetImage('assets/images/logo-smk-salafiyah.png'), width: 240), ctx);
    });
    await tester.tap(find.byIcon(Icons.badge_outlined), warnIfMissed: false);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.tap(find.text('Sisi Belakang'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);
    expect(find.textContaining('KETENTUAN KARTU GURU'), findsOneWidget);
    expect(find.textContaining('Mengajar hari ini'), findsNothing);
    expect(find.textContaining('Jurnal:'), findsNothing);
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('goldens/kartu-guru-belakang.png'));
  });
}
