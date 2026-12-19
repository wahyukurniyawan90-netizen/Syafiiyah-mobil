// Audit menu 2026-12-19: komponen baru (chip filter, kartu
// notifikasi, dialog premium, baris detail admin) tidak overflow
// di 320/360/412dp skala huruf 1.0 & 1.3.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/widgets/premium_form.dart';

Widget _wrap(double width, double scale, Widget child) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: Scaffold(
        body: SizedBox(width: width, child: SingleChildScrollView(child: child)),
      ),
    ),
  );
}

Widget _chips() => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final o in ['Semua', 'Sudah dikumpulkan', 'Terlambat', 'Sudah dinilai'])
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(o, style: const TextStyle(fontSize: 11)),
              selected: o == 'Semua',
              onSelected: (_) {},
              visualDensity: VisualDensity.compact,
            ),
          ),
      ]),
    );

Widget _notifCard() => Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.campaign_rounded,
                  color: Colors.white, size: 18)),
          const SizedBox(width: 9),
          const Expanded(
              child: Text(
                  'Pengumuman libur semester dan pengambilan rapor wali murid',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
          const Icon(Icons.chevron_right_rounded, size: 18),
        ]),
        const SizedBox(height: 7),
        const Text('Pengumuman • Sab, 19 Des 2026 • 07.00 • Aula sekolah',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9.8, fontWeight: FontWeight.w700)),
      ]),
    );

Widget _detailRow() => const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
            flex: 2,
            child: Text('HP Orang Tua',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800))),
        SizedBox(width: 10),
        Expanded(
            flex: 3,
            child: Text('0812345678901234567890',
                style: TextStyle(fontSize: 11.5))),
      ],
    );

void main() {
  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('audit komponen ${width}dp skala $scale', (tester) async {
        await tester.pumpWidget(_wrap(
            width,
            scale,
            Column(children: [
              _chips(),
              const SizedBox(height: 8),
              _notifCard(),
              const SizedBox(height: 8),
              _detailRow(),
            ])));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('dialog premium audit tidak overflow 320dp skala 1.3',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
            size: Size(320, 800), textScaler: TextScaler.linear(1.3)),
        child: Scaffold(
          body: PremiumDialog(
            icon: Icons.person_add_alt_1_rounded,
            title: 'Buat Akun Ini?',
            subtitle: 'Periksa lagi sebelum dikirim ke server.',
            primaryLabel: 'Buat Akun',
            onPrimary: () {},
            child: const Text(
                'Nama Siswa Panjang Sekali (@username.panjang) sebagai Orang Tua - 3 anak terhubung.'),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
  });
}
