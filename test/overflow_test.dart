// Uji regresi anti-overflow (foto HP Sandi 2026-12-18):
// panel NIS/ID header siswa overflow 1.00px, grid Layanan Guru
// overflow 0.652px label 2 baris terpotong, kepsek juga overflow.
// Meniru persis ukuran ubin grid (ikon 42 + label 9.5/2 baris,
// childAspectRatio 0.72, 5 kolom) dan panel header (minHeight 58)
// pada lebar 320/360/412dp dan skala huruf 1.0 + 1.3.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _tile(String label) {
  return InkWell(
    onTap: () {},
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.green,
            borderRadius: BorderRadius.circular(16),
          ),
          child:
              const Icon(Icons.school_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              fontSize: 9.5, fontWeight: FontWeight.w700, height: 1.15),
        ),
      ],
    ),
  );
}

Widget _grid(double width) {
  const labels = [
    'Ruang Mengajar',
    'Materi Ajar',
    'Izin Siswa',
    'AI Guru',
    'Kelas Saya',
    'Pantau Sekolah',
    'Buat Pengumuman',
    'Jurnal Mengajar',
    'Laporan Kelas',
    'Pengguna',
    'Dokumen Siswa',
    'Versi Aplikasi',
  ];
  return GridView.count(
    crossAxisCount: width < 360 ? 3 : 5, // sama seperti grid asli
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 8,
    crossAxisSpacing: 8,
    childAspectRatio: 0.72,
    children: [for (final l in labels) _tile(l)],
  );
}

Widget _studentPanel() {
  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('NIS / ID', style: TextStyle(fontSize: 9.5, height: 1.15)),
                SizedBox(height: 2),
                Text('1234567890 • 2026/2027',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        height: 1.15)),
                Text('Semester Genap',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, height: 1.15)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.amber,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.badge_rounded, size: 20),
              SizedBox(height: 3),
              Text('Kartu Pelajar',
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      height: 1.15)),
            ],
          ),
        ),
      ],
    ),
  );
}

// --- Komponen utama semua peran (audit menyeluruh 2026-12-18) ---
Widget _bottomNav() => Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(children: [
        for (final l in ['Beranda', 'Jadwal']) Expanded(child: _navItem(l)),
        const SizedBox(width: 56),
        for (final l in ['Notifikasi', 'Profil']) Expanded(child: _navItem(l)),
      ]),
    );
Widget _navItem(String label) => Container(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: const Icon(Icons.home_rounded, size: 21)),
        const SizedBox(height: 2),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
      ]),
    );
Widget _liveColumn() => Column(children: [
      Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          child: const Text('TKJ XII',
              maxLines: 1,
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900))),
      ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 30),
          child: const Text('Administrasi Infrastruktur Jaringan',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 9.8, fontWeight: FontWeight.w900, height: 1.15))),
      ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 26),
          child: const Text('WAHYU KURNIYAWAN, S.Kom',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 8.5, fontWeight: FontWeight.w700, height: 1.15))),
      ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 24),
          child: const Text('Jam ke-1-2\n07:00–08:30',
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                  fontSize: 8, fontWeight: FontWeight.w800, height: 1.15))),
    ]);
Widget _kpiRow() => Row(children: [
      for (final l in [
        'Pengumuman Aktif',
        'Agenda Depan',
        'Error Hari Ini',
        'Versi Aplikasi'
      ]) ...[
        Expanded(
            child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                child: Column(children: [
                  const Icon(Icons.campaign_rounded, size: 20),
                  const SizedBox(height: 6),
                  const Text('2.5.0+250',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  Text(l,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, height: 1.15)),
                ]))),
        const SizedBox(width: 8),
      ]
    ]);
Widget _profileRow() =>
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Expanded(
          flex: 2,
          child: Text('Status Kepegawaian', style: TextStyle(fontSize: 11))),
      const Expanded(
          flex: 3,
          child: Text('Guru Tetap Yayasan — aktif mengajar',
              style: TextStyle(fontSize: 11.6, fontWeight: FontWeight.w700))),
    ]);
