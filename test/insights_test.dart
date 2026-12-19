import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/insights_screen.dart';
import 'package:safiyah_mobile/screens/quick_menu_screen.dart';

void main() {
  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('wawasan+cari menu $width skala $scale', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const InsightsScreen(),
        ));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Pusat Wawasan'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(MaterialApp(
          theme: AppTheme.darkTheme,
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const QuickMenuScreen(),
        ));
        await tester.pump();
        expect(find.text('Cari Menu Cepat'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'tugas');
        await tester.pump();
        expect(find.text('Tugas & PR'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
