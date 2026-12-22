import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tour singkat + checklist Mulai Cepat + Panduan Aplikasi
/// (ide Sandi 2026-12-20).
///
/// Aturan:
/// - Tour utama tetap SINGKAT: hanya mengenalkan tab/menu bawah
///   dan setup akun. Cara kerja menu penting (jurnal, presensi,
///   Titip KBM, dst.) ada di Panduan Aplikasi per peran
///   ([AppTour.guideTopicsFor]), dibuka dari Profil > Panduan
///   Aplikasi, tiap topik ada tombol Coba Sekarang ke menu asli.
/// - Status tour HANYA tersimpan lokal di perangkat ini
///   (SharedPreferences per akun), BUKAN di server. Perangkat
///   baru, hapus data, atau hapus lalu install lagi = status
///   kosong = tour penuh muncul lagi. Akun lain di perangkat
///   sama dapat tour sendiri. Cadangan Android dimatikan
///   (allowBackup=false) agar status tidak ikut terpulihkan.
/// - Bisa dilewati; yang melewati tidak ditanya lagi versi ini.
/// - Bisa diulang kapan saja dari Profil > Panduan Aplikasi.
/// - ATURAN TETAP Sandi (2026-12-20): setiap fitur/menu baru
///   WAJIB menaikkan [whatsNewVersion], menambah langkah tour
///   mini sesuai peran di [whatsNewStepsFor], menambah topik
///   Panduan Aplikasi, dan tesnya. Update tanpa fitur baru
///   TIDAK menaikkan versi, jadi tidak mengganggu pengguna.
/// - Checklist Mulai Cepat tampil di Beranda sampai semua selesai,
///   lalu hilang sendiri. Ketuk butir membuka menu aslinya.
enum TourTarget { beranda, jadwal, tengah, notifikasi, profil, menu }

class TourStep {
  final String id;
  final String title;
  final String body;
  final IconData icon;
  final TourTarget target;
  final bool isSetup;
  final bool purple;
  const TourStep(this.id, this.title, this.body, this.icon, this.target,
      {this.isSetup = false, this.purple = false});
}

class QuickStartItem {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final TourTarget target;
  const QuickStartItem(
      this.id, this.title, this.subtitle, this.icon, this.target);
}

/// Tujuan tombol Coba Sekarang pada topik Panduan Aplikasi.
/// Layar panduan memetakannya ke layar/menu asli; jangan ada
/// topik yang tombolnya tidak membuka apa-apa.
enum GuideRoute {
  jadwal,
  ruangMengajar,
  laporanKelas,
  titipKbm,
  tugas,
  materi,
  izinSiswaGuru,
  kelasSaya,
  dataOrangTua,
  catatanWali,
  nilaiWali,
  scanQr,
  izinSiswa,
  kartuPelajar,
  nilaiSiswa,
  anakSaya,
  pantauSekolah,
  pengumumanKepsek,
  pengguna,
  dataBelumLengkap,
  ppl,
  osis,
  bk,
  jurnalPresensi,
  peringatanPintar,
  rekapKepsek,
  osisLanjutan,
}

/// Satu topik Panduan Aplikasi: fungsi menu + cara kerja
/// singkat bernomor + tombol ke menu aslinya.
class GuideTopic {
  final String id;
  final String title;

  /// Fungsi menu dalam satu kalimat sederhana.
  final String function;
  final IconData icon;

  /// Langkah cara kerja, urut, bahasa sederhana.
  final List<String> steps;

  /// Catatan jujur bila perlu (mis. bagian yang masih lewat
  /// portal, atau aturan akses). Kosong = tidak tampil.
  final String note;
  final GuideRoute route;

  /// Label tombol, mis. "Coba Sekarang: Titip KBM".
  final String actionLabel;

  /// Tema ungu Gen Z khusus topik OSIS.
  final bool purple;
  const GuideTopic({
    required this.id,
    required this.title,
    required this.function,
    required this.icon,
    required this.steps,
    required this.route,
    required this.actionLabel,
    this.note = '',
    this.purple = false,
  });
}

/// Penanda peran akun untuk isi tour. Satu akun bisa punya beberapa
/// (guru + wali kelas + pamong + BK): langkah khususnya ditambahkan,
/// tidak saling menggantikan.
class TourProfile {
  final String role; // siswa/guru/admin/orang_tua/ppl/kepala_sekolah
  final bool isHomeroom;
  final bool isPrincipal;
  final bool isPplMentor;
  final bool canBk;
  final bool canOsis;
  final String osisLabel;

  /// Ringkasan hak tambah OSIS jabatan akun ini
  /// (OsisAccess.rightsSummary), agar panduan OSIS menyebut
  /// hak yang benar untuk jabatan yang sedang login.
  final String osisRightsSummary;

  /// Modul OSIS yang boleh ditambah jabatan ini
  /// (OsisAccess.createModules): agenda/programs/
  /// announcements/documentation.
  final Set<String> osisCreateModules;
  const TourProfile({
    required this.role,
    this.isHomeroom = false,
    this.isPrincipal = false,
    this.isPplMentor = false,
    this.canBk = false,
    this.canOsis = false,
    this.osisLabel = '',
    this.osisRightsSummary = '',
    this.osisCreateModules = const {},
  });

  String get roleLabel {
    if (canOsis && role == 'siswa') {
      return osisLabel.isEmpty ? 'Pengurus OSIS' : osisLabel;
    }
    if (isPrincipal) return 'Kepala Sekolah';
    if (isHomeroom) return 'Wali Kelas';
    return switch (role) {
      'guru' => 'Guru',
      'admin' => 'Admin',
      'orang_tua' => 'Orang Tua',
      'ppl' => 'Peserta PPL',
      'kepala_sekolah' => 'Kepala Sekolah',
      _ => 'Siswa',
    };
  }
}

class AppTour {
  AppTour._();

  /// Naikkan bila isi tour penuh berubah besar.
  static const int tourVersion = 1;

  /// Naikkan HANYA bila ada fitur/menu baru, bersama langkah
  /// mini baru di [whatsNewStepsFor] + topik Panduan Aplikasi
  /// + tes. Update perbaikan saja: jangan naikkan.
  static const int whatsNewVersion = 2;

