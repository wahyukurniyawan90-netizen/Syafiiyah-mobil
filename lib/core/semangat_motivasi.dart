/// Kata motivasi strip "Semangat ..." di bawah header dashboard.
///
/// Beda per peran (siswa, guru, wali kelas, kepala sekolah, admin):
/// tiap peran punya daftar kalimat khasnya sendiri, tidak dicampur.
/// Acak per orang juga: benihnya id/username pengguna + tanggal +
/// blok jam, jadi siswa yang login pada hari/jam yang sama kalimatnya
/// beda satu sama lain, guru sesama guru juga beda, tetap khusus
/// perannya. Kalimat berganti tiap 3 jam dan tiap hari.
class SemangatMotivasi {
  SemangatMotivasi._();

  static const String siswa = 'siswa';
  static const String guru = 'guru';
  static const String waliKelas = 'wali_kelas';
  static const String kepalaSekolah = 'kepala_sekolah';
  static const String admin = 'admin';
  static const String orangTua = 'orang_tua';

  static const Map<String, String> _titles = {
    siswa: 'Semangat Belajar',
    guru: 'Semangat Mengajar',
    waliKelas: 'Semangat Mendampingi',
    kepalaSekolah: 'Semangat Memimpin',
    admin: 'Semangat Mengelola',
    orangTua: 'Semangat Mendampingi Anak',
  };

