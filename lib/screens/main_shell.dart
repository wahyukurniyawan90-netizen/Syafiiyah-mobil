import 'package:flutter/material.dart';
import '../core/json_value.dart';
import 'package:flutter/services.dart';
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
import 'dart:math' as math;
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
      case TourTarget.tengah:
        _selectTab(2);
        break;
      case TourTarget.notifikasi:
        _selectTab(3);
        break;
      case TourTarget.profil:
        _selectTab(4);
        break;
    }
  }

  void _checklistTarget(TourTarget t) {
    // Butir tengah membuka tab tengah (tab ke-3 dari 5).
    _tourTarget(t);
  }

  Future<void> _maybeStartTour() async {
    final kind = await AppTour.pendingKind(_tourAccount, profile: _tourProfile);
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
    if (i != _index) HapticFeedback.selectionClick();
    final revisit = _visited.contains(i) && i != _index;
    setState(() => _index = i);
    if (revisit && i == 3) _notifKey.currentState?.refreshInBackground();
    if (revisit && i == 4) _profileKey.currentState?.refreshInBackground();
  }

  bool get _isTeacher =>
      ApiClient.instance.currentRole == 'guru' ||
      ApiClient.instance.currentRole == 'kepala_sekolah';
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
      final requiredUpdate = jsonBool(info['force_update']);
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
  /// saat pindah tab. Peran tetap selama
  /// sesi shell ini (ganti akun = shell baru sesudah login).
  late final List<Widget> _pages = _buildPages();

  List<Widget> _buildPages() {
    return [
      HomeDashboardScreen(
        onOpenScheduleTab: () => _selectTab(1),
        onOpenNotificationsTab: () => _selectTab(3),
      ),
      // Admin fokus pengelolaan (Sandi 2026-12-18): tab kedua bukan
      // Jadwal, melainkan Pengguna. Peran lain tetap Jadwal.
      _isAdmin
          ? const AdminUsersScreen()
          : _isParent
              ? const ParentDashboardScreen()
              : const ScheduleScreen(),
      // Tab tengah (ke-3 dari 5): fungsi tombol hijau lama,
      // kini sama rata soft seperti contoh Pinterest Sandi.
      if (_isTeacher)
        const AcademicModuleScreen(
          type: AcademicModuleType.teacherSessions,
          title: 'Ruang Mengajar',
        )
      else if (_isStudent)
        const QrAttendanceScreen()
      else if (_isParent)
        const ScheduleScreen()
      else
        const Scaffold(body: SafeArea(child: AiAssistantSheet())),
      NotificationsScreen(key: _notifKey),
      ProfileScreen(
        key: _profileKey,
        onReplayTour: _replayTour,
        checklist: QuickStartChecklist(
          key: _checklistKey,
          profile: _tourProfile,
          account: _tourAccount,
          onTarget: _checklistTarget,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    _visited.add(_index);
    final pages = _pages;

    // Landscape (tes Vivo): menu bawah TIDAK menimpa isi.
    final landscape = context.isLandscape;
    return Stack(
      children: [
        Scaffold(
          extendBody: !landscape,
          body: IndexedStack(
            index: _index,
            children: [
              for (int i = 0; i < pages.length; i++)
                _visited.contains(i)
                    ? _tabPage(i, pages[i])
                    : const SizedBox.shrink(),
            ],
          ),
          bottomNavigationBar: _bottomNav(),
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


  // Menu bawah sesuai referensi Sandi 2026-12-22 (contoh
  // "Mobile Navigation Bar"): lingkaran aktif BESAR menonjol
  // setengah di atas bar, cekungan DALAM membungkus lingkaran
  // dengan celah cincin merata, label aktif di bawah cekungan,
  // ikon lain garis tenang. Saat pindah, lingkaran BERGULIR
  // halus soft mengikuti cekungan (bukan jelly meregang).
  // Tema sekolah hijau-emas soft, LIMA tab sama rata: tab
  // tengah fungsi tombol hijau lama (guru Mengajar, siswa
  // Scan QR, orang tua Jadwal, lain AI) sama rata.
  // Animasi hanya saat pindah tab.
  Widget _bottomNav() {
    final tabs = <(IconData, IconData, String)>[
      (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
      _isAdmin
          ? (Icons.people_outline_rounded, Icons.people_rounded, 'Pengguna')
          : _isParent
              ? (
                  Icons.family_restroom_rounded,
                  Icons.family_restroom_rounded,
                  'Anak Saya'
                )
              : (
                  Icons.calendar_month_outlined,
                  Icons.calendar_month_rounded,
                  'Jadwal'
                ),
      if (_isTeacher)
        (Icons.school_outlined, Icons.school_rounded, 'Mengajar')
      else if (_isStudent)
        (Icons.qr_code_scanner_rounded, Icons.qr_code_scanner_rounded,
            'Scan QR')
      else if (_isParent)
        (Icons.calendar_month_outlined, Icons.calendar_month_rounded,
            'Jadwal')
      else
        (Icons.auto_awesome_outlined, Icons.auto_awesome_rounded, 'AI'),
      (Icons.notifications_none_rounded, Icons.notifications_rounded,
          'Notifikasi'),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
    ];
    final landscape = context.isLandscape;
    final pal = context.premium;
    final barH = landscape ? 54.0 : 70.0;
    final floatTop = landscape ? 18.0 : 30.0;
    final circleD = landscape ? 46.0 : 58.0;
    return SafeArea(
      child: ResponsiveContent(
        maxWidth: 640,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppResponsive.isCompact(context) ? 10 : 16,
            2,
            AppResponsive.isCompact(context) ? 10 : 16,
            landscape ? 6 : 10,
          ),
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final itemW = w / 5;
              double tabCenter(int i) => itemW * i + itemW / 2;
              final activeX = tabCenter(_index);
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(end: activeX),
                duration: AppMotion.duration(
                    context, const Duration(milliseconds: 560)),
                // Bergulir halus soft: cepat berangkat, lalu
                // melambat panjang dan menetap nyaris tanpa
                // pantulan, seperti bola menggelinding di
                // alur cekungan lalu berhenti pas.
                curve: const Cubic(0.20, 1.08, 0.30, 1),
                builder: (context, notchX, _) {
                  // Sisa jarak gulir: ikon di lingkaran miring
                  // searah guliran (maks ~18 derajat) lalu
                  // tegak lagi saat menetap, terasa bergulir
                  // soft tanpa meregang jelly.
                  final dx = activeX - notchX;
                  final roll = (dx / itemW).clamp(-1.0, 1.0) * 0.22;
                  // Ikon di lingkaran mengikuti tab terdekat
                  // yang sedang dilewati, jadi berganti cair
                  // di perjalanan, bukan ikon lama ikut meluncur.
                  final nearest =
                      (notchX / itemW - 0.5).round().clamp(0, 4);
                  return SizedBox(
                    height: floatTop + barH,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          top: floatTop,
                          height: barH,
                          child: CustomPaint(
                            painter: _CurvedNavPainter(
                                activeX: notchX),
                            child: ClipPath(
                              clipper: _CurvedNavClipper(
                                  activeX: notchX),
                              child: BackdropFilter(
                                filter: ui.ImageFilter.blur(
                                  sigmaX:
                                      AppMotion.reduced(context) ? 0 : 14,
                                  sigmaY:
                                      AppMotion.reduced(context) ? 0 : 14,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: pal.dark
                                          ? [
                                              AppColors.darkCard
                                                  .withValues(alpha: 0.92),
                                              AppColors.darkCardAlt
                                                  .withValues(alpha: 0.88),
                                            ]
                                          : [
                                              Colors.white
                                                  .withValues(alpha: 0.78),
                                              AppColors.emeraldSoft
                                                  .withValues(alpha: 0.72),
                                            ],
                                    ),
                                  ),
                                  child: Padding(
                                    padding: EdgeInsets.fromLTRB(
                                        4, landscape ? 7 : 12, 4, 4),
                                    child: Row(
                                      children: [
                                        for (var i = 0; i < 5; i++)
                                          Expanded(
                                              child: _navItem(
                                                  i,
                                                  tabs[i].$1,
                                                  tabs[i].$2,
                                                  tabs[i].$3,
                                                  closeness: (1 -
                                                          (tabCenter(i) -
                                                                      notchX)
                                                                  .abs() /
                                                              itemW)
                                                      .clamp(0.0, 1.0),
                                                  compact: landscape)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Lingkaran aktif besar menonjol setengah
                        // di atas bar, duduk di cekungan dalam.
                        Positioned(
                          left: notchX - circleD / 2,
                          top: floatTop + 1 - circleD / 2,
                          child: IgnorePointer(
                            child: Transform.rotate(
                              angle: roll,
                              child: Container(
                              width: circleD,
                              height: circleD,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: pal.dark
                                      ? const [
                                          Color(0xFF1B3D2F),
                                          Color(0xFF3A2E12),
                                          AppColors.darkCardAlt,
                                        ]
                                      : const [
                                          Colors.white,
                                          AppColors.goldSoft,
                                          AppColors.emeraldSoft,
                                        ],
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: AppColors.goldMain, width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.emeraldMain
                                        .withValues(alpha: 0.26),
                                    blurRadius: 16,
                                    offset: const Offset(0, 7),
                                  ),
                                  BoxShadow(
                                    color: AppColors.goldMain
                                        .withValues(alpha: 0.22),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              // Ikon mengikuti tab terdekat yang
                              // dilewati guliran, memudar halus
                              // di tengah antar-tab.
                              child: Builder(builder: (context) {
                                final near = (1 -
                                        (tabCenter(nearest) - notchX)
                                                .abs() /
                                            (itemW / 2))
                                    .clamp(0.0, 1.0);
                                return Transform.scale(
                                  scale: 0.84 + 0.16 * near,
                                  child: Opacity(
                                    opacity: 0.55 + 0.45 * near,
                                    child: Icon(
                                      tabs[nearest].$2,
                                      color: pal.dark
                                          ? AppColors.goldLight
                                          : AppColors.emeraldDeep,
                                      size: landscape ? 22 : 27,
                                    ),
                                  ),
                                );
                              }),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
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

  Widget _navItem(int i, IconData icon, IconData activeIcon, String label,
      {double closeness = 0, bool compact = false}) {
    final active = _index == i;
    final pal = context.premium;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: PressableScale(
        pressedScale: 0.92,
        child: InkWell(
          onTap: () => _selectTab(i),
          borderRadius: BorderRadius.circular(20),
          splashColor: AppColors.emeraldSoft,
          highlightColor: Colors.transparent,
          child: Container(
            constraints: BoxConstraints(
                minWidth: 48, minHeight: compact ? 44 : 52),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Ikon aktif pindah ke lingkaran besar di atas;
                // ruangnya dipertahankan agar label tidak
                // melompat. Ikon yang dilewati guliran
                // menghijau + membesar sedikit saja, soft.
                Transform.translate(
                  offset: Offset(
                      0, active ? -10 : -2 * closeness),
                  child: Transform.scale(
                    scale: active ? 0.7 : 1 + 0.10 * closeness,
                    child: AnimatedOpacity(
                      opacity: active ? 0 : 1,
                      duration: AppMotion.duration(
                          context, const Duration(milliseconds: 260)),
                      child: Icon(icon,
                          size: compact ? 19 : 22,
                          color: Color.lerp(
                              pal.dark
                                  ? AppColors.darkMuted
                                  : const Color(0xFF64748B),
                              pal.dark
                                  ? AppColors.goldLight
                                  : AppColors.emeraldMain,
                              closeness)),
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Transform.scale(
                  scale: 1 + 0.05 * closeness,
                  child: AnimatedDefaultTextStyle(
                  duration: AppMotion.duration(context, AppMotion.fast),
                  style: TextStyle(
                    fontFamily: 'PlusJakartaSans',
                    fontSize: compact ? 9.5 : 10.5,
                    height: 1.15,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active
                        ? (pal.dark
                            ? AppColors.goldLight
                            : AppColors.emeraldDeep)
                        : (pal.dark
                            ? AppColors.darkMuted
                            : const Color(0xFF64748B)),
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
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

// Bentuk bar: sudut membulat + cekungan DALAM membungkus
// lingkaran aktif (referensi Sandi): tepi cekungan mengikuti
// busur lingkaran berjari-jari sedikit lebih besar dari
// lingkaran aktif, jadi celah cincin di sekeliling bagian
// bawah lingkaran merata, bahunya naik halus ke tepi bar.
double _navTopY(double x, double activeX) {
  const halfW = 46.0; // setengah lebar mulut cekungan lebar
  const depth = 34.0; // kedalaman cekungan dari tepi bar
  final a = (x - activeX).abs();
  if (a >= halfW) return 0;
  final u = a / halfW;
  // Pangkat < 1: dasar cekungan mengikuti busur lingkaran,
  // dindingnya menanjak curam halus di dekat bahu.
  return depth * math.pow(1 - u * u, 0.80).toDouble();
}

Path _curvedNavPath(Size size, double activeX) {
  const r = 32.0;
  final w = size.width;
  final h = size.height;
  final path = Path()..moveTo(0, r);
  path.quadraticBezierTo(
      0, _navTopY(0, activeX), r, _navTopY(r, activeX));
  for (var x = r; x <= w - r; x += 2) {
    path.lineTo(x, _navTopY(x, activeX));
  }
  path.lineTo(w - r, _navTopY(w - r, activeX));
  path.quadraticBezierTo(w, _navTopY(w, activeX), w, r);
  path.lineTo(w, h - r);
  path.quadraticBezierTo(w, h, w - r, h);
  path.lineTo(r, h);
  path.quadraticBezierTo(0, h, 0, h - r);
  path.close();
  return path;
}

class _CurvedNavPainter extends CustomPainter {
  const _CurvedNavPainter({required this.activeX});
  final double activeX;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _curvedNavPath(size, activeX);
    canvas.drawShadow(
        path, AppColors.emeraldDeep.withValues(alpha: 0.30), 12, false);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.goldMain.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(covariant _CurvedNavPainter old) =>
      old.activeX != activeX;
}

class _CurvedNavClipper extends CustomClipper<Path> {
  const _CurvedNavClipper({required this.activeX});
  final double activeX;

  @override
  Path getClip(Size size) => _curvedNavPath(size, activeX);

  @override
  bool shouldReclip(covariant _CurvedNavClipper old) =>
      old.activeX != activeX;
}
