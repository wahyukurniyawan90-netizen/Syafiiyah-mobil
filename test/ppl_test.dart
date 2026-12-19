// Hub Peserta PPL: pratinjau contoh berlabel tidak overflow di
// 320/360/412dp skala huruf 1.0 & 1.3, modul + alur tampil.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/ppl_certificate.dart';
import 'package:safiyah_mobile/screens/ppl_screen.dart';
import 'package:safiyah_mobile/widgets/ppl_certificate_preview.dart';

void main() {
  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('PPL pratinjau ${width}dp skala $scale', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 900),
              textScaler: TextScaler.linear(scale),
            ),
            child: const PplScreen(previewSample: true),
          ),
        ));
        await tester.pump();
        expect(find.textContaining('PRATINJAU DATA CONTOH'), findsWidgets);
        await tester.scrollUntilVisible(find.text('Alur PPL di aplikasi'), 200,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(find.text('Alur PPL di aplikasi'), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Gulir sampai modul + daftar peserta contoh tampil.
        await tester.scrollUntilVisible(find.text('Sertifikat').last, 300,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(find.text('Jurnal Mingguan'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
            find.textContaining('Contoh: Siti'), 300,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(find.textContaining('Pembimbing'), findsWidgets);
        expect(tester.takeException(), isNull);
      });
    }
  }

  group('gerbang sertifikat PPL', () {
    final base = <String, dynamic>{
      'end_date': '2026-12-01',
      'journals_completed': true,
      'report_completed': true,
      'assessment_completed': true,
      'certificate_url': 'https://contoh.invalid/sertifikat.pdf',
    };
    test('tanpa persetujuan pamong sertifikat terkunci', () {
      final gate = PplCertificateGate.from(base, null, DateTime(2026, 12, 19));
      expect(gate.unlocked, isFalse);
      expect(gate.mentorApproved, isFalse);
      expect(gate.statusLabel, contains('guru pamong'));
    });
    test('pamong setuju saja belum cukup, tunggu kepsek', () {
      final gate = PplCertificateGate.from(
          {...base, 'mentor_approved_at': '2026-12-18T10:00:00'},
          null,
          DateTime(2026, 12, 19));
      expect(gate.unlocked, isFalse);
      expect(gate.statusLabel, contains('kepala sekolah'));
    });
    test('pamong + kepsek setuju baru terbuka', () {
      final gate = PplCertificateGate.from({
        ...base,
        'mentor_approved_at': '2026-12-18T10:00:00',
        'principal_approved_at': '2026-12-19T09:00:00',
      }, null, DateTime(2026, 12, 19));
      expect(gate.unlocked, isTrue);
      expect(gate.doneCount, gate.requirements.length);
    });
    test('pamong + delegasi aktif + disahkan delegasi terbuka', () {
      final gate = PplCertificateGate.from({
        ...base,
        'mentor_approved_at': '2026-12-18T10:00:00',
        'certificate_approval_delegated': true,
        'principal_delegated_to_name': 'Guru Pamong Contoh',
        'delegated_approved_at': '2026-12-19T08:00:00',
        'endorsed_by_name': 'Guru Pamong Contoh',
      }, null, DateTime(2026, 12, 19));
      expect(gate.unlocked, isTrue);
      expect(gate.endorsedViaDelegation, isTrue);
      expect(gate.endorsementLabel,
          contains('Disahkan atas delegasi Kepala Sekolah oleh'));
    });
    test('delegasi aktif saja belum cukup, tunggu pengesahan', () {
      final gate = PplCertificateGate.from({
        ...base,
        'mentor_approved_at': '2026-12-18T10:00:00',
        'certificate_approval_delegated': true,
        'principal_delegated_to_name': 'Guru Pamong Contoh',
      }, null, DateTime(2026, 12, 19));
      expect(gate.unlocked, isFalse);
      expect(gate.statusLabel, contains('Delegasi aktif'));
    });
    test('bypass diajukan/disetujui tanpa pengesahan tetap terkunci', () {
      for (final st in ['pending', 'approved', 'rejected']) {
        final gate = PplCertificateGate.from({
          ...base,
          'mentor_approved_at': '2026-12-18T10:00:00',
          'certificate_bypass_status': st,
          'certificate_bypass_reason': 'Kepala sekolah dinas luar kota',
        }, null, DateTime(2026, 12, 19));
        expect(gate.unlocked, isFalse, reason: st);
        expect(gate.principalApproved, isFalse, reason: st);
      }
      final pending = PplCertificateGate.from({
        ...base,
        'mentor_approved_at': '2026-12-18T10:00:00',
        'certificate_bypass_status': 'pending',
      }, null, DateTime(2026, 12, 19));
      expect(pending.bypassPending, isTrue);
      expect(pending.statusLabel, contains('Bypass diajukan'));
    });
    test('masa belum selesai tetap terkunci walau disetujui', () {
      final gate = PplCertificateGate.from({
        ...base,
        'end_date': '2027-02-28',
        'mentor_approved_at': '2026-12-18T10:00:00',
        'principal_approved_at': '2026-12-19T09:00:00',
      }, null, DateTime(2026, 12, 19));
      expect(gate.unlocked, isFalse);
    });
  });

  testWidgets('modul Sertifikat pratinjau: checklist terkunci', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: PplScreen(previewSample: true),
    ));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Sertifikat').last, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text('Sertifikat').last);
    await tester.pump(const Duration(milliseconds: 600));
    // Grid modul: pilih peserta dulu (bukan peserta pertama otomatis).
    expect(find.textContaining('Pilih Peserta'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    final peserta = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.textContaining('Contoh:'));
    expect(peserta, findsWidgets);
    await tester.tap(peserta.first);
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Sertifikat PPL'), findsWidgets);
    expect(find.text('Persetujuan kelulusan guru pamong'), findsOneWidget);
    expect(find.text('Pengesahan kepala sekolah / delegasi resmi'),
        findsOneWidget);
    expect(find.text('SERTIFIKAT'), findsOneWidget);
    expect(find.text('Sertifikat Terkunci'), findsOneWidget);
    expect(find.text('Cetak / Unduh Sertifikat'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pratinjau: Beri Tugas PPL form menunggu server', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: PplScreen(previewSample: true),
    ));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.scrollUntilVisible(find.textContaining('Contoh: Siti'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('Contoh: Siti').first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Beri Tugas PPL'), findsWidgets);
    expect(find.text('Persetujuan kelulusan guru pamong'), findsOneWidget);
    await tester.ensureVisible(find.text('Beri Tugas PPL').first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Beri Tugas PPL').first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Judul tugas *'), findsOneWidget);
    expect(find.textContaining('Tenggat'), findsWidgets);
    expect(find.text('Menunggu Server'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('sertifikat pratinjau ${width}dp skala $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 900),
              textScaler: TextScaler.linear(scale),
            ),
            child: const Scaffold(
              body: SingleChildScrollView(
                child: PplCertificatePreview(
                  preview: true,
                  participant: {
                    'name': 'Contoh: Siti Rahmawati',
                    'university': 'Universitas Contoh',
                    'major': 'Pendidikan Matematika',
                    'mentor_teacher_name': 'Guru Pamong Contoh',
                    'subject_name': 'Matematika',
                    'class_name': 'TKJ XI',
                    'start_date': '2026-12-01',
                    'end_date': '2027-02-28',
                    'final_score': 92,
                    'certificate_number': 'SERT/PPL/2027/CONTOH-001',
                    'verification_code': 'CONTOH-PRATINJAU',
                    'principal_name': 'Nama Kepala Sekolah',
                    'mentor_approved_at': '2027-03-01T09:00:00',
                    'certificate_approval_delegated': true,
                    'principal_delegated_to_name': 'Guru Pamong Contoh',
                    'delegated_approved_at': '2027-03-02T09:00:00',
                    'endorsed_by_name': 'Guru Pamong Contoh',
                    'period_completed': true,
                    'journals_completed': true,
                    'report_completed': true,
                    'assessment_completed': true,
                  },
                ),
              ),
            ),
          ),
        ));
        await tester.pump();
        expect(find.text('SERTIFIKAT'), findsOneWidget);
        expect(find.textContaining('PRATINJAU CONTOH'), findsOneWidget);
        expect(find.textContaining('Pindai QR untuk validasi'), findsOneWidget);
        expect(find.textContaining('Tanda tangan basah resmi'), findsOneWidget);
        expect(find.textContaining('Disahkan atas delegasi Kepala Sekolah'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
