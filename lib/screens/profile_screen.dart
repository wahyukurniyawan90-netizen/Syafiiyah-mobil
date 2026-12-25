import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/biometric_service.dart';
import '../core/fcm_service.dart';
import '../core/reminder_service.dart';
import '../core/role_markers.dart';
import '../core/theme_controller.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/digital_card_modal.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';
import 'academic_module_screen.dart';
import 'app_guide_screen.dart';
import 'bk_records_screen.dart';
import 'api_features_screen.dart';
import 'cbt_webview_screen.dart';
import 'documents_screen.dart';
import 'learning_report_screen.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';
import 'osis_screen.dart';
import 'parent_dashboard_screen.dart';
import 'ppl_screen.dart';
import 'qr_attendance_screen.dart';
import 'homeroom_parent_contacts_screen.dart';
import 'important_contacts_screen.dart';
import 'insights_screen.dart';
import 'school_calendar_screen.dart';
import 'suggestion_box_screen.dart';
import 'quick_menu_screen.dart';
import 'role_api_screen.dart';
import 'schedule_screen.dart';

/// Profil & Akun — kompak, menu berkelompok, semua berfungsi data asli.
/// Guru: data diri (kode/NIP/status/wali), jadwal mengajar, ruang
/// mengajar/jurnal, piket, titip KBM, materi, bank soal, laporan kelas,
/// izin siswa, agenda. Siswa: kartu pelajar, scan QR, dokumen,
/// perizinan, laporan pembelajaran. Semua peran: foto, kata sandi,
/// sidik jari/Face ID, notifikasi + bunyi kustom, portal CBT, AI,
/// tentang/versi, keluar.
class ProfileScreen extends StatefulWidget {
  /// Ulang tour singkat dari Profil > Panduan Aplikasi.
  final VoidCallback? onReplayTour;

  /// Checklist Mulai Cepat (keputusan Sandi 2026-12-21: di Profil,
  /// bukan menutupi Beranda).
  final Widget? checklist;

  /// Deep-link dari Pencarian Cepat: buka accordion terkait dan
  /// gulir langsung ke tile-nya (edit/mode_gelap/ganti_sandi/
  /// ganti_username/foto/biometrik/tes_bunyi/push/
  /// cek_pembaruan/tentang).
  final String? initialSection;
  const ProfileScreen(
      {super.key, this.onReplayTour, this.checklist, this.initialSection});

  @override
  State<ProfileScreen> createState() => ProfileScreenState();
}

class ProfileScreenState extends State<ProfileScreen> {
  String _versionLabel = 'v2.5.0';
  bool _uploadingPhoto = false;
  bool _biometricOn = false;
  BiometricKind _bioKind = BiometricKind.both;
  bool _reminderOn = true;
  bool _soundOn = true;
  int _minutesBefore = 15;
  final _anchors = <String, GlobalKey>{};
  GlobalKey _anchorKey(String s) => _anchors.putIfAbsent(s, GlobalKey.new);
  Widget _anchor(String s, Widget child) =>
      KeyedSubtree(key: _anchorKey(s), child: child);
  static const _sectionAccordion = {
    'tes_bunyi': 'Notifikasi',
    'push': 'Notifikasi',
    'biometrik': 'Akun & Keamanan',
    'foto': 'Akun & Keamanan',
    'ganti_sandi': 'Akun & Keamanan',
    'ganti_username': 'Akun & Keamanan',
    'cek_pembaruan': 'Aplikasi',
    'tentang': 'Aplikasi',
  };

