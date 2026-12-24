import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:safiyah_mobile/core/app_theme.dart';
import 'package:safiyah_mobile/screens/belajar_mandiri_screen.dart';
import 'package:safiyah_mobile/screens/menu_registry.dart';

/// Tes render Belajar Mandiri dengan DATA CONTOH (initialData),
/// tanpa server. Screenshot golden dari file ini adalah contoh
/// tampilan, bukan data asli dari HP/server Sandi.

const _catalog = [
  {
    'subject_id': 9,
    'name': 'Administrasi Infrastruktur Jaringan',
    'code': 'AIJ',
    'teacher_name': 'Wahyu Kurniyawan',
    'total_bab': 4,
    'bab_selesai': 1,
    'progress_pct': 25,
  },
  {
    'subject_id': 7,
    'name': 'Teknologi Jaringan Komputer',
    'code': 'TJKN',
    'teacher_name': 'Wahyu Kurniyawan',
    'total_bab': 6,
    'bab_selesai': 3,
    'progress_pct': 50,
  },
  {
    'subject_id': 3,
    'name': 'Pendidikan Agama Islam',
    'code': 'PAI',
    'teacher_name': 'Guru PAI',
    'total_bab': 5,
    'bab_selesai': 0,
    'progress_pct': 0,
  },
];

const _subjectDetail = {
  'subject_id': 9,
  'subject_name': 'Administrasi Infrastruktur Jaringan',
  'class_id': 2,
  'total_bab': 4,
  'bab_selesai': 1,
  'progress_pct': 25,
  'chapters': [
    {
      'id': 101,
      'judul_bab': 'Bab 1 — Pengenalan Jaringan Komputer',
      'description': 'Jenis jaringan, perangkat, dan topologi dasar.',
      'order': 1,
      'kkm_kuis': 75,
      'lock_mode': 0,
      'is_unlocked': true,
      'lock_reason': '',
      'is_passed': true,
      'best_nilai': 88,
      'attempt_count': 1,
      'materials': [
        {
          'id': 1001,
          'title': 'Apa itu jaringan komputer',
          'body': 'Jaringan komputer menghubungkan dua perangkat '
              'atau lebih supaya bisa berbagi data.',
          'order': 1,
          'is_completed': true,
        },
      ],
      'questions': [
        {
          'id': 2001,
          'question': 'Perangkat untuk menghubungkan banyak komputer '
              'dalam satu ruangan adalah…',
          'options': {
            'a': 'Switch',
            'b': 'Printer',
            'c': 'Monitor',
            'd': 'Keyboard',
          },
          'order': 1,
        },
      ],
    },
    {
      'id': 102,
      'judul_bab': 'Bab 2 — Pengkabelan UTP dan RJ-45',
      'description': 'Susunan kabel straight dan cross, crimping, '
          'dan pengujian kabel.',
      'order': 2,
      'kkm_kuis': 75,
      'lock_mode': 0,
      'is_unlocked': true,
      'lock_reason': '',
      'is_passed': false,
      'best_nilai': null,
      'attempt_count': 0,
      'materials': [
        {
          'id': 1002,
          'title': 'Susunan kabel straight dan cross',
          'body': 'Kabel straight memakai susunan T568B di kedua '
              'ujung dan dipakai menghubungkan komputer ke switch.\n\n'
              'Kabel cross memakai T568A di satu ujung dan T568B di '
              'ujung lain, dipakai menghubungkan dua komputer langsung.',
          'order': 1,
          'is_completed': true,
        },
        {
          'id': 1003,
          'title': 'Crimping dan menguji kabel dengan LAN tester',
          'body': 'Kupas jaket kabel secukupnya, urutkan warna, '
              'masukkan ke konektor RJ-45 sampai mentok, lalu tekan '
              'dengan tang crimping.\n\nSesudah itu uji dengan LAN '
              'tester: semua lampu harus menyala berurutan.',
          'order': 2,
          'is_completed': false,
        },
      ],
      'questions': [
        {
          'id': 2002,
          'question': 'Kabel straight dipakai menghubungkan…',
          'options': {
            'a': 'Komputer ke switch',
            'b': 'Dua komputer langsung',
            'c': 'Komputer ke printer saja',
            'd': 'Switch ke monitor',
          },
          'order': 1,
        },
        {
          'id': 2003,
          'question': 'Urutan warna pertama pada standar T568B adalah…',
          'options': {
            'a': 'Putih hijau',
            'b': 'Putih oranye',
            'c': 'Biru',
            'd': 'Cokelat',
          },
          'order': 2,
        },
        {
          'id': 2004,
          'question': 'Alat untuk memasang konektor RJ-45 adalah…',
          'options': {
            'a': 'Obeng',
            'b': 'Tang crimping',
            'c': 'Solder',
            'd': 'Multimeter',
          },
          'order': 3,
        },
        {
          'id': 2005,
          'question': 'Hasil uji LAN tester yang benar adalah…',
          'options': {
            'a': 'Semua lampu mati',
            'b': 'Satu lampu menyala',
            'c': 'Lampu menyala berurutan 1 sampai 8',
            'd': 'Lampu berkedip acak',
          },
          'order': 4,
        },
      ],
    },
    {
      'id': 103,
      'judul_bab': 'Bab 3 — Konfigurasi IP Address',
      'description': 'Alamat IP, subnet mask, dan gateway.',
      'order': 3,
      'kkm_kuis': 75,
      'lock_mode': 0,
      'is_unlocked': false,
      'lock_reason': 'Luluskan Bab 2 dulu (nilai kuis minimal 75) '
          'untuk membuka bab ini.',
      'is_passed': false,
      'best_nilai': null,
      'attempt_count': 0,
      'materials': [],
      'questions': [],
    },
    {
      'id': 104,
      'judul_bab': 'Bab 4 — DHCP dan DNS',
      'description': 'Pembagian alamat otomatis dan nama domain.',
      'order': 4,
      'kkm_kuis': 75,
      'lock_mode': 0,
      'is_unlocked': false,
      'lock_reason': 'Luluskan Bab 3 dulu untuk membuka bab ini.',
      'is_passed': false,
      'best_nilai': null,
      'attempt_count': 0,
      'materials': [],
      'questions': [],
    },
  ],
};

