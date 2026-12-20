import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/fcm_service.dart';
import 'package:safiyah_mobile/core/reminder_service.dart';

void main() {
  test('status awal otomatis, bukan belum dicek', () {
    expect(FcmService.status, isNot('belum dicek'));
    expect(FcmService.statusListenable.value, FcmService.status);
  });
  test('retry bertahap untuk kegagalan jaringan', () {
    expect(FcmService.retryDelays.length, greaterThanOrEqualTo(3));
    expect(FcmService.retryDelays.first, lessThan(FcmService.retryDelays.last));
  });
  test('channel push v12 berbunyi, bukan v11 senyap', () {
    expect(FcmService.channelId, 'syafiiyah_default_v12');
    expect(ReminderService.pushChannelId, FcmService.channelId);
    final push = ReminderService.channelSpecs.first;
    expect(push.$1, 'syafiiyah_default_v12');
    expect(push.$3, 'bunyi_push');
    // Semua kanal v12, tidak ada sisa v11 yang terkunci senyap.
    for (final spec in ReminderService.channelSpecs) {
      expect(spec.$1, endsWith('_v12'), reason: spec.$1);
      expect(spec.$3, startsWith('bunyi_'), reason: spec.$1);
    }
    expect(ReminderService.channelSpecs.length, 11);
  });
  test('izin ditolak/belum: status mengarahkan, bukan toast mati', () {
    expect(FcmService.deniedStatus, contains('Pengaturan Notifikasi'));
    expect(FcmService.notDeterminedStatus, contains('mengizinkan'));
    expect(FcmService.explainedKey, isNotEmpty);
  });
}
