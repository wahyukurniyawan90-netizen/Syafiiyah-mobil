import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/api_client.dart';
import 'core/biometric_service.dart';
import 'core/fcm_service.dart';
import 'core/app_theme.dart';
import 'core/theme_controller.dart';
import 'screens/biometric_lock_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

Future<void> main() async {
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await initializeDateFormatting('id_ID', null);
      await ApiClient.instance.init();
      await ThemeController.instance.init();
      // Push FCM: aman bila google-services.json belum ada di build ini.
      if (ApiClient.instance.isLoggedIn) {
        FcmService.start();
      }
      // Kunci sidik jari/Face ID bila pengguna mengaktifkannya di Profil.
      var requireBiometric = false;
      if (ApiClient.instance.isLoggedIn) {
        final username =
            (ApiClient.instance.currentUser?['username'] ?? '').toString();
        requireBiometric = await BiometricService.isEnabledFor(username) &&
            await BiometricService.canUse();
      }

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        ApiClient.instance.reportCrash(
          errorType: 'FlutterError',
          message: details.exceptionAsString(),
          stackTrace: details.stack?.toString(),
        );
      };

      runApp(SafiyahMobileApp(requireBiometric: requireBiometric));
    },
    (error, stack) {
      ApiClient.instance.reportCrash(
        errorType: error.runtimeType.toString(),
        message: error.toString(),
        stackTrace: stack.toString(),
      );
    },
  );
}

class SafiyahMobileApp extends StatelessWidget {
  const SafiyahMobileApp({super.key, this.requireBiometric = false});

  final bool requireBiometric;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) => MaterialApp(
      title: 'Syafiiyah Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeController.instance.mode,
      builder: (context, child) {
        // Huruf besar dari pengaturan HP tetap dihormati sampai batas wajar
        // agar tata letak tidak rusak (desain tidak berubah pada skala normal).
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: AppResponsive.clampedTextScaler(context),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: ApiClient.instance.isLoggedIn &&
              !ApiClient.instance.biometricLocked
          ? (requireBiometric ? const BiometricLockScreen() : const MainShell())
          : const LoginScreen(),
      ),
    );
  }
}