const _quizResult = {
  'chapter_id': 102,
  'nilai': 75,
  'benar': 3,
  'salah': 1,
  'total_soal': 4,
  'kkm': 75,
  'is_lulus': true,
  'status_lulus': 1,
  'attempt_ke': 1,
  'details': [
    {
      'question_id': 2002,
      'answer': 'a',
      'correct_answer': 'a',
      'is_correct': true,
      'explanation': 'Perangkat berbeda jenis memakai kabel straight.',
    },
    {
      'question_id': 2003,
      'answer': 'b',
      'correct_answer': 'b',
      'is_correct': true,
      'explanation': 'T568B dimulai putih oranye, oranye.',
    },
    {
      'question_id': 2004,
      'answer': 'b',
      'correct_answer': 'b',
      'is_correct': true,
      'explanation': 'Tang crimping menekan konektor RJ-45.',
    },
    {
      'question_id': 2005,
      'answer': 'b',
      'correct_answer': 'c',
      'is_correct': false,
      'explanation': 'Semua lampu LAN tester menyala berurutan 1-8.',
    },
  ],
};

const _workspace = {
  'pairs': [
    {
      'class_id': 2,
      'class_name': 'TKJ XI',
      'subject_id': 9,
      'subject_name': 'Administrasi Infrastruktur Jaringan',
      'subject_code': 'AIJ',
    },
    {
      'class_id': 3,
      'class_name': 'TKJ XII',
      'subject_id': 9,
      'subject_name': 'Administrasi Infrastruktur Jaringan',
      'subject_code': 'AIJ',
    },
    {
      'class_id': 1,
      'class_name': 'TKJ X',
      'subject_id': 7,
      'subject_name': 'Teknologi Jaringan Komputer',
      'subject_code': 'TJKN',
    },
  ],
  'chapters': [
    {
      'id': 101,
      'class_id': 2,
      'class_name': 'TKJ XI',
      'subject_id': 9,
      'subject_name': 'Administrasi Infrastruktur Jaringan',
      'judul_bab': 'Bab 1 — Pengenalan Jaringan Komputer',
      'description': 'Jenis jaringan, perangkat, dan topologi dasar.',
      'order': 1,
      'kkm_kuis': 75,
      'lock_mode': 0,
      'total_materi': 2,
      'total_soal': 5,
      'siswa_lulus': 21,
      'materials': [
        {
          'id': 1001,
          'title': 'Apa itu jaringan komputer',
          'body': 'Jaringan komputer menghubungkan dua perangkat '
              'atau lebih supaya bisa berbagi data.',
          'order': 1,
        },
        {
          'id': 1004,
          'title': 'Topologi star, bus, dan ring',
          'body': 'Topologi star memakai switch di tengah.',
          'order': 2,
        },
      ],
      'questions': [
        {
          'id': 2001,
          'question': 'Perangkat untuk menghubungkan banyak komputer '
              'dalam satu ruangan adalah…',
          'options': {
            'a': 'Switch',
            'b': 'Printer',
            'c': 'Monitor',
            'd': 'Keyboard',
          },
          'kunci': 'a',
          'pembahasan': 'Switch menghubungkan perangkat dalam LAN.',
          'order': 1,
        },
      ],
    },
    {
      'id': 102,
      'class_id': 2,
      'class_name': 'TKJ XI',
      'subject_id': 9,
      'subject_name': 'Administrasi Infrastruktur Jaringan',
      'judul_bab': 'Bab 2 — Pengkabelan UTP dan RJ-45',
      'description': 'Susunan kabel straight dan cross, crimping, '
          'dan pengujian kabel.',
      'order': 2,
      'kkm_kuis': 75,
      'lock_mode': 0,
      'total_materi': 2,
      'total_soal': 4,
      'siswa_lulus': 9,
      'materials': [
        {
          'id': 1002,
          'title': 'Susunan kabel straight dan cross',
          'body': 'Kabel straight memakai susunan T568B di kedua ujung.',
          'order': 1,
        },
        {
          'id': 1003,
          'title': 'Crimping dan menguji kabel dengan LAN tester',
          'body': 'Uji kabel dengan LAN tester sampai semua lampu '
              'menyala berurutan.',
          'order': 2,
        },
      ],
      'questions': [
        {
          'id': 2002,
          'question': 'Kabel straight dipakai menghubungkan…',
          'options': {
            'a': 'Komputer ke switch',
            'b': 'Dua komputer langsung',
            'c': 'Komputer ke printer saja',
            'd': 'Switch ke monitor',
          },
          'kunci': 'a',
          'pembahasan': 'Perangkat berbeda jenis memakai kabel straight.',
          'order': 1,
        },
        {
          'id': 2003,
          'question': 'Urutan warna pertama pada standar T568B adalah…',
          'options': {
            'a': 'Putih hijau',
            'b': 'Putih oranye',
            'c': 'Biru',
            'd': 'Cokelat',
          },
          'kunci': 'b',
          'pembahasan': 'T568B dimulai putih oranye, oranye.',
          'order': 2,
        },
      ],
    },
    {
      'id': 105,
      'class_id': 3,
      'class_name': 'TKJ XII',
      'subject_id': 9,
      'subject_name': 'Administrasi Infrastruktur Jaringan',
      'judul_bab': 'Bab 1 — Routing Dasar',
      'description': 'Konsep routing statis.',
      'order': 1,
      'kkm_kuis': 78,
      'lock_mode': 2,
      'total_materi': 1,
      'total_soal': 3,
      'siswa_lulus': 4,
      'materials': [],
      'questions': [],
    },
  ],
};