  String get _username =>
      (ApiClient.instance.currentUser?['username'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    ApiClient.instance.getAppVersionString().then((v) {
      if (mounted) setState(() => _versionLabel = 'v$v');
    });
    _loadSettings();
    _refreshMe();
    final sec = widget.initialSection;
    if (sec != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // Tunggu accordion terbuka, baru gulir ke tile tujuan.
        await Future<void>.delayed(const Duration(milliseconds: 320));
        final ctx = _anchors[sec]?.currentContext;
        if (ctx != null && ctx.mounted) {
          await Scrollable.ensureVisible(ctx,
              alignment: 0.15,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic);
        }
      });
    }
    // Status push aktif otomatis tanpa ketuk manual.
    FcmService.start();
  }

  /// Dibuka lagi dari tab: profil lama tampil seketika,
  /// segarkan di latar (anti delay 2026-12-20).
  void refreshInBackground() {
    _refreshMe();
    _loadSettings();
    // Status push segar (mis. baru mengizinkan di Pengaturan HP).
    FcmService.start();
  }

  Future<void> _refreshMe() async {
    try {
      await ApiClient.instance.fetchMe();
      if (mounted) setState(() {});
    } catch (_) {
      // Profil cache tetap tampil; tarik ke bawah untuk coba lagi.
    }
  }

  Future<void> _showDevices() async {
    List<dynamic> devices = [];
    String? err;
    try {
      devices = await ApiClient.instance.getDevices();
    } catch (e) {
      err = '$e';
    }
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        decoration: ctx.premium.cardDecoration(radius: 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const PremiumSheetHeader(
              icon: Icons.devices_rounded,
              title: 'Perangkat Terdaftar',
              subtitle: 'HP yang terhubung ke akun ini untuk push.'),
          const SizedBox(height: 10),
          if (err != null)
            Text('Gagal memuat perangkat: $err',
                style: const TextStyle(fontSize: 12))
          else if (devices.isEmpty)
            const Text(
                'Belum ada perangkat terdaftar di server. Buka aplikasi di HP dan izinkan notifikasi agar terdaftar.',
                style: TextStyle(fontSize: 12, height: 1.45))
          else
            Flexible(
              child: SingleChildScrollView(
                child: Column(children: [
                  for (final raw in devices)
                    Builder(builder: (_) {
                      final d = raw is Map
                          ? Map<String, dynamic>.from(raw)
                          : <String, dynamic>{};
                      final name =
                          (d['device_name'] ?? d['name'] ?? 'Perangkat')
                              .toString();
                      final plat = (d['platform'] ?? '').toString();
                      final last = (d['last_seen_at'] ?? d['updated_at'] ?? '')
                          .toString();
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.phone_android_rounded,
                            color: AppColors.emeraldMain),
                        title: Text(name,
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w800)),
                        subtitle: Text(
                            [
                              if (plat.isNotEmpty) plat,
                              if (last.isNotEmpty) 'terakhir $last'
                            ].join(' \u2022 '),
                            style: const TextStyle(fontSize: 11)),
                      );
                    }),
                ]),
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
              width: double.infinity,
              child: PremiumPrimaryButton(
                  label: 'Tutup',
                  icon: Icons.check_rounded,
                  onPressed: () => Navigator.pop(ctx))),
        ]),
      ),
    );
  }

  Future<void> _loadSettings() async {
    final bio = await BiometricService.isEnabledFor(_username);
    final kind = await BiometricService.availableKind();
    final rem = await ReminderService.isEnabled();
    final sound = await ReminderService.soundEnabled();
    final minutes = await ReminderService.minutesBefore();
    if (!mounted) return;
    setState(() {
      _biometricOn = bio;
      if (kind != BiometricKind.none) _bioKind = kind;
      _reminderOn = rem;
      _soundOn = sound;
      _minutesBefore = minutes;
    });
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _toggleBiometric(bool value) async {
    if (!value) {
      await BiometricService.setEnabledFor(_username, false);
      if (mounted) setState(() => _biometricOn = false);
      _snack('Masuk ${_bioKind.label} dimatikan');
      return;
    }
    if (kIsWeb) {
      _snack('Sidik jari/Face ID hanya bisa di HP Android/iPhone, bukan web');
      return;
    }
    if (!await BiometricService.canUse()) {
      _snack(
          'HP ini belum punya sidik jari/wajah terdaftar. Daftarkan dulu di Pengaturan HP, lalu aktifkan di sini.');
      return;
    }
    final ok = await BiometricService.authenticate(
        '${_bioKind.prompt} untuk mengaktifkan masuk ${_bioKind.label}');
    if (!ok) {
      _snack('${_bioKind.label} belum cocok, belum diaktifkan');
      return;
    }
    await BiometricService.setEnabledFor(_username, true);
    if (mounted) setState(() => _biometricOn = true);
    _snack(
        'Masuk ${_bioKind.label} aktif. Aplikasi dibuka lagi tinggal ${_bioKind.label}.');
  }

  Future<void> _testSound() async {
    final ok = await ReminderService.showTest();
    _snack(ok
        ? 'Notifikasi tes dikirim, dengarkan bunyinya'
        : 'Tes bunyi hanya bisa di HP, bukan web');
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    final picker = ImagePicker();
    XFile? picked;
    try {
      picked = await picker.pickImage(
        source: source,
        maxWidth: 1200,
        imageQuality: 85,
      );
    } catch (_) {
      _snack(source == ImageSource.camera
          ? 'Kamera tidak bisa dibuka. Periksa izin kamera aplikasi.'
          : 'Galeri tidak bisa dibuka. Periksa izin foto aplikasi.');
      return;
    }
    if (picked == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      await ApiClient.instance.uploadProfilePhoto(picked.path);
      if (!mounted) return;
      _snack('Foto profil berhasil diperbarui!');
      setState(() {});
    } catch (e) {
      _snack('$e');
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _showPhotoSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Ubah Foto Profil',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: AppColors.emeraldDeep),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: AppColors.emeraldDeep),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadPhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => ChangePasswordDialog(
        onSubmit: (current, next) => ApiClient.instance.updateCredentials(
          currentPassword: current,
          newPassword: next,
        ),
      ),
    );
    if (ok == true) _snack('Kata sandi berhasil diperbarui');
  }

  Future<void> _showChangeUsernameDialog() async {
    final oldUsername = _username;
    final result = await showDialog<String>(
      context: context,
      builder: (_) => ChangeUsernameDialog(
        currentUsername: oldUsername,
        onSubmit: (username, password) => ApiClient.instance
            .changeUsername(newUsername: username, currentPassword: password),
      ),
    );
    if (result == null || result.isEmpty) return;
    await BiometricService.renameUser(oldUsername, result);
    if (!mounted) return;
    setState(() {});
    _snack('Username berhasil diganti jadi @$result');
  }

  Future<void> _checkUpdate() async {
    final info = await ApiClient.instance.checkAppVersion();
    final currentBuild = await ApiClient.instance.getBuildNumber();
    if (!mounted) return;
    if (info == null) {
      _snack('Gagal mengecek pembaruan ke server');
      return;
    }
    final latestBuild =
        int.tryParse((info['latest_build'] ?? '0').toString()) ?? 0;
    final latestVer = (info['latest_version'] ?? '2.5.0').toString();
    final apkUrl = (info['apk_url'] ?? '').toString();
    if (latestBuild > currentBuild && apkUrl.isNotEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => PremiumDialog(
          icon: Icons.system_update_rounded,
          title: 'Pembaruan Tersedia (v$latestVer)',
          subtitle: 'Unduh versi terbaru dari server sekolah.',
          cancelLabel: 'Nanti',
          primaryLabel: 'Unduh Sekarang',
          primaryIcon: Icons.download_rounded,
          onPrimary: () {
            Navigator.pop(ctx);
            launchUrl(Uri.parse(apkUrl), mode: LaunchMode.externalApplication);
          },
          child: const Text(
              'Versi terbaru Syafiiyah Mobile sudah tersedia di server sekolah.'),
        ),
      );
    } else {
      _snack('Aplikasi sudah versi terbaru ($_versionLabel)');
    }
  }

  void _showAbout() {
    showDialog(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: Icons.school_rounded,
        title: 'Tentang Syafiiyah Mobile',
        subtitle: 'Aplikasi akademik sekolah & pondok pesantren.',
        cancelLabel: 'Tutup',
        primaryLabel: 'WhatsApp Admin',
        primaryIcon: Icons.chat_rounded,
        onPrimary: () => launchUrl(
          Uri.parse('https://wa.me/6281703372221'),
          mode: LaunchMode.externalApplication,
        ),
        child: Text(
          'Aplikasi akademik SMK Salafiyah Syafi\'iyah & Pondok Pesantren '
          'Salafiyah Syafi\'iyah Al-Fadly, Rubaru, Sumenep.\n\n'
          'Versi terpasang: $_versionLabel (Golden Edition)\n'
          'Server: cbt.smksalafiyahsyafiiyah.sch.id\n\n'
          'Butuh bantuan? Hubungi admin sekolah lewat WhatsApp '
          '081703372221 atau email info@smksalafiyahsyafiiyah.sch.id.',
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: Icons.logout_rounded,
        title: 'Keluar Akun?',
        subtitle: 'Sesi di HP ini akan ditutup.',
        cancelLabel: 'Batal',
        primaryLabel: 'Keluar',
        primaryIcon: Icons.logout_rounded,
        danger: true,
        onPrimary: () => Navigator.pop(ctx, true),
        child: const Text(
          'Kamu harus masuk lagi dengan username dan kata sandi. '
          'Data sekolah di server tidak terhapus.',
          style: TextStyle(fontSize: 12.5, height: 1.45),
        ),
      ),
    );
    if (ok == true) await _logout();
  }

  Future<void> _logout() async {
    await ApiClient.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  void _open(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  void _openModule(AcademicModuleType type, String title) =>
      _open(AcademicModuleScreen(type: type, title: title));

  Widget _profileInitials(String name) {
    final words =
        name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty
        ? ''
        : words.length == 1
            ? (words.first.length >= 2
                    ? words.first.substring(0, 2)
                    : words.first)
                .toUpperCase()
            : (words[0][0] + words[1][0]).toUpperCase();
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldMain, AppColors.emeraldMain],
        ),
      ),
      alignment: Alignment.center,
      child: initials.isEmpty
          ? const Icon(Icons.person_rounded, size: 28, color: Colors.white)
          : Text(initials,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiClient.instance.currentUser ?? {};
    final role = ApiClient.instance.currentRole;
    final isTeacher = role == 'guru';
    final name = (user['name'] ?? 'Pengguna').toString();
    final username = (user['username'] ?? '-').toString();
    final teacher = user['teacher'] is Map
        ? Map<String, dynamic>.from(user['teacher'] as Map)
        : const <String, dynamic>{};
    final student = user['student'] is Map
        ? Map<String, dynamic>.from(user['student'] as Map)
        : const <String, dynamic>{};
    // Foto multi-kunci (photo_url/photo/avatar/foto + bersarang).
    var photoUrl = PersonAvatar.photoOf(user);
    if (photoUrl.isEmpty) photoUrl = PersonAvatar.photoOf(teacher);
    if (photoUrl.isEmpty) photoUrl = PersonAvatar.photoOf(student);
    // school_role bisa di user langsung atau bersarang teacher.
    final schoolRole =
        (user['school_role'] ?? teacher['school_role'] ?? '').toString();
    final isPrincipal = RoleMarkers.isPrincipal(user);
    final isHomeroom = RoleMarkers.isHomeroom(user);
    final roleLabel = isPrincipal
        ? 'Kepala Sekolah'
        : isTeacher
            ? (isHomeroom ? 'Guru • Wali Kelas' : 'Guru')
            : role == 'siswa'
                ? 'Siswa'
                : role == 'orang_tua'
                    ? 'Orang Tua / Wali Murid'
                    : role == 'admin'
                        ? 'Admin'
                        : role == 'ppl'
                            ? 'Peserta PPL'
                            : role.replaceAll('_', ' ').toUpperCase();

    // Data diri asli dari /auth/me (yang kosong tidak ditampilkan).
    final dataDiri = <(String, String)>[
      ('Nama', name),
      ('Username', username),
      ('Peran', roleLabel),
      if (schoolRole.isNotEmpty && !isPrincipal)
        (
          'Jabatan Sekolah',
          schoolRole
              .replaceAll('_', ' ')
              .split(' ')
              .map((w) =>
                  w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
              .join(' ')
        ),
      if ((teacher['code'] ?? '').toString().isNotEmpty)
        ('Kode Guru', teacher['code'].toString()),
      if ((teacher['nip'] ?? '').toString().isNotEmpty)
        ('NUPTK', teacher['nip'].toString()),
      if ((teacher['employment_status'] ?? '').toString().isNotEmpty)
        ('Status Kepegawaian', teacher['employment_status'].toString()),
      if ((teacher['active_status'] ?? '').toString().isNotEmpty)
        ('Status Aktif', teacher['active_status'].toString()),
      if ((teacher['homeroom_class_name'] ?? user['homeroom_class_name'] ?? '')
          .toString()
          .isNotEmpty)
        (
          'Wali Kelas',
          (teacher['homeroom_class_name'] ?? user['homeroom_class_name'])
              .toString()
        )
      else if (isHomeroom)
        ('Wali Kelas', 'Ya'),
      if ((student['class_name'] ?? '').toString().isNotEmpty)
        ('Kelas', student['class_name'].toString()),
      if ((student['nis'] ?? '').toString().isNotEmpty)
        ('NIS', student['nis'].toString()),
      if (ApiClient.instance.isPplMentor)
        (
          'Guru Pamong PPL',
          ApiClient.instance.pplMenteeCount > 0
              ? '${ApiClient.instance.pplMenteeCount} peserta bimbingan'
              : 'Ya'
        ),
      if (ApiClient.instance.canAccessOsis)
        ('OSIS', ApiClient.instance.osisAccess.label),
      if ((teacher['email'] ?? user['email'] ?? '').toString().isNotEmpty)
        ('Email', (teacher['email'] ?? user['email']).toString()),
      if ((teacher['phone'] ?? user['phone'] ?? '').toString().isNotEmpty)
        ('No. HP', (teacher['phone'] ?? user['phone']).toString()),
    ];

    return Scaffold(
      appBar: premiumAppBar(title: 'Profil & Akun'),
      body: ResponsiveContent(
        child: RefreshIndicator(
          onRefresh: _refreshMe,
          color: AppColors.emeraldDeep,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AppResponsive.pagePadding(context),
            children: [
              // Kepala profil kompak
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.emeraldDark, AppColors.emeraldMain],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _uploadingPhoto ? null : _showPhotoSourceSheet,
                      child: Stack(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            padding: const EdgeInsets.all(2.5),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  AppColors.goldLight,
                                  AppColors.goldMain
                                ],
                              ),
                            ),
                            child: ClipOval(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (ApiClient.resolveMediaUrl(photoUrl)
                                      .isEmpty)
                                    _profileInitials(name)
                                  else
                                    CachedNetworkImage(
                                      imageUrl:
                                          ApiClient.resolveMediaUrl(photoUrl),
                                      memCacheWidth: 168,
                                      memCacheHeight: 168,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) =>
                                          _profileInitials(name),
                                      errorWidget: (_, __, ___) =>
                                          _profileInitials(name),
                                    ),
                                  if (_uploadingPhoto)
                                    const ColoredBox(
                                      color: Color(0x66053D2E),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: AppColors.goldLight,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.goldLight,
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: AppColors.emeraldDark, width: 1.5),
                              ),
                              child: const Icon(Icons.camera_alt_rounded,
                                  size: 13, color: AppColors.emeraldDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 2),
                          Text('@$username • $roleLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.goldLight, fontSize: 10.6)),
                          const Text('Ketuk foto untuk ganti foto profil',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 9.4)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              _section('Data Diri'),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: _cardDeco(),
                child: Column(
                  children: [
                    for (var i = 0; i < dataDiri.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(dataDiri[i].$1,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: context.premium.muted)),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(dataDiri[i].$2,
                                  style: const TextStyle(
                                      fontSize: 11.6,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                      if (i < dataDiri.length - 1)
                        const Divider(height: 1, color: AppColors.borderLight),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 8),
              _anchor('edit', _group([
                _tile(
                    Icons.edit_note_rounded,
                    'Edit Data Diri',
                    'email & no. HP bisa diubah; data resmi sekolah terkunci',
                    () => _open(EditProfileScreen(
                          name: name,
                          roleLabel: roleLabel,
                          email: (teacher['email'] ?? user['email'] ?? '')
                              .toString(),
                          phone: (teacher['phone'] ?? user['phone'] ?? '')
                              .toString(),
                          locked: dataDiri
                              .where((e) => e.$1 != 'Email' && e.$1 != 'No. HP')
                              .toList(),
                        ))),
              ])),

              const SizedBox(height: 8),
              _group([
                _tile(
                    Icons.insights_rounded,
                    'Pusat Wawasan',
                    'tugas, target, lencana & rekap peranmu',
                    () => _open(const InsightsScreen())),
                _tile(
                    Icons.calendar_month_rounded,
                    'Kalender Sekolah',
                    'agenda, pengumuman & ujian sebulan',
                    () => _open(const SchoolCalendarScreen())),
                _tile(
                    Icons.markunread_mailbox_rounded,
                    'Kotak Saran',
                    'sampaikan saran untuk sekolah',
                    () => _open(const SuggestionBoxScreen())),
                _tile(
                    Icons.contact_phone_rounded,
                    'Kontak Penting',
                    'WA & telepon kontak sekolah',
                    () => _open(const ImportantContactsScreen())),
                _tile(
                    Icons.search_rounded,
                    'Cari Menu Cepat',
                    'ketik nama menu, langsung terbuka',
                    () => _open(const QuickMenuScreen())),
                _anchor('mode_gelap', _switchTile(
                    Icons.dark_mode_rounded,
                    'Mode Gelap Premium',
                    'hijau-emas gelap, nyaman di mata',
                    ThemeController.instance.dark, (v) async {
                  await ThemeController.instance.setDark(v);
                  if (mounted) setState(() {});
                })),
              ]),

              if (isTeacher) ...[
                _accordion(
                    'Menu Guru',
                    _group([
                      _tile(
                          Icons.schedule_rounded,
                          'Jadwal Mengajar',
                          'jadwal pribadi 1 minggu',
                          () => _open(const ScheduleScreen())),
                      _tile(
                          Icons.cast_for_education_rounded,
                          'Ruang Mengajar & Jurnal',
                          'sesi hari ini, isi jurnal',
                          () => _openModule(AcademicModuleType.teacherSessions,
                              'Ruang Mengajar')),
                      _tile(
                          Icons.shield_rounded,
                          'Piket Guru',
                          'jadwal & tim piket',
                          () => _openModule(
                              AcademicModuleType.teacherDuty, 'Piket Guru')),
                      _tile(
                          Icons.forward_to_inbox_rounded,
                          'Titip KBM',
                          'delegasi mengajar',
                          () => _openModule(
                              AcademicModuleType.kbmDelegations, 'Titip KBM')),
                      _tile(
                          Icons.menu_book_rounded,
                          'Materi Ajar',
                          'materi untuk siswa',
                          () => _openModule(
                              AcademicModuleType.materials, 'Materi Ajar')),
                      _tile(
                          Icons.quiz_rounded,
                          'Bank Soal CBT',
                          'bank soal ujian',
                          () => _openModule(
                              AcademicModuleType.exams, 'Bank Soal CBT')),
                      _tile(
                          Icons.assignment_rounded,
                          'Tugas & PR',
                          'tugas siswa',
                          () => _openModule(
                              AcademicModuleType.tasks, 'Tugas & PR')),
                      _tile(
                          Icons.bar_chart_rounded,
                          'Laporan Kelas',
                          'nilai & kehadiran per kelas',
                          () => _open(const TeacherClassReportScreen())),
                      _tile(
                          Icons.fact_check_rounded,
                          'Izin Siswa',
                          'setujui/tolak izin siswa',
                          () => _open(const TeacherPermissionsScreen())),
                      _tile(
                          Icons.event_rounded,
                          'Agenda Sekolah',
                          'agenda & kegiatan',
                          () => _openModule(
                              AcademicModuleType.agenda, 'Agenda Sekolah')),
                    ])),
              ] else if (role == 'siswa') ...[
                _accordion(
                    'Menu Siswa',
                    _group([
                      _tile(
                          Icons.badge_rounded,
                          'Kartu Pelajar',
                          'tampilkan & unduh PNG HD',
                          () => DigitalCardModal.show(context)),
                      _tile(
                          Icons.qr_code_scanner_rounded,
                          'Scan QR Presensi',
                          'catat kehadiran dengan kamera',
                          () => _open(const QrAttendanceScreen())),
                      _tile(
                          Icons.schedule_rounded,
                          'Jadwal Pelajaran',
                          'jadwal KBM seminggu',
                          () => _open(const ScheduleScreen())),
                      _tile(Icons.folder_open_rounded, 'Dokumen',
                          'berkas siswa', () => _open(const DocumentsScreen())),
                      _tile(
                          Icons.fact_check_rounded,
                          'Perizinan',
                          'izin & sakit',
                          () => _open(const StudentPermissionsScreen())),
                      _tile(
                          Icons.bar_chart_rounded,
                          'Laporan Pembelajaran',
                          'grafik kehadiran & nilai',
                          () => _open(const LearningReportScreen())),
                      _tile(
                          Icons.event_rounded,
                          'Agenda Sekolah',
                          'agenda & kegiatan',
                          () => _openModule(
                              AcademicModuleType.agenda, 'Agenda Sekolah')),
                    ])),
              ],

              if (role == 'orang_tua')
                _accordion(
                    'Menu Orang Tua',
                    _group([
                      _tile(
                          Icons.family_restroom_rounded,
                          'Anak Saya',
                          'kehadiran, jadwal, nilai, tugas & izin anak',
                          () => _open(const ParentDashboardScreen())),
                      _tile(
                          Icons.campaign_rounded,
                          'Pengumuman Sekolah',
                          'info terbaru dari sekolah',
                          () => _open(const NotificationsScreen())),
                    ])),
              if (isPrincipal)
                _accordion(
                    'Menu Kepala Sekolah',
                    _group([
                      _tile(
                          Icons.monitor_heart_rounded,
                          'Pantau Sekolah',
                          'jurnal semua guru & kehadiran semua kelas',
                          () => _open(const PrincipalMonitorScreen())),
                      _tile(
                          Icons.campaign_rounded,
                          'Buat Pengumuman',
                          'umumkan ke guru/siswa',
                          () => _open(
                              const CreateAnnouncementScreen(admin: false))),
                    ])),
              if (isHomeroom)
                _accordion(
                    'Menu Wali Kelas',
                    _group([
                      _tile(
                          Icons.groups_rounded,
                          'Kelas Saya',
                          'siswa, orang tua, catatan & kehadiran kelas wali',
                          () => _open(const HomeroomScreen())),
                      _tile(
                          Icons.family_restroom_rounded,
                          'Lengkapi Data Orang Tua',
                          'isi WhatsApp + biodata orang tua kelas Anda',
                          () => _open(const HomeroomParentContactsScreen())),
                    ])),
              if (role == 'admin')
                _accordion(
                    'Menu Admin',
                    _group([
                      _tile(
                          Icons.family_restroom_rounded,
                          'Data Orang Tua',
                          'isi/edit WhatsApp + biodata orang tua semua kelas',
                          () => _open(const HomeroomParentContactsScreen(
                              adminMode: true))),
                      _tile(
                          Icons.people_rounded,
                          'Pengguna',
                          'daftar & cari pengguna',
                          () => _open(const AdminUsersScreen())),
                      _tile(
                          Icons.campaign_rounded,
                          'Buat Pengumuman',
                          'umumkan ke guru/siswa',
                          () => _open(
                              const CreateAnnouncementScreen(admin: true))),
                      _tile(
                          Icons.event_rounded,
                          'Buat Agenda',
                          'agenda sekolah',
                          () => _open(const AdminAgendaScreen())),
                      _tile(
                          Icons.folder_rounded,
                          'Dokumen Siswa',
                          'unggah & lihat dokumen',
                          () => _open(const AdminDocumentsScreen())),
                      _tile(
                          Icons.system_update_rounded,
                          'Versi Aplikasi',
                          'atur versi minimum/terbaru',
                          () => _open(const AdminAppVersionScreen())),
                      _tile(
                          Icons.bug_report_rounded,
                          'Log Error',
                          'error aplikasi dari HP pengguna',
                          () => _open(const AdminCrashReportsScreen())),
                    ])),

              if (ApiClient.instance.canAccessBk)
                _accordion(
                    'Menu BK',
                    _group([
                      _tile(
                          Icons.favorite_rounded,
                          'Rekam Siswa Bermasalah',
                          '${ApiClient.instance.bkRoleLabel} • catatan BK rahasia, form A–H',
                          () => _open(const BkRecordsScreen())),
                    ])),
              if (ApiClient.instance.isPplMentor)
                _accordion(
                    'Menu Guru Pamong',
                    _group([
                      _tile(
                          Icons.support_agent_rounded,
                          'Guru Pamong PPL',
                          ApiClient.instance.pplMenteeCount > 0
                              ? '${ApiClient.instance.pplMenteeCount} peserta bimbingan • jurnal, RPP, bimbingan & penilaian'
                              : 'peserta bimbingan • jurnal, RPP, bimbingan & penilaian',
                          () => _open(const PplScreen())),
                    ])),
              if (ApiClient.instance.canAccessOsis)
                _accordion(
                    'Menu OSIS',
                    _group([
                      _tile(
                          Icons.flag_rounded,
                          'OSIS',
                          '${ApiClient.instance.osisAccess.label} • '
                              '${ApiClient.instance.osisAccess.rightsSummary}',
                          () => _open(const OsisScreen())),
                    ])),
              if (role == 'ppl' ||
                  role == 'admin' ||
                  isPrincipal ||
                  ApiClient.instance.isPplMentor)
                _accordion(
                    'Informasi Sekolah',
                    _group([
                      _tile(
                          Icons.school_rounded,
                          'Peserta PPL',
                          'jadwal, jurnal, RPP, bimbingan & penilaian PPL',
                          () => _open(const PplScreen())),
                    ])),

              _accordion(
                  'Notifikasi',
                  Column(children: [
                    _group([
                      _switchTile(
                        Icons.alarm_rounded,
                        'Pengingat di HP',
                        isTeacher
                            ? '15 mnt sebelum, tepat mulai, istirahat, masuk lagi & selesai'
                            : '$_minutesBefore mnt sebelum, tepat mulai & selesai pelajaran',
                        _reminderOn,
                        (v) async {
                          await ReminderService.setEnabled(v);
                          if (mounted) setState(() => _reminderOn = v);
                          _snack(v
                              ? 'Pengingat aktif, dipasang ulang saat Beranda dibuka'
                              : 'Pengingat dimatikan');
                        },
                      ),
                      _switchTile(
                        Icons.music_note_rounded,
                        'Bunyi Kustom Notifikasi',
                        'bunyi beda tiap jenis & tahap mengajar',
                        _soundOn,
                        (v) async {
                          await ReminderService.setSoundEnabled(v);
                          if (mounted) setState(() => _soundOn = v);
                          _snack(v
                              ? 'Bunyi kustom aktif untuk pengingat berikutnya'
                              : 'Bunyi kustom mati, pakai bunyi bawaan HP');
                        },
                      ),
                      _anchor('tes_bunyi', _tile(Icons.volume_up_rounded,
                          'Tes Bunyi Notifikasi',
                          'dengarkan bunyi pengingat sekarang', _testSound)),
                      _tile(
                          Icons.notifications_rounded,
                          'Pengumuman & Notifikasi',
                          'info terbaru dari sekolah',
                          () => _open(const NotificationsScreen())),
                      _tile(Icons.devices_rounded, 'Perangkat Terdaftar',
                          'HP terhubung untuk notifikasi dorong', _showDevices),
                      _anchor('push', ValueListenableBuilder<String>(
                        valueListenable: FcmService.statusListenable,
                        builder: (context, status, _) => _tile(
                            Icons.cloud_done_rounded,
                            'Notifikasi Dorong (Push)',
                            status, () async {
                          if (FcmService.permissionDenied) {
                            // Ditolak permanen: buka Pengaturan
                            // Notifikasi aplikasi, bukan toast saja.
                            final ok =
                                await FcmService.openNotificationSettings();
                            _snack(ok
                                ? 'Aktifkan Notifikasi Syafiiyah Mobile, lalu kembali ke aplikasi'
                                : 'Buka Pengaturan HP > Aplikasi > Syafiiyah Mobile > Notifikasi');
                          } else if (FcmService.permissionNotDetermined) {
                            await FcmService.requestPermission();
                            _snack('Push: ${FcmService.status}');
                          } else {
                            await FcmService.start();
                            _snack('Push: ${FcmService.status}');
                          }
                        }),
                      )),
                    ]),
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      // Wrap, bukan Row kaku: di HP Sandi baris ini
                      // overflow kanan 53px (foto 2026-12-18).
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Ingatkan sebelum:',
                              style: TextStyle(fontSize: 11.4)),
                          for (final m in [5, 10, 15, 30])
                            ChoiceChip(
                              label: Text('$m mnt',
                                  style: const TextStyle(fontSize: 11)),
                              labelPadding:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              selected: _minutesBefore == m,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) async {
                                await ReminderService.setMinutesBefore(m);
                                if (mounted) setState(() => _minutesBefore = m);
                              },
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Catatan: pengingat di atas dibuat HP sendiri dari jadwal '
                        'asli (tetap bunyi walau internet mati). Notifikasi dorong '
                        'dari server sekolah masuk lewat Firebase (push) dan '
                        'terdaftar otomatis saat login/aplikasi dibuka.',
                        style: TextStyle(
                            fontSize: 10.4, color: context.premium.muted),
                      ),
                    ),
                  ])),

              _accordion(
                  'Akun & Keamanan',
                  _group([
                    _anchor('biometrik', _switchTile(
                      _bioKind == BiometricKind.face
                          ? Icons.face_retouching_natural_rounded
                          : Icons.fingerprint_rounded,
                      'Login ${_bioKind.label}',
                      'masuk tanpa kata sandi pakai ${_bioKind.label} HP ini',
                      _biometricOn,
                      _toggleBiometric,
                    )),
                    _anchor('foto', _tile(Icons.camera_alt_outlined,
                        'Ubah Foto Profil', 'dari kamera atau galeri',
                        _showPhotoSourceSheet)),
                    _anchor('ganti_sandi', _tile(Icons.lock_reset_rounded,
                        'Ganti Kata Sandi', 'perbarui keamanan akun',
                        _showChangePasswordDialog)),
                    _anchor('ganti_username', _tile(
                        Icons.alternate_email_rounded,
                        'Ganti Username',
                        'username masuk: @$_username',
                        _showChangeUsernameDialog)),
                    _tile(
                        Icons.language_rounded,
                        'Portal Web SyafiiyahCBT',
                        'ujian CBT di dalam aplikasi',
                        () => _open(const CbtWebViewScreen())),
                    _tile(
                        Icons.auto_awesome,
                        'AI Asisten Sekolah',
                        'tanya AI sekolah',
                        () => AiAssistantSheet.show(context)),
                  ])),

              _accordion(
                  'Aplikasi',
                  _group([
                    _anchor('cek_pembaruan', _tile(
                        Icons.system_update_rounded, 'Cek Pembaruan',
                        'versi terpasang $_versionLabel', _checkUpdate)),
                    _anchor('tentang', _tile(Icons.info_outline_rounded,
                        'Tentang & Bantuan', 'info aplikasi, WhatsApp admin',
                        _showAbout)),
                    _tile(
                        Icons.explore_rounded,
                        'Panduan Aplikasi',
                        'cara kerja menu penting sesuai peranmu + ulang tour',
                        () => _open(
                            AppGuideScreen(onReplayTour: widget.onReplayTour))),
                  ])),

              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _confirmLogout,
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: const Text('Keluar Akun',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
              SizedBox(height: 6),
              Center(
                child: Text('Syafiiyah Mobile $_versionLabel • Golden Edition',
                    style: TextStyle(
                        fontSize: 10, color: context.premium.muted)),
              ),
              // Ruang aman menu bawah: baris terakhir + sakelar
              // Mode Gelap tidak tertutup (tes Vivo).
              SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDeco() =>
      context.premium.cardDecoration(radius: 16);

  /// Bagian bisa dibuka/ditutup (accordion), awalnya tertutup
  /// supaya Profil tidak kepanjangan ke bawah. Data Diri tetap
  /// terbuka otomatis (tidak memakai accordion).
  Widget _accordion(String title, Widget child) => _AccordionSection(
      title: title,
      initiallyOpen:
          _sectionAccordion[widget.initialSection] == title,
      child: child);

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Row(children: [
          Container(
              width: 4, height: 16,
              decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    AppColors.goldMain, AppColors.emeraldMain]),
                  borderRadius: BorderRadius.circular(99))),
          SizedBox(width: 7),
          Expanded(child: Text(title,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12.6,
                  fontWeight: FontWeight.w900,
                  color: context.premium.dark
                      ? AppColors.goldLight
                      : AppColors.emeraldDeep))),
        ]),
      );

  Widget _group(List<Widget> tiles) => Container(
        decoration: _cardDeco(),
        child: Column(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              tiles[i],
              if (i < tiles.length - 1)
                const Divider(
                    height: 1, indent: 52, color: AppColors.borderLight),
            ],
          ],
        ),
      );

  Widget _tile(
      IconData icon, String title, String subtitle, VoidCallback onTap) {
    return PressableScale(
      pressedScale: 0.985,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      context.premium.iconBox,
                      context.premium.softGold]),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.goldLight.withValues(alpha: 0.7)),
                  ),
                  child: Icon(icon, size: 19, color: context.premium.iconFg),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 12.6)),
                      Text(subtitle,
                          style: TextStyle(
                              fontSize: 10.4, color: context.premium.muted)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    size: 19, color: context.premium.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _switchTile(IconData icon, String title, String subtitle, bool value,
      ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.goldLight, AppColors.goldMain]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: AppColors.emeraldDark),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 12.6)),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 10.4, color: context.premium.muted)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.emeraldMain,
          ),
        ],
      ),
    );
  }
}

