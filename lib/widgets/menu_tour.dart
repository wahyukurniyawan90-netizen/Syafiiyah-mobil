import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import 'mascot_guide.dart';
import 'premium_form.dart';

/// Tour mini sekali tampil saat sebuah menu pertama kali dibuka
/// (permintaan Sandi 2026-12-22: "kalau menu apa pun baru dibuka
/// bisa tidak berikan AI tour").
///
/// Pola pakai untuk menu apa pun:
/// ```dart
/// Navigator.of(context).push(MaterialPageRoute(
///   builder: (_) => MenuTourGate(
///     menuId: 'modul_ajar',
///     title: 'Modul Ajar',
///     account: AppTour.accountKey(user),
///     child: const ModulAjarScreen(),
///   ),
/// ));
/// ```
/// Penanda tersimpan lokal per akun + per menu di perangkat ini
/// (SharedPreferences), sama seperti tour utama: perangkat baru /
/// hapus-install = tour menu muncul lagi, akun lain dapat tour
/// sendiri. Dilewati pun tidak ditanya lagi.
class MenuTourStep {
  final IconData icon;
  final String title;
  final String body;
  const MenuTourStep(this.icon, this.title, this.body);
}

class MenuTour {
  MenuTour._();

  static const int version = 1;

  static String _key(String account, String menuId) =>
      'menu_tour_v${version}_${account}_$menuId';

  static Future<bool> hasSeen(String account, String menuId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(account, menuId)) ?? false;
  }

  static Future<void> markSeen(String account, String menuId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(account, menuId), true);
  }

  /// Langkah singkat per menu. Menu yang belum terdaftar memakai
  /// langkah umum agar menu baru tetap dapat tour.
  static List<MenuTourStep> stepsFor(String menuId, String title) {
    const catalog = <String, List<MenuTourStep>>{
      'kelas_saya': [
        MenuTourStep(Icons.groups_rounded, 'Siswa binaan Anda',
            'Daftar siswa kelas Anda beserta data orang tua dan catatan penting.'),
        MenuTourStep(Icons.contact_phone_rounded, 'Data orang tua',
            'Wali kelas mengisi nomor WA orang tua di sini agar pengingat sampai.'),
        MenuTourStep(Icons.edit_note_rounded, 'Catatan siswa',
            'Tulis catatan perkembangan siswa, tersimpan aman di server.'),
      ],
      'absensi_guru': [
        MenuTourStep(Icons.how_to_reg_rounded, 'Absen saat sampai sekolah',
            'Ketuk Absen Masuk begitu sampai, jamnya tercatat dari server. Pulang ketuk Absen Pulang.'),
        MenuTourStep(Icons.cast_for_education_rounded, 'Pop-up siap mengajar',
            'Menjelang jam mengajar muncul ringkasan pertemuan terakhir, tugas, jurnal, dan modul ajar.'),
        MenuTourStep(Icons.task_alt_rounded, 'Sesudah selesai',
            'Kalau jurnal atau absensi siswa belum diisi, aplikasi mengingatkan lagi.'),
      ],
      'teacherSessions': [
        MenuTourStep(Icons.cast_for_education_rounded, 'Sesi mengajar hari ini',
            'Semua sesi mengajar Anda hari ini tampil di sini beserta jamnya.'),
        MenuTourStep(Icons.edit_note_rounded, 'Isi jurnal & presensi',
            'Ketuk sesi untuk mengisi jurnal dan presensi sesudah mengajar.'),
        MenuTourStep(Icons.cloud_off_rounded, 'Bisa offline',
            'Tanpa internet tetap tersimpan di HP dan terkirim sendiri saat online.'),
      ],
      'jurnal_presensi': [
        MenuTourStep(Icons.edit_note_rounded, 'Jurnal mengajar',
            'Catat materi yang diajarkan tiap sesi, langsung dari HP.'),
        MenuTourStep(Icons.fact_check_rounded, 'Presensi kelas',
            'Tandai hadir, izin, sakit, alfa, atau terlambat untuk tiap siswa.'),
        MenuTourStep(Icons.cloud_off_rounded, 'Bisa offline',
            'Tanpa internet masuk antrean dan terkirim sendiri saat online.'),
      ],
      'teacherDuty': [
        MenuTourStep(Icons.shield_rounded, 'Jadwal piket',
            'Lihat giliran piket guru dan tugas piket hari ini.'),
        MenuTourStep(Icons.assignment_turned_in_rounded, 'Catatan piket',
            'Isi laporan piket agar tercatat rapi untuk sekolah.'),
      ],
      'kbmDelegations': [
        MenuTourStep(Icons.forward_to_inbox_rounded, 'Titip kelas',
            'Berhalangan mengajar? Titipkan kelas ke guru lain dari sini.'),
        MenuTourStep(Icons.how_to_reg_rounded, 'Terima / tolak titipan',
            'Titipan masuk bisa diterima atau ditolak, pengirim langsung tahu.'),
      ],
      'materials': [
        MenuTourStep(Icons.menu_book_rounded, 'Materi untuk siswa',
            'Unggah materi ajar agar siswa bisa belajar dari HP mereka.'),
        MenuTourStep(Icons.folder_rounded, 'Rapi per mata pelajaran',
            'Materi tersusun per mapel dan kelas, mudah dicari lagi.'),
      ],
      'modul_ajar': [
        MenuTourStep(Icons.auto_stories_rounded, 'Rencana sebelum mengajar',
            'Modul Ajar adalah rencana pembelajaran Anda, dibuat sebelum masuk kelas.'),
        MenuTourStep(Icons.auto_awesome_rounded, 'Dibantu AI',
            'Pilih mapel dan kelas, tulis topik, ketuk Buatkan Draf dengan AI. Semua isian bisa diubah.'),
        MenuTourStep(Icons.print_rounded, 'Cetak seperti buku',
            'Sesudah disimpan, modul bisa dicetak/PDF rapi dan tampil juga di website.'),
      ],
      'exams': [
        MenuTourStep(Icons.quiz_rounded, 'Bank soal CBT',
            'Soal ujian Anda tersimpan di sini, siap dipakai ujian CBT.'),
        MenuTourStep(Icons.timer_rounded, 'Ujian terjadwal',
            'Atur jadwal dan token ujian, siswa mengerjakan dari aplikasi.'),
      ],
      'tasks': [
        MenuTourStep(Icons.assignment_rounded, 'Tugas untuk siswa',
            'Buat tugas beserta tenggatnya, siswa langsung menerima.'),
        MenuTourStep(Icons.grading_rounded, 'Pantau pengumpulan',
            'Lihat siapa sudah mengumpulkan dan siapa belum.'),
      ],
      'agenda': [
        MenuTourStep(Icons.event_note_rounded, 'Agenda sekolah',
            'Ujian, ulangan, rekreasi, kegiatan religi, dan libur dalam satu kalender.'),
        MenuTourStep(Icons.notifications_active_rounded, 'Pengingat otomatis',
            'Anda diingatkan malam sebelumnya dan pagi hari acara.'),
      ],
      'izin_siswa': [
        MenuTourStep(Icons.event_busy_rounded, 'Izin siswa',
            'Pengajuan izin siswa masuk ke sini untuk Anda setujui.'),
        MenuTourStep(Icons.qr_code_2_rounded, 'QR pengganti tanda tangan',
            'Izin OSIS yang disetujui Ketua OSIS diterbitkan dengan QR resmi.'),
      ],
      'laporan_kelas': [
        MenuTourStep(Icons.summarize_rounded, 'Ringkasan kelas',
            'Kehadiran, jurnal, dan perkembangan kelas dalam satu layar.'),
      ],
      'ai_guru': [
        MenuTourStep(Icons.auto_awesome_rounded, 'Asisten AI Guru',
            'Minta bantuan membuat soal, ringkasan materi, atau ide kegiatan.'),
        MenuTourStep(Icons.fact_check_rounded, 'Periksa hasilnya',
            'Hasil AI adalah draf, selalu periksa sebelum dipakai di kelas.'),
      ],
    };
    return catalog[menuId] ??
        [
          MenuTourStep(Icons.explore_rounded, 'Selamat datang di $title',
              'Menu ini baru pertama kali Anda buka. Jelajahi isinya, semua tombol di sini membuka fungsi aslinya.'),
          const MenuTourStep(Icons.help_outline_rounded, 'Butuh panduan?',
              'Panduan lengkap ada di Profil > Panduan Aplikasi, bisa dibuka kapan saja.'),
        ];
  }

  /// Tampilkan tour bila menu ini belum pernah dibuka akun ini.
  /// Mengembalikan true bila tour ditampilkan.
  static Future<bool> showIfFirst(
    BuildContext context, {
    required String menuId,
    required String title,
    required String account,
    bool force = false,
  }) async {
    if (!force && await hasSeen(account, menuId)) return false;
    if (!context.mounted) return false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MenuTourSheet(
        title: title,
        steps: stepsFor(menuId, title),
      ),
    );
    await markSeen(account, menuId);
    return true;
  }
}

