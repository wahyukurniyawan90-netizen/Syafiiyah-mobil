import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_tour.dart';
import '../core/role_markers.dart';
import '../widgets/menu_tour.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/digital_card_modal.dart';
import 'academic_module_screen.dart';
import 'admin_tools_screen.dart';
import 'api_features_screen.dart';
import 'app_guide_screen.dart';
import 'alfa_warning_screen.dart';
import 'bolos_jam_screen.dart';
import 'belajar_mandiri_screen.dart';
import 'bk_records_screen.dart';
import 'cbt_webview_screen.dart';
import 'documents_screen.dart';
import 'homeroom_parent_contacts_screen.dart';
import 'important_contacts_screen.dart';
import 'insights_screen.dart';
import 'learning_report_screen.dart';
import 'modul_ajar_screen.dart';
import 'notifications_screen.dart';
import 'osis_expansion_screen.dart';
import 'osis_screen.dart';
import 'parent_dashboard_screen.dart';
import 'penilaian_screen.dart';
import 'ppl_screen.dart';
import 'principal_recap_screen.dart';
import 'profile_screen.dart';
import 'qr_attendance_screen.dart';
import 'quick_menu_screen.dart';
import 'role_api_screen.dart';
import 'schedule_screen.dart';
import 'school_calendar_screen.dart';
import 'suggestion_box_screen.dart';
import 'teacher_work_screen.dart';
import 'teacher_attendance_screen.dart';
import 'teacher_duties_screen.dart';
import 'teaching_progress_screen.dart';

/// ============================================================
/// REGISTRI MENU — SATU SUMBER UNTUK SEMUA PENCARIAN
/// ============================================================
///
/// Semua menu/fitur aplikasi didaftarkan DI SINI, satu kali.
/// Daftar ini dipakai bersama oleh:
///   * Pencarian Cepat di Beranda (smart_tools_screen.dart)
///   * Cari Menu Cepat di Profil (quick_menu_screen.dart)
///
/// FITUR BARU? Cukup tambah SATU entri [_f(...)] di daftar
/// [MenuRegistry._all] di bawah, lengkapi:
///   id       : unik, huruf kecil garis bawah (mis. 'modul_ajar')
///   title    : nama menu seperti yang dilihat pengguna
///   subtitle : keterangan singkat satu baris
///   icon     : ikon menu
///   group    : kelompok tampil (Menu Utama, Layanan Guru, ...)
///   keywords : kata lain yang mungkin diketik pengguna
///              (sinonim/singkatan, mis. 'wa whatsapp telepon')
///   visible  : syarat peran/penanda (lihat [MenuAccess])
///   open     : cara membuka halamannya
/// Sesudah itu fitur otomatis muncul di kedua pencarian,
/// tanpa menyentuh layar pencarian sama sekali.
///
/// Menu yang membuka tab/halaman khusus Beranda (Kalender
/// gabungan, Pengingat berdata, tab Jadwal/Notifikasi, Bagikan)
/// memakai callback [MenuActions] dari dashboard; bila callback
/// tidak ada (dibuka dari Profil) dipakai halaman mandiri yang
/// setara, jadi entri tetap berfungsi di mana pun.
class MenuAccess {
  const MenuAccess({
    required this.role,
    this.isPrincipal = false,
    this.isHomeroom = false,
    this.isPplMentor = false,
    this.canOsis = false,
    this.osisLabel = '',
    this.canBk = false,
    this.bkLabel = '',
    this.canEditParentContact = false,
  });

  /// Peran ternormalisasi ApiClient: siswa, guru, admin,
  /// kepala_sekolah, orang_tua, ppl.
  final String role;
  final bool isPrincipal;
  final bool isHomeroom;
  final bool isPplMentor;
  final bool canOsis;
  final String osisLabel;
  final bool canBk;
  final String bkLabel;
  final bool canEditParentContact;

  factory MenuAccess.fromApi() {
    final api = ApiClient.instance;
    return MenuAccess(
      role: api.currentRole,
      isPrincipal: RoleMarkers.isPrincipal(api.currentUser),
      isHomeroom: RoleMarkers.isHomeroom(api.currentUser),
      isPplMentor: api.isPplMentor,
      canOsis: api.canAccessOsis,
      osisLabel: api.osisAccess.label,
      canBk: api.canAccessBk,
      bkLabel: api.bkRoleLabel,
      canEditParentContact: api.canEditParentContact,
    );
  }

  bool get isTeacher => role == 'guru';
  bool get isStudent => role == 'siswa';
  bool get isAdmin => role == 'admin';
  bool get isParent => role == 'orang_tua';
  bool get isPpl => role == 'ppl';

  /// Guru + kepala sekolah (kepsek memakai layanan guru juga,
  /// sesuai dashboard kepala sekolah).
  bool get isTeacherLike => isTeacher || isPrincipal || role == 'kepala_sekolah';

  /// Menu PPL: peserta, guru pamong, admin, kepala sekolah.
  bool get canPpl => isPpl || isAdmin || isPrincipal || isPplMentor;
}

/// Aksi khusus Beranda yang tidak bisa dibangun registri sendiri.
class MenuActions {
  const MenuActions({
    this.openCalendar,
    this.openReminders,
    this.openScheduleTab,
    this.openNotificationsTab,
    this.shareToday,
  });