  /// Langkah tour mini fitur baru, sesuai peran/penanda akun.
  /// Kembalikan daftar kosong untuk peran yang tidak terkena
  /// fitur baru agar mereka tidak diganggu. Fitur baru yang
  /// hanya untuk peran tertentu: beri langkah hanya ke peran
  /// itu di sini.
  static List<TourStep> whatsNewStepsFor(TourProfile p) {
    // v2 (2026-12-20): jurnal+presensi di aplikasi, Titip KBM
    // terima/tolak, offline, peringatan pintar, rekap kepsek,
    // OSIS diperluas. Peran tidak terkena: daftar kosong.
    final steps = <TourStep>[];
    final isPrincipal = p.isPrincipal || p.role == 'kepala_sekolah';
    if (p.role == 'guru' || p.role == 'kepala_sekolah') {
      steps.add(const TourStep(
        'baru_jurnal_presensi',
        'Baru: Jurnal & Presensi di Aplikasi',
        'Isi jurnal dan presensi kelas langsung dari menu '
            'Jurnal & Presensi, tidak perlu buka web. Tanpa '
            'internet pun tersimpan dan terkirim sendiri saat '
            'online. Titip KBM masuk juga bisa diterima/ditolak.',
        Icons.edit_note_rounded,
        TourTarget.beranda,
      ));
    }
    if (isPrincipal) {
      steps.add(const TourStep(
        'baru_rekap_kepsek',
        'Baru: Rekap Hari Ini',
        'Jurnal guru, kehadiran kelas, dan Titip KBM hari ini '
            'dalam satu layar di menu Rekap Hari Ini.',
        Icons.summarize_rounded,
        TourTarget.beranda,
      ));
    }
    if (p.role == 'guru' ||
        p.role == 'admin' ||
        p.role == 'siswa' ||
        p.role == 'orang_tua' ||
        isPrincipal) {
      steps.add(TourStep(
        'baru_peringatan_pintar',
        'Baru: Peringatan Pintar',
        p.isHomeroom
            ? 'Pusat Wawasan kini menandai yang perlu perhatian: '
                'jurnal belum diisi, siswa sering alfa, dan WA '
                'orang tua yang masih kosong.'
            : 'Pusat Wawasan kini menandai yang perlu perhatian '
                'dari data asli, supaya tidak ada yang terlewat.',
        Icons.notification_important_rounded,
        TourTarget.beranda,
      ));
    }
    if (p.role == 'siswa') {
      steps.add(TourStep(
        'baru_osis_lanjutan',
        p.canOsis ? 'Baru: OSIS Lanjutan' : 'Baru: Kirim Aspirasi OSIS',
        p.canOsis
            ? 'Aspirasi, pengajuan kegiatan, absensi pengurus, '
                'dan surat izin QR ada di OSIS Lanjutan, sesuai '
                'hak jabatanmu.'
            : 'Usulanmu untuk sekolah bisa dikirim lewat Kirim '
                'Aspirasi OSIS di Beranda, boleh anonim.',
        Icons.campaign_rounded,
        TourTarget.beranda,
        purple: true,
      ));
    }
    return steps;
  }

  static String accountKey(Map<String, dynamic>? user) {
    final id = (user?['id'] ?? '').toString().trim();
    if (id.isNotEmpty && id != 'null') return 'id_$id';
    final username = (user?['username'] ?? '').toString().trim();
    return username.isEmpty ? 'tamu' : 'u_$username';
  }

  static String _seenKey(String account) =>
      'app_tour_seen_v${tourVersion}_$account';
  static String _whatsNewKey(String account) =>
      'app_tour_whatsnew_v${whatsNewVersion}_$account';
  static String _checklistKey(String account) =>
      'quick_start_done_v${tourVersion}_$account';