/// Pembungkus layar menu: tour mini muncul sekali saat menu
/// pertama dibuka, di atas layar aslinya.
class MenuTourGate extends StatefulWidget {
  final String menuId;
  final String title;
  final String account;
  final Widget child;

  /// Untuk render/tes: paksa tampil walau sudah pernah dilihat.
  final bool forceShow;
  const MenuTourGate({
    super.key,
    required this.menuId,
    required this.title,
    required this.account,
    required this.child,
    this.forceShow = false,
  });

  @override
  State<MenuTourGate> createState() => _MenuTourGateState();
}

class _MenuTourGateState extends State<MenuTourGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      MenuTour.showIfFirst(
        context,
        menuId: widget.menuId,
        title: widget.title,
        account: widget.account,
        force: widget.forceShow,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _MenuTourSheet extends StatelessWidget {
  final String title;
  final List<MenuTourStep> steps;
  const _MenuTourSheet({required this.title, required this.steps});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF4FBF2), Color(0xFFFFF7E0)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.goldLight),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33053D2E),
                blurRadius: 24,
                offset: Offset(0, 10)),
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const SyafiiyahMascot(size: 54),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tour singkat: $title',
                        style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDeep)),
                    const SizedBox(height: 2),
                    const Text(
                        'Baru pertama dibuka, ini cara pakainya. '
                        'Tour ini hanya tampil sekali.',
                        style: TextStyle(
                            fontSize: 10.5, color: AppColors.textMuted)),
                  ]),
            ),
          ]),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.emeraldDeep, AppColors.emeraldLight],
                  ),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.goldLight),
                ),
                child: Icon(steps[i].icon, size: 18, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${steps[i].title}',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 1),
                      Text(steps[i].body,
                          style: const TextStyle(
                              fontSize: 11,
                              height: 1.35,
                              color: AppColors.textSecondary)),
                    ]),
              ),
            ]),
          ],
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  foregroundColor: AppColors.emeraldDeep,
                  side: const BorderSide(color: AppColors.goldMain),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  textStyle: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
                child: const Text('Lewati'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: PremiumPrimaryButton(
                label: 'Siap, Mulai',
                icon: Icons.rocket_launch_rounded,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