  /// Kalender gabungan berdata dashboard (bawaan: Kalender Sekolah).
  final VoidCallback? openCalendar;

  /// Pengingat berdata dashboard (bawaan: Profil, bagian Notifikasi).
  final VoidCallback? openReminders;

  /// Pindah ke tab Jadwal (bawaan: halaman Jadwal).
  final VoidCallback? openScheduleTab;

  /// Pindah ke tab Notifikasi (bawaan: halaman Notifikasi).
  final VoidCallback? openNotificationsTab;

  /// Bagikan ringkasan hari ini (hanya tampil bila disediakan).
  final VoidCallback? shareToday;
}

/// Satu menu/fitur di registri.
class MenuFeature {
  const MenuFeature({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.group,
    required this.open,
    this.keywords = '',
    this.visible,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;

  /// Kelompok tampil di daftar pencarian.
  final String group;

  /// Kata kunci tambahan: sinonim, singkatan, kata yang mungkin
  /// diketik pengguna selain judul/keterangan.
  final String keywords;

  /// Syarat tampil per peran/penanda; kosong = semua peran.
  final bool Function(MenuAccess access)? visible;

  /// Cara membuka menu ini.
  final void Function(BuildContext context, MenuActions actions) open;

  bool isVisibleFor(MenuAccess access) => visible?.call(access) ?? true;

  /// Semua kata di [query] harus cocok (judul/keterangan/
  /// kelompok/kata kunci), tidak peka huruf besar-kecil.
  bool matches(String query) {
    // Group sengaja tidak ikut: "data kelas" dulu cocok ke
    // Data Orang Tua karena grupnya "Wali Kelas".
    final haystack = '$title $subtitle $keywords'.toLowerCase();
    return query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .every(haystack.contains);
  }
}

void _push(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

void _module(BuildContext context, AcademicModuleType type, String title) =>
    _push(context, AcademicModuleScreen(type: type, title: title));

/// Pintasan menulis entri registri agar daftarnya ringkas dibaca.
MenuFeature _f(
  String id,
  String title,
  String subtitle,
  IconData icon,
  String group,
  void Function(BuildContext context, MenuActions actions) open, {
  String keywords = '',
  bool Function(MenuAccess access)? visible,
}) =>
    MenuFeature(
      id: id,
      title: title,
      subtitle: subtitle,
      icon: icon,
      group: group,
      keywords: keywords,
      visible: visible,
      open: open,
    );

class MenuRegistry {
  MenuRegistry._();

  /// Urutan kelompok saat daftar tampil tanpa kata pencarian.
  static const groupOrder = [
    'Menu Utama',
    'Layanan Guru',
    'Layanan Siswa',
    'Wali Kelas',
    'Kepala Sekolah',
    'Admin',
    'OSIS & BK',
    'PPL',
    'Orang Tua',
    'Akun & Pengaturan',
  ];

  /// Menu yang boleh dilihat [access], urut per kelompok.
  static List<MenuFeature> entriesFor(
    MenuAccess access, {
    MenuActions actions = const MenuActions(),
  }) {
    final list = _all(access, actions)
        .where((f) => f.isVisibleFor(access))
        .toList();
    list.sort((a, b) {
      final ga = groupOrder.indexOf(a.group);
      final gb = groupOrder.indexOf(b.group);
      return (ga < 0 ? 99 : ga).compareTo(gb < 0 ? 99 : gb);
    });
    return list;
  }

  /// Menu penting yang tampil di awal pencarian (keputusan
  /// Sandi 2026-12-22: jangan kosong, jangan penuh — beberapa
  /// yang penting & sangat berguna saja, sisanya ketik baru
  /// muncul). Urutan per peran; yang bukan hak peran itu
  /// otomatis tidak tampil karena disaring [entriesFor].
  static List<MenuFeature> featuredFor(
    MenuAccess access, {
    MenuActions actions = const MenuActions(),
    int limit = 6,
  }) {
    final ids = access.isAdmin
        ? const [
            'pengguna', 'data_siswa', 'buat_pengumuman_admin',
            'buat_agenda', 'modul_ajar', 'kalender',
          ]
        : access.isPrincipal
            ? const [
                'pantau_sekolah', 'rekap_kepsek', 'jurnal_presensi',
                'modul_ajar', 'kalender', 'pengingat',
              ]
            : access.isTeacher
                ? const [
                    'ruang_mengajar', 'jurnal_presensi', 'modul_ajar',
                    'kalender', 'pengingat', 'izin_siswa',
                  ]
                : access.isStudent
                    ? const [
                        'jadwal', 'ujian_siswa', 'tugas_siswa',
                        'nilai', 'scan_qr', 'kartu_pelajar',
                      ]
                    : access.isParent
                        ? const [
                            'anak_saya', 'izin_anak', 'kalender',
                            'pengingat', 'notifikasi', 'kontak_penting',
                          ]
                        : access.isPpl
                            ? const [
                                'ppl', 'jadwal', 'kalender',
                                'pengingat', 'notifikasi', 'kontak_penting',
                              ]
                            : const [
                                'kalender', 'pengingat', 'jadwal',
                                'notifikasi', 'kontak_penting', 'panduan',
                              ];
    final byId = {
      for (final f in entriesFor(access, actions: actions)) f.id: f
    };
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ].take(limit).toList();
  }

  /// ==========================================================
  /// DAFTAR SEMUA MENU — tambah fitur baru cukup di sini.
  /// ==========================================================
  static List<MenuFeature> _all(MenuAccess a, MenuActions actions) => [
        // ---------- Menu utama (semua peran) ----------
        _f('kalender', 'Kalender Sekolah',
            'jadwal, ujian, tugas, agenda & tanda tanggal',
            Icons.calendar_month_rounded, 'Menu Utama',
            (c, act) => act.openCalendar != null
                ? act.openCalendar!()
                : _push(c, const SchoolCalendarScreen()),
            keywords: 'kalender agenda acara ujian ulangan libur religi '
                'rekreasi tandai tanggal pengingat acara'),
        _f('pengingat', 'Pengingat',
            'pengingat pelajaran, jurnal, kalender & ujian di HP',
            Icons.alarm_rounded, 'Menu Utama',
            (c, act) => act.openReminders != null
                ? act.openReminders!()
                : _push(c, const ProfileScreen()),
            keywords: 'alarm bunyi nada jingle tes bunyi notifikasi '
                '15 menit sebelum mengajar istirahat'),
        _f('jadwal', 'Jadwal Pelajaran', 'jadwal KBM semua kelas & mingguan',
            Icons.schedule_rounded, 'Menu Utama',
            (c, act) => act.openScheduleTab != null
                ? act.openScheduleTab!()
                : _push(c, const ScheduleScreen()),
            keywords: 'jadwal pelajaran mengajar jam kelas hari ini besok',
            visible: (x) => !x.isAdmin),
        _f('notifikasi', 'Notifikasi & Pengumuman',
            'berita, agenda & pengumuman sekolah',
            Icons.notifications_rounded, 'Menu Utama',
            (c, act) => act.openNotificationsTab != null
                ? act.openNotificationsTab!()
                : _push(c, const NotificationsScreen()),
            keywords: 'notifikasi pengumuman berita info lonceng push'),
        _f('agenda', 'Agenda Sekolah', 'agenda & kegiatan sekolah',
            Icons.event_note_rounded, 'Menu Utama',
            (c, _) => _module(c, AcademicModuleType.agenda, 'Agenda Sekolah'),
            keywords: 'agenda kegiatan acara sekolah'),
        _f('wawasan', 'Pusat Wawasan',
            'tugas, target, lencana & rekap per peran',
            Icons.insights_rounded, 'Menu Utama',
            (c, _) => _push(c, const InsightsScreen()),
            keywords: 'wawasan target lencana rekap capaian statistik'),
        _f('kontak_penting', 'Kontak Penting', 'WA & telepon kontak sekolah',
            Icons.contact_phone_rounded, 'Menu Utama',
            (c, _) => _push(c, const ImportantContactsScreen()),
            keywords: 'kontak penting wa whatsapp telepon nomor hubungi'),
        _f('kotak_saran', 'Kotak Saran', 'sampaikan saran untuk sekolah',
            Icons.markunread_mailbox_rounded, 'Menu Utama',
            (c, _) => _push(c, const SuggestionBoxScreen()),
            keywords: 'kotak saran masukan usulan kritik aspirasi sekolah'),
        _f('ai', a.isAdmin
                ? 'AI Admin'
                : a.isPrincipal
                    ? 'AI Kepala Sekolah'
                    : a.isTeacher
                        ? 'AI Guru'
                        : 'AI Asisten Sekolah',
            'tanya AI sekolah', Icons.auto_awesome, 'Menu Utama',
            (c, _) => AiAssistantSheet.show(c),
            keywords: 'ai asisten tanya chat gemini bantuan pintar'),
        _f('panduan', 'Panduan Aplikasi',
            'cara kerja menu penting + ulang tour',
            Icons.explore_rounded, 'Menu Utama',
            (c, _) => _push(c, const AppGuideScreen()),
            keywords: 'panduan bantuan cara tour tutorial menu'),
        _f('cari_menu', 'Cari Menu Cepat', 'ketik nama menu, langsung terbuka',
            Icons.search_rounded, 'Menu Utama',
            (c, _) => _push(c, const QuickMenuScreen()),
            keywords: 'cari menu pencarian cepat semua fitur'),
        _f('portal_web', 'Portal Web SyafiiyahCBT', 'ujian CBT di dalam aplikasi',
            Icons.language_rounded, 'Menu Utama',
            (c, _) => _push(c, const CbtWebViewScreen()),
            keywords: 'portal web cbt website ujian online browser'),
        if (actions.shareToday != null)
          _f('bagikan', 'Bagikan Ringkasan Hari Ini',
              'kirim ringkasan jadwal hari ini', Icons.share_rounded,
              'Menu Utama', (c, act) => act.shareToday!(),
              keywords: 'bagikan share kirim ringkasan jadwal'),

        // ---------- Layanan guru (guru + kepala sekolah) ----------
        _f('absensi_guru', 'Absensi Guru',
            'absen masuk/pulang; rekap untuk kepsek & admin',
            Icons.how_to_reg_rounded, 'Layanan Guru',
            (c, _) => _push(
                c,
                MenuTourGate(
                  menuId: 'absensi_guru',
                  title: 'Absensi Guru',
                  account:
                      AppTour.accountKey(ApiClient.instance.currentUser),
                  child: const TeacherAttendanceScreen(),
                )),
            keywords:
                'absensi guru absen masuk pulang check in kehadiran guru rekap',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('ruang_mengajar', 'Ruang Mengajar', 'sesi mengajar, jurnal & presensi',
            Icons.cast_for_education_rounded, 'Layanan Guru',
            (c, _) => _module(
                c, AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
            keywords: 'ruang mengajar sesi jurnal presensi kelas',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('jurnal_presensi', 'Jurnal & Presensi',
            'isi jurnal dan presensi sesudah mengajar',
            Icons.edit_note_rounded, 'Layanan Guru',
            (c, _) => _push(c, const TeacherWorkScreen()),
            keywords: 'jurnal presensi absensi siswa isi laporan mengajar',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('piket', 'Piket Guru', 'jadwal & tim piket',
            Icons.shield_rounded, 'Layanan Guru',
            (c, _) =>
                _module(c, AcademicModuleType.teacherDuty, 'Piket Guru'),
            keywords: 'piket guru jadwal tim tugas jaga',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('titip_kbm', 'Titip KBM', 'delegasi mengajar ke guru lain',
            Icons.forward_to_inbox_rounded, 'Layanan Guru',
            (c, _) =>
                _module(c, AcademicModuleType.kbmDelegations, 'Titip KBM'),
            keywords: 'titip kbm delegasi ganti mengajar izin guru',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('materi_guru', 'Materi Ajar', 'materi untuk siswa',
            Icons.menu_book_rounded, 'Layanan Guru',
            (c, _) => _module(c, AcademicModuleType.materials, 'Materi Ajar'),
            keywords: 'materi ajar bahan belajar upload file',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('belajar_mandiri_guru', 'Belajar Mandiri Guru',
            'buat bab, materi & kuis; pantau kemajuan anak',
            Icons.auto_stories_rounded, 'Layanan Guru',
            (c, _) => _push(c, const BelajarMandiriScreen(teacherMode: true)),
            keywords: 'belajar mandiri bab kuis progress materi soal '
                'pantau anak kemajuan kkm draf ai',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('modul_ajar', 'Modul Ajar',
            'buat modul ajar AI, cetak PDF, pantauan kepsek',
            Icons.auto_stories_rounded, 'Layanan Guru',
            (c, _) => _push(c, const ModulAjarScreen()),
            keywords: 'modul ajar rpp rencana pembelajaran ai draf cetak pdf',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('arah_mengajar', 'Pantauan Arah Mengajar',
            'terakhir bab berapa, tugas, berikutnya apa',
            Icons.route_rounded, 'Layanan Guru',
            (c, _) => _push(c, const TeachingProgressScreen()),
            keywords: 'pantauan arah mengajar kinerja terakhir bab jurnal modul',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('bank_soal', 'Bank Soal CBT', 'bank soal & ujian CBT',
            Icons.quiz_rounded, 'Layanan Guru',
            (c, _) => _module(c, AcademicModuleType.exams, 'Bank Soal CBT'),
            keywords: 'bank soal cbt ujian kuis pertanyaan',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('tugas_guru', 'Tugas & PR', 'tugas siswa & tenggatnya',
            Icons.assignment_rounded, 'Layanan Guru',
            (c, _) => _module(c, AcademicModuleType.tasks, 'Tugas & PR'),
            keywords: 'tugas pr pekerjaan rumah tenggat nilai pengumpulan',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('izin_siswa', 'Izin Siswa', 'setujui/tolak izin & sakit siswa',
            Icons.event_busy_rounded, 'Layanan Guru',
            (c, _) => _push(c, const TeacherPermissionsScreen()),
            keywords: 'izin siswa sakit setujui tolak perizinan',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('penilaian', 'Penilaian & Rapor',
            'input nilai harian tugas praktik kelas Anda',
            Icons.fact_check_rounded, 'Layanan Guru',
            (c, _) => _push(c, const PenilaianScreen()),
            keywords:
                'penilaian rapor nilai harian tugas praktik uts uas input santri',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('laporan_kelas', 'Laporan Kelas', 'nilai & kehadiran per kelas',
            Icons.groups_rounded, 'Layanan Guru',
            (c, _) => _push(c, const TeacherClassReportScreen()),
            keywords: 'laporan kelas nilai kehadiran rekap siswa',
            visible: (x) => x.isTeacherLike || x.isAdmin),
        _f('dokumen_guru', 'Dokumen', 'berkas & dokumen sekolah',
            Icons.folder_open_rounded, 'Layanan Guru',
            (c, _) => _push(c, const DocumentsScreen()),
            keywords: 'dokumen berkas file arsip',
            visible: (x) => x.isTeacherLike || x.isAdmin),

        // ---------- Layanan siswa ----------
        _f('ujian_siswa', 'Ujian CBT', 'ujian yang tersedia',
            Icons.computer_rounded, 'Layanan Siswa',
            (c, _) => _module(c, AcademicModuleType.exams, 'Ujian CBT'),
            keywords: 'ujian cbt kuis ulangan tes online',
            visible: (x) => x.isStudent),
        _f('materi_siswa', 'Materi Ajar', 'materi dari guru',
            Icons.menu_book_rounded, 'Layanan Siswa',
            (c, _) => _module(c, AcademicModuleType.materials, 'Materi Ajar'),
            keywords: 'materi ajar bahan belajar pelajaran',
            visible: (x) => x.isStudent),
        _f('belajar_mandiri_siswa', 'Belajar Mandiri',
            'bab berurutan, materi & kuis per mata pelajaran',
            Icons.auto_stories_rounded, 'Layanan Siswa',
            (c, _) => _push(c, const BelajarMandiriScreen(teacherMode: false)),
            keywords: 'belajar mandiri bab kuis progress materi '
                'latihan soal kkm lulus',
            visible: (x) => x.isStudent),
        _f('tugas_siswa', 'Tugas & PR', 'tugas dan tenggatnya',
            Icons.assignment_rounded, 'Layanan Siswa',
            (c, _) => _module(c, AcademicModuleType.tasks, 'Tugas & PR'),
            keywords: 'tugas pr pekerjaan rumah tenggat kumpulkan',
            visible: (x) => x.isStudent),
        _f('nilai', 'Nilai Raport', 'nilai mata pelajaran',
            Icons.stars_rounded, 'Layanan Siswa',
            (c, _) => _module(c, AcademicModuleType.grades, 'Nilai Raport'),
            keywords: 'nilai raport hasil belajar angka',
            visible: (x) => x.isStudent),
        _f('presensi_siswa', 'Presensi', 'rekap kehadiran saya',
            Icons.fact_check_rounded, 'Layanan Siswa',
            (c, _) =>
                _module(c, AcademicModuleType.attendance, 'Kehadiran Saya'),
            keywords: 'presensi kehadiran absensi hadir rekap',
            visible: (x) => x.isStudent),
        _f('scan_qr', 'Scan QR Presensi', 'catat kehadiran dengan kamera',
            Icons.qr_code_scanner_rounded, 'Layanan Siswa',
            (c, _) => _push(c, const QrAttendanceScreen()),
            keywords: 'scan qr presensi kamera kode hadir',
            visible: (x) => x.isStudent),
        _f('kartu_pelajar', 'Kartu Pelajar',
            'kartu pelajar digital, unduh PNG ukuran KTP',
            Icons.badge_rounded, 'Layanan Siswa',
            (c, _) => DigitalCardModal.show(c),
            keywords: 'kartu pelajar digital ktp cetak png qr siswa',
            visible: (x) => x.isStudent),
        _f('dokumen_siswa', 'Dokumen', 'berkas siswa',
            Icons.folder_open_rounded, 'Layanan Siswa',
            (c, _) => _push(c, const DocumentsScreen()),
            keywords: 'dokumen berkas file arsip siswa',
            visible: (x) => x.isStudent),
        _f('perizinan', 'Perizinan', 'ajukan izin & sakit',
            Icons.event_busy_rounded, 'Layanan Siswa',
            (c, _) => _push(c, const StudentPermissionsScreen()),
            keywords: 'perizinan izin sakit tidak masuk ajukan',
            visible: (x) => x.isStudent),
        _f('laporan_belajar', 'Laporan Pembelajaran',
            'grafik kehadiran, nilai & tugas', Icons.bar_chart_rounded,
            'Layanan Siswa',
            (c, _) => _push(c, const LearningReportScreen()),
            keywords: 'laporan pembelajaran grafik belajar nilai kehadiran',
            visible: (x) => x.isStudent),
        _f('aspirasi_osis', 'Kirim Aspirasi OSIS',
            'usulan untuk OSIS, boleh anonim', Icons.campaign_rounded,
            'Layanan Siswa',
            (c, _) => _push(
                c,
                OsisExpansionScreen(
                  onCreate: (m, b) =>
                      ApiClient.instance.createOsisExpansionItem(m, b),
                  onAction: (m, id, b) =>
                      ApiClient.instance.actOsisExpansionItem(m, id, b),
                )),
            keywords: 'aspirasi osis usulan saran anonim pengajuan kegiatan '
                'absensi surat izin qr',
            visible: (x) => x.isStudent),

        // ---------- Wali kelas ----------
        _f('kelas_saya', 'Kelas Saya',
            'siswa, orang tua, catatan & kehadiran kelas wali',
            Icons.groups_rounded, 'Wali Kelas',
            (c, _) => _push(c, const HomeroomScreen()),
            keywords: 'kelas saya wali kelas siswa binaan catatan nilai',
            visible: (x) => x.isHomeroom && x.isTeacher),
        _f('data_ortu', a.isAdmin ? 'Data Orang Tua' : 'Lengkapi Data Orang Tua',
            'isi WhatsApp & biodata orang tua', Icons.family_restroom_rounded,
            'Wali Kelas',
            (c, _) => _push(
                c, HomeroomParentContactsScreen(adminMode: a.isAdmin)),
            keywords: 'data orang tua wali wa whatsapp biodata nomor hp',
            visible: (x) => x.canEditParentContact),

        // ---------- Kepala sekolah ----------
        _f('pantau_sekolah', 'Pantau Sekolah',
            'jurnal semua guru & kehadiran semua kelas',
            Icons.monitor_heart_rounded, 'Kepala Sekolah',
            (c, _) => _push(c, const PrincipalMonitorScreen()),
            keywords: 'pantau sekolah monitoring jurnal guru kehadiran kelas',
            visible: (x) => x.isPrincipal),
        _f('rekap_kepsek', 'Rekap Hari Ini', 'ringkasan sekolah hari ini',
            Icons.summarize_rounded, 'Kepala Sekolah',
            (c, _) => _push(c, const PrincipalRecapScreen()),
            keywords: 'rekap hari ini ringkasan kepala sekolah laporan',
            visible: (x) => x.isPrincipal),
        _f('buat_pengumuman_kepsek', 'Buat Pengumuman',
            'umumkan ke guru/siswa', Icons.campaign_rounded, 'Kepala Sekolah',
            (c, _) =>
                _push(c, const CreateAnnouncementScreen(admin: false)),
            keywords: 'buat pengumuman umumkan berita info',
            visible: (x) => x.isPrincipal && !x.isAdmin),

        // ---------- Admin ----------
        _f('pengguna', 'Pengguna', 'daftar & cari akun pengguna',
            Icons.people_rounded, 'Admin',
            (c, _) => _push(c, const AdminUsersScreen()),
            keywords: 'pengguna akun user daftar cari reset',
            visible: (x) => x.isAdmin),
        _f('data_siswa', 'Data Siswa', 'daftar siswa sekolah',
            Icons.groups_rounded, 'Admin',
            (c, _) => _push(
                c,
                const AdminListScreen(
                    title: 'Data Siswa',
                    path: '/admin/students',
                    icon: Icons.groups_rounded)),
            keywords: 'data siswa daftar murid nis',
            visible: (x) => x.isAdmin),
        _f('data_guru', 'Data Guru', 'daftar guru sekolah',
            Icons.badge_rounded, 'Admin',
            (c, _) => _push(
                c,
                const AdminListScreen(
                    title: 'Data Guru',
                    path: '/admin/teachers',
                    icon: Icons.badge_rounded)),
            keywords: 'data guru daftar pengajar kode',
            visible: (x) => x.isAdmin),
        _f('data_kelas', 'Data Kelas', 'daftar kelas/rombel',
            Icons.meeting_room_rounded, 'Admin',
            (c, _) => _push(
                c,
                const AdminListScreen(
                    title: 'Data Kelas',
                    path: '/admin/classes',
                    icon: Icons.meeting_room_rounded)),
            keywords: 'data kelas rombel tkj daftar',
            visible: (x) => x.isAdmin),
        _f('data_mapel', 'Mata Pelajaran', 'daftar mata pelajaran',
            Icons.menu_book_rounded, 'Admin',
            (c, _) => _push(
                c,
                const AdminListScreen(
                    title: 'Mata Pelajaran',
                    path: '/admin/subjects',
                    icon: Icons.menu_book_rounded)),
            keywords: 'mata pelajaran mapel daftar pelajaran',
            visible: (x) => x.isAdmin),
        _f('data_jadwal', 'Jadwal Pelajaran Admin', 'jadwal pelajaran sekolah',
            Icons.calendar_month_rounded, 'Admin',
            (c, _) => _push(
                c,
                const AdminListScreen(
                    title: 'Jadwal Pelajaran',
                    path: '/admin/schedules',
                    icon: Icons.calendar_month_rounded)),
            keywords: 'jadwal pelajaran admin kbm jam',
            visible: (x) => x.isAdmin),
        _f('buat_pengumuman_admin', 'Buat Pengumuman', 'umumkan ke guru/siswa',
            Icons.campaign_rounded, 'Admin',
            (c, _) => _push(c, const CreateAnnouncementScreen(admin: true)),
            keywords: 'buat pengumuman umumkan info',
            visible: (x) => x.isAdmin),
        _f('buat_berita', 'Buat Berita', 'berita sekolah',
            Icons.newspaper_rounded, 'Admin',
            (c, _) => _push(
                c,
                const CreateAnnouncementScreen(
                    admin: true, initialCategory: 'berita')),
            keywords: 'buat berita kabar sekolah terbit',
            visible: (x) => x.isAdmin),
        _f('buat_agenda', 'Buat Agenda', 'agenda sekolah',
            Icons.event_rounded, 'Admin',
            (c, _) => _push(c, const AdminAgendaScreen()),
            keywords: 'buat agenda acara kegiatan tandai tanggal',
            visible: (x) => x.isAdmin),
        _f('dokumen_admin', 'Dokumen Siswa', 'unggah & lihat dokumen',
            Icons.folder_rounded, 'Admin',
            (c, _) => _push(c, const AdminDocumentsScreen()),
            keywords: 'dokumen siswa unggah berkas file',
            visible: (x) => x.isAdmin),
        _f('data_belum_lengkap', 'Data Belum Lengkap',
            'data yang perlu dilengkapi', Icons.fact_check_rounded, 'Admin',
            (c, _) => _push(c, const AdminDataIncompleteScreen()),
            keywords: 'data belum lengkap kosong periksa lengkapi',
            visible: (x) => x.isAdmin),
        _f('unduh_laporan', 'Unduh Laporan', 'laporan sekolah siap unduh',
            Icons.download_rounded, 'Admin',
            (c, _) => _push(c, const AdminReportScreen()),
            keywords: 'unduh laporan download rekap ekspor',
            visible: (x) => x.isAdmin),
        _f('kartu_massal', 'Kartu Massal', 'cetak kartu pelajar massal',
            Icons.badge_rounded, 'Admin',
            (c, _) => _push(c, const AdminBulkCardsScreen()),
            keywords: 'kartu massal pelajar cetak banyak',
            visible: (x) => x.isAdmin),
        _f('kenaikan_kelas', 'Kenaikan Kelas', 'naikkan siswa ke kelas berikut',
            Icons.trending_up_rounded, 'Admin',
            (c, _) => _push(c, const AdminPromotionScreen()),
            keywords: 'kenaikan kelas naik promosi siswa',
            visible: (x) => x.isAdmin),
        _f('impor', 'Impor Excel/CSV', 'impor data dari berkas',
            Icons.upload_file_rounded, 'Admin',
            (c, _) => _push(c, const AdminImportScreen()),
            keywords: 'impor excel csv upload data masuk',
            visible: (x) => x.isAdmin),
        _f('kehadiran_semua', 'Kehadiran Semua Kelas',
            'presensi semua kelas', Icons.fact_check_rounded, 'Admin',
            (c, _) => _push(
                c,
                const AdminListScreen(
                    title: 'Kehadiran Semua Kelas',
                    path: '/admin/attendance',
                    icon: Icons.fact_check_rounded)),
            keywords: 'kehadiran semua kelas presensi absensi',
            visible: (x) => x.isAdmin),
        _f('jurnal_semua', 'Jurnal Semua Guru', 'jurnal mengajar semua guru',
            Icons.book_rounded, 'Admin',
            (c, _) => _push(
                c,
                const AdminListScreen(
                    title: 'Jurnal Semua Guru',
                    path: '/admin/journals',
                    icon: Icons.book_rounded)),
            keywords: 'jurnal semua guru mengajar laporan',
            visible: (x) => x.isAdmin),
        _f('audit_log', 'Audit Log', 'riwayat aktivitas sistem',
            Icons.history_rounded, 'Admin',
            (c, _) => _push(
                c,
                const AdminListScreen(
                    title: 'Audit Log',
                    path: '/admin/audit-log',
                    icon: Icons.history_rounded)),
            keywords: 'audit log riwayat aktivitas sistem',
            visible: (x) => x.isAdmin),
        _f('status_sistem', 'Status Sistem', 'keadaan server & aplikasi',
            Icons.monitor_heart_rounded, 'Admin',
            (c, _) => _push(c, const AdminSystemScreen()),
            keywords: 'status sistem server kesehatan aplikasi',
            visible: (x) => x.isAdmin),
        _f('versi_aplikasi', 'Versi Aplikasi', 'atur versi minimum/terbaru',
            Icons.system_update_rounded, 'Admin',
            (c, _) => _push(c, const AdminAppVersionScreen()),
            keywords: 'versi aplikasi update pembaruan minimum',
            visible: (x) => x.isAdmin),
        _f('log_error', 'Log Error', 'error aplikasi dari HP pengguna',
            Icons.bug_report_rounded, 'Admin',
            (c, _) => _push(c, const AdminCrashReportsScreen()),
            keywords: 'log error crash galat rusak laporan',
            visible: (x) => x.isAdmin),

        // ---------- OSIS & BK (hanya berpenanda) ----------
        _f('osis', 'OSIS',
            a.osisLabel.isEmpty
                ? 'pengurus & kegiatan OSIS'
                : '${a.osisLabel} • pengurus & kegiatan OSIS',
            Icons.flag_rounded, 'OSIS & BK',
            (c, _) => _push(c, const OsisScreen()),
            keywords: 'osis pengurus organisasi aspirasi pengajuan kegiatan '
                'absensi surat izin qr dokumentasi seksi',
            visible: (x) => x.canOsis),
        _f('bk', 'Rekam Siswa Bermasalah',
            a.bkLabel.isEmpty
                ? 'catatan BK rahasia'
                : '${a.bkLabel} • catatan BK rahasia',
            Icons.favorite_rounded, 'OSIS & BK',
            (c, _) => _push(c, const BkRecordsScreen()),
            keywords: 'bk bimbingan konseling rekam siswa bermasalah catatan',
            visible: (x) => x.canBk),

        _f(
            'peringatan_alfa',
            'Peringatan Alfa',
            'siswa alfa 3 hari atau lebih, lapor pembina/kesiswaan',
            Icons.warning_amber_rounded,
            'OSIS & BK',
            (c, _) => _push(c, const AlfaWarningScreen()),
            keywords: 'alfa alpa peringatan bk wali kelas osis '
                'pembina kesiswaan kedisiplinan tidak masuk',
            visible: (x) => x.canBk || x.canOsis),
        _f(
            'tugas_tambahan_guru',
            'Tugas Tambahan Guru',
            'isi siapa jadi kesiswaan, BK, kurikulum, pembina OSIS',
            Icons.assignment_ind_rounded,
            'Admin',
            (c, _) => _push(c, const TeacherDutiesScreen()),
            keywords: 'tugas tambahan guru kesiswaan bk kurikulum '
                'pembina osis jabatan penugasan admin',
            visible: (x) => x.isAdmin || x.isPrincipal),
        _f(
            'pantauan_bolos_jam',
            'Pantauan Bolos Jam',
            'hadir jam awal, alfa jam berikutnya; belum dicek guru',
            Icons.schedule_rounded,
            'OSIS & BK',
            (c, _) => _push(c, const BolosJamScreen()),
            keywords: 'bolos jam pantauan alfa per jam bk wali kelas '
                'osis pembina kesiswaan kedisiplinan belum dicek',
            visible: (x) => x.role == 'guru' || x.canBk || x.canOsis),

        // ---------- PPL ----------
        _f('ppl', a.isPplMentor && !a.isPpl ? 'Guru Pamong PPL' : 'Peserta PPL',
            'jadwal, jurnal, RPP, bimbingan, penilaian & sertifikat PPL',
            Icons.school_rounded, 'PPL',
            (c, _) => _push(c, const PplScreen()),
            keywords: 'ppl magang peserta guru pamong jurnal mingguan rpp '
                'materi laporan tugas bimbingan penilaian sertifikat absensi',
            visible: (x) => x.canPpl),

        // ---------- Orang tua ----------
        _f('anak_saya', 'Anak Saya',
            'kehadiran, jadwal, nilai, tugas & izin anak',
            Icons.family_restroom_rounded, 'Orang Tua',
            (c, _) => _push(c, const ParentDashboardScreen()),
            keywords: 'anak saya orang tua wali murid nilai jadwal tugas izin',
            visible: (x) => x.isParent),
        _f('izin_anak', 'Ajukan Izin Anak', 'izin/sakit anak ke wali kelas',
            Icons.event_busy_rounded, 'Orang Tua',
            (c, _) => _push(c, const ParentDashboardScreen()),
            keywords: 'ajukan izin anak sakit wali kelas',
            visible: (x) => x.isParent),
        _f('kontak_saya', 'Data Kontak Saya',
            'usul ubah nomor WA & biodata', Icons.contact_phone_rounded,
            'Orang Tua', (c, _) => _push(c, const ParentDashboardScreen()),
            keywords: 'data kontak saya wa whatsapp biodata usul ubah nomor',
            visible: (x) => x.isParent),

        // ---------- Akun & pengaturan (di Profil) ----------
        _f('profil', 'Profil', 'akun, data diri & pengaturan',
            Icons.person_rounded, 'Akun & Pengaturan',
            (c, _) => _push(c, const ProfileScreen()),
            keywords: 'profil akun saya data diri pengaturan'),
        _f('edit_data_diri', 'Edit Data Diri', 'ubah email & no. HP di Profil',
            Icons.edit_note_rounded, 'Akun & Pengaturan',
            (c, _) => _push(c, const ProfileScreen(initialSection: 'edit')),
            keywords: 'edit data diri email nomor hp telepon ubah profil'),
        _f('mode_gelap', 'Mode Gelap Premium', 'tema gelap hijau-emas di Profil',
            Icons.dark_mode_rounded, 'Akun & Pengaturan',
            (c, _) => _push(c, const ProfileScreen(initialSection: 'mode_gelap')),
            keywords: 'mode gelap dark tema tampilan malam'),
        _f('ganti_sandi', 'Ganti Kata Sandi', 'perbarui keamanan akun di Profil',
            Icons.lock_reset_rounded, 'Akun & Pengaturan',
            (c, _) => _push(c, const ProfileScreen(initialSection: 'ganti_sandi')),
            keywords: 'ganti kata sandi password keamanan akun'),
        _f('ganti_username', 'Ganti Username', 'ubah username masuk di Profil',
            Icons.alternate_email_rounded, 'Akun & Pengaturan',
            (c, _) => _push(c, const ProfileScreen(initialSection: 'ganti_username')),
            keywords: 'ganti username nama pengguna login masuk'),
        _f('foto_profil', 'Ubah Foto Profil', 'dari kamera atau galeri di Profil',
            Icons.camera_alt_outlined, 'Akun & Pengaturan',
            (c, _) => _push(c, const ProfileScreen(initialSection: 'foto')),
            keywords: 'ubah foto profil kamera galeri gambar'),
        _f('biometrik', 'Login Sidik Jari / Wajah',
            'masuk tanpa kata sandi di Profil', Icons.fingerprint_rounded,
            'Akun & Pengaturan', (c, _) => _push(c, const ProfileScreen(initialSection: 'biometrik')),
            keywords: 'login sidik jari wajah biometrik fingerprint face'),
        _f('tes_bunyi', 'Tes Bunyi Notifikasi',
            'dengarkan bunyi pengingat di Profil', Icons.volume_up_rounded,
            'Akun & Pengaturan', (c, _) => _push(c, const ProfileScreen(initialSection: 'tes_bunyi')),
            keywords: 'tes bunyi notifikasi nada jingle suara pengingat'),
        _f('push', 'Notifikasi Dorong (Push)',
            'status & izin push di Profil', Icons.cloud_done_rounded,
            'Akun & Pengaturan', (c, _) => _push(c, const ProfileScreen(initialSection: 'push')),
            keywords: 'notifikasi dorong push firebase izin perangkat'),
        _f('cek_pembaruan', 'Cek Pembaruan', 'versi aplikasi terpasang di Profil',
            Icons.system_update_rounded, 'Akun & Pengaturan',
            (c, _) => _push(c, const ProfileScreen(initialSection: 'cek_pembaruan')),
            keywords: 'cek pembaruan update versi aplikasi terbaru'),
        _f('tentang', 'Tentang & Bantuan', 'info aplikasi & WA admin di Profil',
            Icons.info_outline_rounded, 'Akun & Pengaturan',
            (c, _) => _push(c, const ProfileScreen(initialSection: 'tentang')),
            keywords: 'tentang bantuan info aplikasi wa admin'),
      ];
}