const _monitor = {
  'summary': {
    'total_students': 28,
    'class_avg_progress': 62,
    'siswa_tuntas': 11,
    'siswa_belum_tuntas': 17,
  },
  'chapters': [
    {
      'chapter_id': 101,
      'title': 'Bab 1 — Pengenalan Jaringan Komputer',
      'kkm': 75,
      'total_materi': 2,
      'siswa_lulus': 21,
      'total_siswa': 28,
    },
    {
      'chapter_id': 102,
      'title': 'Bab 2 — Pengkabelan UTP dan RJ-45',
      'kkm': 75,
      'total_materi': 2,
      'siswa_lulus': 9,
      'total_siswa': 28,
    },
  ],
  'students': [
    {
      'id': 501,
      'name': 'Ahmad Rizki',
      'nis': '2324101',
      'progress_pct': 100,
      'chapters': [
        {
          'chapter_id': 101,
          'materi_done': 2,
          'total_materi': 2,
          'best_nilai': 92,
          'lulus': true,
          'attempt': 1,
        },
        {
          'chapter_id': 102,
          'materi_done': 2,
          'total_materi': 2,
          'best_nilai': 85,
          'lulus': true,
          'attempt': 2,
        },
      ],
    },
    {
      'id': 502,
      'name': 'Siti Nurhaliza',
      'nis': '2324102',
      'progress_pct': 75,
      'chapters': [
        {
          'chapter_id': 101,
          'materi_done': 2,
          'total_materi': 2,
          'best_nilai': 88,
          'lulus': true,
          'attempt': 1,
        },
        {
          'chapter_id': 102,
          'materi_done': 1,
          'total_materi': 2,
          'best_nilai': null,
          'lulus': false,
          'attempt': 0,
        },
      ],
    },
    {
      'id': 503,
      'name': 'Mohammad Fajar',
      'nis': '2324103',
      'progress_pct': 40,
      'chapters': [
        {
          'chapter_id': 101,
          'materi_done': 2,
          'total_materi': 2,
          'best_nilai': 65,
          'lulus': false,
          'attempt': 2,
        },
        {
          'chapter_id': 102,
          'materi_done': 0,
          'total_materi': 2,
          'best_nilai': null,
          'lulus': false,
          'attempt': 0,
        },
      ],
    },
    {
      'id': 504,
      'name': 'Dewi Lestari',
      'nis': '2324104',
      'progress_pct': 15,
      'chapters': [
        {
          'chapter_id': 101,
          'materi_done': 1,
          'total_materi': 2,
          'best_nilai': null,
          'lulus': false,
          'attempt': 0,
        },
        {
          'chapter_id': 102,
          'materi_done': 0,
          'total_materi': 2,
          'best_nilai': null,
          'lulus': false,
          'attempt': 0,
        },
      ],
    },
  ],
};

