import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/core/app_tour.dart';
import 'package:safiyah_mobile/screens/app_guide_screen.dart';
import 'package:safiyah_mobile/widgets/app_tour_overlay.dart';
import 'package:safiyah_mobile/widgets/mascot_guide.dart';

Widget _tourApp(TourProfile profile,
    {VoidCallback? onDone, List<TourTarget>? targets}) {
  // Cerminkan MainShell asli: overlay saudara Scaffold di dalam Stack,
  // BUKAN di dalam body Scaffold. Di dalam body, Scaffold menyediakan
  // Material sehingga error merah langkah setup tidak ketahuan tes.
  return MaterialApp(
    theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
    home: Stack(children: [
      Scaffold(
        backgroundColor: AppColors.surfaceBg,
        body: const Center(child: Text('Beranda asli')),
        bottomNavigationBar: const SizedBox(
          height: 84,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text('Beranda'),
              Text('Jadwal'),
              Text('Notifikasi'),
              Text('Profil'),
            ],
          ),
        ),
      ),
      Positioned.fill(
        child: AppTourOverlay(
          steps: AppTour.stepsFor(profile),
          roleLabel: profile.roleLabel,
          onTarget: (t) => targets?.add(t),
          onDone: onDone ?? () {},
          onSkip: onDone ?? () {},
          onSetupNotifications: () async {},
          onSetupBiometric: () async {},
          onSetupPassword: () async {},
        ),
      ),
    ]),
  );
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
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
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('isi tour beda per peran + penanda khusus', () {
    String ids(TourProfile p) => AppTour.stepsFor(p).map((e) => e.id).join(',');
    expect(ids(const TourProfile(role: 'siswa')), contains('scan_qr'));
    expect(
        ids(const TourProfile(role: 'siswa', canOsis: true)), contains('osis'));
    expect(ids(const TourProfile(role: 'guru')), contains('ruang_mengajar'));
    expect(
        ids(const TourProfile(
            role: 'guru', isHomeroom: true, isPplMentor: true, canBk: true)),
        allOf(contains('kelas_saya'), contains('guru_pamong'), contains('bk')));
    expect(ids(const TourProfile(role: 'guru', isPrincipal: true)),
        contains('beranda_kepsek'));
    expect(ids(const TourProfile(role: 'admin')), contains('pengguna'));
    expect(ids(const TourProfile(role: 'orang_tua')), contains('anak_saya'));
    expect(ids(const TourProfile(role: 'ppl')), contains('beranda_ppl'));
    // Semua peran berakhir setup akun.
    for (final role in ['siswa', 'guru', 'admin', 'orang_tua', 'ppl']) {
      expect(AppTour.stepsFor(TourProfile(role: role)).last.isSetup, isTrue);
    }
  });

  test('sekali per akun: full -> mini menu baru -> none', () async {
    expect(await AppTour.pendingKind('u_a'), 'full');
    await AppTour.markSeen('u_a');
    expect(await AppTour.pendingKind('u_a'), 'none');
    // Akun lain di HP sama tetap dapat tour sendiri.
    expect(await AppTour.pendingKind('u_b'), 'full');
    await AppTour.setChecklistDone('u_a', 'cek_jadwal_guru', true);
    expect(await AppTour.checklistDone('u_a'), contains('cek_jadwal_guru'));
  });

  test('perangkat baru / install ulang: tour penuh muncul lagi', () async {
    // Status hanya lokal per akun per perangkat, bukan server.
    await AppTour.markSeen('u_a');
    expect(await AppTour.pendingKind('u_a'), 'none');
    // Hapus data / hapus lalu install lagi / perangkat baru:
    // penyimpanan lokal kosong kembali.
    SharedPreferences.setMockInitialValues({});
    expect(await AppTour.pendingKind('u_a'), 'full');
    // Cadangan Android tidak boleh memulihkan status tour.
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('update tanpa fitur baru tidak mengganggu; fitur baru tour mini',
      () async {
    const guru = TourProfile(role: 'guru');
    const siswa = TourProfile(role: 'siswa');
    // Akun lama yang sudah tour versi ini: update biasa = diam.
    await AppTour.markSeen('u_lama');
    expect(await AppTour.pendingKind('u_lama', profile: guru), 'none');
    expect(await AppTour.pendingKind('u_lama', profile: guru), 'none');
    // Akun yang tour sebelum fitur baru ada: tour mini sekali.
    SharedPreferences.setMockInitialValues({
      'app_tour_seen_v${AppTour.tourVersion}_u_lama': true,
    });
    expect(await AppTour.pendingKind('u_lama', profile: guru), 'mini');
    final miniGuru = AppTour.whatsNewStepsFor(guru);
    final miniSiswa = AppTour.whatsNewStepsFor(siswa);
    // v2: jurnal/presensi guru, aspirasi siswa, peringatan pintar.
    expect(miniGuru.map((e) => e.body).join(' '), contains('Titip KBM'));
    expect(miniSiswa.map((e) => e.body).join(' '), contains('Aspirasi'));
    expect(
        miniSiswa.map((e) => e.body).join(' '), isNot(contains('Titip KBM')));
    expect(AppTour.whatsNewVersion, 2);
    final kepsek = AppTour.whatsNewStepsFor(
        const TourProfile(role: 'guru', isPrincipal: true));
    expect(kepsek.map((e) => e.id), contains('baru_rekap_kepsek'));
    expect(AppTour.whatsNewStepsFor(const TourProfile(role: 'ppl')), isEmpty);
    final topikGuru = AppTour.guideTopicsFor(guru).map((e) => e.id);
    expect(
        topikGuru,
        containsAll(
            ['guru_jurnal', 'guru_offline_antrean', 'peringatan_pintar']));
    expect(AppTour.guideTopicsFor(siswa).map((e) => e.id),
        contains('osis_lanjutan'));
    await AppTour.markWhatsNewSeen('u_lama');
    expect(await AppTour.pendingKind('u_lama', profile: guru), 'none');
  });

  testWidgets('tour guru jalan, sorot tab, bisa dilewati', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var done = false;
    final targets = <TourTarget>[];
    await tester.pumpWidget(_tourApp(
      const TourProfile(role: 'guru', isHomeroom: true),
      onDone: () => done = true,
      targets: targets,
    ));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Selamat datang, Wali Kelas'), findsOneWidget);
    expect(find.text('Lewati'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Beranda Wali Kelas'), findsOneWidget);
    expect(targets, contains(TourTarget.beranda));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Lewati'));
    await tester.pump();
    expect(done, isTrue);
  });

  // Regresi 2026-12-21: langkah terakhir tour guru error merah
  // "No Material widget found" di HP Sandi karena chip setup InkWell
  // tanpa Material. Tes lama hanya mengetuk Lanjut sekali lalu Lewati,
  // tidak pernah sampai langkah setup. Sekarang semua peran diketuk
  // sampai langkah terakhir dan chip-nya harus tampil tanpa error.
  testWidgets('tour semua peran sampai langkah setup tanpa error merah',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final profile in const [
      TourProfile(role: 'guru'),
      TourProfile(role: 'guru', isHomeroom: true, isPrincipal: true),
      TourProfile(role: 'siswa', canOsis: true),
      TourProfile(role: 'admin'),
      TourProfile(role: 'orang_tua'),
      TourProfile(role: 'ppl'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_tourApp(profile));
      await tester.pump(const Duration(milliseconds: 400));
      final total = AppTour.stepsFor(profile).length;
      for (var i = 1; i < total; i++) {
        await tester.tap(find.text('Lanjut'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull,
            reason: '${profile.role} langkah ${i + 1}/$total');
      }
      expect(find.textContaining('Amankan Akunmu'), findsOneWidget,
          reason: profile.role);
      expect(find.text('Izinkan Notifikasi'), findsOneWidget);
      expect(find.text('Aktifkan Sidik Jari'), findsOneWidget);
      expect(find.text('Ganti Kata Sandi'), findsOneWidget);
      expect(find.text('Selesai, Mulai!'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: profile.role);
    }
  });

  testWidgets('tour OSIS ungu + checklist hilang saat selesai', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_tourApp(const TourProfile(
        role: 'siswa', canOsis: true, osisLabel: 'Ketua OSIS')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Ketua OSIS'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Checklist: ketuk semua -> hilang sendiri.
    const profile = TourProfile(role: 'orang_tua');
    for (final item in AppTour.checklistFor(profile)) {
      await AppTour.setChecklistDone('u_ortu', item.id, true);
    }
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: QuickStartChecklist(
          profile: profile,
          account: 'u_ortu',
          onTarget: (_) {},
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Mulai Cepat'), findsNothing);
  });

  testWidgets('checklist guru tampil + ketuk membuka target', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    TourTarget? tapped;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: Scaffold(
        backgroundColor: AppColors.surfaceBg,
        body: SingleChildScrollView(
          child: QuickStartChecklist(
            profile: const TourProfile(role: 'guru'),
            account: 'u_guru',
            onTarget: (t) => tapped = t,
          ),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Mulai Cepat Guru'), findsOneWidget);
    // Mulai terlipat agar tidak menutupi Beranda; ketuk judul membuka.
    expect(find.text('Cek jadwal mengajar'), findsNothing);
    await tester.tap(find.textContaining('Mulai Cepat Guru'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cek jadwal mengajar'));
    await tester.pump();
    expect(tapped, TourTarget.jadwal);
  });

  testWidgets('maskot final hantu berpeci tampil', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: SyafiiyahMascot(size: 120))),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SyafiiyahMascot), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tour orang tua no overflow 320 skala 1.3', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: _tourApp(const TourProfile(role: 'orang_tua')),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('screenshot final maskot B di tour + checklist', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        _tourApp(const TourProfile(role: 'guru', isHomeroom: true)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SyafiiyahMascot), findsOneWidget);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/maskot-final-tour.png'));

    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
      home: Scaffold(
        backgroundColor: AppColors.surfaceBg,
        body: SingleChildScrollView(
          child: Column(children: [
            const SyafiiyahMascot(size: 150, animate: false),
            QuickStartChecklist(
              profile: const TourProfile(role: 'guru'),
              account: 'u_guru_final',
              onTarget: (_) {},
            ),
          ]),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SyafiiyahMascot), findsWidgets);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/maskot-final-checklist.png'));
  });

  test('panduan menu penting lengkap per peran + penanda', () {
    String ids(TourProfile p) =>
        AppTour.guideTopicsFor(p).map((e) => e.id).join(',');
    // Guru: jadwal, presensi, jurnal, titip, tugas/materi,
    // nilai, izin siswa.
    final guru = ids(const TourProfile(role: 'guru'));
    for (final id in [
      'guru_jadwal',
      'guru_presensi',
      'guru_jurnal',
      'guru_titip_kbm',
      'guru_tugas_materi',
      'guru_nilai',
      'guru_izin_siswa',
    ]) {
      expect(guru, contains(id), reason: id);
    }
    // Wali kelas menambah topik walinya.
    final wali = ids(const TourProfile(role: 'guru', isHomeroom: true));
    for (final id in [
      'wali_kelas_saya',
      'wali_data_orang_tua',
      'wali_catatan',
      'wali_nilai_kehadiran',
    ]) {
      expect(wali, contains(id), reason: id);
    }
    // Siswa, orang tua, kepsek, admin, PPL.
    final siswa = ids(const TourProfile(role: 'siswa'));
    for (final id in [
      'siswa_jadwal',
      'siswa_presensi_qr',
      'siswa_tugas',
      'siswa_izin',
      'siswa_kartu_pelajar',
      'siswa_nilai',
    ]) {
      expect(siswa, contains(id), reason: id);
    }
    expect(ids(const TourProfile(role: 'orang_tua')),
        allOf(contains('ortu_anak_saya'), contains('ortu_usul_ubah_data')));
    expect(
        ids(const TourProfile(role: 'guru', isPrincipal: true)),
        allOf(contains('kepsek_pantau'), contains('kepsek_jurnal_guru'),
            contains('kepsek_pengumuman')));
    expect(
        ids(const TourProfile(role: 'admin')),
        allOf(
            contains('admin_pengguna'), contains('admin_data_belum_lengkap')));
    expect(
        ids(const TourProfile(role: 'ppl')),
        allOf(contains('ppl_jurnal_absensi'), contains('ppl_bimbingan'),
            contains('ppl_sertifikat')));
    expect(
        ids(const TourProfile(role: 'guru', isPplMentor: true, canBk: true)),
        allOf(contains('pamong_jurnal_peserta'), contains('pamong_bimbingan'),
            contains('pamong_sertifikat'), contains('bk_rekam_siswa')));
    // Bukan OSIS/BK: topik khususnya tidak bocor.
    expect(siswa, isNot(contains('osis_hak_jabatan')));
    expect(guru, isNot(contains('bk_rekam_siswa')));
    // Semua topik punya langkah + tombol ke menu asli.
    for (final role in ['siswa', 'guru', 'admin', 'orang_tua', 'ppl']) {
      for (final t in AppTour.guideTopicsFor(TourProfile(role: role))) {
        expect(t.steps.length, greaterThanOrEqualTo(3), reason: t.id);
        expect(t.actionLabel, contains('Coba Sekarang'), reason: t.id);
        expect(t.function, isNotEmpty, reason: t.id);
      }
    }
    // Jurnal guru kini form langsung di aplikasi + antrean offline.
    final jurnal = AppTour.guideTopicsFor(const TourProfile(role: 'guru'))
        .firstWhere((t) => t.id == 'guru_jurnal');
    expect(jurnal.route, GuideRoute.jurnalPresensi);
    expect(jurnal.steps.join(' '), contains('antrean offline'));
  });

  test('panduan OSIS menyebut hak jabatan akun yang login', () {
    GuideTopic osis(TourProfile p) =>
        AppTour.guideTopicsFor(p).firstWhere((t) => t.id == 'osis_hak_jabatan');
    final koordinator = osis(const TourProfile(
      role: 'siswa',
      canOsis: true,
      osisLabel: 'Koordinator Seksi Keamanan',
      osisRightsSummary:
          'Bisa tambah agenda, proker & dokumentasi (pengumuman khusus pengurus inti)',
      osisCreateModules: {'agenda', 'programs', 'documentation'},
    ));
    expect(koordinator.purple, isTrue);
    expect(koordinator.function, contains('Koordinator Seksi Keamanan'));
    expect(koordinator.steps.join(' '),
        contains('Agenda Kegiatan, Program Kerja, Dokumentasi'));
    expect(koordinator.steps.join(' '), isNot(contains('Pengumuman OSIS,')));
    final pembina = osis(const TourProfile(
      role: 'guru',
      canOsis: true,
      osisLabel: 'Pembina OSIS',
      osisRightsSummary: 'Lihat saja di aplikasi (review & surat di portal)',
    ));
    expect(pembina.steps.join(' '), contains('lihat saja'));
    expect(pembina.steps.join(' '), contains('Portal OSIS'));
  });

  Widget guideGuruApp({ValueChanged<GuideTopic>? onTry}) => MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        home: AppGuideScreen(
          profile: const TourProfile(role: 'guru'),
          onReplayTour: () {},
          onTryTopic: onTry,
        ),
      );

  testWidgets('screenshot panduan guru: daftar topik', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(guideGuruApp());
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Panduan Aplikasi'), findsOneWidget);
    expect(find.byType(SyafiiyahMascot), findsOneWidget);
    expect(find.text('Isi Jurnal Mengajar'), findsOneWidget);
    expect(find.text('Titip KBM'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/panduan-guru-daftar.png'));
  });

  testWidgets('screenshot panduan guru: isi jurnal', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(guideGuruApp());
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Isi Jurnal Mengajar'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Cara kerjanya'), findsOneWidget);
    expect(find.textContaining('antrean offline'), findsWidgets);
    expect(find.textContaining('Simpan Jurnal'), findsWidgets);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/panduan-guru-jurnal.png'));
  });

  testWidgets('screenshot panduan guru: titip KBM + tombol coba',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    GuideTopic? tried;
    await tester.pumpWidget(guideGuruApp(onTry: (t) => tried = t));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Titip KBM'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('7 hari ke depan'), findsOneWidget);
    expect(find.textContaining('Kirim Titip KBM'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Coba Sekarang: Titip KBM'));
    await tester.pump();
    expect(tried?.route, GuideRoute.titipKbm);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/panduan-guru-titip-kbm.png'));
  });

  testWidgets('panduan OSIS ungu + BK no overflow 320/360/412 skala 1.3',
      (tester) async {
    addTearDown(tester.view.reset);
    for (final width in [320.0, 360.0, 412.0]) {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const AppGuideScreen(
          profile: TourProfile(
            role: 'siswa',
            canOsis: true,
            osisLabel: 'Ketua OSIS',
            osisRightsSummary:
                'Bisa tambah agenda, proker, pengumuman & dokumentasi',
            osisCreateModules: {
              'agenda',
              'programs',
              'announcements',
              'documentation'
            },
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull, reason: 'daftar $width');
      final osis = AppTour.guideTopicsFor(const TourProfile(
        role: 'siswa',
        canOsis: true,
        osisLabel: 'Ketua OSIS',
        osisRightsSummary:
            'Bisa tambah agenda, proker, pengumuman & dokumentasi',
        osisCreateModules: {
          'agenda',
          'programs',
          'announcements',
          'documentation'
        },
      )).firstWhere((t) => t.id == 'osis_hak_jabatan');
      await tester.pumpWidget(MaterialApp(
        key: ValueKey('osis-$width'),
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: AppGuideDetailScreen(topic: osis, onTryTopic: (_) {}),
      ));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.textContaining('Ketua OSIS'), findsWidgets);
      expect(tester.takeException(), isNull, reason: 'detail OSIS $width');

      final bk =
          AppTour.guideTopicsFor(const TourProfile(role: 'guru', canBk: true))
              .firstWhere((t) => t.id == 'bk_rekam_siswa');
      await tester.pumpWidget(MaterialApp(
        key: ValueKey('bk-$width'),
        theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: AppGuideDetailScreen(topic: bk, onTryTopic: (_) {}),
      ));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.textContaining('A. Identitas Siswa'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'detail BK $width');
    }
  });
}