/// Form Edit Data Diri — hanya email & no. HP yang boleh diubah
/// pengguna sendiri. Data resmi sekolah (nama, username, peran,
/// kode guru, NIP, status, wali kelas, kelas, NIS) tampil terkunci;
/// mengubahnya lewat admin sekolah. Simpan memanggil POST /profile
/// (terverifikasi hidup 2026-12-18).
class EditProfileScreen extends StatefulWidget {
  final String name;
  final String roleLabel;
  final String email;
  final String phone;
  final List<(String, String)> locked;

  const EditProfileScreen({
    super.key,
    required this.name,
    required this.roleLabel,
    required this.email,
    required this.phone,
    required this.locked,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _emailCtrl = TextEditingController(text: widget.email);
  late final _phoneCtrl = TextEditingController(text: widget.phone);
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ApiClient.instance.updateProfile(
        email: _emailCtrl.text,
        phone: _phoneCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Data diri berhasil diperbarui')));
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.message),
        duration: const Duration(seconds: 5),
      ));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: premiumAppBar(title: 'Edit Data Diri'),
      body: ResponsiveContent(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: AppResponsive.pagePadding(context),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    AppColors.emeraldDark,
                    AppColors.emeraldMain,
                  ]),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.edit_note_rounded,
                        color: AppColors.goldLight, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900)),
                          Text('${widget.roleLabel} • ubah email & no. HP saja',
                              style: const TextStyle(
                                  color: AppColors.goldLight, fontSize: 10.6)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text('Bisa Diubah Sendiri',
                  style: TextStyle(
                      fontSize: 12.6,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emeraldDeep)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: premiumFieldDecoration(
                  label: 'Email',
                  hint: 'nama@email.com',
                  icon: Icons.mail_outline_rounded,
                ),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.isEmpty) return null;
                  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);
                  return ok ? null : 'Format email belum benar';
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: premiumFieldDecoration(
                  label: 'No. HP / WhatsApp',
                  hint: '08xxxxxxxxxx',
                  icon: Icons.phone_outlined,
                ),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
                  if (digits.isEmpty) return null;
                  return digits.length >= 9 && digits.length <= 15
                      ? null
                      : 'No. HP harus 9-15 angka';
                },
              ),
              const SizedBox(height: 14),
              PremiumPrimaryButton(
                label: _saving ? 'Menyimpan...' : 'Simpan Perubahan',
                icon: Icons.save_rounded,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 16),
              const Text('Data Resmi Sekolah (Terkunci)',
                  style: TextStyle(
                      fontSize: 12.6,
                      fontWeight: FontWeight.w900,
                      color: AppColors.emeraldDeep)),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < widget.locked.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.lock_outline_rounded,
                                size: 14, color: context.premium.muted),
                            const SizedBox(width: 7),
                            Expanded(
                              flex: 2,
                              child: Text(widget.locked[i].$1,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: context.premium.muted)),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(widget.locked[i].$2,
                                  style: const TextStyle(
                                      fontSize: 11.6,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                      if (i < widget.locked.length - 1)
                        const Divider(height: 1, color: AppColors.borderLight),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Nama, NUPTK, kode guru, kelas, dan NIS adalah data '
                  'resmi sekolah. Bila ada yang salah, minta admin '
                  'sekolah memperbaikinya.',
                  style:
                      TextStyle(fontSize: 10.4, color: context.premium.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccordionSection extends StatefulWidget {
  final String title;
  final Widget child;
  final bool initiallyOpen;
  const _AccordionSection(
      {required this.title, required this.child, this.initiallyOpen = false});

  @override
  State<_AccordionSection> createState() => _AccordionSectionState();
}

class _AccordionSectionState extends State<_AccordionSection> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        style: const TextStyle(
                            fontSize: 12.6,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDeep)),
                  ),
                  Text(_open ? 'Tutup' : 'Buka',
                      style: TextStyle(
                          fontSize: 10.6,
                          fontWeight: FontWeight.w700,
                          color: context.premium.muted)),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.expand_more_rounded,
                        size: 20, color: AppColors.emeraldDeep),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: widget.child,
          crossFadeState:
              _open ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 220),
        ),
      ],
    );
  }
}

