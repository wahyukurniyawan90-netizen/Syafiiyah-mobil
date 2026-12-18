import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/widgets/premium_form.dart';
import 'package:safiyah_mobile/widgets/premium_motion.dart';

Widget _scene({bool reduced = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Scaffold(
        body: Column(
          children: [
            PressableScale(
              child: ElevatedButton(
                onPressed: () {},
                child: const Text('Tekan Saya'),
              ),
            ),
            const MotionEntrance(child: Text('Muncul Lembut')),
            const GlassSurface(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Kaca Premium'),
              ),
            ),
            PremiumPrimaryButton(
              label: 'Kirim Titip KBM',
              onPressed: () {},
            ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('tekan mengecil lalu kembali', (tester) async {
    await tester.pumpWidget(_scene());
    await tester.pumpAndSettle();
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('Tekan Saya')));
    await tester.pump(const Duration(milliseconds: 200));
    final scales = tester
        .widgetList<AnimatedScale>(find.byType(AnimatedScale))
        .map((w) => w.scale)
        .toList();
    expect(scales.any((s) => s < 1), isTrue);
    await gesture.up();
    await tester.pumpAndSettle();
    final after = tester
        .widgetList<AnimatedScale>(find.byType(AnimatedScale))
        .map((w) => w.scale)
        .toList();
    expect(after.every((s) => s == 1), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('kurangi animasi: tidak mengecil', (tester) async {
    await tester.pumpWidget(_scene(reduced: true));
    await tester.pumpAndSettle();
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('Tekan Saya')));
    await tester.pump(const Duration(milliseconds: 200));
    final scales = tester
        .widgetList<AnimatedScale>(find.byType(AnimatedScale))
        .map((w) => w.scale)
        .toList();
    expect(scales.every((s) => s == 1), isTrue);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('gerak premium no overflow $width', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_scene());
      await tester.pumpAndSettle();
      expect(find.text('Kaca Premium'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
