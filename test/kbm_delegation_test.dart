import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/kbm_delegation_screen.dart';
import 'package:safiyah_mobile/screens/profile_screen.dart';

Widget _form({List<Map<String, dynamic>> teachers = const []}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      backgroundColor: AppColors.emeraldDeep,
      body: Align(
        alignment: Alignment.bottomCenter,
        child: KbmDelegationForm(
          sessions: const [
            {
              'id': 11,
              'schedule_id': 11,
              '_date': '2026-12-19',
              'start_time': '07:00',
              'end_time': '07:45',
              'subject_name': 'Pemrograman Web',
              'class_name': 'TKJ XI',
            },
            {
              'id': 12,
              'schedule_id': 12,
              '_date': '2026-12-19',
              'start_time': '08:30',
              'end_time': '09:15',
              'subject_name': 'Basis Data',
              'class_name': 'TKJ XII',
            },
          ],
          teachers: teachers,
          onSubmit: (_, {attachmentBytes, attachmentName}) async {},
        ),
      ),
    ),
  );
}

void main() {
  test('label status titip KBM', () {
    expect(kbmStatusLabel('pending'), 'Menunggu');
    expect(kbmStatusLabel('waiting'), 'Menunggu');
    expect(kbmStatusLabel('approved'), 'Disetujui');
    expect(kbmStatusLabel('rejected'), 'Ditolak');
    expect(kbmStatusLabel('completed'), 'Selesai');
    expect(kbmStatusLabel(null), '-');
  });

  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('form titip KBM no overflow $width skala $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MediaQuery(
          data: MediaQueryData(
              size: Size(width, 900),
              textScaler: TextScaler.linear(scale)),
          child: _form(teachers: const [
            {'id': 2, 'name': 'Reni'},
            {'id': 3, 'name': 'Guru Pengganti Nama Sangat Panjang Sekali'},
          ]),
        ));
        await tester.pump();
        expect(find.text('Titip KBM & Guru Pengganti'), findsOneWidget);
        expect(find.text('Kirim Permintaan Titip KBM'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('kartu daftar tampil status + pengganti + tugas',
      (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(12),
          child: kbmDelegationCard(const {
            'subject_name': 'Pemrograman Web',
            'class_name': 'TKJ XI',
            'date': '2026-12-19',
            'start_time': '07:00',
            'end_time': '07:45',
            'substitute_teacher_name': 'Reni',
            'companion_teacher_names': ['Afini Firdiani'],
            'delegation_type': 'guru_pengganti',
            'reason': 'Ada keperluan keluarga',
            'task_for_students': 'Kerjakan LKS halaman 12',
            'material_title': 'Subnetting IPv4',
            'material_content': 'Pelajari cara membagi jaringan IPv4.',
            'material_files': [
              {
                'name': 'subnetting.pdf',
                'url': 'uploads/materi/subnetting.pdf',
              }
            ],
            'attachment_name': 'latihan.pdf',
            'attachment_path': 'uploads/kbm-delegations/latihan.pdf',
            'attachment_link': 'https://drive.google.com/contoh',
            'notify_students': 1,
            'created_at': '2026-12-18 06:30:00',
            'status': 'waiting',
            'normalized_status': 'pending',
          }),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.text('Pengganti'), findsOneWidget);
    expect(find.text('Reni'), findsOneWidget);
    expect(find.text('Afini Firdiani'), findsOneWidget);
    expect(find.text('Guru Pengganti'), findsOneWidget);
    expect(find.textContaining('07.00–07.45 WIB'), findsOneWidget);
    expect(find.textContaining('Menunggu keputusan guru pengganti'),
        findsOneWidget);
    expect(find.text('Materi titipan'), findsOneWidget);
    expect(find.text('Subnetting IPv4'), findsOneWidget);
    expect(find.text('Lihat Materi'), findsOneWidget);
    expect(find.text('Lihat PDF'), findsNWidgets(2));
    expect(find.text('Buka Link'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dialog ganti username no overflow + screenshot',
      (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        backgroundColor: AppColors.emeraldDeep,
        body: Center(
          child: ChangeUsernameDialog(
            currentUsername: 'wahyu',
            onSubmit: (u, p) async => u,
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('Ganti Username'), findsOneWidget);
    expect(find.text('Username Baru'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(ChangeUsernameDialog),
        matchesGoldenFile('goldens/ganti_username.png'));
  });

  testWidgets('dialog ganti kata sandi premium + screenshot',
      (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        backgroundColor: AppColors.emeraldDeep,
        body: Center(
          child: ChangePasswordDialog(onSubmit: (a, b) async {}),
        ),
      ),
    ));
    await tester.pump();
    expect(find.text('Ganti Kata Sandi'), findsOneWidget);
    expect(find.text('Ulangi Kata Sandi Baru'), findsOneWidget);
    expect(find.text('Simpan Kata Sandi'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(ChangePasswordDialog),
        matchesGoldenFile('goldens/ganti_kata_sandi.png'));
  });

  testWidgets('screenshot form titip KBM', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_form(teachers: const [
      {'id': 2, 'name': 'Reni'},
    ]));
    await tester.pump();
    await expectLater(find.byType(KbmDelegationForm),
        matchesGoldenFile('goldens/kbm_titip_form.png'));
  });

  test('label jam, hari, jenis titipan', () {
    expect(kbmTimeLabel('10:05:00'), '10.05');
    expect(kbmDayDateLabel('2026-12-26'), 'Sabtu, 26 Des 2026');
    expect(kbmTypeLabel('substitute'), 'Guru Pengganti');
    expect(kbmTypeLabel('titip_tugas'), 'Titip Tugas');
  });

  test('berkas materi titipan dan label PDF/link', () {
    final files = kbmMaterialFiles({
      'material_files': [
        {'name': 'materi.pdf', 'url': 'uploads/materi/materi.pdf'},
        {'name': 'dobel.pdf', 'url': 'uploads/materi/materi.pdf'},
      ],
    });
    expect(files, hasLength(1));
    expect(files.single['url'],
        'https://cbt.smksalafiyahsyafiiyah.sch.id/uploads/materi/materi.pdf');
    expect(kbmIsPdf('materi.pdf', ''), isTrue);
    expect(kbmOpenFileLabel('materi.pdf'), 'Lihat PDF');
    expect(kbmOpenFileLabel('foto.jpg'), 'Lihat Gambar');
    expect(kbmOpenFileLabel('tugas.docx'), 'Buka Berkas');
  });

  test('roster piket memakai id_guru, bukan id baris roster', () {
    // Bentuk persis respons /teacher/duty server: `id` baris roster,
    // `id_guru` id guru. Mengambil `id` membuat pengganti sah
    // ditolak server (kasus Rinda, 26 Des 2026).
    final duty = kbmDutyByWeekday({
      'day': 6,
      'roster': [
        {
          'id': 4,
          'id_guru': 13,
          'day': 2,
          'duty_note': 'Pendamping',
          'teacher_name': 'RINDA WAHYUNI, S.Pd',
        },
        {
          'id': 3,
          'id_guru': 8,
          'day': 2,
          'duty_note': 'Piket',
          'teacher_name': 'TAUFIQURRAHMAN, S.Sos',
        },
      ],
      'today_team': <dynamic>[],
      'assignments': <dynamic>[],
    });
    expect(duty[2]!.map((e) => e['id']), containsAll([13, 8]));
    expect(duty[2]!.map((e) => e['id']), isNot(contains(4)));
    expect(
        duty[2]!.firstWhere((e) => e['id'] == 13)['duty_role'], 'Pendamping');
    expect(duty[2]!.firstWhere((e) => e['id'] == 8)['duty_role'], 'Piket');
  });
}
