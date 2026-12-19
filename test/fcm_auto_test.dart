import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/fcm_service.dart';

void main() {
  test('status awal otomatis, bukan belum dicek', () {
    expect(FcmService.status, isNot('belum dicek'));
    expect(FcmService.statusListenable.value, FcmService.status);
  });
  test('retry bertahap untuk kegagalan jaringan', () {
    expect(FcmService.retryDelays.length, greaterThanOrEqualTo(3));
    expect(FcmService.retryDelays.first,
        lessThan(FcmService.retryDelays.last));
  });
  test('channel tetap v11', () {
    expect(FcmService.channelId, 'syafiiyah_default_v11');
  });
}