Widget _calendarRow() => Row(children: [
      for (var d = 28; d <= 31; d++)
        Expanded(
            child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                margin: const EdgeInsets.all(1.5),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$d',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      Container(width: 5, height: 5, color: Colors.amber),
                    ]))),
      for (var d = 1; d <= 3; d++)
        Expanded(
            child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                margin: const EdgeInsets.all(1.5),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('$d',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w800)),
                      Container(width: 5, height: 5, color: Colors.amber),
                    ]))),
    ]);
Widget _threeButtons() => Row(children: [
      Expanded(
          child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.chat_rounded, size: 16),
              label: const Text('WhatsApp Ortu',
                  maxLines: 1, overflow: TextOverflow.ellipsis))),
      const SizedBox(width: 7),
      Expanded(
          child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.call_rounded, size: 16),
              label: const Text('Telepon',
                  maxLines: 1, overflow: TextOverflow.ellipsis))),
      const SizedBox(width: 7),
      Expanded(
          child: OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.note_alt_rounded, size: 16),
              label: const Text('Catatan',
                  maxLines: 1, overflow: TextOverflow.ellipsis))),
    ]);
Widget _chipsAndDialog() => Column(children: [
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (final l in [
          'Semua Kelas',
          'Berlangsung Sekarang',
          'Akan Datang',
          'Selesai',
          'Pengumuman Sekolah'
        ])
          ChoiceChip(label: Text(l), selected: false, onSelected: (_) {}),
      ]),
      const SizedBox(height: 12),
      AlertDialog(
        title: const Row(children: [
          Icon(Icons.check_circle_rounded, size: 28),
          SizedBox(width: 8),
          Expanded(child: Text('Presensi Berhasil')),
        ]),
        content: const Text(
            'Presensi KBM Administrasi Infrastruktur Jaringan kelas TKJ XII berhasil dicatat.'),
        actions: [
          TextButton(onPressed: () {}, child: const Text('Scan Ulang')),
          ElevatedButton(onPressed: () {}, child: const Text('Selesai')),
        ],
      ),
    ]);
Widget _semangatStrip() => Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      child: Row(children: [
        Container(width: 30, height: 30, color: Colors.amber),
        const SizedBox(width: 10),
        const Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
              Text('Semangat Mendampingi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      height: 1.15)),
              Text(
                  'Dampingi setiap anak dengan sabar, karena prosesnya adalah bagian dari hasil.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.3, height: 1.25)),
            ])),
      ]),
    );

void main() {
  for (final width in [320.0, 360.0, 412.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('grid+panel tanpa overflow lebar $width skala $scale',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 900),
                textScaler: TextScaler.linear(scale),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _studentPanel(),
                      const SizedBox(height: 16),
                      _grid(width)
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull,
            reason: 'overflow pada lebar $width skala huruf $scale');
      });
    }
  }

  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('komponen semua peran tanpa overflow lebar $width skala 1.3',
        (tester) async {
      tester.view.physicalSize = Size(width, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 1400),
              textScaler: const TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  _bottomNav(),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: _liveColumn()),
                    Expanded(child: _liveColumn()),
                    Expanded(child: _liveColumn()),
                  ]),
                  const SizedBox(height: 16),
                  _kpiRow(),
                  const SizedBox(height: 16),
                  _profileRow(),
                  const SizedBox(height: 16),
                  _calendarRow(),
                  const SizedBox(height: 16),
                  _threeButtons(),
                  const SizedBox(height: 16),
                  _semangatStrip(),
                  const SizedBox(height: 16),
                  _chipsAndDialog(),
                ]),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull,
          reason: 'overflow komponen lebar $width skala huruf 1.3');
    });
  }
}