  static const Map<String, List<String>> _quotes = {
    siswa: [
      'Keberanian bertanya adalah awal dari pemahaman yang lebih dalam.',
      'Sedikit demi sedikit, lama-lama menjadi bukit ilmu.',
      'Disiplin hari ini adalah kunci keberhasilan esok hari.',
      'Belajar dengan ikhlas, hasilnya berkah dan bermanfaat.',
      'Jangan takut salah, dari salah kita belajar menjadi benar.',
      'Waktu adalah amanah, gunakan untuk hal yang bermanfaat.',
      'Kesabaran dalam belajar akan berbuah manis pada waktunya.',
      'Hafalan yang dijaga tiap hari lebih kuat daripada dikejar semalam.',
      'Catatan rapi hari ini memudahkanmu saat ujian nanti.',
      'Bertanya pada guru bukan tanda lemah, tapi tanda ingin maju.',
      'Satu halaman yang dipahami lebih baik dari sepuluh yang dilupakan.',
      'Datang tepat waktu adalah adab pertama seorang penuntut ilmu.',
      'Tugas yang dikerjakan sendiri melatih jujur dan percaya diri.',
      'Teman yang baik mengajakmu belajar, bukan mengajak lalai.',
      'Ulangi pelajaran sebelum tidur, ingatanmu akan lebih melekat.',
      'Nilai bagus lahir dari usaha kecil yang tidak pernah putus.',
      'Jaga adab kepada guru, ilmu lebih mudah masuk ke hati.',
      'Buku adalah teman setia yang tidak pernah bosan menemanimu.',
      'Hari ini sulit bukan berarti besok tidak bisa.',
      'Doa orang tua menyertai setiap langkah belajarmu.',
      'Rapikan tas dan jadwalmu, pikiran ikut menjadi tenang.',
      'Prestasi besar dimulai dari kebiasaan kecil yang dijaga.',
      'Jangan bandingkan dirimu dengan teman, bandingkan dengan dirimu kemarin.',
      'Ilmu yang diamalkan akan menjaga pemiliknya.',
      'Mulai dari bismillah, belajar terasa lebih ringan dan berkah.',
      'Kerjakan yang mudah dulu, yang sulit menyusul dengan tenang.',
      'Hadir di kelas dengan hati siap adalah separuh keberhasilan.',
      'Jangan malu bertanya pada teman yang lebih paham.',
      'Kurangi main HP saat belajar, fokusmu akan berlipat.',
      'Setiap ujian adalah kesempatan membuktikan usahamu.',
      'Jaga kesehatan, badan yang fit membuat otak mudah menerima ilmu.',
      'Tulis target belajarmu, lalu kejar satu per satu.',
    ],
    guru: [
      'Satu penjelasan yang tulus bisa mengubah masa depan seorang anak.',
      'Mengajar dengan sabar, hasilnya tumbuh perlahan tapi pasti.',
      'Kelas yang hidup lahir dari guru yang hadir sepenuh hati.',
      'Setiap siswa punya cara belajarnya, tugas kita menemukan jalannya.',
      'Keteladanan di kelas lebih membekas daripada seribu nasihat.',
      'Jurnal yang diisi rapi adalah jejak amanah yang terjaga.',
      'Senyum guru di pagi hari membuka pintu semangat siswa.',
      'Pertanyaan siswa adalah undangan untuk belajar bersama.',
      'Persiapan yang baik membuat jam pelajaran terasa ringan.',
      'Nilai sejati seorang guru terlihat dari akhlak siswanya.',
      'Tegur dengan lembut, bimbing dengan tegas, doakan selalu.',
      'Materi yang sulit jadi mudah bila disampaikan dengan cinta.',
      'Jangan lelah mengulang, pengulangan adalah ibu dari pemahaman.',
      'Kehadiran tepat waktu adalah pelajaran disiplin yang pertama.',
      'Setiap kelas adalah ladang pahala yang berbeda-beda.',
      'Dengarkan siswa sampai selesai, mereka belajar menghargai dari situ.',
      'Guru yang terus belajar tidak akan kehabisan cara mengajar.',
      'Kata penyemangatmu hari ini bisa diingat siswa seumur hidup.',
      'Ruang kelas yang rapi menenangkan hati yang belajar.',
      'Berikan tugas yang bermakna, bukan sekadar menyibukkan.',
      'Kesabaran menghadapi siswa adalah bagian dari ibadah mengajar.',
      'Ilmu yang diajarkan tidak berkurang, justru bertambah berkahnya.',
      'Akhiri pelajaran dengan doa, biarkan ilmu menetap di hati.',
      'Hari yang berat tetap mulia bila dijalani untuk mendidik.',
      'Rencanakan pembuka pelajaran yang membuat siswa penasaran.',
      'Berikan apresiasi pada usaha, bukan hanya pada hasil.',
      'Siswa yang diam belum tentu paham, ajak mereka bicara.',
      'Variasikan cara mengajar agar kelas tidak monoton.',
      'Jaga energi dan kesehatanmu, guru yang fit mengajar lebih hidup.',
      'Sisihkan waktu mendoakan siswa satu per satu.',
      'Umpan balik yang jelas membuat siswa tahu cara memperbaiki diri.',
      'Kolaborasi dengan guru lain memperkaya cara mengajarmu.',
    ],
    waliKelas: [
      'Kelas yang kompak lahir dari wali yang dekat dengan anak-anaknya.',
      'Kenali tiap anak di kelasmu, mereka titipan yang berbeda-beda.',
      'Satu sapaan pagi dari wali kelas bisa menenangkan hati siswa.',
      'Kehadiran siswa yang terpantau adalah tanda kelas yang terjaga.',
      'Dengarkan keluhan anak kelasmu sebelum menilai kesalahannya.',
      'Wali kelas adalah jembatan antara sekolah, siswa, dan orang tua.',
      'Catatan perkembangan tiap anak memudahkanmu membimbing mereka.',
      'Kelas yang bersih dan rapi mencerminkan kepedulian walinya.',
      'Teguran yang adil membuat siswa merasa aman dan dihargai.',
      'Rayakan kemajuan kecil anak kelasmu, mereka akan berani melangkah.',
      'Komunikasi yang baik dengan wali murid mencegah banyak masalah.',
      'Anak yang sering absen butuh didekati, bukan hanya dicatat.',
      'Jadilah tempat pertama siswa bercerita saat mereka kesulitan.',
      'Kekompakan kelas dibangun dari kebiasaan baik yang dijaga bersama.',
      'Perhatianmu pada satu anak bisa menyelamatkan masa depannya.',
      'Raport bukan sekadar angka, tapi cerita perjalanan anak selama ini.',
      'Bimbing anak kelasmu memilih teman dan kegiatan yang baik.',
      'Kesabaran wali kelas adalah payung bagi seluruh kelasnya.',
      'Setiap anak punya kelebihan, tugas wali menampakkannya.',
      'Selesaikan masalah kelas dengan musyawarah, bukan emosi.',
      'Doakan anak-anak kelasmu, doa guru untuk siswanya mustajab.',
      'Kelas yang tertib memudahkan semua guru yang masuk mengajar.',
      'Jaga kepercayaan orang tua dengan laporan yang jujur dan jelas.',
      'Mendampingi dengan ikhlas, hasilnya anak-anak yang berakhlak.',
      'Awali hari dengan memastikan anak kelasmu hadir semua.',
      'Perhatikan perubahan sikap anak, itu sinyal yang perlu dibaca.',
      'Ajak anak kelasmu menjaga kebersihan dan ketertiban bersama.',
      'Berikan tanggung jawab kecil, anak belajar jadi pemimpin.',
      'Jadwalkan ngobrol santai dengan anak yang mulai tertinggal.',
      'Sampaikan kabar baik anak ke orang tuanya, bukan hanya keluhan.',
      'Bangun tradisi baik kelas yang diingat anak sampai lulus.',
      'Keadilan wali kelas membuat anak berani jujur.',
    ],
    kepalaSekolah: [
      'Sekolah yang maju dipimpin dengan teladan, bukan hanya perintah.',
      'Keputusan yang adil menumbuhkan kepercayaan seluruh warga sekolah.',
      'Dengarkan guru dan siswa, kepemimpinan lahir dari memahami.',
      'Visi yang jelas membuat langkah sekolah tidak mudah goyah.',
      'Hargai kerja kecil guru, semangat besar lahir dari penghargaan.',
      'Kehadiran pimpinan di tengah warga adalah energi bagi sekolah.',
      'Data yang jujur membantu keputusan yang tepat untuk sekolah.',
      'Sekolah adalah amanah umat, jaga dengan ilmu dan akhlak.',
      'Bangun budaya disiplin mulai dari diri sendiri.',
      'Musyawarah yang baik melahirkan kebijakan yang diterima semua.',
      'Setiap guru yang berkembang adalah aset berharga sekolah.',
      'Ketertiban administrasi mencerminkan keseriusan memimpin.',
      'Jangan lelah berkeliling kelas, di sanalah denyut sekolah terasa.',
      'Prestasi siswa adalah buah kepemimpinan yang sabar dan terarah.',
      'Hubungan baik dengan masyarakat membuka pintu kemajuan sekolah.',
      'Selesaikan masalah dengan kepala dingin dan hati yang lapang.',
      'Program yang sedikit tapi tuntas lebih baik dari banyak yang terbengkalai.',
      'Jaga nama baik sekolah dengan kejujuran dalam setiap laporan.',
      'Pimpinan yang mau belajar membuat sekolah ikut bertumbuh.',
      'Apresiasi di depan umum, teguran dengan cara yang menjaga martabat.',
      'Keselamatan dan kenyamanan siswa adalah prioritas kepemimpinan.',
      'Rencanakan dengan matang, laksanakan dengan istiqamah.',
      'Warisan terbaik seorang kepala sekolah adalah budaya baik yang tinggal.',
      'Memimpin dengan ikhlas, hasilnya keberkahan bagi seluruh sekolah.',
      'Tetapkan prioritas sekolah, jangan semua dikejar sekaligus.',
      'Dukung guru berinovasi, sekolah maju dari kelas yang hidup.',
      'Evaluasi program dengan data, lanjutkan yang terbukti baik.',
      'Jaga komunikasi dengan yayasan dan komite tetap harmonis.',
      'Fasilitas yang terawat menunjang belajar yang nyaman.',
      'Beri ruang siswa berprestasi di bidang yang mereka cintai.',
      'Keteladanan kedisiplinan pimpinan menular ke seluruh sekolah.',
      'Syukuri kemajuan kecil sekolah sambil terus membenahi kekurangan.',
    ],
    admin: [
      'Data yang rapi membuat layanan sekolah berjalan tanpa hambatan.',
      'Ketelitian hari ini mencegah masalah besar di kemudian hari.',
      'Arsip yang tertata adalah ingatan sekolah yang terjaga.',
      'Layanan yang ramah membuat warga sekolah merasa dihargai.',
      'Satu data yang benar lebih berharga dari seribu yang asal isi.',
      'Jadwal yang tersusun rapi menenangkan guru dan siswa.',
      'Periksa dua kali sebelum menyimpan, amanah data ada di tanganmu.',
      'Dokumen yang lengkap memudahkan setiap urusan sekolah.',
      'Kecepatan melayani tetap harus dibarengi ketepatan.',
      'Sistem yang tertib lahir dari kebiasaan mencatat yang disiplin.',
      'Jaga kerahasiaan data siswa dan guru seperti menjaga amanah.',
      'Berkas yang mudah ditemukan menghemat waktu semua orang.',
      'Pembaruan data berkala menjaga sekolah selalu siap diperiksa.',
      'Senyum di meja layanan adalah wajah baik sekolah kita.',
      'Kesalahan kecil yang segera diperbaiki tidak akan membesar.',
      'Tata kelola yang baik adalah tulang punggung sekolah yang maju.',
      'Bantu guru dan siswa dengan sabar, mereka terbantu karenamu.',
      'Catat setiap perubahan, jejak yang jelas melindungi semua pihak.',
      'Ruang kerja yang rapi membuat pikiran ikut jernih.',
      'Laporan yang tepat waktu menunjukkan profesionalisme sekolah.',
      'Teknologi membantu, tapi ketelitian manusia tetap yang utama.',
      'Selesaikan antrean dengan adil, semua warga sekolah sama berharganya.',
      'Kerapian administrasi adalah bentuk khidmat untuk pendidikan.',
      'Mengelola dengan ikhlas, sekolah pun berjalan dengan berkah.',
      'Buat daftar kerja harian agar tidak ada layanan yang terlewat.',
      'Cadangkan data penting secara berkala untuk keamanan sekolah.',
      'Gunakan format yang sama agar arsip mudah dicari kembali.',
      'Tandai berkas yang menunggu tanda tangan agar cepat selesai.',
      'Perbarui kontak guru dan siswa bila ada perubahan.',
      'Jaga meja layanan tetap rapi dan siap menyambut tamu.',
      'Pelajari fitur sistem baru, pekerjaanmu jadi lebih ringan.',
      'Koordinasi yang jelas dengan guru mencegah data ganda.',
    ],
    orangTua: [
      'Doa orang tua adalah bekal terkuat anak dalam belajar.',
      'Anak yang didampingi di rumah lebih berani berprestasi di sekolah.',
      'Tanyakan kabar belajar anak hari ini, bukan hanya nilainya.',
      'Kehadiran orang tua di momen kecil membekas seumur hidup anak.',
      'Disiplin anak lahir dari teladan orang tua di rumah.',
      'Apresiasi usaha anak, bukan hanya hasil akhirnya.',
      'Anak yang merasa didengar akan terbuka bercerita.',
      'Dampingi anak mengulang pelajaran sebentar tiap malam.',
      'Jaga jam tidur anak, badan segar membuat otak siap belajar.',
      'Batasi gawai anak dengan kesepakatan, bukan hanya larangan.',
      'Komunikasi baik dengan wali kelas membantu anak bertumbuh.',
      'Setiap anak punya kelebihan, tugas kita menampakkannya.',
      'Kebiasaan berdoa bersama menenangkan hati anak.',
      'Rapikan jadwal anak di rumah agar pagi tidak tergesa.',
      'Anak meniru cara orang tua menghadapi masalah.',
      'Sediakan sudut belajar yang tenang dan terang untuk anak.',
      'Jangan bandingkan anak dengan saudaranya, tiap anak istimewa.',
      'Kehadiran anak di sekolah dimulai dari kesiapan di rumah.',
      'Bacakan kisah teladan, anak belajar akhlak dari cerita.',
      'Tegur anak dengan lembut, arahkan dengan tegas dan kasih.',
      'Pantau tugas anak tanpa mengerjakannya untuk mereka.',
      'Sarapan yang cukup membuat anak fokus di kelas.',
      'Rayakan kemajuan kecil anak agar semangatnya tumbuh.',
      'Jaga silaturahmi dengan guru, anak ikut merasa aman.',
      'Anak yang jujur di rumah akan jujur di sekolah.',
      'Luangkan waktu tanpa HP untuk benar-benar bersama anak.',
      'Bantu anak menyusun target belajar yang masuk akal.',
      'Kesabaran orang tua adalah sekolah pertama bagi anak.',
      'Perhatikan perubahan sikap anak, itu sinyal untuk didekati.',
      'Biasakan anak pamit dan berdoa sebelum berangkat sekolah.',
      'Dukung minat baik anak, di situlah prestasinya bersinar.',
      'Orang tua yang terus belajar memberi teladan terbaik.',
    ],
  };

  /// Judul strip untuk peran, mis. "Semangat Memimpin".
  static String titleFor(String role) => _titles[role] ?? _titles[siswa]!;

  /// Kalimat motivasi [role] untuk pengguna [userSeed]
  /// (id/username) pada waktu [at] (bawaan: sekarang).
  /// Benih acaknya gabungan peran + pengguna + tanggal + blok
  /// 3 jam, di-hash FNV-1a: orang berbeda kalimatnya beda pada
  /// jam yang sama, orang yang sama kalimatnya berganti tiap
  /// 3 jam dan tiap hari, tetap dari daftar khas perannya.
  static String quoteFor(String role, String userSeed, [DateTime? at]) {
    final quotes = _quotes[role] ?? _quotes[siswa]!;
    final now = at ?? DateTime.now();
    final seed = '$role|${userSeed.trim().toLowerCase()}|'
        '${now.year}-${now.month}-${now.day}|${now.hour ~/ 3}';
    var hash = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    // Campur bit atas ke bawah agar sebaran indeksnya merata.
    hash ^= hash >> 16;
    return quotes[hash % quotes.length];
  }
}
