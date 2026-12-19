import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/api_client.dart';
import 'package:safiyah_mobile/widgets/genz_premium.dart';
import 'package:safiyah_mobile/widgets/premium_motion.dart';

void main() {
  test('transisi cepat: halaman 260ms, tab 200ms', () {
    expect(AppMotion.page, const Duration(milliseconds: 260));
    expect(AppMotion.normal, const Duration(milliseconds: 200));
    expect(AppMotion.fast.inMilliseconds, lessThanOrEqualTo(160));
  });

  test('cache GET: BK sensitif tidak dicache, lain dicache', () {
    expect(ApiClient.shouldCacheGetPath('/bk/records'), isFalse);
    expect(ApiClient.shouldCacheGetPath('/announcements'), isTrue);
    expect(ApiClient.getCacheTtl, const Duration(seconds: 60));
  });

  test('tab tidak dibangun ulang + animasi hanya tab aktif', () {
    final shell = File('lib/screens/main_shell.dart').readAsStringSync();
    expect(shell.contains('_notifEpoch'), isFalse);
    expect(shell.contains('_profileEpoch'), isFalse);
    expect(shell.contains('refreshInBackground'), isTrue);
    expect(shell.contains('TickerMode'), isTrue);
    expect(
        shell.contains('sigmaX: AppMotion.reduced(context) ? 0 : 8'), isTrue);
  });

  testWidgets('GenZEntrance selesai cepat, tidak delay lama', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: GenZEntrance(index: 3, child: Text('Halo'))),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    final opacity = tester.widget<Opacity>(find.byType(Opacity).first);
    expect(opacity.opacity, 1);
  });
}
