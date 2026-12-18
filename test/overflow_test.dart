// Uji regresi anti-overflow (foto HP Sandi 2026-12-18):
// panel NIS/ID header siswa overflow 1.00px, grid Layanan Guru
// overflow 0.652px label 2 baris terpotong, kepsek juga overflow.
// Meniru persis ukuran ubin grid kompak (ikon 42 + label 9.5
// ruang aman 2 baris, Wrap tinggi mengikuti isi — bukan rasio
// tetap yang menyisakan ruang kosong) dan panel header (minHeight 58)
// pada lebar 320/360/412dp dan skala huruf 1.0 + 1.3.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _tile(String label) {
  return Builder(builder: (context) {
    final labelHeight = MediaQuery.textScalerOf(context).scale(9.5) * 1.15 * 2;
    return InkWell(
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.school_rounded,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(height: 5),
            SizedBox(
              height: labelHeight,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 9.5, fontWeight: FontWeight.w700, height: 1.15),
              ),
            ),
          ],
        ),
      ),
    );
  });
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
  final inner = width - 52;
  final cols = inner < 300 ? 3 : 5;
  final w = (inner - 8 * (cols - 1)) / cols;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 26),
    child: Wrap(
      spacing: 8,
      runSpacing: 10,
      children: [for (final l in labels) SizedBox(width: w, child: _tile(l))],
    ),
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
// Menu bawah pilihan C: bar lengkung minHeight 72, celah tengah 68
// untuk tombol tengah 60dp, label semua terlihat.
Widget _bottomNav() => Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 6),
      child: Row(children: [
        for (final l in ['Beranda', 'Jadwal']) Expanded(child: _navItem(l)),
        const SizedBox(width: 68),
        for (final l in ['Notifikasi', 'Profil']) Expanded(child: _navItem(l)),
      ]),
    );
Widget _navItem(String label) => Container(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.home_rounded, size: 22),
        const SizedBox(height: 3),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: 10.5, height: 1.15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Container(width: 14, height: 3, color: Colors.amber),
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

/// Komponen wali kelas (2026-12-18): baris Daftar Perhatian,
/// chip urutan/template WA, tombol sejajar Bagikan/Salin Ringkasan,
/// baris detail siswa flex 2:3.
Widget _waliComponents() => Column(children: [
      Row(children: [
        const Icon(Icons.person_search_rounded, size: 18),
        const SizedBox(width: 8),
        const Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Nama Siswa Yang Sangat Panjang Sekali',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
          Text(
              'Izin 3 • Sakit 5 • Alpa 12 — ketuk untuk detail & tindak lanjut',
              maxLines: 2,
              style: TextStyle(fontSize: 10.3)),
        ])),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: const Text('64.1%',
              style: TextStyle(fontSize: 9.8, fontWeight: FontWeight.w900)),
        ),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 7, runSpacing: 7, children: [
        ChoiceChip(
            label: const Text('Perlu Perhatian <90% (1)'),
            selected: true,
            onSelected: (_) {}),
        ChoiceChip(
            label: const Text('Hadir Terendah'),
            selected: false,
            onSelected: (_) {}),
        ChoiceChip(
            label: const Text('Tindak lanjut kehadiran'),
            selected: false,
            onSelected: (_) {}),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
            child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.share_rounded, size: 17),
                label: const Text('Bagikan Ringkasan',
                    maxLines: 1, overflow: TextOverflow.ellipsis))),
        const SizedBox(width: 8),
        Expanded(
            child: OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Salin Ringkasan',
                    maxLines: 1, overflow: TextOverflow.ellipsis))),
      ]),
      const SizedBox(height: 12),
      const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            flex: 2,
            child: Text('Hadir / Izin / Sakit / Alpa',
                style: TextStyle(fontSize: 11))),
        Expanded(
            flex: 3,
            child: Text('80 / 3 / 5 / 12',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800))),
      ]),
    ]);

/// Komponen dashboard admin (2026-12-18): header chip peran +
/// nama panjang + lonceng, baris Perlu Perhatian, KPI pengelolaan.
Widget _adminComponents() => Column(children: [
      Row(children: [
        Container(width: 50, height: 50, color: Colors.amber),
        const SizedBox(width: 11),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 6, runSpacing: 4, children: [
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: const Text('ADMINISTRATOR',
                    style:
                        TextStyle(fontSize: 9, fontWeight: FontWeight.w900))),
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: const Text('Pengelolaan Sekolah',
                    style:
                        TextStyle(fontSize: 9, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 5),
          const Text('Nama Administrator Sekolah Yang Panjang Sekali',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 17.5, fontWeight: FontWeight.w900, height: 1.15)),
          const Text('@administrator • Jumat, 18 Des 2026',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.3)),
        ])),
        const SizedBox(width: 8),
        Container(width: 42, height: 42, color: Colors.green),
      ]),
      const SizedBox(height: 12),
      Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(children: [
          Container(width: 34, height: 34, color: Colors.red),
          const SizedBox(width: 10),
          const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Sisa tagihan SPP Rp123.456.789',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 11.8, fontWeight: FontWeight.w900)),
                Text('Ketuk untuk rincian SPP per siswa dan pencatatan.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.3, height: 1.25)),
              ])),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, size: 20),
        ]),
      ),
      const SizedBox(height: 12),
      _grid(360),
    ]);