const _aiDrafts = {
  'bab': {
    'title': 'Bab 3 — Konfigurasi IP Address',
    'description': 'Alamat IP, subnet mask, dan gateway.',
    'icon': 'network',
    'materials': [
      {
        'title': 'Mengenal alamat IP',
        'body': 'Alamat IP adalah identitas perangkat di jaringan.',
        'duration_minutes': 10,
      },
    ],
    'questions': [
      {
        'question': 'Alamat IP versi 4 terdiri dari berapa bit?',
        'options': {
          'a': '16 bit',
          'b': '32 bit',
          'c': '64 bit',
          'd': '128 bit'
        },
        'answer': 'b',
        'explanation': 'IPv4 memakai 32 bit.',
      },
    ],
  },
  'materi': {
    'title': 'Mengenal alamat IP dan subnet mask',
    'body': 'Alamat IP adalah identitas perangkat di jaringan. '
        'Subnet mask menentukan bagian jaringan dan bagian host.',
    'duration_minutes': 10,
  },
  'soal': {
    'questions': [
      {
        'question': 'Alamat IP versi 4 terdiri dari berapa bit?',
        'options': {
          'a': '16 bit',
          'b': '32 bit',
          'c': '64 bit',
          'd': '128 bit'
        },
        'answer': 'b',
        'explanation': 'IPv4 memakai 32 bit, ditulis empat kelompok angka.',
      },
      {
        'question': 'Subnet mask kelas C yang umum adalah…',
        'options': {
          'a': '255.0.0.0',
          'b': '255.255.0.0',
          'c': '255.255.255.0',
          'd': '255.255.255.255',
        },
        'answer': 'c',
        'explanation': 'Kelas C memakai 24 bit jaringan.',
      },
    ],
  },
};

Widget _app({required bool teacher}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.emeraldDeep,
            primary: AppColors.emeraldDeep,
            secondary: AppColors.goldMain,
            surface: AppColors.cardWhite),
        scaffoldBackgroundColor: AppColors.surfaceBg,
      ),
      home: BelajarMandiriScreen(
        teacherMode: teacher,
        initialData: teacher
            ? const {
                'workspace': _workspace,
                'monitor': _monitor,
                'aiDrafts': _aiDrafts,
              }
            : const {
                'catalog': _catalog,
                'subjectDetail': _subjectDetail,
                'quizResult': _quizResult,
              },
      ),
    );

