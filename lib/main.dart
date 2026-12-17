import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/api_client.dart';
import 'core/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

Future<void> main() async {
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await initializeDateFormatting('id_ID', null);
      await ApiClient.instance.init();

      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        ApiClient.instance.reportCrash(
          errorType: 'FlutterError',
          message: details.exceptionAsString(),
          stackTrace: details.stack?.toString(),
        );
      };

      runApp(const SafiyahMobileApp());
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
  const SafiyahMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Syafiiyah Mobile',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: ApiClient.instance.isLoggedIn
          ? const MainShell()
          : const LoginScreen(),
    );
  }
}