/// Komponen form Tambah Akun admin (2026-12-18): chip peran,
/// field kata sandi + ikon lihat, dropdown kelas, tombol kirim,
/// banner error server.
Widget _adminFormComponents() => Column(children: [
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (final l in ['Siswa', 'Guru', 'Wali Kelas', 'Kepala Sekolah', 'Admin'])
          ChoiceChip(label: Text(l), selected: l == 'Wali Kelas', onSelected: (_) {}),
      ]),
      const SizedBox(height: 12),
      TextFormField(
        obscureText: true,
        decoration: InputDecoration(
          labelText: 'Kata Sandi',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          isDense: true,
          prefixIcon: const Icon(Icons.lock_rounded, size: 19),
          suffixIcon: IconButton(
              onPressed: () {}, icon: const Icon(Icons.visibility_rounded)),
        ),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        value: '1',
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Kelas Wali',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          isDense: true,
        ),
        items: const [
          DropdownMenuItem(
              value: '1',
              child: Text('TKJ XI — Teknik Komputer dan Jaringan',
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (_) {},
      ),
      const SizedBox(height: 12),
      Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.all(11),
        child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline_rounded, size: 19),
              SizedBox(width: 8),
              Expanded(
                  child: Text(
                      'Username sudah dipakai pengguna lain, silakan ganti username akun ini.',
                      style: TextStyle(fontSize: 11.5, height: 1.3))),
            ]),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 50,
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {},
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('Buat Akun Kepala Sekolah',
              maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    ]);

// Komponen dashboard Orang Tua: pemilih anak (chip Wrap), KPI 4
// kolom, baris kontak WA/telepon sejajar, banner pratinjau.
Widget _parentComponents() => Column(children: [
      Wrap(spacing: 7, runSpacing: 7, children: [
        for (final label in ['Contoh Siswa Panjang • TKJ XI', 'Adik • TKJ X'])
          ChoiceChip(
            avatar: const Icon(Icons.school_rounded, size: 16),
            label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            selected: label.startsWith('Contoh'),
            onSelected: (_) {},
          ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 74),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.fact_check_rounded, size: 19),
                const SizedBox(height: 4),
                const Text('belum ada data',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900)),
                const Text('Hadir Hari Ini',
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9.5, height: 1.15)),
              ]),
            ),
          ),
        ],
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
            child: ElevatedButton.icon(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.chat_rounded, size: 18),
                label: const Text('WhatsApp',
                    maxLines: 1, overflow: TextOverflow.ellipsis))),
        const SizedBox(width: 8),
        Expanded(
            child: OutlinedButton.icon(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.call_rounded, size: 18),
                label: const Text('Telepon',
                    maxLines: 1, overflow: TextOverflow.ellipsis))),
      ]),
      const SizedBox(height: 12),
      // Baris alat pintar kini 4 ubin: Cari/Kalender/Pengingat/Bagikan.
      Row(children: [
        for (final label in ['Cari', 'Kalender', 'Pengingat', 'Bagikan']) ...[
          if (label != 'Cari') const SizedBox(width: 8),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.search_rounded, size: 18),
                const SizedBox(width: 6),
                Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w900))),
              ]),
            ),
          ),
        ],
      ]),
    ]);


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
        if (width == 412) {
          // Kompak: 12 menu/5 kolom = 3 baris mengikuti isi,
          // bukan rasio tetap lama (~286dp + ruang kosong).
          final gridHeight = tester.getSize(find.byType(Wrap)).height;
          expect(gridHeight, lessThan(265),
              reason: 'grid masih menyisakan ruang kosong: $gridHeight');
        }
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
                  _waliComponents(),
                  const SizedBox(height: 16),
                  _adminComponents(),
                  const SizedBox(height: 16),
                  _adminFormComponents(),
                  const SizedBox(height: 16),
                  _chipsAndDialog(),
                  const SizedBox(height: 16),
                  _parentComponents(),
                  const SizedBox(height: 16),
                  // Baris Profil "Ingatkan sebelum" (overflow kanan
                  // 53px di foto HP Sandi): Wrap + chip kompak.
                  Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Text('Ingatkan sebelum:',
                            style: TextStyle(fontSize: 11.4)),
                        for (final m in [5, 10, 15, 30])
                          ChoiceChip(
                            label: Text('$m mnt',
                                style: const TextStyle(fontSize: 11)),
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 2),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 6),
                            selected: m == 15,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {},
                          ),
                      ]),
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