/// Dialog Ganti Username (semua peran): username baru unik +
/// konfirmasi kata sandi saat ini. Dipisah agar bisa dites.
class ChangeUsernameDialog extends StatefulWidget {
  final String currentUsername;
  final Future<String> Function(String username, String password) onSubmit;

  const ChangeUsernameDialog({
    super.key,
    required this.currentUsername,
    required this.onSubmit,
  });

  @override
  State<ChangeUsernameDialog> createState() => _ChangeUsernameDialogState();
}

class _ChangeUsernameDialogState extends State<ChangeUsernameDialog> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _showPassword = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String? _validateUsername(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Isi username baru';
    if (s == widget.currentUsername) return 'Sama dengan username sekarang';
    if (!RegExp(r'^[a-zA-Z0-9._-]{3,30}$').hasMatch(s)) {
      return '3-30 huruf/angka, boleh titik, garis bawah, strip. Tanpa spasi.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result =
          await widget.onSubmit(_usernameCtrl.text.trim(), _passwordCtrl.text);
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumDialog(
      icon: Icons.alternate_email_rounded,
      title: 'Ganti Username',
      subtitle:
          'Username sekarang: @${widget.currentUsername}. Sesudah diganti, masuk aplikasi pakai username baru.',
      primaryLabel: 'Simpan Username',
      primaryIcon: Icons.check_rounded,
      loading: _saving,
      onPrimary: _save,
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(
            controller: _usernameCtrl,
            autocorrect: false,
            decoration: premiumFieldDecoration(
              label: 'Username Baru',
              icon: Icons.alternate_email_rounded,
              hint: 'Contoh: wahyu.guru',
            ),
            validator: _validateUsername,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _passwordCtrl,
            obscureText: !_showPassword,
            decoration: premiumFieldDecoration(
              label: 'Kata Sandi Saat Ini',
              icon: Icons.lock_rounded,
              hint: 'Untuk memastikan ini akunmu',
              suffixIcon: IconButton(
                tooltip: _showPassword ? 'Sembunyikan' : 'Lihat',
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    size: 19),
              ),
            ),
            validator: (v) =>
                (v ?? '').isEmpty ? 'Isi kata sandi saat ini' : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(_error!,
                  style: const TextStyle(
                      fontSize: 11.5, color: Color(0xFFB91C1C))),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Dialog Ganti Kata Sandi premium: lama + baru + ulangi,
/// lihat/sembunyi, validasi sama & minimal 6 karakter.
class ChangePasswordDialog extends StatefulWidget {
  final Future<void> Function(String current, String next) onSubmit;

  const ChangePasswordDialog({super.key, required this.onSubmit});

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _repeatCtrl = TextEditingController();
  bool _show = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _repeatCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSubmit(_currentCtrl.text, _newCtrl.text);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: !_show,
      decoration: premiumFieldDecoration(
        label: label,
        icon: icon,
        hint: hint,
        suffixIcon: IconButton(
          tooltip: _show ? 'Sembunyikan' : 'Lihat',
          onPressed: () => setState(() => _show = !_show),
          icon: Icon(
              _show ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              size: 19),
        ),
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PremiumDialog(
      icon: Icons.lock_reset_rounded,
      title: 'Ganti Kata Sandi',
      subtitle:
          'Pakai kata sandi baru yang mudah kamu ingat, jangan dibagikan ke siapa pun.',
      primaryLabel: 'Simpan Kata Sandi',
      primaryIcon: Icons.lock_rounded,
      loading: _saving,
      onPrimary: _save,
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          _passwordField(
            controller: _currentCtrl,
            label: 'Kata Sandi Lama',
            hint: 'Kata sandi yang dipakai sekarang',
            icon: Icons.lock_open_rounded,
            validator: (v) => (v ?? '').isEmpty ? 'Isi kata sandi lama' : null,
          ),
          const SizedBox(height: 10),
          _passwordField(
            controller: _newCtrl,
            label: 'Kata Sandi Baru',
            hint: 'Minimal 6 karakter',
            icon: Icons.lock_rounded,
            validator: (v) {
              if ((v ?? '').isEmpty) return 'Isi kata sandi baru';
              if (v!.length < 6) return 'Minimal 6 karakter';
              if (v == _currentCtrl.text) {
                return 'Sama dengan kata sandi lama';
              }
              return null;
            },
          ),
          const SizedBox(height: 10),
          _passwordField(
            controller: _repeatCtrl,
            label: 'Ulangi Kata Sandi Baru',
            hint: 'Ketik sekali lagi yang sama',
            icon: Icons.lock_rounded,
            validator: (v) =>
                v != _newCtrl.text ? 'Tidak sama dengan kata sandi baru' : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(_error!,
                  style: const TextStyle(
                      fontSize: 11.5, color: Color(0xFFB91C1C))),
            ),
          ],
        ]),
      ),
    );
  }
}
