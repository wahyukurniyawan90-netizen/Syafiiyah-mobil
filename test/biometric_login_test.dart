import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:safiyah_mobile/core/biometric_service.dart';
import 'package:safiyah_mobile/screens/login_screen.dart';

void main() {
  group('jenis biometrik', () {
    test('sidik saja, wajah saja, dua-duanya', () {
      expect(BiometricService.kindFromTypes([BiometricType.fingerprint]),
          BiometricKind.fingerprint);
      expect(BiometricService.kindFromTypes([BiometricType.face]),
          BiometricKind.face);
      expect(
          BiometricService.kindFromTypes(
              [BiometricType.fingerprint, BiometricType.face]),
          BiometricKind.both);
      expect(BiometricService.kindFromTypes([BiometricType.strong]),
          BiometricKind.both);
      expect(BiometricService.kindFromTypes([]), BiometricKind.none);
    });

    test('label sesuai jenis', () {
      expect(BiometricKind.fingerprint.label, 'Sidik Jari');
      expect(BiometricKind.face.label, 'Face ID');
    });

    test('tombol login hanya sensor + aktif + sesi terkunci', () {
      expect(
          BiometricService.shouldShowLoginButton(
              kind: BiometricKind.fingerprint,
              enabled: true,
              hasLockedSession: true),
          isTrue);
      expect(
          BiometricService.shouldShowLoginButton(
              kind: BiometricKind.none,
              enabled: true,
              hasLockedSession: true),
          isFalse);
      expect(
          BiometricService.shouldShowLoginButton(
              kind: BiometricKind.face,
              enabled: false,
              hasLockedSession: true),
          isFalse);
      expect(
          BiometricService.shouldShowLoginButton(
              kind: BiometricKind.face,
              enabled: true,
              hasLockedSession: false),
          isFalse);
    });
  });

  for (final (kind, label) in [
    (BiometricKind.fingerprint, 'Masuk dengan Sidik Jari'),
    (BiometricKind.face, 'Masuk dengan Face ID'),
  ]) {
    for (final width in [320.0, 360.0, 412.0]) {
      for (final scale in [1.0, 1.3]) {
        testWidgets('login $label ${width}dp skala $scale', (tester) async {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: LoginScreen(
                previewBiometricKind: kind, previewUsername: 'reni'),
          ));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text(label), findsOneWidget);
          expect(find.text('Masuk Sekarang  →'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('login tanpa biometrik tidak ada tombol', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Masuk dengan Sidik'), findsNothing);
    expect(find.textContaining('Masuk dengan Face'), findsNothing);
  });
}
