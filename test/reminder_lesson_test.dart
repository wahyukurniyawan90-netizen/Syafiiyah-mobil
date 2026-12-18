import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/reminder_service.dart';

void main() {
  final now = DateTime(2026, 12, 18, 6, 30);
  final start = DateTime(2026, 12, 18, 7);
  final end = DateTime(2026, 12, 18, 7, 45);

  test('guru: 15 mnt siap-siap, tepat mulai saatnya, selesai + jurnal', () {
    final items = ReminderService.lessonItems(
      idStart: 1000,
      start: start,
      end: end,
      minutesBefore: 5, // pilihan diabaikan: guru selalu 15 menit
      subject: 'Matematika',
      className: 'TKJ XI',
      isTeacher: true,
      now: now,
    );
    expect(items.length, 3);
    expect(items[0].when, DateTime(2026, 12, 18, 6, 45));
    expect(items[1].when, start);
    expect(items[0].title, 'Siap-siap mengajar: Matematika');
    expect(items[0].body, contains('siapkan materi'));
    expect(items[0].kind, 'siap_mengajar');
    expect(items[1].title, 'Saatnya mengajar: Matematika');
    expect(items[1].body, contains('TKJ XI'));
    expect(items[1].kind, 'saatnya_mengajar');
    expect(items[2].when, end);
    expect(items[2].kind, 'selesai_mengajar');
    expect(items[2].body, contains('jangan lupa isi jurnal'));
  });

  test('siswa: selesai memakai vokal Pelajaran', () {
    final items = ReminderService.lessonItems(
      idStart: 2000,
      start: start,
      end: end,
      minutesBefore: 10,
      subject: 'Bahasa Inggris',
      className: 'TKJ X',
      isTeacher: false,
      now: now,
    );
    expect(items.length, 3);
    expect(items[1].kind, 'pelajaran');
    expect(items[2].title, 'Pelajaran selesai: Bahasa Inggris');
    expect(items[2].kind, 'pelajaran');
  });

  test('guru jurnal terisi: tetap bunyi selesai, tanpa ingat jurnal', () {
    final items = ReminderService.lessonItems(
      idStart: 3000,
      start: start,
      end: end,
      minutesBefore: 15,
      subject: 'Matematika',
      className: 'TKJ XI',
      isTeacher: true,
      journalFilled: true,
      now: now,
    );
    expect(items.length, 3);
    expect(items[2].kind, 'selesai_mengajar');
    expect(items[2].body, isNot(contains('isi jurnal')));
  });

  test('istirahat + masuk lagi beda kind', () {
    final items = ReminderService.breakItems(
      idStart: 5000,
      start: DateTime(2026, 12, 18, 9, 30),
      end: DateTime(2026, 12, 18, 9, 45),
      now: now,
    );
    expect(items.length, 2);
    expect(items[0].kind, 'istirahat');
    expect(items[0].title, 'Istirahat');
    expect(items[1].kind, 'masuk_lagi');
    expect(items[1].title, 'Masuk lagi');
  });

  test('waktu lewat tidak dijadwalkan', () {
    final items = ReminderService.lessonItems(
      idStart: 4000,
      start: start,
      end: end,
      minutesBefore: 15,
      subject: 'Matematika',
      className: 'TKJ XI',
      isTeacher: false,
      now: DateTime(2026, 12, 18, 8),
    );
    expect(items, isEmpty);
  });
}
