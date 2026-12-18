import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/ai_assistant_sheet.dart';
import 'academic_module_screen.dart';
import 'home_dashboard_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'qr_attendance_screen.dart';
import 'schedule_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _visited = <int>{0};
  int _index = 0;

  bool get _isTeacher => ApiClient.instance.currentRole == 'guru';
  bool get _isStudent => ApiClient.instance.currentRole == 'siswa';

  @override
  void initState() {
    super.initState();
    _checkUpdateSilently();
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
          child: AlertDialog(
            title: Text('Update Syafiiyah Mobile v$latestVer'),
            content: const Text(
              'Versi terbaru aplikasi sekolah tersedia. Unduh sekarang untuk mendapatkan fitur terbaru.',
            ),
            actions: [
              if (info['force_update'] != true)
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Nanti'),
                ),
              ElevatedButton(
                onPressed: () async {
                  try {
                    if (!await launchUrl(
                      Uri.parse(apkUrl),
                      mode: LaunchMode.externalApplication,
                    )) throw Exception();
                    if (!requiredUpdate && ctx.mounted) Navigator.pop(ctx);
                  } catch (_) {
                    if (ctx.mounted)
                      await showDialog<void>(
                        context: ctx,
                        builder: (c) => AlertDialog(
                          content: const Text(
                            'Unduhan gagal dibuka. Periksa koneksi dan coba lagi.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                  }
                },
                child: const Text('Unduh Update'),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _visited.add(_index);
    final pages = [
      HomeDashboardScreen(
        onOpenScheduleTab: () => setState(() => _index = 1),
        onOpenNotificationsTab: () => setState(() => _index = 2),
      ),
      const ScheduleScreen(),
      const NotificationsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: [
          for (int i = 0; i < pages.length; i++)
            _visited.contains(i) ? pages[i] : const SizedBox.shrink(),
        ],
      ),
      floatingActionButton: _index == 0 && !_isTeacher && !_isStudent
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.emeraldDeep,
              foregroundColor: Colors.white,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              onPressed: () => AiAssistantSheet.show(context),
              icon: const Icon(
                Icons.auto_awesome,
                color: AppColors.goldLight,
                size: 18,
              ),
              label: const Text(
                'Tanya Safiyah AI',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.3),
              ),
            )
          : null,
      bottomNavigationBar: SafeArea(
        child: ResponsiveContent(
          maxWidth: 640,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppResponsive.isCompact(context) ? 8 : 14,
              0,
              AppResponsive.isCompact(context) ? 8 : 14,
              10,
            ),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Container(
                  // minHeight (bukan tinggi tetap): label menu bawah ikut
                  // tumbuh saat huruf HP dibesarkan, anti-overflow.
                  constraints: const BoxConstraints(minHeight: 66),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Expanded(
                          child: _navItem(0, Icons.home_rounded, 'Beranda')),
                      Expanded(
                          child: _navItem(
                              1, Icons.calendar_month_rounded, 'Jadwal')),
                      if (_isTeacher || _isStudent) const SizedBox(width: 56),
                      Expanded(
                          child: _navItem(
                              2, Icons.notifications_rounded, 'Notifikasi')),
                      Expanded(
                          child: _navItem(3, Icons.person_rounded, 'Profil')),
                    ],
                  ),
                ),
                if (_isTeacher || _isStudent)
                  Positioned(
                    top: -16,
                    child: Semantics(
                      button: true,
                      label: _isStudent ? 'Scan QR presensi' : 'Ruang Mengajar',
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _isStudent
                                ? const QrAttendanceScreen()
                                : const AcademicModuleScreen(
                                    type: AcademicModuleType.teacherSessions,
                                    title: 'Ruang Mengajar',
                                  ),
                          ),
                        ),
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.emeraldMain,
                                AppColors.emeraldDark,
                              ],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.goldLight,
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.emeraldDeep.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Icon(
                            _isStudent
                                ? Icons.qr_code_scanner_rounded
                                : Icons.school_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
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

  Widget _navItem(int i, IconData icon, String label) {
    final active = _index == i;
    return InkWell(
      onTap: () => setState(() => _index = i),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: active ? AppColors.emeraldSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                size: 21,
                color: active ? AppColors.emeraldDeep : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? AppColors.emeraldDeep : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