void _setSize(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Gulir daftar teratas (rute di bawahnya juga punya Scrollable).
Future<void> _scrollTo(WidgetTester tester, Finder finder, double delta) =>
    tester.scrollUntilVisible(finder, delta,
        scrollable: find.byType(Scrollable).last);

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    const dir =
        '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/material_fonts';
    for (final (family, file) in [
      ('Roboto', 'Roboto-Regular.ttf'),
      ('Roboto', 'Roboto-Bold.ttf'),
      ('Roboto', 'Roboto-Black.ttf'),
      ('Roboto', 'Roboto-Medium.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final loader = FontLoader(family)
        ..addFont(Future.value(
            ByteData.sublistView(File('$dir/$file').readAsBytesSync())));
      await loader.load();
    }
  });

  testWidgets('siswa 412: katalog, bab terkunci, materi, kuis lulus',
      (tester) async {
    _setSize(tester, 412, 915);
    await tester.pumpWidget(_app(teacher: false));
    await _pump(tester);
    expect(find.text('Belajar Mandiri'), findsOneWidget);
    expect(find.textContaining('Administrasi Infrastruktur'), findsOneWidget);
    expect(find.text('1 dari 4 bab lulus'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(BelajarMandiriScreen),
        matchesGoldenFile('goldens/belajar-mandiri-siswa.png'));

    // Buka mapel AIJ: bab lulus, terbuka, dan terkunci tampil.
    await tester.tap(find.textContaining('Administrasi Infrastruktur'));
    await _pump(tester);
    expect(find.textContaining('Bab 1 — Pengenalan'), findsOneWidget);
    expect(find.textContaining('Lulus • nilai 88'), findsOneWidget);
    expect(find.text('Terkunci'), findsNWidgets(2));
    expect(find.textContaining('Luluskan Bab 2 dulu'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/belajar-mandiri-siswa-bab.png'));

    // Bab terkunci tidak bisa dibuka.
    await tester.tap(find.textContaining('Bab 3 — Konfigurasi'));
    await _pump(tester);
    expect(find.textContaining('Bab 3 — Konfigurasi'), findsOneWidget);

    // Bab 2: baca materi belum selesai lalu tandai selesai.
    await tester.tap(find.textContaining('Bab 2 — Pengkabelan'));
    await _pump(tester);
    expect(find.text('Baca materinya'), findsOneWidget);
    expect(find.text('Mulai Kuis'), findsOneWidget);
    await tester.tap(find.textContaining('Crimping dan menguji'));
    await _pump(tester);
    expect(find.text('Tandai Selesai'), findsOneWidget);
    await tester.tap(find.text('Tandai Selesai'));
    await _pump(tester);
    expect(find.text('Sudah Selesai'), findsOneWidget);
    await tester.pageBack();
    await _pump(tester);
    expect(find.text('2 dari 2 materi selesai'), findsOneWidget);

    // Kuis: jawab semua soal lalu kirim, hasil lulus tampil.
    await _scrollTo(tester, find.text('Mulai Kuis'), 200);
    await tester.tap(find.text('Mulai Kuis'));
    await _pump(tester);
    expect(find.textContaining('Sudah dijawab 0 dari 4 soal'), findsOneWidget);
    for (final option in [
      'Komputer ke switch',
      'Putih oranye',
      'Tang crimping',
      'Lampu menyala berurutan 1 sampai 8',
    ]) {
      await _scrollTo(tester, find.text(option), 150);
      await tester.ensureVisible(find.text(option));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(option));
      await tester.pump(const Duration(milliseconds: 200));
    }
    // Snackbar materi selesai jangan menutupi tombol bawah.
    await tester.pump(const Duration(seconds: 5));
    await _scrollTo(tester, find.text('Kirim Jawaban'), 400);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -250));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Kirim Jawaban'));
    await _pump(tester);
    await _scrollTo(tester, find.textContaining('Lulus! Kerja bagus'), -300);
    expect(find.textContaining('Lulus! Kerja bagus'), findsOneWidget);
    expect(find.text('75'), findsOneWidget);
    expect(find.textContaining('Benar 3/4'), findsOneWidget);
    await _scrollTo(tester, find.text('Pembahasan'), 300);
    expect(find.text('Pembahasan'), findsOneWidget);
    expect(find.textContaining('Kunci: C'), findsOneWidget);
    await _scrollTo(tester, find.text('Kembali ke Bab'), 300);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Kembali ke Bab'));
    await _pump(tester);
    expect(find.textContaining('Sudah lulus'), findsOneWidget);
  });

  testWidgets('siswa 320 tanpa overflow', (tester) async {
    _setSize(tester, 320, 700);
    await tester.pumpWidget(_app(teacher: false));
    await _pump(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Administrasi Infrastruktur'));
    await _pump(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Bab 2 — Pengkabelan'));
    await _pump(tester);
    expect(tester.takeException(), isNull);
    await _scrollTo(tester, find.text('Mulai Kuis'), 200);
    await tester.tap(find.text('Mulai Kuis'));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guru 412: buat materi, editor bab, draf AI, pantau anak',
      (tester) async {
    _setSize(tester, 412, 915);
    await tester.pumpWidget(_app(teacher: true));
    await _pump(tester);
    expect(find.text('Belajar Mandiri Guru'), findsOneWidget);
    expect(find.text('Buat Materi'), findsOneWidget);
    expect(find.text('Pantau Anak'), findsOneWidget);
    expect(find.text('Bab Baru'), findsOneWidget);
    expect(find.textContaining('Bab 2 — Pengkabelan'), findsOneWidget);
    // Bab kelas lain tidak ikut tampil di pasangan terpilih.
    expect(find.textContaining('Routing Dasar'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(find.byType(BelajarMandiriScreen),
        matchesGoldenFile('goldens/belajar-mandiri-guru.png'));

    // Ketuk bab: editor materi + soal dengan kunci tampil.
    await tester.tap(find.textContaining('Bab 2 — Pengkabelan'));
    await _pump(tester);
    expect(find.text('Tambah Materi'), findsOneWidget);
    expect(find.text('Tambah Soal'), findsOneWidget);
    expect(find.textContaining('Kunci A:'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Tambah soal dibantu draf AI: form terisi untuk diperiksa.
    await _scrollTo(tester, find.text('Tambah Soal'), 200);
    await tester.tap(find.text('Tambah Soal'));
    await _pump(tester);
    expect(find.text('Buatkan Draf AI'), findsOneWidget);
    await tester.tap(find.text('Buatkan Draf AI'));
    await _pump(tester);
    expect(find.text('Buatkan Draf'), findsOneWidget);
    await tester.tap(find.text('Buatkan Draf'));
    await _pump(tester);
    expect(find.textContaining('Alamat IP versi 4'), findsOneWidget);
    expect(find.text('32 bit'), findsOneWidget);
    await _scrollTo(tester, find.textContaining('1 soal lain'), 300);
    expect(find.textContaining('1 soal lain'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await _pump(tester);
    await tester.pageBack();
    await _pump(tester);

    // Tab Pantau Anak: ringkasan + daftar siswa.
    await tester.tap(find.text('Pantau Anak'));
    await _pump(tester);
    expect(find.text('28'), findsOneWidget);
    expect(find.text('62%'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);
    expect(find.text('Siswa tuntas semua bab'), findsOneWidget);
    expect(find.text('Ahmad Rizki'), findsOneWidget);
    expect(find.text('Siti Nurhaliza'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Snackbar draf AI jangan ikut ke screenshot.
    await tester.pump(const Duration(seconds: 5));
    await expectLater(find.byType(BelajarMandiriScreen),
        matchesGoldenFile('goldens/belajar-mandiri-guru-pantau.png'));

    // Rincian satu anak per bab.
    await tester.tap(find.text('Siti Nurhaliza'));
    await _pump(tester);
    expect(find.textContaining('Materi 2/2 selesai'), findsOneWidget);
    expect(find.textContaining('Materi 1/2 selesai'), findsOneWidget);
    expect(find.text('Lulus'), findsOneWidget);
    expect(find.text('Belum lulus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guru 320 tanpa overflow', (tester) async {
    _setSize(tester, 320, 700);
    await tester.pumpWidget(_app(teacher: true));
    await _pump(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.textContaining('Bab 1 — Pengenalan'));
    await _pump(tester);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await _pump(tester);
    await tester.tap(find.text('Pantau Anak'));
    await _pump(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Ahmad Rizki'));
    await _pump(tester);
    expect(tester.takeException(), isNull);
  });

  test('registri Pencarian Cepat: siswa dan guru terpisah', () {
    final student = MenuRegistry.entriesFor(const MenuAccess(role: 'siswa'));
    final teacher = MenuRegistry.entriesFor(const MenuAccess(role: 'guru'));
    final admin = MenuRegistry.entriesFor(const MenuAccess(role: 'admin'));
    expect(student.map((f) => f.id), contains('belajar_mandiri_siswa'));
    expect(student.map((f) => f.id), isNot(contains('belajar_mandiri_guru')));
    expect(teacher.map((f) => f.id), contains('belajar_mandiri_guru'));
    expect(teacher.map((f) => f.id), isNot(contains('belajar_mandiri_siswa')));
    expect(admin.map((f) => f.id), contains('belajar_mandiri_guru'));
    final entry = student.firstWhere((f) => f.id == 'belajar_mandiri_siswa');
    expect(entry.matches('belajar mandiri kuis'), isTrue);
    expect(entry.matches('bab progress'), isTrue);
  });
}