  /// full = tour penuh, mini = hanya menu baru, none = sudah semua.
  static Future<String> pendingKind(String account,
      {TourProfile? profile}) async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_seenKey(account)) ?? false)) return 'full';
    if (prefs.getBool(_whatsNewKey(account)) ?? false) return 'none';
    // Fitur baru tidak menyentuh peran ini: jangan ganggu.
    if (profile != null && whatsNewStepsFor(profile).isEmpty) {
      return 'none';
    }
    return 'mini';
  }

  static Future<void> markSeen(String account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenKey(account), true);
    // Tour penuh sudah memuat menu baru, jangan tampilkan mini lagi.
    await prefs.setBool(_whatsNewKey(account), true);
  }

  static Future<void> markWhatsNewSeen(String account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_whatsNewKey(account), true);
  }

  static Future<Set<String>> checklistDone(String account) async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_checklistKey(account)) ?? const []).toSet();
  }

  static Future<void> setChecklistDone(
      String account, String itemId, bool done) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await checklistDone(account);
    if (done) {
      current.add(itemId);
    } else {
      current.remove(itemId);
    }
    await prefs.setStringList(_checklistKey(account), current.toList());
  }

  static List<TourStep> stepsFor(TourProfile p) {
    final steps = <TourStep>[
      TourStep(
        'selamat_datang',
        'Selamat datang, ${p.roleLabel}!',
        'Tour singkat ini menunjukkan menu aslimu satu per satu. '
            'Bisa dilewati, dan bisa diulang dari Profil > Panduan Aplikasi.',
        Icons.waving_hand_rounded,
        TourTarget.beranda,
        purple: p.canOsis && p.role == 'siswa',
      ),
    ];

    switch (p.role) {
      case 'admin':
        steps.addAll(const [
          TourStep(
              'beranda_admin',
              'Beranda Admin',
              'Ringkasan pengelolaan sekolah: pengguna, siswa, guru, kelas, dan yang perlu perhatian.',
              Icons.dashboard_rounded,
              TourTarget.beranda),
          TourStep(
              'pengguna',
              'Tab Pengguna',
              'Tab kedua khusus admin: daftar akun, tambah akun, reset kata sandi, aktif/nonaktif.',
              Icons.people_rounded,
              TourTarget.jadwal),
          TourStep(
              'tengah_ai',
              'AI Sekolah',
              'Tab tengah menu bawah: tanya AI sekolah untuk bantu pengelolaan.',
              Icons.auto_awesome_rounded,
              TourTarget.tengah),
        ]);
        break;
      case 'orang_tua':
        steps.addAll(const [
          TourStep(
              'beranda_ortu',
              'Beranda Anak',
              'Kehadiran, jadwal, nilai, dan tugas anak tampil di sini.',
              Icons.family_restroom_rounded,
              TourTarget.beranda),
          TourStep(
              'anak_saya',
              'Tab Anak Saya',
              'Detail anak: jadwal, nilai, tugas, dan ajukan izin bila anak berhalangan.',
              Icons.child_care_rounded,
              TourTarget.jadwal),
          TourStep(
              'tengah_anak',
              'Menu Bawah Rata',
              'Lima tab sama rata, tab aktif melayang. Jadwal anak ada di tab tengah.',
              Icons.favorite_rounded,
              TourTarget.tengah),
        ]);
        break;
      case 'ppl':
        steps.addAll(const [
          TourStep(
              'beranda_ppl',
              'Beranda PPL',
              'Jadwal, jurnal, dan kemajuan PPL-mu. Menu PPL lengkap ada di Profil > Peserta PPL.',
              Icons.school_rounded,
              TourTarget.beranda),
          TourStep(
              'jadwal_ppl',
              'Tab Jadwal',
              'Jadwal KBM sekolah agar kamu tahu kelas dan jam mengajar.',
              Icons.calendar_month_rounded,
              TourTarget.jadwal),
          TourStep(
              'tengah_ppl',
              'AI Sekolah',
              'Tab tengah menu bawah: tanya AI sekolah bila butuh bantuan materi atau administrasi.',
              Icons.auto_awesome_rounded,
              TourTarget.tengah),
        ]);
        break;
      case 'guru':
      case 'kepala_sekolah':
        if (p.isPrincipal) {
          steps.add(const TourStep(
              'beranda_kepsek',
              'Beranda Kepala Sekolah',
              'Live Jadwal 3 kelas, ringkasan sekolah hari ini, dan yang perlu perhatian.',
              Icons.monitor_heart_rounded,
              TourTarget.beranda));
        } else if (p.isHomeroom) {
          steps.add(const TourStep(
              'beranda_wali',
              'Beranda Wali Kelas',
              'Kelas walimu, Live Jadwal, siswa yang perlu perhatian, dan jurnal mengajar.',
              Icons.groups_rounded,
              TourTarget.beranda));
        } else {
          steps.add(const TourStep(
              'beranda_guru',
              'Beranda Guru',
              'Mengajar hari ini, Live Jadwal 3 kelas, dan pengingat jurnal yang belum diisi.',
              Icons.cast_for_education_rounded,
              TourTarget.beranda));
        }
        steps.addAll(const [
          TourStep(
              'jadwal_guru',
              'Tab Jadwal',
              'Jadwal mengajar seminggu. Pengingat berbunyi 15 menit sebelum, tepat mulai, dan tepat selesai.',
              Icons.calendar_month_rounded,
              TourTarget.jadwal),
          TourStep(
              'ruang_mengajar',
              'Ruang Mengajar',
              'Tab tengah menu bawah: sesi mengajar dan isi jurnal. Jurnal selesai, hati tenang.',
              Icons.school_rounded,
              TourTarget.tengah),
        ]);
        break;
      default: // siswa
        steps.addAll(const [
          TourStep(
              'beranda_siswa',
              'Beranda Siswa',
              'Pelajaran hari ini, tugas, ujian, materi, dan pengumuman sekolah.',
              Icons.home_rounded,
              TourTarget.beranda),
          TourStep(
              'jadwal_siswa',
              'Tab Jadwal',
              'Jadwal pelajaran seminggu. Pengingat berbunyi sebelum pelajaran mulai.',
              Icons.calendar_month_rounded,
              TourTarget.jadwal),
          TourStep(
              'scan_qr',
              'Scan QR Presensi',
              'Tab tengah menu bawah: presensi cukup pindai QR di sekolah.',
              Icons.qr_code_scanner_rounded,
              TourTarget.tengah),
        ]);
    }

    // Langkah khusus penanda peran (menu hanya untuk yang berhak).
    if (p.isHomeroom) {
      steps.add(const TourStep(
          'kelas_saya',
          'Menu Wali Kelas',
          'Profil > Menu Wali Kelas: Kelas Saya dan Lengkapi Data Orang Tua (WhatsApp orang tua kelasmu).',
          Icons.family_restroom_rounded,
          TourTarget.profil));
    }
    if (p.isPplMentor) {
      steps.add(const TourStep(
          'guru_pamong',
          'Menu Guru Pamong',
          'Peserta bimbinganmu: jurnal, RPP, beri tugas, bimbingan, penilaian, dan persetujuan sertifikat.',
          Icons.support_agent_rounded,
          TourTarget.profil));
    }
    if (p.canBk) {
      steps.add(const TourStep(
          'bk',
          'Menu BK',
          'Rekam Siswa Bermasalah form A–H. Rahasia: hanya guru BK, wali kelas, kepala sekolah, dan admin.',
          Icons.favorite_rounded,
          TourTarget.profil));
    }
    if (p.canOsis) {
      steps.add(TourStep(
          'osis',
          'Menu OSIS',
          'Khusus pengurus OSIS sesuai jabatanmu: agenda, program kerja, pengumuman, dokumentasi, pengurus, dan seksi.',
          Icons.flag_rounded,
          TourTarget.profil,
          purple: true));
    }

    steps.addAll(const [
      TourStep(
          'notifikasi',
          'Tab Notifikasi',
          'Pengumuman dan info sekolah. Bunyi notifikasinya khas, beda tiap jenis.',
          Icons.notifications_rounded,
          TourTarget.notifikasi),
      TourStep(
          'profil',
          'Tab Profil',
          'Data diri, menu per peran, Cari Menu Cepat, mode gelap, dan Panduan Aplikasi: cara kerja menu penting langkah demi langkah.',
          Icons.person_rounded,
          TourTarget.profil),
      TourStep(
          'setup',
          'Terakhir: Amankan Akunmu',
          'Aktifkan yang kamu mau sekarang, atau nanti dari Profil. '
              'Notifikasi agar tidak ketinggalan info, sidik jari agar masuk cepat, '
              'dan ganti kata sandi bila masih kata sandi awal.',
          Icons.verified_user_rounded,
          TourTarget.profil,
          isSetup: true),
    ]);
    return steps;
  }

  static List<QuickStartItem> checklistFor(TourProfile p) {
    final items = <QuickStartItem>[];
    switch (p.role) {
      case 'admin':
        items.addAll(const [
          QuickStartItem(
              'cek_pengguna',
              'Cek daftar pengguna',
              'pastikan akun guru & siswa lengkap',
              Icons.people_rounded,
              TourTarget.jadwal),
          QuickStartItem(
              'cek_beranda',
              'Lihat ringkasan pengelolaan',
              'yang perlu perhatian di Beranda',
              Icons.dashboard_rounded,
              TourTarget.beranda),
        ]);
        break;
      case 'orang_tua':
        items.addAll(const [
          QuickStartItem(
              'cek_anak',
              'Lihat halaman Anak Saya',
              'kehadiran, jadwal, nilai anak',
              Icons.child_care_rounded,
              TourTarget.jadwal),
          QuickStartItem(
              'cek_notif_ortu',
              'Cek pengumuman sekolah',
              'info terbaru untuk orang tua',
              Icons.campaign_rounded,
              TourTarget.notifikasi),
        ]);
        break;
      case 'ppl':
        items.addAll(const [
          QuickStartItem(
              'cek_jadwal_ppl',
              'Cek jadwal PPL',
              'kelas dan jam mengajarmu',
              Icons.calendar_month_rounded,
              TourTarget.jadwal),
          QuickStartItem(
              'buka_menu_ppl',
              'Buka menu Peserta PPL',
              'jurnal, RPP, laporan di Profil',
              Icons.school_rounded,
              TourTarget.profil),
        ]);
        break;
      case 'guru':
      case 'kepala_sekolah':
        items.addAll(const [
          QuickStartItem(
              'cek_jadwal_guru',
              'Cek jadwal mengajar',
              'sesi hari ini dan besok',
              Icons.calendar_month_rounded,
              TourTarget.jadwal),
          QuickStartItem(
              'isi_jurnal',
              'Buka Ruang Mengajar',
              'isi jurnal sesudah mengajar',
              Icons.edit_note_rounded,
              TourTarget.tengah),
        ]);
        if (p.isHomeroom) {
          items.add(const QuickStartItem(
              'data_ortu',
              'Lengkapi WA orang tua',
              'Profil > Menu Wali Kelas',
              Icons.family_restroom_rounded,
              TourTarget.profil));
        }
        if (p.isPplMentor) {
          items.add(const QuickStartItem(
              'peserta_bimbingan',
              'Lihat peserta bimbingan',
              'jurnal & tugas PPL mereka',
              Icons.support_agent_rounded,
              TourTarget.profil));
        }
        if (p.isPrincipal) {
          items.add(const QuickStartItem(
              'pantau_sekolah',
              'Pantau sekolah',
              'jurnal guru & kehadiran kelas',
              Icons.monitor_heart_rounded,
              TourTarget.beranda));
        }
        break;
      default:
        items.addAll(const [
          QuickStartItem(
              'cek_jadwal_siswa',
              'Cek jadwal pelajaran',
              'pelajaran hari ini',
              Icons.calendar_month_rounded,
              TourTarget.jadwal),
          QuickStartItem(
              'cek_tugas',
              'Lihat tugas & ujian',
              'jangan sampai tenggat lewat',
              Icons.assignment_rounded,
              TourTarget.beranda),
        ]);
        if (p.canOsis) {
          items.add(const QuickStartItem(
              'buka_osis',
              'Buka menu OSIS',
              'agenda & program kerja jabatanmu',
              Icons.flag_rounded,
              TourTarget.profil));
        }
    }
    items.addAll(const [
      QuickStartItem(
          'aktifkan_notif',
          'Aktifkan notifikasi',
          'agar info sekolah langsung masuk',
          Icons.notifications_rounded,
          TourTarget.notifikasi),
      QuickStartItem(
          'amankan_akun',
          'Amankan akun di Profil',
          'sidik jari / ganti kata sandi',
          Icons.verified_user_rounded,
          TourTarget.profil),
    ]);
    return items;
  }

  /// Topik Panduan Aplikasi sesuai peran + penanda akun.
  /// Isinya mengikuti alur asli menu saat ini; bila suatu
  /// bagian belum ada di aplikasi, ditulis jujur di [GuideTopic.note]
  /// dan langkahnya, tidak mengarang tombol.
  static List<GuideTopic> guideTopicsFor(TourProfile p) {
    final topics = <GuideTopic>[];
    final isPrincipal = p.isPrincipal || p.role == 'kepala_sekolah';

    if (isPrincipal) {
      topics.addAll(const [
        GuideTopic(
          id: 'kepsek_pantau',
          title: 'Pantau Sekolah',
          function:
              'Melihat keadaan sekolah hari ini: kehadiran siswa/guru, kehadiran tiap kelas, dan ringkasan jurnal guru.',
          icon: Icons.monitor_heart_rounded,
          steps: [
            'Ketuk Coba Sekarang di bawah, menu Pantau Sekolah terbuka.',
            'Lihat ringkasan paling atas: kehadiran dan jurnal hari ini.',
            'Gulir ke bawah untuk kehadiran tiap kelas.',
            'Tarik layar ke bawah untuk memuat data terbaru.',
          ],
          route: GuideRoute.pantauSekolah,
          actionLabel: 'Coba Sekarang: Pantau Sekolah',
        ),
        GuideTopic(
          id: 'kepsek_jurnal_guru',
          title: 'Jurnal Guru Hari Ini',
          function:
              'Memeriksa guru mana yang jurnal mengajarnya sudah diisi dan mana yang belum, hari ini.',
          icon: Icons.edit_note_rounded,
          steps: [
            'Buka Pantau Sekolah.',
            'Cari bagian jurnal semua guru hari ini.',
            'Yang belum diisi tampil lebih dulu, lengkap dengan nama guru, kelas, dan jamnya.',
            'Ingatkan guru yang belum mengisi lewat jalur biasa sekolah.',
          ],
          route: GuideRoute.pantauSekolah,
          actionLabel: 'Coba Sekarang: Pantau Sekolah',
        ),
        GuideTopic(
          id: 'kepsek_pengumuman',
          title: 'Buat Pengumuman',
          function:
              'Mengirim pengumuman resmi ke aplikasi sasaran, lengkap dengan notifikasi dorong ke HP mereka.',
          icon: Icons.campaign_rounded,
          steps: [
            'Ketuk Coba Sekarang, form Buat Pengumuman terbuka.',
            'Isi judul dan isi pengumuman.',
            'Pilih sasaran: semua, guru, siswa, atau orang tua.',
            'Periksa sekali lagi, lalu ketuk Terbitkan Pengumuman.',
            'Pengumuman langsung tampil di Beranda dan Notifikasi sasaran.',
          ],
          route: GuideRoute.pengumumanKepsek,
          actionLabel: 'Coba Sekarang: Buat Pengumuman',
        ),
      ]);
    }

    switch (p.role) {
      case 'admin':
        topics.addAll(const [
          GuideTopic(
            id: 'admin_pengguna',
            title: 'Pengguna (Akun Sekolah)',
            function:
                'Mengelola semua akun: daftar pengguna, tambah akun, ubah akun, reset kata sandi, aktif/nonaktif.',
            icon: Icons.people_rounded,
            steps: [
              'Buka menu Pengguna, daftar semua akun tampil.',
              'Cari nama atau saring per peran (siswa/guru/orang tua/dll).',
              'Tambah akun: ketuk tombol Tambah Akun, pilih peran, isi data sesuai peran, lalu simpan.',
              'Ubah akun: ketuk menu titik tiga pada akun, pilih Edit Akun.',
              'Lupa kata sandi: menu titik tiga > Reset Kata Sandi, konfirmasi, lalu sampaikan kata sandi baru dari server ke pemilik akun.',
              'Akun bermasalah: menu titik tiga > Nonaktifkan, bisa diaktifkan lagi kapan saja.',
            ],
            route: GuideRoute.pengguna,
            actionLabel: 'Coba Sekarang: Pengguna',
          ),
          GuideTopic(
            id: 'admin_data_belum_lengkap',
            title: 'Data Belum Lengkap',
            function:
                'Menemukan data yang masih kosong: siswa tanpa HP orang tua/foto/NIS/nama orang tua, guru tanpa NUPTK/kode guru/no. HP.',
            icon: Icons.fact_check_rounded,
            steps: [
              'Buka menu Data Belum Lengkap.',
              'Data kosong dikelompokkan per jenis kekurangan, lengkap dengan jumlahnya.',
              'Ketuk kelompok untuk melihat nama-namanya.',
              'Minta wali kelas melengkapi WA/biodata orang tua kelasnya, atau lengkapi lewat Pengguna.',
              'Buka lagi menu ini untuk memastikan jumlahnya berkurang.',
            ],
            route: GuideRoute.dataBelumLengkap,
            actionLabel: 'Coba Sekarang: Data Belum Lengkap',
          ),
        ]);
        break;
      case 'orang_tua':
        topics.addAll(const [
          GuideTopic(
            id: 'ortu_anak_saya',
            title: 'Anak Saya',
            function:
                'Halaman utama orang tua: kehadiran, jadwal, nilai, tugas, izin, dan pengumuman anak Anda.',
            icon: Icons.child_care_rounded,
            steps: [
              'Buka Anak Saya. Bila anak lebih dari satu, pilih nama anak di bagian atas.',
              'Lihat ringkasan: hadir hari ini, persen kehadiran, rata-rata nilai, tugas.',
              'Gulir ke bawah: jadwal hari ini, nilai, tugas, izin, dan pengumuman.',
              'Butuh bicara dengan wali kelas? Ada tombol WhatsApp dan Telepon di halaman ini.',
              'Anak berhalangan masuk? Ketuk Ajukan Izin Anak, isi jenis izin, tanggal, dan alasan, lalu kirim.',
            ],
            route: GuideRoute.anakSaya,
            actionLabel: 'Coba Sekarang: Anak Saya',
          ),
          GuideTopic(
            id: 'ortu_kehadiran_nilai',
            title: 'Kehadiran & Nilai Anak',
            function:
                'Memantau rajin tidaknya anak masuk sekolah dan perkembangan nilainya.',
            icon: Icons.bar_chart_rounded,
            steps: [
              'Buka Anak Saya, lihat kartu kehadiran dan rata-rata nilai.',
              'Riwayat kehadiran menampilkan hadir/izin/sakit/alpa per hari; ketuk Lihat Semua bila daftarnya panjang.',
              'Bagian nilai menampilkan nilai tiap mata pelajaran.',
              'Ada yang janggal? Hubungi wali kelas lewat tombol WhatsApp di halaman yang sama.',
            ],
            route: GuideRoute.anakSaya,
            actionLabel: 'Coba Sekarang: Anak Saya',
          ),
          GuideTopic(
            id: 'ortu_usul_ubah_data',
            title: 'Usul Ubah Nomor WA / Biodata',
            function:
                'Mengusulkan perubahan nomor WhatsApp atau biodata Anda sendiri. Berlaku setelah wali kelas menyetujui.',
            icon: Icons.edit_note_rounded,
            steps: [
              'Buka Anak Saya, cari kartu Data Kontak Saya.',
              'Ketuk Usul Ubah Nomor WA / Biodata.',
              'Isi nomor WA dan biodata yang benar, lalu ketuk Kirim Usulan.',
              'Tunggu persetujuan wali kelas; data lama tetap dipakai sampai usulan disetujui.',
            ],
            note:
                'Demi keamanan, orang tua tidak mengubah data langsung dan tidak bisa menghapus data. Wali kelas yang menyetujui.',
            route: GuideRoute.anakSaya,
            actionLabel: 'Coba Sekarang: Anak Saya',
          ),
        ]);
        break;
      case 'ppl':
        topics.addAll(const [
          GuideTopic(
            id: 'ppl_jurnal_absensi',
            title: 'Jurnal Mingguan & Absensi PPL',
            function:
                'Mencatat kegiatan PPL tiap minggu dan kehadiranmu selama PPL.',
            icon: Icons.edit_note_rounded,
            steps: [
              'Buka menu Peserta PPL, pilih modul Jurnal Mingguan.',
              'Ketuk tambah jurnal, isi kegiatan minggu ini, lalu simpan.',
              'Untuk kehadiran, buka modul Absensi lalu check-in pada hari bertugas.',
              'RPP, materi, dan laporan diunggah dari modul RPP & Materi dan Laporan.',
              'Tugas dari guru pamong ada di modul Tugas PPL; kumpulkan sebelum tenggat.',
            ],
            route: GuideRoute.ppl,
            actionLabel: 'Coba Sekarang: Peserta PPL',
          ),
          GuideTopic(
            id: 'ppl_bimbingan',
            title: 'Bimbingan Guru Pamong',
            function:
                'Melihat catatan bimbingan dan penilaian dari guru pamongmu.',
            icon: Icons.support_agent_rounded,
            steps: [
              'Buka menu Peserta PPL, pilih modul Bimbingan.',
              'Baca catatan guru pamong dan tindak lanjuti sarannya.',
              'Nilai dari pembimbing tampil di modul Penilaian.',
            ],
            route: GuideRoute.ppl,
            actionLabel: 'Coba Sekarang: Peserta PPL',
          ),
          GuideTopic(
            id: 'ppl_sertifikat',
            title: 'Sertifikat PPL',
            function:
                'Sertifikat kelulusan PPL, terkunci sampai semua syarat terpenuhi.',
            icon: Icons.workspace_premium_rounded,
            steps: [
              'Buka menu Peserta PPL, pilih modul Sertifikat.',
              'Lihat daftar syarat: masa PPL selesai, jurnal lengkap, laporan lengkap.',
              'Guru pamong menilai dan menyetujui kelulusanmu.',
              'Kepala sekolah mengesahkan (atau mendelegasikan resmi ke guru pamong/admin).',
              'Sesudah semua terpenuhi, sertifikat bisa dilihat, dicetak, dan diunduh. Ada QR validasi dan tanda tangan basah kepala sekolah.',
            ],
            note:
                'Selama syarat belum lengkap, tombol cetak terkunci dan QR/kode sertifikat tidak ditampilkan.',
            route: GuideRoute.ppl,
            actionLabel: 'Coba Sekarang: Peserta PPL',
          ),
        ]);
        break;
      case 'guru':
      case 'kepala_sekolah':
        topics.addAll(const [
          GuideTopic(
            id: 'guru_jadwal',
            title: 'Jadwal Mengajar',
            function:
                'Jadwal mengajar seminggu: kelas, mata pelajaran, dan jamnya.',
            icon: Icons.calendar_month_rounded,
            steps: [
              'Buka tab Jadwal di menu bawah, atau ketuk Coba Sekarang.',
              'Pilih hari di bagian atas (Senin sampai Minggu).',
              'Sesi yang sedang berlangsung dan berikutnya ditandai jelas.',
              'Pengingat berbunyi 15 menit sebelum mengajar, tepat mulai, dan tepat selesai.',
            ],
            route: GuideRoute.jadwal,
            actionLabel: 'Coba Sekarang: Jadwal',
          ),
          GuideTopic(
            id: 'guru_presensi',
            title: 'Presensi & Kehadiran Kelas',
            function:
                'Memeriksa kehadiran siswa per kelas. Siswa mencatat hadir dengan memindai QR presensi di sekolah.',
            icon: Icons.fact_check_rounded,
            steps: [
              'Buka menu Jurnal & Presensi, tab Presensi.',
              'Pilih kelas dan tanggalnya.',
              'Tandai tiap siswa: Hadir, Izin, Sakit, Alfa, atau Terlambat. Ada tombol Semua Hadir.',
              'Ketuk Simpan Presensi. Tanpa internet, presensi masuk antrean dan terkirim sendiri saat online.',
              'Hasil QR siswa tetap bisa diperiksa di Laporan Kelas.',
            ],
            route: GuideRoute.jurnalPresensi,
            actionLabel: 'Coba Sekarang: Jurnal & Presensi',
          ),
          GuideTopic(
            id: 'guru_jurnal',
            title: 'Isi Jurnal Mengajar',
            function:
                'Mencatat kegiatan mengajar tiap sesi. Ruang Mengajar menampilkan sesi dan status jurnalmu.',
            icon: Icons.cast_for_education_rounded,
            steps: [
              'Buka menu Jurnal & Presensi, tab Jurnal.',
              'Pilih sesi mengajar hari ini yang jurnalnya belum diisi.',
              'Isi materi, kegiatan, catatan, dan statusnya.',
              'Ketuk Simpan Jurnal. Tanpa internet, jurnal masuk antrean offline dan terkirim sendiri saat online; statusnya terlihat di tab Antrean Offline.',
            ],
            route: GuideRoute.jurnalPresensi,
            actionLabel: 'Coba Sekarang: Isi Jurnal',
          ),
          GuideTopic(
            id: 'guru_titip_kbm',
            title: 'Titip KBM',
            function:
                'Menitipkan jam mengajarmu ke guru pengganti bila berhalangan, lengkap dengan tugas/pesan untuk siswa.',
            icon: Icons.forward_to_inbox_rounded,
            steps: [
              'Buka menu Titip KBM.',
              'Ketuk tombol Titip KBM di bawah.',
              'Pilih jadwal mengajarmu sendiri (tersedia 7 hari ke depan).',
              'Pilih atau tulis nama guru pengganti.',
              'Isi alasan berhalangan.',
              'Isi tugas/pesan untuk siswa selama kamu titip.',
              'Ketuk Kirim Titip KBM.',
              'Status titipanmu tampil di daftar Titip KBM.',
              'Kalau kamu yang dititipi: buka Titip KBM, titipan masuk tampil dengan tombol Terima dan Tolak. Isi catatan bila perlu, lalu ketuk salah satunya.',
            ],
            route: GuideRoute.titipKbm,
            actionLabel: 'Coba Sekarang: Titip KBM',
          ),
          GuideTopic(
            id: 'guru_tugas_materi',
            title: 'Tugas & Materi',
            function:
                'Melihat tugas/PR dan materi ajar yang berjalan untuk siswa.',
            icon: Icons.assignment_rounded,
            steps: [
              'Buka menu Tugas & PR untuk melihat tugas dan tenggatnya.',
              'Cari tugas dengan mengetik judulnya di kolom pencarian.',
              'Materi ajar ada di menu Materi Ajar (Profil > Menu Guru).',
              'Pengumpulan tugas siswa masuk lewat menu Tugas & PR siswa; pantau statusnya di sana.',
            ],
            route: GuideRoute.tugas,
            actionLabel: 'Coba Sekarang: Tugas & PR',
          ),
          GuideTopic(
            id: 'guru_nilai',
            title: 'Nilai Kelas',
            function: 'Melihat nilai siswa per kelas dan per mata pelajaran.',
            icon: Icons.bar_chart_rounded,
            steps: [
              'Buka Laporan Kelas, lalu pilih kelasnya.',
              'Buka bagian Nilai untuk melihat nilai siswa.',
              'Urutkan dari nilai terendah untuk menemukan siswa yang perlu dibantu.',
            ],
            route: GuideRoute.laporanKelas,
            actionLabel: 'Coba Sekarang: Laporan Kelas',
          ),
          GuideTopic(
            id: 'guru_izin_siswa',
            title: 'Izin Siswa',
            function: 'Memeriksa dan memutuskan pengajuan izin/sakit siswa.',
            icon: Icons.fact_check_rounded,
            steps: [
              'Buka menu Izin Siswa.',
              'Saring Menunggu, Disetujui, atau Ditolak.',
              'Ketuk pengajuan untuk membaca alasan dan melihat lampirannya.',
              'Ketuk Setujui bila alasannya jelas.',
              'Bila menolak, ketuk Tolak dan isi alasan penolakan (wajib).',
            ],
            route: GuideRoute.izinSiswaGuru,
            actionLabel: 'Coba Sekarang: Izin Siswa',
          ),
        ]);
        break;
      default: // siswa
        topics.addAll(const [
          GuideTopic(
            id: 'siswa_jadwal',
            title: 'Jadwal Pelajaran',
            function: 'Jadwal pelajaran seminggu untuk kelasmu.',
            icon: Icons.calendar_month_rounded,
            steps: [
              'Buka tab Jadwal di menu bawah, atau ketuk Coba Sekarang.',
              'Pilih hari di bagian atas (Senin sampai Minggu).',
              'Pelajaran yang sedang berlangsung dan berikutnya ditandai jelas.',
              'Pengingat berbunyi sebelum pelajaran mulai.',
            ],
            route: GuideRoute.jadwal,
            actionLabel: 'Coba Sekarang: Jadwal',
          ),
          GuideTopic(
            id: 'siswa_presensi_qr',
            title: 'Presensi Scan QR',
            function: 'Mencatat kehadiran dengan memindai QR di sekolah.',
            icon: Icons.qr_code_scanner_rounded,
            steps: [
              'Buka Scan QR Presensi dari Layanan Akademik atau Profil.',
              'Izinkan kamera bila diminta HP.',
              'Arahkan kamera ke QR presensi di sekolah sampai terbaca.',
              'Tunggu tanda berhasil. Bila kamera bermasalah, ada pilihan kode manual di layar yang sama.',
            ],
            route: GuideRoute.scanQr,
            actionLabel: 'Coba Sekarang: Scan QR',
          ),
          GuideTopic(
            id: 'siswa_tugas',
            title: 'Mengumpulkan Tugas',
            function: 'Mengirim foto tugas/PR ke guru sebelum tenggat.',
            icon: Icons.assignment_rounded,
            steps: [
              'Buka menu Tugas & PR, cari tugas yang belum dikumpulkan.',
              'Ketuk Kumpulkan Tugas (atau Kumpulkan Ulang bila mau mengganti).',
              'Ambil foto tugas dari kamera atau pilih dari galeri. Pastikan tulisannya terbaca jelas.',
              'Catatan untuk guru boleh diisi, boleh kosong.',
              'Ketuk Kirim Tugas, lalu periksa statusnya berubah terkumpul.',
            ],
            route: GuideRoute.tugas,
            actionLabel: 'Coba Sekarang: Tugas & PR',
          ),
          GuideTopic(
            id: 'siswa_izin',
            title: 'Ajukan Izin / Sakit',
            function:
                'Mengajukan izin tidak masuk, diputuskan guru lewat aplikasi.',
            icon: Icons.fact_check_rounded,
            steps: [
              'Buka menu Perizinan.',
              'Ketuk Ajukan Izin.',
              'Pilih jenis izin, tanggal, dan tulis alasannya.',
              'Lampirkan foto surat/bukti bila ada.',
              'Kirim pengajuan, lalu pantau statusnya: Menunggu, Disetujui, atau Ditolak.',
            ],
            route: GuideRoute.izinSiswa,
            actionLabel: 'Coba Sekarang: Perizinan',
          ),
          GuideTopic(
            id: 'siswa_kartu_pelajar',
            title: 'Kartu Pelajar & QR',
            function:
                'Kartu pelajar digital ukuran kartu KTP, ada QR verifikasi, bisa diunduh.',
            icon: Icons.badge_rounded,
            steps: [
              'Ketuk Coba Sekarang, kartu pelajar digitalmu terbuka.',
              'Tunjukkan QR pada kartu bila diminta petugas sekolah.',
              'Ketuk kartu untuk melihat sisi belakangnya.',
              'Unduh PNG bila perlu dicetak; ukurannya pas kartu KTP.',
            ],
            route: GuideRoute.kartuPelajar,
            actionLabel: 'Coba Sekarang: Kartu Pelajar',
          ),
          GuideTopic(
            id: 'siswa_nilai',
            title: 'Nilai & Laporan Belajar',
            function: 'Melihat nilai mata pelajaran dan grafik kehadiranmu.',
            icon: Icons.bar_chart_rounded,
            steps: [
              'Buka Laporan Pembelajaran (atau Coba Sekarang).',
              'Lihat grafik kehadiran dan nilai tiap mata pelajaran.',
              'Nilai raport lengkap ada di menu Nilai Raport.',
            ],
            route: GuideRoute.nilaiSiswa,
            actionLabel: 'Coba Sekarang: Laporan Belajar',
          ),
        ]);
    }

    if (p.isHomeroom) {
      topics.addAll(const [
        GuideTopic(
          id: 'wali_kelas_saya',
          title: 'Kelas Saya (Wali Kelas)',
          function:
              'Memantau siswa kelas walimu: yang perlu perhatian, kehadiran, nilai, dan tindak lanjut.',
          icon: Icons.groups_rounded,
          steps: [
            'Buka menu Kelas Saya.',
            'Daftar Perhatian menampilkan siswa kehadiran di bawah 90%, urut terendah dulu.',
            'Ketuk nama siswa untuk detail: hadir/izin/sakit/alpa, orang tua, dan no. HP.',
            'Dari detail siswa kamu bisa chat WA/telepon orang tua, menulis catatan, dan membuat pengingat tindak lanjut.',
            'Bagikan/Salin Ringkasan untuk laporan kelas dalam bentuk teks.',
          ],
          route: GuideRoute.kelasSaya,
          actionLabel: 'Coba Sekarang: Kelas Saya',
        ),
        GuideTopic(
          id: 'wali_data_orang_tua',
          title: 'WA & Biodata Orang Tua',
          function:
              'Mengisi nomor WhatsApp dan biodata orang tua/wali siswa kelasmu sendiri, agar bisa dihubungi.',
          icon: Icons.family_restroom_rounded,
          steps: [
            'Buka menu Lengkapi Data Orang Tua.',
            'Lihat progres: berapa siswa sudah ada WA dan berapa sudah lengkap.',
            'Saring Belum Ada WA, lalu ketuk nama siswa.',
            'Isi nama ayah/ibu/wali, hubungan wali, WA utama (dan cadangan), alamat, pekerjaan, lalu simpan.',
            'Nomor 08 otomatis dirapikan menjadi format WhatsApp.',
            'Sesudah tersimpan, tombol Chat WA dan Telepon aktif, ada template pesan sopan kehadiran/nilai/undangan.',
            'Usulan ubah data dari orang tua tampil di halaman ini: periksa, lalu Setujui atau Tolak.',
          ],
          note:
              'Nomor orang tua hanya untuk wali kelasnya. Siswa tidak bisa mengubah/menghapus data orang tua; orang tua hanya bisa mengusulkan perubahan.',
          route: GuideRoute.dataOrangTua,
          actionLabel: 'Coba Sekarang: Data Orang Tua',
        ),
        GuideTopic(
          id: 'wali_catatan',
          title: 'Catatan Siswa',
          function:
              'Mencatat prestasi, pelanggaran, bimbingan, dan catatan lain siswa kelasmu.',
          icon: Icons.edit_note_rounded,
          steps: [
            'Buka Kelas Saya, ketuk nama siswa, lalu buka catatannya. Atau ketuk Coba Sekarang untuk Semua Catatan Kelas.',
            'Pilih jenis catatan: Prestasi, Pelanggaran, Bimbingan, atau Lainnya.',
            'Tulis catatannya dengan jelas, lalu ketuk Simpan Catatan.',
            'Catatan lama bisa diubah atau dihapus dari daftar catatan siswa itu.',
          ],
          route: GuideRoute.catatanWali,
          actionLabel: 'Coba Sekarang: Semua Catatan',
        ),
        GuideTopic(
          id: 'wali_nilai_kehadiran',
          title: 'Nilai & Kehadiran Kelas',
          function:
              'Melihat rata-rata nilai kelas, nilai tiap siswa, dan persen kehadiran kelas walimu.',
          icon: Icons.bar_chart_rounded,
          steps: [
            'Ketuk Coba Sekarang untuk membuka Nilai Kelas.',
            'Lihat rata-rata kelas dan nilai tiap siswa semua mata pelajaran.',
            'Persen kehadiran tiap siswa ada di Kelas Saya; yang di bawah 90% masuk Daftar Perhatian.',
            'Tindak lanjuti lewat chat WA orang tua dari detail siswa.',
          ],
          route: GuideRoute.nilaiWali,
          actionLabel: 'Coba Sekarang: Nilai Kelas',
        ),
      ]);
    }

    if (p.isPplMentor) {
      topics.addAll(const [
        GuideTopic(
          id: 'pamong_jurnal_peserta',
          title: 'Jurnal & Tugas Peserta PPL',
          function:
              'Memeriksa jurnal mingguan, RPP, laporan, dan pengumpulan tugas peserta bimbinganmu.',
          icon: Icons.school_rounded,
          steps: [
            'Buka menu Guru Pamong / Peserta PPL.',
            'Lihat daftar Peserta Bimbingan Saya, ketuk nama peserta.',
            'Periksa jurnal mingguan, RPP & materi, dan laporannya.',
            'Beri Tugas PPL: isi judul, keterangan, dan tenggat, lalu kirim ke peserta itu.',
            'Pengumpulan tugas peserta dinilai dari halaman peserta yang sama.',
          ],
          note:
              'Guru pamong hanya bisa bertindak untuk peserta bimbingannya sendiri.',
          route: GuideRoute.ppl,
          actionLabel: 'Coba Sekarang: Guru Pamong',
        ),
        GuideTopic(
          id: 'pamong_bimbingan',
          title: 'Bimbingan & Penilaian PPL',
          function:
              'Menulis catatan bimbingan dan nilai akhir peserta PPL bimbinganmu.',
          icon: Icons.support_agent_rounded,
          steps: [
            'Buka peserta bimbinganmu dari menu Guru Pamong.',
            'Tulis catatan bimbingan: kekuatan peserta dan yang perlu diperbaiki.',
            'Isi penilaian akhir sesudah masa PPL berjalan cukup.',
            'Catatan dan nilai tampil di aplikasi peserta.',
          ],
          route: GuideRoute.ppl,
          actionLabel: 'Coba Sekarang: Guru Pamong',
        ),
        GuideTopic(
          id: 'pamong_sertifikat',
          title: 'Persetujuan Sertifikat PPL',
          function:
              'Menyetujui kelulusan peserta sebelum sertifikat disahkan kepala sekolah.',
          icon: Icons.workspace_premium_rounded,
          steps: [
            'Pastikan masa PPL peserta selesai, jurnal dan laporannya lengkap.',
            'Buka detail peserta, periksa daftar syarat sertifikat.',
            'Ketuk Setujui Sertifikat/Kelulusan bila peserta layak lulus.',
            'Kepala sekolah mengesahkan sesudahnya, atau mendelegasikan resmi. Pengajuan bypass beralasan juga ada bila kepala sekolah sibuk, tetapi tetap harus disetujui kepala sekolah.',
            'Baru sesudah pengesahan peserta bisa mencetak sertifikat ber-QR validasi.',
          ],
          route: GuideRoute.ppl,
          actionLabel: 'Coba Sekarang: Guru Pamong',
        ),
      ]);
    }

    if (p.canOsis) {
      topics.add(_osisGuideTopic(p));
    }

    if (p.canBk) {
      topics.add(const GuideTopic(
        id: 'bk_rekam_siswa',
        title: 'Rekam Siswa Bermasalah (BK)',
        function:
            'Mendokumentasikan penanganan siswa secara bijaksana dengan form resmi A sampai H.',
        icon: Icons.favorite_rounded,
        steps: [
          'Buka menu Rekam Siswa Bermasalah, ketuk Catat Siswa.',
          'A. Identitas Siswa: pilih siswa dari daftar.',
          'B. Data Permasalahan: pilih jenis permasalahan (boleh lebih dari satu).',
          'C. Faktor Penyebab: pilih faktornya.',
          'D. Tindakan yang Telah Dilakukan: catat tindakan sekolah.',
          'E. Hasil Tindak Lanjut, F. Rencana Layanan Berikutnya, G. Evaluasi Perkembangan.',
          'H. Tanda Tangan: guru BK, wali kelas, dan orang tua/wali.',
          'Pilih status penanganan (Baru/Ditangani/Tindak Lanjut/Selesai), lalu simpan.',
        ],
        note:
            'Rahasia: hanya guru BK, wali kelas, kepala sekolah, dan admin. Data sensitif ini tidak disimpan sebagai draf/cache di HP.',
        route: GuideRoute.bk,
        actionLabel: 'Coba Sekarang: Rekam Siswa BK',
      ));
    }

    // Fitur baru 2026-12-20 (5 ide Sandi).
    if (isPrincipal) {
      topics.add(const GuideTopic(
        id: 'kepsek_rekap_hari_ini',
        title: 'Rekap Hari Ini (Kepala Sekolah)',
        function:
            'Satu layar: jurnal guru terisi/belum, kehadiran tiap kelas, dan Titip KBM hari ini.',
        icon: Icons.summarize_rounded,
        steps: [
          'Buka menu Rekap Hari Ini.',
          'Lihat ringkasan atas, lalu jurnal guru yang belum terisi.',
          'Gulir untuk kehadiran tiap kelas dan Titip KBM hari ini.',
          'Tarik layar ke bawah untuk memuat data terbaru.',
        ],
        route: GuideRoute.rekapKepsek,
        actionLabel: 'Coba Sekarang: Rekap Hari Ini',
      ));
    }
    if (p.role == 'guru' ||
        p.role == 'admin' ||
        p.role == 'siswa' ||
        p.role == 'orang_tua' ||
        isPrincipal) {
      topics.add(GuideTopic(
        id: 'peringatan_pintar',
        title: 'Peringatan Pintar',
        function: p.isHomeroom
            ? 'Menandai yang perlu perhatian dari data asli: jurnal belum diisi, siswa sering alfa, WA orang tua masih kosong, tugas belum dikumpul.'
            : 'Menandai yang perlu perhatian dari data asli, supaya tidak ada yang terlewat.',
        icon: Icons.notification_important_rounded,
        steps: const [
          'Buka Pusat Wawasan.',
          'Kartu Peringatan Pintar ada di bagian atas, yang paling penting tampil dulu.',
          'Ketuk peringatan untuk membuka menu terkaitnya.',
          'Data yang belum dikirim server ditulis apa adanya, tidak dikarang.',
        ],
        route: GuideRoute.peringatanPintar,
        actionLabel: 'Coba Sekarang: Pusat Wawasan',
      ));
    }
    if (p.role == 'siswa') {
      topics.add(GuideTopic(
        id: 'osis_lanjutan',
        title: p.canOsis ? 'OSIS Lanjutan' : 'Kirim Aspirasi OSIS',
        function: p.canOsis
            ? 'Aspirasi, pengajuan kegiatan, absensi pengurus, dan surat izin QR, sesuai hak jabatanmu.'
            : 'Mengirim usulan ke pengurus OSIS, boleh anonim; pengurus yang menindaklanjuti.',
        icon: Icons.campaign_rounded,
        steps: p.canOsis
            ? const [
                'Buka menu OSIS, ketuk kartu OSIS Lanjutan.',
                'Aspirasi: baca dan ubah statusnya sesuai hak jabatanmu.',
                'Pengajuan Kegiatan: ajukan kegiatan; Ketua/Wakil/Sekretaris/Admin yang menyetujui.',
                'Absensi OSIS: tandai hadir/izin/alfa pengurus per kegiatan.',
                'Surat Izin QR: buat surat; QR resmi adalah tanda tangan elektronik Ketua OSIS dan tampil sesudah ketua menyetujui, jadi tidak perlu tanda tangan manual. Draf berlabel belum resmi.',
              ]
            : const [
                'Di Beranda ketuk Kirim Aspirasi OSIS.',
                'Isi judul, kategori, dan isi usulanmu.',
                'Pilih anonim bila tidak mau namamu tampil.',
                'Ketuk Kirim. Status tindak lanjutnya tampil di daftar aspirasimu.',
              ],
        route: GuideRoute.osisLanjutan,
        actionLabel:
            p.canOsis ? 'Coba Sekarang: OSIS Lanjutan' : 'Coba Sekarang: Aspirasi',
        purple: true,
      ));
    }
    if (p.role == 'guru' || p.role == 'kepala_sekolah') {
      topics.add(const GuideTopic(
        id: 'guru_offline_antrean',
        title: 'Antrean Offline (Tanpa Internet)',
        function:
            'Jurnal, presensi, dan catatan yang belum terkirim tersimpan aman di HP dan terkirim sendiri saat online.',
        icon: Icons.cloud_off_rounded,
        steps: [
          'Isi jurnal/presensi seperti biasa walau tanpa internet.',
          'Buka Jurnal & Presensi tab Antrean Offline untuk melihat status menunggu/gagal.',
          'Saat internet kembali, kiriman terkirim otomatis; atau ketuk Kirim Sekarang.',
          'Catatan BK rahasia tidak pernah masuk antrean HP.',
        ],
        route: GuideRoute.jurnalPresensi,
        actionLabel: 'Coba Sekarang: Antrean Offline',
      ));
    }

    return topics;
  }

  static GuideTopic _osisGuideTopic(TourProfile p) {
    final label = p.osisLabel.isEmpty ? 'Pengurus OSIS' : p.osisLabel;
    final rights = p.osisRightsSummary;
    final viewOnly = rights.toLowerCase().contains('lihat saja');
    const moduleLabels = {
      'agenda': 'Agenda Kegiatan',
      'programs': 'Program Kerja',
      'announcements': 'Pengumuman OSIS',
      'documentation': 'Dokumentasi',
    };
    final allowed = [
      for (final key in moduleLabels.keys)
        if (p.osisCreateModules.contains(key)) moduleLabels[key]!,
    ];
    return GuideTopic(
      id: 'osis_hak_jabatan',
      title: 'Menu OSIS & Hak Jabatanmu',
      function: rights.isEmpty
          ? 'Kamu masuk sebagai $label. Hak tambah mengikuti jabatanmu: agenda, program kerja, pengumuman, dan dokumentasi.'
          : 'Kamu masuk sebagai $label. $rights.',
      icon: Icons.flag_rounded,
      steps: viewOnly
          ? const [
              'Buka menu OSIS, lihat Beranda, Kegiatan, Pengurus, dan Seksi.',
              'Di aplikasi kamu lihat saja; tombol Tambah tidak tampil untuk jabatanmu.',
              'Review, aspirasi, dan surat dikerjakan di Portal OSIS.',
            ]
          : [
              'Buka menu OSIS, lalu buka tab Kegiatan.',
              allowed.isEmpty
                  ? 'Pilih modul yang tombol Tambahnya tampil untuk jabatanmu: Agenda, Program Kerja, Pengumuman, atau Dokumentasi.'
                  : 'Jabatanmu boleh menambah: ${allowed.join(', ')}. Pilih modulnya.',
              'Ketuk tombol Tambah di modul itu.',
              'Isi judul, keterangan, dan tanggal. Untuk dokumentasi, lampirkan foto/berkas kegiatannya.',
              'Ketuk Simpan. Isi baru langsung tampil di menu OSIS pengurus lain.',
              'Modul yang bukan hak jabatanmu tidak menampilkan tombol Tambah.',
            ],
      note:
          'Hak per jabatan: Ketua/Wakil, Sekretaris & Admin Sistem tambah agenda/proker/pengumuman/dokumentasi; Koordinator tanpa pengumuman; Bendahara & Anggota dokumentasi saja; Pembina lihat saja di aplikasi.',
      route: GuideRoute.osis,
      actionLabel: 'Coba Sekarang: Menu OSIS',
      purple: true,
    );
  }
}
