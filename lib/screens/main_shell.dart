import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/app_tour.dart';
import '../core/biometric_service.dart';
import '../core/fcm_service.dart';
import '../core/role_markers.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/premium_form.dart';
import '../widgets/app_tour_overlay.dart';
import '../widgets/notification_permission_dialog.dart';
import '../widgets/premium_motion.dart';
import 'dart:ui' as ui;
import 'academic_module_screen.dart';
import 'home_dashboard_screen.dart';
import 'notifications_screen.dart';
import 'parent_dashboard_screen.dart';
import 'profile_screen.dart';
import 'qr_attendance_screen.dart';
import 'role_api_screen.dart';
import 'schedule_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final _visited = <int>{0};
  int _index = 0;

  /// Tab Notifikasi/Profil TIDAK dibangun ulang saat dibuka lagi
  /// (penyebab delay, Sandi 2026-12-20): data lama tampil seketika,
  /// segarkan di latar lewat kunci state ini.
  final _notifKey = GlobalKey<NotificationsScreenState>();
  final _profileKey = GlobalKey<ProfileScreenState>();
  final _checklistKey = GlobalKey<QuickStartChecklistState>();

  /// Tour singkat sekali per akun (ide Sandi 2026-12-20).
  List<TourStep>? _tourSteps;
  bool _tourIsMini = false;

  TourProfile get _tourProfile {
    final api = ApiClient.instance;
    return TourProfile(
      role: api.currentRole,
      isHomeroom: RoleMarkers.isHomeroom(api.currentUser),
      isPrincipal: RoleMarkers.isPrincipal(api.currentUser),
      isPplMentor: api.isPplMentor,
      canBk: api.canAccessBk,
      canOsis: api.canAccessOsis,
      osisLabel: api.osisAccess.label,
      osisRightsSummary: api.osisAccess.rightsSummary,
      osisCreateModules: api.osisAccess.createModules,
    );
  }

  String get _tourAccount => AppTour.accountKey(ApiClient.instance.currentUser);

  void _tourTarget(TourTarget t) {
    switch (t) {
      case TourTarget.beranda:
      case TourTarget.menu:
        _selectTab(0);
        break;
      case TourTarget.jadwal:
        _selectTab(1);
        break;
      case TourTarget.notifikasi:
        _selectTab(2);
        break;
      case TourTarget.profil:
        _selectTab(3);
        break;
      case TourTarget.tengah:
        _selectTab(0);
        break;
    }
  }

  void _checklistTarget(TourTarget t) {
    if (t == TourTarget.tengah) {
      // Butir tengah membuka menu tengah aslinya.
      if (_isStudent) {
        Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const QrAttendanceScreen()));
      } else if (_isTeacher) {
        Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const AcademicModuleScreen(
                  type: AcademicModuleType.teacherSessions,
                  title: 'Ruang Mengajar',
                )));
      } else if (_isParent) {
        _selectTab(1);
      } else {
        AiAssistantSheet.show(context);
      }
      return;
    }
    _tourTarget(t);
  }

  Future<void> _maybeStartTour() async {
    final kind =
        await AppTour.pendingKind(_tourAccount, profile: _tourProfile);
    if (!mounted) return;
    if (kind == 'full') {
      setState(() {
        _tourSteps = AppTour.stepsFor(_tourProfile);
        _tourIsMini = false;
      });
    } else if (kind == 'mini') {
      setState(() {
        _tourSteps = AppTour.whatsNewStepsFor(_tourProfile);
        _tourIsMini = true;
      });
    } else {
      // Tidak ada tour: dialog izin notifikasi seperti biasa.
      await _maybeExplainNotificationPermission();
    }
  }

  Future<void> _finishTour() async {
    if (_tourIsMini) {
      await AppTour.markWhatsNewSeen(_tourAccount);
    } else {
      await AppTour.markSeen(_tourAccount);
    }
    if (!mounted) return;
    setState(() => _tourSteps = null);
    _selectTab(0);
    _checklistKey.currentState?.reload();
  }

  void _replayTour() {
    _selectTab(0);
    setState(() {
      _tourSteps = AppTour.stepsFor(_tourProfile);
      _tourIsMini = false;
    });
  }

  void _snack(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _setupNotifications() async {
    if (FcmService.permissionDenied) {
      final ok = await FcmService.openNotificationSettings();
      _snack(ok
          ? 'Aktifkan Notifikasi Syafiiyah Mobile, lalu kembali'
          : 'Buka Pengaturan HP > Aplikasi > Syafiiyah Mobile > Notifikasi');
      return;
    }
    await FcmService.requestPermission();
    _snack('Push: ${FcmService.status}');
  }

  Future<void> _setupBiometric() async {
    final username =
        (ApiClient.instance.currentUser?['username'] ?? '').toString();
    final kind = await BiometricService.availableKind();
    if (kind == BiometricKind.none) {
      _snack(
          'HP ini belum punya sidik jari/wajah terdaftar. Daftarkan di Pengaturan HP, lalu aktifkan di Profil.');
      return;
    }
    if (await BiometricService.isEnabledFor(username)) {
      _snack('Masuk ${kind.label} sudah aktif');
      return;
    }
    final ok = await BiometricService.authenticate(
        '${kind.prompt} untuk mengaktifkan masuk ${kind.label}');
    if (!ok) {
      _snack('${kind.label} belum cocok, belum diaktifkan');
      return;
    }
    await BiometricService.setEnabledFor(username, true);
    _snack('Masuk ${kind.label} aktif');
  }

  Future<void> _setupPassword() async {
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

  void _selectTab(int i) {
    final revisit = _visited.contains(i) && i != _index;
    setState(() => _index = i);
    if (revisit && i == 2) _notifKey.currentState?.refreshInBackground();
    if (revisit && i == 3) _profileKey.currentState?.refreshInBackground();
  }

  bool get _isTeacher => ApiClient.instance.currentRole == 'guru';
  bool get _isStudent => ApiClient.instance.currentRole == 'siswa';
  bool get _isAdmin => ApiClient.instance.currentRole == 'admin';
  bool get _isParent => ApiClient.instance.isParent;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Push terdaftar otomatis tiap aplikasi dibuka sesudah login.
    FcmService.start();
    // Antrean offline (jurnal/presensi/catatan) terkirim
    // otomatis saat aplikasi dibuka sesudah login.
    ApiClient.instance.offlineQueue().flush();
    _checkUpdateSilently();
    // Izin notifikasi: jelaskan dulu sekali (premium), baru minta
    // izin sistem saat layar sudah tampil.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeStartTour();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _centerPressed.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Kembali ke depan: segarkan token + kirim antrean offline.
      FcmService.start();
      ApiClient.instance.offlineQueue().flush();
    }
  }

  Future<void> _maybeExplainNotificationPermission() async {
    if (!await FcmService.shouldShowExplanation() || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => NotificationPermissionDialog(
        onAllow: () async {
          Navigator.pop(ctx);
          await FcmService.requestPermission();
        },
        onLater: () async {
          Navigator.pop(ctx);
          await FcmService.markExplained();
        },
      ),
    );
  }

  Future<void> _checkUpdateSilently() async {
    final info = await ApiClient.instance.checkAppVersion();
    if (info == null) return;
    final currentBuild = await ApiClient.instance.getBuildNumber();
    if (!mounted) return;
    final latestBuild =
        int.tryParse((info['latest_build'] ?? '0').toString()) ?? 0;
    final apkUrl = (info['apk_url'] ?? '').toString();
    final latestVer = (info['latest_version'] ?? '').toString();
    if (latestBuild > currentBuild && apkUrl.isNotEmpty) {
      final requiredUpdate = info['force_update'] == true;
      await showDialog<void>(
        barrierDismissible: !requiredUpdate,
        context: context,
        builder: (ctx) => PopScope(
          canPop: !requiredUpdate,
          child: PremiumDialog(
            icon: Icons.system_update_rounded,
            title: 'Update Syafiiyah Mobile v$latestVer',
            subtitle: 'Versi terbaru dari server sekolah.',
            cancelLabel: 'Nanti',
            showCancel: !requiredUpdate,
            primaryLabel: 'Unduh Update',
            primaryIcon: Icons.download_rounded,
            onPrimary: () async {
              try {
                if (!await launchUrl(Uri.parse(apkUrl),
                    mode: LaunchMode.externalApplication)) {
                  throw Exception();
                }
                if (!requiredUpdate && ctx.mounted) Navigator.pop(ctx);
              } catch (_) {
                if (ctx.mounted) {
                  await showDialog<void>(
                    context: ctx,
                    builder: (c) => PremiumDialog(
                      icon: Icons.cloud_off_rounded,
                      title: 'Unduhan Gagal Dibuka',
                      subtitle: 'Periksa koneksi dan coba lagi.',
                      primaryLabel: 'OK',
                      showCancel: false,
                      onPrimary: () => Navigator.pop(c),
                      child: const Text(
                          'Tautan unduhan tidak bisa dibuka dari HP ini.'),
                    ),
                  );
                }
              }
            },
            child: const Text(
                'Versi terbaru aplikasi sekolah tersedia. Unduh sekarang untuk mendapatkan fitur terbaru.'),
          ),
        ),
      );
    }
  }

  /// Halaman tab dibangun SEKALI (audit kecepatan 2026-12-20):
  /// widget identik membuat Flutter melewati rebuild dashboard
  /// saat pindah tab / menekan tombol tengah. Peran tetap selama
  /// sesi shell ini (ganti akun = shell baru sesudah login).
  late final List<Widget> _pages = _buildPages();

  List<Widget> _buildPages() {
    return [
      HomeDashboardScreen(
        onOpenScheduleTab: () => _selectTab(1),
        onOpenNotificationsTab: () => _selectTab(2),
      ),
      // Admin fokus pengelolaan (Sandi 2026-12-18): tab kedua bukan
      // Jadwal, melainkan Pengguna. Peran lain tetap Jadwal.
      _isAdmin
          ? const AdminUsersScreen()
          : _isParent
              ? const ParentDashboardScreen()
              : const ScheduleScreen(),
      NotificationsScreen(key: _notifKey),
      ProfileScreen(key: _profileKey, onReplayTour: _replayTour),
    ];
  }

  @override
  Widget build(BuildContext context) {
    _visited.add(_index);
    final pages = _pages;

    return Stack(
      children: [
        Scaffold(
          extendBody: true,
          body: Column(
            children: [
              if (_index == 0)
                SafeArea(
                  bottom: false,
                  child: QuickStartChecklist(
                    key: _checklistKey,
                    profile: _tourProfile,
                    account: _tourAccount,
                    onTarget: _checklistTarget,
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: [
                    for (int i = 0; i < pages.length; i++)
                      _visited.contains(i)
                          ? _tabPage(i, pages[i])
                          : const SizedBox.shrink(),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: ResponsiveContent(
              maxWidth: 640,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppResponsive.isCompact(context) ? 10 : 16,
                  22,
                  AppResponsive.isCompact(context) ? 10 : 16,
                  12,
                ),
                child: Stack(
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.none,
                  children: [
                    // Pilihan C Sandi 2026-12-18: bar melengkung memeluk
                    // tombol tengah (cekungan lengkung), cincin emas,
                    // pill aktif emas lembut. Label semua tetap terlihat.
                    // minHeight: tumbuh mengikuti skala huruf, anti-overflow.
                    CustomPaint(
                      painter: _CurvedNavPainter(),
                      child: ClipPath(
                        clipper: _CurvedNavClipper(),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(
                            sigmaX: AppMotion.reduced(context) ? 0 : 8,
                            sigmaY: AppMotion.reduced(context) ? 0 : 8,
                          ),
                          child: Container(
                            color: Colors.white.withValues(alpha: 0.80),
                            constraints: const BoxConstraints(minHeight: 72),
                            padding: const EdgeInsets.fromLTRB(6, 14, 6, 6),
                            child: LayoutBuilder(
                              builder: (context, c) {
                                final itemW = (c.maxWidth - 68) / 4;
                                final pillLeft = _index < 2
                                    ? _index * itemW
                                    : _index * itemW + 68;
                                return Stack(
                                  children: [
                                    AnimatedPositioned(
                                      duration: AppMotion.duration(
                                          context, AppMotion.normal),
                                      curve: Curves.easeOutBack,
                                      left: pillLeft + 2,
                                      top: 0,
                                      bottom: 0,
                                      width: itemW - 4,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              AppColors.goldSoft,
                                              Color(0xFFFFECB3)
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(22),
                                        ),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                            child: _navItem(
                                                0,
                                                Icons.home_outlined,
                                                Icons.home_rounded,
                                                'Beranda')),
                                        Expanded(
                                            child: _isAdmin
                                                ? _navItem(
                                                    1,
                                                    Icons
                                                        .people_outline_rounded,
                                                    Icons.people_rounded,
                                                    'Pengguna')
                                                : _isParent
                                                    ? _navItem(
                                                        1,
                                                        Icons
                                                            .family_restroom_rounded,
                                                        Icons
                                                            .family_restroom_rounded,
                                                        'Anak Saya')
                                                    : _navItem(
                                                        1,
                                                        Icons
                                                            .calendar_month_outlined,
                                                        Icons
                                                            .calendar_month_rounded,
                                                        'Jadwal')),
                                        const SizedBox(width: 68),
                                        Expanded(
                                            child: _navItem(
                                                2,
                                                Icons
                                                    .notifications_none_rounded,
                                                Icons.notifications_rounded,
                                                'Notifikasi')),
                                        Expanded(
                                            child: _navItem(
                                                3,
                                                Icons.person_outline_rounded,
                                                Icons.person_rounded,
                                                'Profil')),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: -22,
                      child: _centerButton(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_tourSteps != null)
          Positioned.fill(
            child: AppTourOverlay(
              steps: _tourSteps!,
              roleLabel: _tourProfile.roleLabel,
              onTarget: _tourTarget,
              onDone: _finishTour,
              onSkip: _finishTour,
              onSetupNotifications: _setupNotifications,
              onSetupBiometric: _setupBiometric,
              onSetupPassword: _setupPassword,
            ),
          ),
      ],
    );
  }

  // Tab berpindah cair ala iOS: memudar + bergeser + membesar
  // lembut, halaman tetap hidup (IndexedStack) agar tidak reload.
  Widget _tabPage(int i, Widget page) {
    final active = _index == i;
    final reduced = AppMotion.reduced(context);
    // Animasi hidup hanya tab aktif: tab tersembunyi berhenti
    // mengecat ulang (TickerMode), hemat HP kelas bawah.
    return TickerMode(
      enabled: active,
      child: IgnorePointer(
        ignoring: !active,
        child: AnimatedOpacity(
          opacity: active ? 1 : 0,
          duration: reduced ? Duration.zero : AppMotion.normal,
          curve: Curves.easeOutCubic,
          child: AnimatedSlide(
            offset: active || reduced
                ? Offset.zero
                : Offset(i < _index ? -0.035 : 0.035, 0.008),
            duration: reduced ? Duration.zero : AppMotion.normal,
            curve: Curves.easeOutCubic,
            child: AnimatedScale(
              scale: active || reduced ? 1 : 0.985,
              duration: reduced ? Duration.zero : AppMotion.normal,
              curve: Curves.easeOutBack,
              child: page,
            ),
          ),
        ),
      ),
    );
  }

  /// Status tekan tombol tengah terisolasi: setState di sini dulu
  /// membangun ulang seluruh shell + dashboard tiap sentuhan.
  final _centerPressed = ValueNotifier<bool>(false);

  Widget _centerButton() {
    final label = _isStudent
        ? 'Scan QR presensi'
        : _isTeacher
            ? 'Ruang Mengajar'
            : _isParent
                ? 'Anak Saya'
                : 'Tanya Safiyah AI';
    final icon = _isStudent
        ? Icons.qr_code_scanner_rounded
        : _isTeacher
            ? Icons.school_rounded
            : _isParent
                ? Icons.family_restroom_rounded
                : Icons.auto_awesome_rounded;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTapDown: (_) => _centerPressed.value = true,
        onTapCancel: () => _centerPressed.value = false,
        onTapUp: (_) => _centerPressed.value = false,
        onTap: () {
          if (_isStudent) {
            Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const QrAttendanceScreen()));
          } else if (_isParent) {
            _selectTab(1);
          } else if (_isTeacher) {
            Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const AcademicModuleScreen(
                      type: AcademicModuleType.teacherSessions,
                      title: 'Ruang Mengajar',
                    )));
          } else {
            AiAssistantSheet.show(context);
          }
        },
        child: ValueListenableBuilder<bool>(
          valueListenable: _centerPressed,
          builder: (context, pressed, child) => AnimatedScale(
            scale: pressed ? 0.92 : 1.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.emeraldLight,
                    AppColors.emeraldMain,
                    AppColors.emeraldDeep,
                  ],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.goldMain, width: 3.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.emeraldMain.withValues(alpha: 0.35),
                    blurRadius: 18,
                    spreadRadius: 1,
                    offset: const Offset(0, 7),
                  ),
                  BoxShadow(
                    color: AppColors.goldMain.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData icon, IconData activeIcon, String label) {
    final active = _index == i;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: PressableScale(
        pressedScale: 0.92,
        child: InkWell(
          onTap: () => _selectTab(i),
          borderRadius: BorderRadius.circular(22),
          splashColor: AppColors.emeraldSoft,
          highlightColor: Colors.transparent,
          child: AnimatedContainer(
            duration: AppMotion.normal,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: const BoxDecoration(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: active ? 1.08 : 1.0,
                  duration: AppMotion.normal,
                  curve: Curves.easeOutBack,
                  child: Icon(
                    active ? activeIcon : icon,
                    size: 22,
                    color: active ? AppColors.emeraldDeep : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: AppMotion.normal,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.15,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active ? AppColors.emeraldDeep : AppColors.textMuted,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedContainer(
                  duration: AppMotion.normal,
                  curve: Curves.easeOutCubic,
                  width: active ? 14 : 0,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppColors.goldMain,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Bentuk bar pilihan C: sudut atas membulat + cekungan lengkung
// di tengah yang memeluk tombol tengah, bayangan halus di bawah.
class _CurvedNavPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const r = 32.0;
    const notchR = 40.0;
    final cx = size.width / 2;
    final path = Path()
      ..moveTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..lineTo(cx - notchR - 14, 0)
      ..cubicTo(cx - notchR + 6, 0, cx - notchR + 4, 26, cx, 26)
      ..cubicTo(cx + notchR - 4, 26, cx + notchR - 6, 0, cx + notchR + 14, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..close();
    canvas.drawShadow(
        path, AppColors.emeraldDeep.withValues(alpha: 0.35), 14, false);
    canvas.drawPath(
        path, Paint()..color = Colors.white.withValues(alpha: 0.38));
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

Path _curvedNavPath(Size size) {
  const r = 32.0;
  const notchR = 40.0;
  final cx = size.width / 2;
  return Path()
    ..moveTo(0, r)
    ..quadraticBezierTo(0, 0, r, 0)
    ..lineTo(cx - notchR - 14, 0)
    ..cubicTo(cx - notchR + 6, 0, cx - notchR + 4, 26, cx, 26)
    ..cubicTo(cx + notchR - 4, 26, cx + notchR - 6, 0, cx + notchR + 14, 0)
    ..lineTo(size.width - r, 0)
    ..quadraticBezierTo(size.width, 0, size.width, r)
    ..lineTo(size.width, size.height - r)
    ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
    ..lineTo(r, size.height)
    ..quadraticBezierTo(0, size.height, 0, size.height - r)
    ..close();
}

class _CurvedNavClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => _curvedNavPath(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
