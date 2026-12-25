# Aturan Kerja Aplikasi Syafiiyah Mobile

File ini untuk AI/bot dan siapa pun yang mengubah aplikasi ini berikutnya.
Ikuti aturan ini setiap kali mengubah tampilan atau fitur.

## ⛔ WAJIB DIBACA DULU — Aturan Baku Tampilan seperti CSS (Sandi, 2026-12-25)

Setiap agen AI (Icol, Lisa, Gravi/Antigravity, agen lain) dan siapa pun
yang membuat/mengubah halaman, menu, form, atau komponen WAJIB membaca
bagian ini dulu sebelum menulis kode. Tampilan aplikasi ini satu
kesatuan: ukuran, font, warna, dan komponen diatur dari SATU tempat
seperti CSS. Halaman yang angkanya sendiri-sendiri = ditolak Sandi
(kaku, polos, norak, tidak rapi — keluhan berulang 2026-12-25).

### 1. Satu sumber ukuran & font: `AppSizes`
- Semua ukuran/font/jarak/sudut HANYA dari `lib/core/app_sizes.dart`
  (`AppSizes`): tombol 44/font 13, isian font 12.5, kartu sudut 20,
  dialog/sheet sudut 26, font judul 14.5, judul langkah 16, judul
  kartu 12.5, isi 12, keterangan 10.5, kecil 10, lencana 9.5.
- DILARANG menulis `fontSize:`/padding/sudut angka lepas di halaman.
  Butuh ukuran baru? Tambah token bernama di `AppSizes` dulu, baru pakai.
  Mau mengubah ukuran global? Ubah `AppSizes` saja, semua ikut.
- Font jangan terlalu besar, jangan di bawah 9.5. Kompak tapi jelas.

### 2. Satu sumber warna & tema: `app_theme.dart`
- Warna hanya dari `AppColors`/`AppPalette` di `lib/core/app_theme.dart`
  (hijau emerald + emas; OSIS ungu Gen Z, BK hijau-emas resmi).
- DILARANG warna putih/hitam terkunci (`Colors.white` sebagai latar
  kartu/sheet/dialog): semua permukaan wajib adaptif terang/gelap
  lewat tema/palet. Mode gelap kartu tidak boleh putih, judul pekat.
- Tema global mengatur dialog, sheet, chip, isian, SnackBar, pemilih
  tanggal/jam. Jangan timpa gaya polos per halaman.

### 3. Komponen bersama wajib dipakai (jangan buat versi sendiri)
Di `lib/widgets/premium_form.dart` (+ `premium_motion.dart`,
`genz_premium.dart` untuk OSIS/PPL):
- Kartu/daftar: `PremiumCard`, `PremiumListRow`, `PremiumKpiTile`,
  `PremiumSoftIcon`, `PremiumPageBackground`, `PremiumEmptyState`
  (kosong premium), loading berlabel dalam kartu (bukan spinner
  sendirian, bukan teks "belum ada" polos).
- Form: `PremiumDialog`/`PremiumSheetHeader`, `premiumFieldDecoration`,
  `PremiumPrimaryButton`, `PremiumCancelButton`, kotak isian panjang
  auto-tinggi mengikuti tulisan.
- Dropdown/pilih data: HANYA `PremiumDropdownField` (lembar pilihan
  berkotak per pilihan, tenang, cari bila >6). `DropdownButtonFormField`
  bawaan DILARANG di `lib/` (kaku, keluhan Sandi 2026-12-25).
- Tanggal/jam: HANYA helper pemilih premium bersama (kompak,
  Indonesia, hijau-emas adaptif). `showDatePicker`/`showTimePicker`
  langsung di halaman DILARANG.
- AppBar sub-menu: `premiumAppBar` (OSIS ungu), dilarang AppBar datar.
- Daftar banyak: satu wadah berkelompok, baris rapat garis tipis,
  chip status terbaca (tidak pucat), cari/saring bila daftar panjang,
  menu titik tiga untuk aksi baris (jangan deretan ikon menyempitkan
  judul). Keadaan kosong/cari kosong jujur premium.
- Gerak: `PressableScale`/`MotionEntrance`, hormati kurangi-animasi;
  animasi tenang, tidak mencuri fokus, tidak memperlambat.

### 4. Rasa tampilan yang disetujui Sandi
- Premium, modern, rapi, luwes (sudut besar lembut), hidup tapi
  TENANG: tidak kaku, tidak polos, TIDAK NORAK (tanpa gradasi besar/
  bayangan mencolok/blok warna keras di form & dropdown).
- Isi dalam menu sama premiumnya dengan halaman depan — yang dinilai
  Sandi justru isi menunya. Setiap akun/peran sama rapi.
- Label tombol selalu utuh (tidak terpotong titik-titik), target
  sentuh ≥48dp, no overflow 320/360/412/600/800dp skala huruf 1.3,
  menu bawah tidak menutup isi (ruang bawah `AppSizes.bottomNavClearance`).
- Data mentah server (id, class_id, pending, permit, php_version)
  dilarang tampil: terjemahkan label Indonesia yang mudah dipahami.

### 5. Alur wajib sebelum push
1. Baca file ini + cek komponen/token yang sudah ada sebelum membuat baru.
2. `flutter analyze` bersih error baru; audit API Flutter baru
   (Flutter Sandi 3.27.3 lebih lama: dilarang `activeThumbColor`,
   `CardThemeData`/`DialogThemeData`, `fontSizeFactor`;
   pakai `activeColor`, `CardTheme`/`DialogTheme`.
   `WidgetStateProperty`/`WidgetState` WAJIB dipakai, bukan
   `MaterialStateProperty`: bentuk generiknya gagal build di
   Flutter Sandi 2026-12-25). Tes overflow/golden terkait lulus.
3. Screenshot hasil (render contoh BERLABEL bila bukan HP) dikirim ke
   Sandi; push HANYA sesudah Sandi bilang bagus/kirim untuk paket itu.
4. Fitur baru wajib tour mini per peran + topik Panduan (aturan di bawah).
5. Login susunan awal jangan diubah; SPP dilarang tampil; fitur harus
   benar-benar berfungsi data asli, belum ada API = jujur menunggu server.

## Responsif — semua halaman, semua menu

- Semua halaman dan menu wajib responsif: Beranda, Jadwal, Tugas, Materi,
  Nilai, Notifikasi, Profil, Scan QR, kartu pelajar, halaman akademik/modul,
  dan halaman lain yang bisa dibuka siswa. Halaman guru/admin juga tidak
  boleh rusak; pakai pola responsif yang sama bila menyentuh helper bersama.
- Uji tampilan di lebar layar: **320dp, 360dp, 412dp, 600dp, dan 800dp**
  (HP kecil, HP umum, HP besar, tablet).
- Tidak boleh ada teks terpotong paksa, overflow (garis kuning-hitam), atau
  tombol yang keluar layar di lebar berapa pun.
- Pakai helper bersama di `lib/core/app_theme.dart`:
  `AppResponsive` (breakpoint + padding) dan `ResponsiveContent`
  (lebar maksimum isi). Jangan membuat angka lebar sendiri-sendiri per halaman.
- Breakpoint: kecil < 360dp, umum 360–599dp, besar 600–839dp, tablet ≥ 840dp.
- Di tablet isi dibatasi lebar maksimum (sekitar 640–720dp) dan di tengah,
  jangan melebar penuh mengikuti layar.
- Target sentuh tombol/menu minimal **48dp**.
- Dukung ukuran huruf besar dari pengaturan HP (textScaler): tata letak
  harus tetap rapi, tidak rusak. Skala huruf dibatasi wajar di `main.dart`.
- Menu cepat dan baris kartu harus menyesuaikan: di layar sempit boleh
  menjadi 2 kolom / bertumpuk, di layar lebar sejajar.

## Tampilan kompak — semua halaman

- Tampilan wajib kompak dan rapi di semua halaman: font dasar kecil
  (textTheme 0.93, ukuran eksplisit halaman sudah diturunkan ~1pt),
  padding kartu 10–13dp, jarak antarbagian 8–10dp, header dashboard
  ringkas, ubin Layanan ramping. Jangan membuat halaman baru yang
  font/padding-nya besar sendiri; ikuti token `AppCompact` di
  `lib/core/app_theme.dart`.
- Kompak bukan berarti sempit: target sentuh tetap minimal 48dp,
  tidak overflow di 320/412dp, dan textScaler HP besar tetap rapi.
- Kartu pelajar dan halaman login punya aturan sendiri di bawah;
  pola kompak halaman tidak mengubah keduanya tanpa perintah Sandi.

## Gaya tampilan premium

- Warna utama hijau emerald + emas (lihat `AppColors` di
  `lib/core/app_theme.dart`). Jangan ganti palet tanpa perintah Sandi.
- Ornamen khas: garis lengkung emas halus, pola geometri Islami sangat
  halus, titik emas teratur. Premium dan elegan, tapi tidak ramai.
- Header dashboard siswa harus ringkas (tidak memanjang ke bawah),
  berisi foto, nama, kelas, NIS/tahun ajaran/semester, lonceng notifikasi,
  dan tombol Kartu Pelajar yang jelas terlihat.
- Foto profil: bila foto gagal dimuat/tidak ada, tampilkan inisial nama,
  jangan lingkaran kosong.

## Kartu pelajar

- Ukuran kartu wajib standar KTP/ATM **CR80: 85,60 × 53,98 mm**
  (rasio lebar:tinggi 1,586) di layar berapa pun.
- Unduhan PNG wajib tepat **1011 × 638 piksel** (CR80 pada 300dpi).
- QR verifikasi, foto, data siswa, dan tanda tangan kepala sekolah
  harus tetap ada dan terbaca.

## Halaman login — sudah fix

- Halaman login (`lib/screens/login_screen.dart`) sudah disetujui Sandi
  dan **jangan diubah** tanpa perintah langsung dari Sandi.
- Boleh memastikan tidak overflow di layar kecil hanya bila tanpa
  mengubah desainnya. Bila ragu, jangan sentuh dan laporkan ke Sandi.

## Fitur harus benar-benar berfungsi

- Setiap tombol/fitur harus nyambung ke data asli dari API, bukan pajangan.
- Bila datanya belum ada di API, bilang ke Sandi dulu; jangan membuat
  tombol kosong. Sandi yang membuatkan API baru di websitenya.
- Data kosong dari server ditampilkan jujur sebagai kosong.
- Pemeriksaan akun dilakukan lewat aplikasi, bukan website CBT.

## Alur kerja dengan Sandi

1. Sandi memberi perintah perubahan.
2. Kerjakan perubahan, jalankan aplikasinya, ambil screenshot hasil.
3. **Kirim screenshot ke Sandi untuk dinilai.**
4. Kirim/push ke GitHub hanya setelah Sandi setuju.
   **Jangan push tanpa persetujuan Sandi.**
- Bahasa ke Sandi: Bahasa Indonesia sederhana, kalimat pendek.
- Satu akun contoh per peran cukup untuk pengujian (siswa, guru, admin,
  sekolah). Jangan mencatat kata sandi akun uji di file/chat/laporan.

## Fitur alat pintar (2026-12-18)

- Pengingat lokal (`lib/core/reminder_service.dart`): siswa sebelum
  pelajaran/ujian/tenggat tugas, guru sebelum mengajar + jurnal belum
  diisi. Pengaturan on/off + menit sebelumnya di halaman Pengingat.
- Kalender gabungan, Pencarian Cepat, Timer Mengajar guru:
  `lib/screens/smart_tools_screen.dart`, data asli dashboard.
- Mode offline (`lib/core/offline_cache.dart`): dashboard/jadwal/kartu
  pelajar terakhir tersimpan di HP, tampil dengan label Offline saat
  server tidak terjangkau.
- API baru Sandi terverifikasi hidup 2026-12-18 dan SUDAH tersambung:
  dokumen siswa, perizinan siswa + persetujuan guru, SPP/pembayaran,
  nilai + kehadiran per kelas guru, submit tugas (POST ada; field
  deadline/status di GET /tasks belum terverifikasi karena tugas
  kosong). Layarnya di `lib/screens/api_features_screen.dart`.
- API kepala sekolah (`/principal/*`), wali kelas (`/homeroom/*`),
  admin (`/admin/*`), edit data diri (`POST /profile`), `is_homeroom`
  di `/auth/me`, dan field `GET /tasks` SUDAH hidup + tersambung
  (dicek nyata 2026-12-18: tanpa token 401, peran salah 403, POST
  kosong 422). Layarnya di `lib/screens/role_api_screen.dart`
  (Pantau Sekolah + Buat Pengumuman, Kelas Saya wali kelas,
  Pengguna/Agenda/Dokumen/SPP/Versi/Log Error admin). Jalur positif wali kelas + admin teruji data asli 2026-12-18. Yang BELUM aktif hanya kunci Firebase di server
  untuk push FCM (helper-nya sudah terpasang); `API_REQUEST.md`
  HANYA berisi itu (yang sudah jadi dihapus, perintah Sandi).
- Dashboard kepala sekolah: pantau jurnal semua guru + kehadiran
  semua kelas + grafik mingguan dari `/principal/*`, menu Pantau
  Sekolah + Buat Pengumuman, Live Jadwal 3 kelas, piket, Izin
  Siswa, Laporan Kelas. Dashboard admin: ringkasan `/admin/summary`
  + menu Layanan Admin lengkap. Wali kelas (`is_homeroom`):
  dashboard khusus Wali Kelas (kelas, rata-rata hadir, izin,
  kontak orang tua, siswa <90%) + menu Kelas Saya di dashboard
  guru + Profil.

## Kompatibilitas Flutter Sandi — wajib

- Flutter di laptop Sandi lebih lama dari Flutter di komputer Icol.
  Kode wajib kompatibel dengan Flutter Sandi, bukan hanya lolos
  analyze/build di komputer Icol.
- Dilarang memakai API Flutter yang baru: contoh `activeThumbColor`
  pada `SwitchListTile`/`Switch` (gagal build di Flutter Sandi,
  2026-12-18) — pakai `activeColor`. `CardThemeData` juga jangan
  dipakai di repo; repo memakai `CardTheme` (patch CardThemeData
  hanya di salinan web-run lokal Icol, jangan ikut push).
- Sebelum push, audit API baru lain (nama parameter/widget yang
  baru muncul di Flutter terbaru). Bila ragu, pakai API lama yang
  setara. `withValues` sudah terbukti jalan di HP Sandi, boleh.
- `flutter_local_notifications` mewajibkan core library desugaring
  di Android: `android/app/build.gradle` harus berisi
  `coreLibraryDesugaringEnabled = true` di `compileOptions` dan
  `coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`
  di `dependencies`. Jangan dihapus; tanpa itu build Sandi gagal
  (2026-12-18).

## Strip Semangat per peran (2026-12-18)

- Kata motivasi strip di bawah header WAJIB beda per peran:
  siswa "Semangat Belajar", guru "Semangat Mengajar", wali kelas
  "Semangat Mendampingi", kepala sekolah "Semangat Memimpin",
  admin "Semangat Mengelola". Daftar kalimat khas tiap peran ada di
  `lib/core/semangat_motivasi.dart` (32 kalimat per peran), jangan
  dicampur/dipakai bersama antarperan.
- Kalimat acak per orang juga: benih id/username pengguna +
  tanggal + blok 3 jam, jadi sesama siswa/guru kalimatnya beda
  pada jam yang sama. Berganti tiap 3 jam dan tiap hari. Dashboard me-refresh tampilan tiap 30 detik agar
  pergantian terlihat walau aplikasi tetap terbuka.
- Wali kelas terdeteksi dari data `/auth/me`
  (`teacher.is_homeroom`/`homeroom_class_name`/`school_role`
  mengandung "wali"); field resminya diminta di `API_REQUEST.md`
  bagian 11.5.

## Anti layar merah / error runtime — wajib sebelum push

Pelajaran 2026-12-18: build berhasil BUKAN berarti aplikasi jalan.
HP Sandi layar merah karena `TextTheme.apply(fontSizeFactor: 0.93)`
memicu assertion `text_style.dart` (gaya GoogleFonts tanpa fontSize).
Error seperti ini hanya muncul saat aplikasi dibuka (debug), tidak
tertangkap analyze/build release.

Aturan pencegahan, berlaku untuk SEMUA perubahan berikutnya:

1. **Dilarang** `TextTheme.apply(fontSizeFactor/fontSizeDelta: ...)`
   dan `TextStyle.apply(fontSizeFactor/fontSizeDelta: ...)` pada gaya
   yang fontSize-nya mungkin kosong. Skala huruf tema hanya lewat
   `_scaledTextTheme` di `lib/core/app_theme.dart`.
2. Sebelum push WAJIB: `flutter analyze` bersih dari error baru,
   lalu **jalankan aplikasi nyata** (bukan hanya build) dan buka
   halaman login + login satu akun uji sampai dashboard tampil.
   Screenshot bukti dikirim ke Sandi. Bila ada layar merah/error
   assertion di console, perbaiki dulu, jangan push.
3. Audit API Flutter baru sebelum push (Flutter Sandi lebih lama):
   cari `activeThumbColor`, `CardThemeData`, `MaterialState`,
   `fontSizeFactor`, `fontSizeDelta` di `lib/` — harus kosong
   (kecuali komentar aturan ini). Pakai API lama yang setara.
4. Paket baru wajib cek syarat Android-nya (contoh desugaring untuk
   flutter_local_notifications) sebelum push, bukan sesudah Sandi
   kena error build.
5. Perubahan tema/font/layout bersama (app_theme, main) = risiko
   semua halaman: uji login + dashboard siswa + guru sesudahnya.
6. Jangan push tanpa persetujuan Sandi sesudah melihat screenshot.

## Profil, biometrik, bunyi notifikasi (2026-12-18)

- Halaman Profil kompak berkelompok: Data Diri asli `/auth/me`,
  menu per peran (guru/siswa), Notifikasi, Akun & Keamanan, Aplikasi.
  Semua menu membuka halaman asli, bukan pajangan.
- Kunci sidik jari/Face ID (`local_auth` **2.3.0**, jangan dinaikkan:
  3.x butuh Flutter >=3.35): diaktifkan per akun di Profil, aplikasi
  dibuka lagi minta sidik jari (`lib/screens/biometric_lock_screen.dart`).
  Syarat Android: izin `USE_BIOMETRIC` di AndroidManifest +
  `MainActivity : FlutterFragmentActivity`. Jangan dihapus.
- Bunyi notifikasi kustom pengingat lokal per jenis (pelajaran/mengajar,
  ujian, jurnal, tugas): file `android/app/src/main/res/raw/bunyi_*.wav`,
  kanal terpisah per jenis di `reminder_service.dart`, saklar + tes bunyi
  di Profil. Ini pengingat lokal HP; push server FCM helper-nya sudah
  ada di server, tinggal kunci Firebase (lihat `API_REQUEST.md`).
- Edit Data Diri di Profil: hanya email & no. HP yang boleh diubah
  pengguna sendiri; nama/NUPTK/kode guru/kelas/NIS terkunci (lewat
  admin). Simpan memanggil `POST /profile` yang SUDAH hidup
  (terverifikasi 2026-12-18, validasi 422 email/no HP).
- File bunyi .wav biner tidak bisa dikirim lewat push snapshot
  GitHub Icol: sumbernya teks base64 di `android/app/sounds-base64/`,
  tugas Gradle `decodeNotificationSounds` di `android/app/build.gradle`
  merakitnya ke `res/raw/` tiap build. Jangan hapus tugas/file itu.
- Profil: Data Diri terbuka otomatis; Menu Guru/Siswa, Notifikasi,
  Akun & Keamanan, Aplikasi awalnya TERTUTUP (accordion Buka/Tutup)
  supaya tidak kepanjangan ke bawah (perintah Sandi 2026-12-18).
  Label nomor induk guru di profil: **NUPTK** (bukan NIP).

## Anti-overflow panel header (2026-12-18)

- Pelajaran foto HP Sandi: panel NIS/ID header siswa overflow bawah
  1.00px (garis kuning-hitam menimpa teks semester) karena tinggi
  tetap 50dp pas-pasan untuk label + 2 baris teks.
- Panel info header (siswa/guru/kepsek) DILARANG tinggi tetap
  pas-pasan: pakai `BoxConstraints(minHeight: ...)` + padding lega
  (ruang aman minimal ~8dp dari kebutuhan teks), panel tumbuh
  mengikuti skala huruf HP. Tombol sejajarnya sama (IntrinsicHeight
  + stretch bila sebaris).
- Chip/label di baris header wajib `Flexible` + ellipsis agar huruf
  besar tidak overflow menyamping.
- Uji header di skala huruf besar (textScaler 1.3) + lebar 320/412dp
  sebelum push; tidak boleh ada garis kuning-hitam.
- Grid menu (Layanan Guru/Kepala Sekolah/Admin): pakai `_menuGrid`
  (Wrap, tinggi ubin mengikuti isi) + ikon ubin 42dp + ruang label
  selalu 2 baris sesuai skala huruf. DILARANG GridView rasio tetap
  (childAspectRatio): rasio 0.82 overflow 0.652px, rasio 0.72
  menyisakan ruang kosong besar di bawah grid (foto HP Sandi
  2026-12-18). Grid siswa Layanan Akademik juga Wrap + minHeight
  (tumbuh), jangan diubah jadi tinggi tetap.
- Menu bawah (`main_shell.dart`, pilihan C Sandi 2026-12-18):
  bar melengkung memeluk tombol tengah (`_CurvedNavPainter`:
  sudut membulat + cekungan lengkung tengah), tombol tengah
  gradasi emerald cincin emas 60dp menonjol (siswa Scan QR,
  guru/kepsek Ruang Mengajar, admin AI), pill aktif emas lembut
  bergerak + garis emas kecil, ikon aktif terisi/nonaktif
  outline, label SEMUA tetap terlihat. Tinggi wadah
  `minHeight: 72` (bukan tetap), item minHeight 56, celah
  tengah 68dp, label 1 baris ellipsis — ikut tumbuh saat huruf
  HP dibesarkan, target sentuh ≥48dp, tiap item Expanded.
  Uji regresi: `test/overflow_test.dart` (grid +
  panel header, lebar 320/360/412, skala huruf 1.0 & 1.3) wajib
  lulus sebelum push perubahan grid/panel.

## Anti-overflow menyeluruh — WAJIB (perintah Sandi 2026-12-18)

Sandi menegaskan: tidak boleh ada lagi menu/teks/kata apa pun yang
overflow (garis kuning-hitam) di mana pun, semua peran
(siswa/guru/wali kelas/kepala sekolah/admin).

Aturan wajib setiap mengubah tampilan:
1. DILARANG tinggi tetap pas-pasan untuk wadah berisi teks/menu:
   pakai `BoxConstraints(minHeight: ...)` + padding lega (ruang aman
   minimal ~8dp dari kebutuhan teks pada skala huruf 1.3), wadah
   tumbuh mengikuti skala huruf HP. Pengecualian hanya kotak
   ikon/shimmer/grafik tanpa teks dan kanvas kartu CR80 (FittedBox +
   textScaler dikunci 1.0).
2. Grid menu: `_menuGrid` Wrap tinggi mengikuti isi + ikon 42dp +
   ruang label 2 baris sesuai skala huruf; dilarang rasio tetap
   (overflow atau ruang kosong). Uji skala huruf 1.3 wajib.
3. Setiap `Row` berisi teks panjang + elemen tetap wajib teksnya
   `Expanded`/`Flexible` + `maxLines` + ellipsis; label kolom tetap
   (profil) pakai flex, bukan lebar tetap. Menu bawah: tiap item
   `Expanded`. Judul AppBar/dialog: 1 baris ellipsis / Expanded.
   Dropdown: `isExpanded: true`. Tombol sejajar: label 1 baris
   ellipsis. Chip banyak: `Wrap`/gulir horizontal, bukan Row kaku.
4. Sebelum push WAJIB jalankan `flutter test test/overflow_test.dart`
   (grid+panel+komponen semua peran: menu bawah, Live Jadwal 3 kolom,
   KPI, baris profil, kalender, tombol sejajar, strip Semangat,
   chip, dialog; lebar 320/360/412dp, skala huruf 1.0 & 1.3) dan
   harus lulus semua. Komponen baru yang berisiko wajib ditambah ke
   tes itu.
5. Tetap wajib: analyze bersih error baru, jalankan aplikasi nyata,
   login sampai dashboard, screenshot ke Sandi, push hanya setelah
   Sandi setuju. Batas jujur: tes meniru ukuran komponen asli;
   pembuktian akhir tetap di HP Android Sandi sesudah pull+build.

## Wali kelas lanjutan (2026-12-18)

- Halaman Kelas Saya: Daftar Perhatian (<90% urut terendah, ketuk =
  detail siswa), grafik kehadiran kelas agregat + ringkasan izin
  semester, urutan siswa Nama/Hadir Terendah/Tertinggi, Bagikan/
  Salin Ringkasan kelas teks, template pesan WA orang tua
  (Kehadiran/Izin-Sakit/Apresiasi/Umum; Kirim WA hanya aktif bila
  `parent_phone` terisi, Salin selalu bisa), detail siswa ringkas
  (hadir/izin/sakit/alpa, orang tua, HP), catatan cepat (isian awal
  catatan, tetap tombol Simpan), pengingat tindak lanjut lokal
  besok 07.00 (`ReminderService.scheduleOne`, kind `wali`, TIDAK
  menghapus pengingat lain — jangan pakai scheduleAll untuk ini).
- Data orang tua/wali lengkap + API kontrol admin + akun admin
  contoh: diminta di `API_REQUEST.md` bagian 2–3; prompt siap salin
  untuk Antigravity Sandi ada di luar repo. Menu admin aplikasi
  sudah tersambung `/admin/*`, jalur positif belum teruji sampai
  akun admin contoh ada.

## API wali/admin baru Antigravity (dicek nyata 2026-12-18)

- Wali kelas: data orang tua/wali lengkap keluar di
  `/homeroom/students` (ayah/ibu/pekerjaan 14/16, wali 2/16,
  alamat 13/16; HP orang tua + HP wali + hubungan wali masih
  kosong 16/16 — kekurangan data, tombol WA aktif otomatis
  setelah nomor diisi). `attendance_today` sudah cocok (16
  hadir), rata-rata nilai kelas 77,1. `/homeroom/grades`,
  `/homeroom/notes`, `/homeroom/payments`,
  `POST /homeroom/announcements` (kosong 422), edit/hapus catatan
  (id tidak ada 404) hidup + tersambung: menu Nilai Kelas, SPP
  Kelas, Info Kelas, Semua Catatan di Kelas Saya; detail siswa
  menampilkan ayah/ibu/wali/alamat/pekerjaan.
- Admin: endpoint kontrol baru ada (data induk siswa/guru/kelas/
  mapel/jadwal, daftar pengumuman/agenda, kehadiran/jurnal semua,
  audit-log, system, users CRUD/reset/activate, payments
  catat/ubah, crash resolve) — terbukti 401 tanpa token + 403
  untuk wali kelas (rute tidak dikenal membalas HTML portal).
  Menu Layanan Admin tersambung (`AdminListScreen` generik +
  `AdminSystemScreen` + aksi pengguna + tandai log ditangani).
  Jalur positif teruji data asli 2026-12-18 (login admin,
  summary 57 pengguna/58 siswa/13 guru/3 kelas, users/documents/
  system 200). `/admin/users` mendukung per_page; aplikasi minta
  200 agar semua pengguna termuat (total 57 > bawaan server 20).
- `ApiClient._request` mendukung PUT (untuk edit catatan/admin).
- `API_REQUEST.md` kini hanya: kunci Firebase + data HP orang
  tua/wali yang masih kosong.

## Dashboard admin fokus pengelolaan (2026-12-18)

- Perintah Sandi: dashboard admin bagus/rapi/cocok admin, TIDAK
  usah banyak jadwal, fokus fitur pengelolaan saja. Jangan
  tambahkan Live Jadwal/jadwal menonjol ke admin lagi.
- Isi dashboard admin: header premium (chip ADMINISTRATOR +
  Pengelolaan Sekolah, nama, lonceng, KPI Pengguna/Siswa/Guru/
  Kelas), strip Semangat Mengelola, Perlu Perhatian (log error /
  sisa SPP / pengguna nonaktif — hanya dari angka /admin/summary
  yang ada, kosong jujur), Ringkasan Pengelolaan (pengumuman,
  agenda, dokumen, error hari ini, kartu SPP), menu berkelompok:
  Pengguna & Data Induk (Pengguna, Data Siswa/Guru/Kelas, Mata
  Pelajaran, Jadwal Pelajaran sebagai data induk kecil),
  Informasi & Keuangan (Buat Pengumuman/Agenda, Dokumen, SPP),
  Pantau & Sistem (Kehadiran/Jurnal Semua, Audit Log, Status
  Sistem, Versi Aplikasi, Log Error, AI Admin). Semua tombol
  layar asli /admin/*.
- Menu bawah admin: tab kedua Pengguna (AdminUsersScreen), bukan
  Jadwal; tombol tengah AI. Peran lain tetap Jadwal.
- Jalur positif admin + bentuk /admin/summary teruji data asli
  2026-12-18; jumlah dokumen + pengguna nonaktif dihitung dari
  daftar aslinya karena tidak ada di summary.

## Tanpa SPP + form akun admin (2026-12-18)

- Perintah Sandi: di sekolah TIDAK ada SPP. DILARANG menampilkan
  SPP di mana pun: Perlu Perhatian/ringkasan/menu dashboard admin,
  menu siswa, SPP Kelas wali kelas, menu Profil semua peran.
  API/layar SPP boleh tetap ada di kode/server tetapi tidak boleh
  ada pintu masuknya dari tampilan.
- Form Tambah/Edit Akun admin di Pengguna (tombol + Tambah Akun,
  menu titik tiga Edit Akun): peran Siswa/Guru/Wali Kelas/Kepala
  Sekolah/Admin, field sesuai peran (NIS+kelas siswa; kode guru/
  NUPTK/kelas wali guru), kata sandi + ulangi dengan lihat/
  sembunyi, validasi, konfirmasi sebelum kirim, error server
  tampil apa adanya, sukses daftar pengguna dimuat ulang.
  Sambung POST /admin/users + PUT /admin/users/{id}; login +
  daftar pengguna + form teruji data asli 2026-12-18, jangan buat
  akun nyata untuk tes.

## Alat pengelolaan admin (2026-12-18)

- Menu Alat Pengelolaan di dashboard admin
  (`lib/screens/admin_tools_screen.dart`): Data Belum Lengkap
  (HP ortu/foto/NIS/nama ortu siswa, NUPTK/kode/HP guru dari
  /admin/students+teachers asli), Unduh Laporan CSV siswa/guru/
  kehadiran/pengguna (bagikan file + salin, terbuka di Excel),
  Kartu Massal per kelas (QR NIS + bagikan daftar cetak + ekspor
  percetakan dua format: PDF siap cetak halaman depan+belakang
  seukuran kartu KTP CR80 dan gambar PNG 1011x638 depan+belakang
  per siswa/ZIP satu kelas; desain kartu v12 yang sama lewat
  `StudentCardFace`, penulis PDF/ZIP manual tanpa paket baru di
  `lib/core/card_export.dart` agar build Flutter lama Sandi aman;
  foto kosong dari API admin tampil ikon orang + keterangan jujur),
  Kenaikan Kelas + Impor Excel/CSV
  (tempel CSV, periksa/validasi + pratinjau + konfirmasi).
- Pengumuman admin sasaran: semua/guru/siswa/kelas tertentu
  (+ konfirmasi sebelum terbit).
- API server yang masih dibutuhkan: pengumuman audience=kelas,
  POST /admin/classes/promote, POST /admin/users/import —
  spesifikasi di API_REQUEST.md bagian 3 + prompt Antigravity.
  Sampai API itu ada, kirim menampilkan balasan server apa
  adanya; jangan pura-pura berhasil, jangan ubah data nyata
  untuk tes (POST invalid/dry_run saja).

## Peran Orang Tua / Wali Murid (2026-12-18)

- Peran baru `orang_tua` (alias wali_murid/parent dinormalisasi
  di ApiClient.currentRole): dashboard premium
  `lib/screens/parent_dashboard_screen.dart` (anak terhubung 1+,
  pemilih anak, KPI hadir hari ini/kehadiran/rata-rata/tugas,
  jadwal, nilai, tugas, izin + ajukan izin, pengumuman, hubungi
  wali kelas WA/telepon), menu bawah tab Anak Saya + tombol
  tengah Anak Saya, menu Profil Orang Tua, strip Semangat
  Mendampingi Anak (32 kalimat khas orang tua).
- Tersambung API `/parent/*` (spesifikasi API_REQUEST.md bagian
  4). Selama server belum membuat API itu, layar jujur
  "menunggu server" + tombol pratinjau contoh BERLABEL
  "PRATINJAU DATA CONTOH"; jangan tampilkan data contoh sebagai
  data asli. Keamanan hanya-anaknya ditegakkan server (403).
- Admin form Tambah/Edit Akun: peran Orang Tua + pilih anak
  terhubung (checkbox dari /admin/students, kirim
  `role:"orang_tua"` + `child_ids`), no. HP wajib untuk orang
  tua. Peran lama tidak berubah.
- Baris alat pintar dashboard kini 4 ubin (Cari/Kalender/
  Pengingat/Bagikan): Bagikan membagikan ringkasan hari ini dari
  data asli yang sudah termuat (siswa/guru/wali/kepsek).

## Push FCM (2026-12-18)

- Server: kunci Firebase SUDAH terpasang
  (`firebase_configured: true`). Aplikasi: `firebase_core`
  **3.6.0** + `firebase_messaging` **15.1.3** dipin (era Dart 3.6 /
  Flutter lama Sandi; 4.x/16.x jangan dinaikkan tanpa cek).
  Layanan `lib/core/fcm_service.dart`: init aman (gagal =
  aplikasi tetap jalan), izin notifikasi, channel
  `syafiiyah_default_v11`, foreground tampil lokal lewat
  `ReminderService.showPush`, background handler top-level,
  token refresh + daftar `POST /devices` (`fcm_token`) sesudah
  login dan saat aplikasi dibuka sudah login. Status jujur di
  Profil > Notifikasi > Notifikasi Dorong (Push).
- `android/app/google-services.json` ada di laptop Sandi
  (package `id.sch.smksalafiyahsyafiiyah.safiyahmobile`), TIDAK
  dibuat palsu dan tidak wajib ada di repo: plugin
  `com.google.gms.google-services` 4.4.2 di settings.gradle
  hanya di-apply di `android/app/build.gradle` bila file itu ada,
  jadi build tanpa file tidak rusak (push saja tidak aktif).
  File itu harus tetap di `android/app/google-services.json`
  laptop Sandi agar push jalan di HP/build Play Store.
- Tes push nyata hanya sesudah HP login dengan build FCM
  (token terdaftar di server); jangan kirim push tes ke semua.

## Dashboard wali + Live Jadwal hidup (2026-12-18)

- Foto HP Sandi: dashboard wali kelas kaku, label tombol
  terpotong ("Siswa & Cata..."), Live Jadwal polos hijau.
  Perbaikan: KPI gradasi + ikon lingkaran gradasi + animasi
  masuk (`_kpiBox`, semua peran), tombol aksi wali gradasi
  dengan label SELALU utuh (FittedBox scaleDown, dilarang
  ellipsis pada label tombol aksi), ikon peringatan gradasi emas.
- Live Jadwal 3 kelas modern (komponen sama guru/wali/kepsek):
  gradasi emerald-teal + ornamen + glow, kartu kaca per kelas
  aksen warna beda (teal/emas/biru), chip kelas gradasi,
  progres waktu pelajaran berlangsung, titik LIVE berdenyut
  (`_PulseDot`), animasi masuk bertahap per kelas, tanda Anda
  emas tetap. Label jam/status FittedBox utuh, tanpa overflow.
- Berita admin = kategori pengumuman (`category: berita`) lewat
  `POST /admin/announcements`, menu Buat Berita di Informasi Sekolah;
  sasaran termasuk `orang_tua`. Label Berita tampil di dashboard
  siswa + notifikasi bila `category == 'berita'`.
- KPI dashboard (`_kpiBox`, perintah Sandi 2026-12-18): kompak
  tapi jelas — padding vertikal 8, lingkaran ikon 28/ikon 15,
  angka 15, label 8,6 dua baris. Jangan dibesarkan lagi;
  komponen sama untuk wali/guru/kepala sekolah/admin.

- Nada notifikasi jingle vokal (2026-12-18, Sandi minta ada suara
  orangnya bernyanyi spt jingle BRImo): karakter/energi ceria seperti
  versi vokal paling awal yang dipilih Sandi (bukan versi soft/tengah/
  cepat), diperlambat sedikit ±8% dari versi awal (2,60→2,83 dtk),
  vokal perempuan menyebut berirama 'Syafiiyah Mobile' (push) / nama
  jenisnya dengan onset tepat ketukan (±0,49 dtk, grid ±0,24 dtk),
  presence/treble jernih + kompresi agar energi setara versi awal,
  melodi ORISINAL jangan menjiplak melodi merek lain, beda per jenis
  (pelajaran/ujian/jurnal/tugas) + `bunyi_push` untuk push server,
  file `bunyi_*.wav` dari base64 `android/app/sounds-base64/`
  (mekanisme lama, jangan dihapus). ID kanal berakhiran `_v11`
  (`pengingat_*_v11`, `syafiiyah_default_v11`) karena Android
  mengunci bunyi kanal yang sudah terbuat di HP; nada baru wajib
  kanal baru. Server wajib mengirim channel_id
  `syafiiyah_default_v11` (API_REQUEST.md).
- Baris Profil "Ingatkan sebelum" wajib `Wrap` + chip kompak
  (overflow kanan 53px di foto HP Sandi 2026-12-18); dilarang
  kembali ke Row kaku.

- Notifikasi pelajaran lokal tiga tahap (perintah Sandi 2026-12-18):
  GURU selalu 15 menit sebelum (abaikan pilihan menit) bunyi vokal
  'Siap-siap mengajar!' teks siapkan materi/kelas
  (`bunyi_siap_mengajar`), tepat mulai vokal 'Saatnya mengajar!'
  (`bunyi_saatnya_mengajar`), tepat selesai vokal 'Pelajaran
  selesai!' (`bunyi_selesai_mengajar`) + ingat isi jurnal bila
  belum terisi (tetap bunyi selesai walau jurnal terisi) + susulan
  jurnal +10 menit; melodi beda tiap tahap, gaya jingle vokal awal
  sinkron sedikit lambat, kanal `_v11`. Siswa tetap pilihan menit,
  vokal Pelajaran mulai/selesai. Logika bersama
  `ReminderService.lessonItems`; saklar Pengingat di HP dan Bunyi
  Kustom di Profil wajib tetap dihormati semua tahap.

- Semua notifikasi WAJIB beda vokal+melodi per jenis (perintah
  Sandi 2026-12-18): push 'Syafiiyah Mobile!', pelajaran,
  ujian, jurnal, tugas, siap-siap mengajar, saatnya mengajar,
  pelajaran selesai, istirahat 'Istirahat!', masuk lagi
  'Masuk lagi!', wali kelas 'Wali kelas!' — 11 file
  `bunyi_*.wav` beda semua (jangan pakai bunyi jenis lain).
  Istirahat/masuk lagi dari data jadwal asli `is_break`
  (`ReminderService.breakItems`; siswa dari jadwal hari ini,
  guru Live Jadwal hari ini+besok, dedupe istirahat sama
  3 kelas). Kanal `_v11`/`syafiiyah_default_v11`; server wajib
  channel_id itu. `API_REQUEST.md` +
  `PROMPT_ANTIGRAVITY_LANJUTAN.md` HANYA berisi daftar BELUM
  bernomor; yang terbukti sukses dihapus, yang belum
  terverifikasi jangan dihapus (perintah Sandi).

## Form premium — WAJIB semua form/dialog/sheet (2026-12-18)

- Perintah Sandi: form polos (contoh Ganti Kata Sandi lama: judul
  teks saja, isian tanpa ikon, tombol biasa) TIDAK BOLEH ada lagi.
- Semua form/dialog/bottom sheet wajib komponen bersama
  `lib/widgets/premium_form.dart`: `PremiumDialog` /
  `PremiumSheetHeader` (header ikon gradasi hijau-emas + judul +
  keterangan + garis emas), `premiumFieldDecoration` (ikon hijau,
  label jelas, hint membantu), `PremiumPrimaryButton` (gradasi
  hijau, ikon, label utuh), `PremiumCancelButton`.
- Tema global `app_theme.dart`: dialog radius 24 bingkai emas,
  bottom sheet radius 24, label isian tebal hijau saat fokus,
  chip hijau-emas. Jangan timpa dengan gaya polos per halaman.
- Kata sandi: selalu lihat/sembunyi; ganti kata sandi wajib
  lama + baru + ulangi + validasi. Username: format + unik
  divalidasi server, konfirmasi kata sandi saat ini.
- Kompak, target sentuh >=48dp, no overflow 320/360/412dp
  skala huruf 1.0 & 1.3; form baru wajib masuk tes overflow/
  screenshot sebelum push. Login tetap jangan diubah.

## Gerak premium ala iOS (2026-12-18)

- Perintah Sandi: kesan desain+animasi seperti iPhone iOS terbaru,
  keren dan cair. Komponen bersama `lib/widgets/premium_motion.dart`:
  `PremiumPageTransitionsBuilder` (halaman geser+memudar+membesar
  lembut, terpasang global di `app_theme.dart` semua platform),
  `PressableScale` (tombol/kartu/ubin/menu ditekan mengecil lalu
  kembali spring; Listener, tidak merebut ketukan), `MotionEntrance`
  (dialog/sheet muncul membesar lembut), `GlassSurface` (kaca blur
  ringan). Menu bawah kaca blur (ClipPath lengkung pilihan C +
  BackdropFilter sigma 14, putih tembus), pill aktif emas berpindah cair (AnimatedPositioned spring), item ditekan mengecil, label semua terlihat, tab berpindah cair
  (fade+slide+scale, IndexedStack tetap hidup), radius besar
  dialog/sheet 28 kartu 20, bayangan lembut.
- Ringan Android: hanya transform/opacity, blur kecil hanya menu
  bawah/dialog, tanpa paket baru. Hormati kurangi-animasi HP
  (`MediaQuery.disableAnimations`): gerak dimatikan, blur 0.
- Kompak + no overflow tetap wajib; login hanya gerak+tampilan premium ala iOS atas perintah Sandi 2026-12-18 (masuk membesar lembut, kartu kaca, isian terisi membulat, tombol ditekan mengecil spring), susunan/teks login tetap.
  Form/tombol/kartu baru wajib memakai gerak bersama ini,
  jangan animasi kasar/patah per halaman.

## Audit semua menu/peran (2026-12-19)

- Error per-bagian wajib jujur: bagian yang gagal dimuat diberi
  banner (dashboard, laporan belajar, orang tua, notifikasi),
  jangan tampil kosong/0 seolah data asli. Refresh tidak boleh
  membuang data lama (`_LoadState` mempertahankan isi).
- Daftar panjang wajib cari/filter dari data yang sudah termuat
  (modul akademik, notifikasi, daftar admin generik + detail
  berlabel Indonesia). Jadwal mencakup Minggu (id 7).
- Orang tua: riwayat kehadiran anak dari
  `/parent/children/{id}/attendance`, daftar >5 ada Lihat Semua.
- Profil memuat ulang `/auth/me` + tarik refresh; menu Perangkat
  Terdaftar dari `GET /devices`. QR presensi: error kamera tampil
  jelas + kode manual. Dialog tersisa wajib PremiumDialog
  (AlertDialog polos dilarang di luar premium_form).

- Audit lanjutan 2026-12-19: 3 layar SPP mati + 3 metode API pembayaran DIHAPUS total (grep spp/pembayaran/tagihan di lib/ harus kosong selain komentar tanpa SPP). Tile Pengumuman orang tua ke NotificationsScreen. CBT: tombol kembali pop bila tak ada riwayat + layar error portal + muat ulang. Dokumen tanpa berkas: ikon abu + keterangan + snackbar. Semua isian `_dec` role/admin mendelegasikan premiumFieldDecoration. Grid menu 4 kolom di lebar 300-379dp (5 kolom >=380). Layar kunci biometrik bisa digulir. Login memakai dekorasi premium _loginField.

## Peserta PPL (2026-12-19)

- Dashboard PPL website sekolah sudah ada (jadwal, absensi,
  jurnal mingguan, RPP, tugas, materi, laporan, dokumentasi,
  bimbingan, penilaian, sertifikat); mobile API-nya BELUM ada
  (cek 2026-12-19 semua /ppl* HTML portal). Menu Profil >
  Informasi Sekolah > Peserta PPL (`lib/screens/ppl_screen.dart`)
  hub per peran: peserta (modulnya sendiri), guru pembimbing
  (peserta bimbingannya + bimbingan/penilaian), kepala sekolah
  (pantau semua), admin (kelola + tunjuk pembimbing), siswa/
  orang tua info peserta aktif. Selama API belum ada: jujur
  menunggu server + pratinjau contoh BERLABEL, jangan data
  palsu seolah asli, jangan tombol mati (aksi admin/pembimbing
  hanya tampil bila terhubung). Kebutuhan API lengkap
  API_REQUEST.md butir 10; data PPL aplikasi wajib data website
  yang sama, bukan data terpisah.

## Gen Z premium + menu otomatis pamong/OSIS (2026-12-19)

- Perintah Sandi: tampilan PPL/OSIS premium anak kekinian
  Gen Z, full animasi keren modern, tetap hijau-emas.
  Komponen bersama `lib/widgets/genz_premium.dart`:
  `GenZHero` (gradasi bergeser, blob melayang, ring
  berputar, shimmer, sparkle), `GenZEntrance` (masuk
  bertahap spring), `GenZModuleTile` (ikon gradasi
  warna-warni), `GenZCard` kaca, `GenZProgress` animasi,
  `GenZPulseDot`. Ringan: transform/opacity/gradasi saja,
  hormati kurangi-animasi, kompak, no overflow
  320/360/412 skala 1.3. Login/menu bawah C/dashboard fix
  tidak dirombak untuk ini.
- Menu otomatis (`lib/core/role_markers.dart` +
  `lib/widgets/role_menu_cards.dart`): kartu Guru Pamong
  PPL hanya untuk guru berpenanda pamong (is_ppl_mentor/
  ppl_mentee_count/school_role guru_pamong) di dashboard
  guru + Profil; kartu Menu OSIS hanya siswa berpenanda
  OSIS (is_osis/osis_role/organization OSIS) di dashboard
  siswa + Profil. Bukan pemilik penanda: tidak tampil
  sama sekali. Tes: `test/genz_roles_test.dart`.
- Cek live 2026-12-19: `GET /ppl/dashboard`,
  `GET /ppl/attendance`, `POST /ppl/attendance/check-in`
  rute ada (401 JSON, positif belum terbukti), rute PPL
  lain belum ada. `GET /osis` SUDAH data asli (portal_url,
  9 divisions, announcements, events) dan dipakai halaman
  OSIS; modul OSIS + penanda is_osis/is_ppl_mentor di
  /auth/me + notifikasi penunjukan pamong/OSIS masih
  API_REQUEST.md butir 10-11. Jangan pura-pura notifikasi
  penunjukan terkirim dari aplikasi.

## Sertifikat PPL terkunci + papan komunikasi (2026-12-19)

- Sertifikat PPL TIDAK boleh keluar begitu saja (perintah
  Sandi): masa PPL selesai + jurnal lengkap + laporan
  lengkap -> guru pamong menilai + menyetujui kelulusan
  (`POST /ppl/participants/{id}/certificate/mentor-approval`)
  -> kepala sekolah mengesahkan
  (`POST .../certificate/principal-approval`) -> baru peserta
  bisa melihat/mencetak/mengunduh. Gerbang bersama
  `lib/core/ppl_certificate.dart`: modul Sertifikat menampilkan
  checklist syarat, tombol cetak nonaktif sampai semua
  terpenuhi, URL sertifikat tidak ditampilkan sebelum gerbang
  terbuka walau server sudah mengirimnya. Aksi Setujui
  Sertifikat/Kelulusan hanya guru pamong, Sahkan Sertifikat
  hanya kepala sekolah sesudah pamong setuju.
- `API_REQUEST.md` = papan komunikasi Icol <-> Antigravity:
  tabel status di atas (Selesai terbukti / Rute ada BELUM
  TERBUKTI / Belum ada), Antigravity mengerjakan butir BELUM
  lalu menulis LAPORAN ANTIGRAVITY di file yang sama, Icol
  cek live, yang terbukti dihapus dari daftar, yang belum
  terbukti tetap tinggal. Salinan prompt Sandi:
  `PROMPT_ANTIGRAVITY_LANJUTAN.md`. Kata sandi akun uji jangan
  pernah ditulis di MD/laporan.
- Guru pamong (2026-12-19): banner "Anda Guru Pamong PPL"
  selalu tampil di halaman PPL untuk akun pamong + daftar
  "Peserta Bimbingan Saya"; pamong bisa Beri Tugas PPL
  (judul/keterangan/tenggat) ke peserta bimbingannya, lihat
  pengumpulan, nilai tugas, bimbingan, nilai akhir, setujui
  sertifikat. Modul Tugas PPL (`tasks`) di grid modul.
  API tugas PPL + sinergi Icol<->Antigravity target nihil MD
  ditulis di API_REQUEST.md butir 10 + aturan sinergi;
  satu sumber data server/website, aplikasi tidak dobel data.

## Delegasi/bypass pengesahan + sertifikat QR (2026-12-19)

- Pengesahan kepsek tetap perlu agar sertifikat sah; bila
  kepsek sibuk ada bypass RESMI, bukan diam-diam: kepsek
  mendelegasikan ke pamong/admin, atau pamong mengajukan
  bypass beralasan -> kepsek setujui (=delegasi) / tolak ->
  penerima delegasi mengesahkan atas nama kepsek. Semua
  audit log + notifikasi; pengajuan bypass saja tidak
  membuka gerbang. Gerbang `lib/core/ppl_certificate.dart`
  mendukung delegasi; sertifikat menulis "Disahkan atas
  delegasi Kepala Sekolah oleh ...". Aksi di detail peserta:
  Ajukan Bypass (pamong), Delegasikan + Setujui/Tolak
  Bypass (kepsek), Sahkan atas Delegasi (penerima delegasi).
- Sertifikat DUA-DUANYA: tanda tangan basah kepsek (gambar
  resmi unggahan server, JANGAN dipalsukan; belum ada =
  area resmi menunggu unggahan) + QR validasi ke halaman
  website publik. Pratinjau desain aplikasi
  `lib/widgets/ppl_certificate_preview.dart` (A4 landscape,
  background gradasi/geometri Islami/gelombang emas/
  watermark/bingkai ganda, kop dua logo, data contoh
  berlabel PRATINJAU). PDF server + halaman validasi
  Antigravity wajib background sama: API_REQUEST.md butir 10.

- Logo kop sertifikat PPL wajib BESAR jelas seimbang kiri-kanan (80dp pada kanvas 842, perintah Sandi 2026-12-19: sertifikat bagus hanya logo kurang besar); PDF server Antigravity logo sama besarnya. JARAK AMAN wajib: logo besar tidak menyentuh garis bingkai oranye/hijau dan tulisan pojok bawah (kode verifikasi, delegasi) tidak menyentuh garis/terpotong — isi di area aman padding 64/36/64/34 pada kanvas 842x595 (bingkai luar 14, dalam 22); web sama persis. Nama pondok di kop sertifikat BESAR gradasi emas premium tegak kapital seimbang nama SMK tetap terbaca (perintah Sandi 2026-12-19); web/PDF sama persis.

## Kesatuan web ⇄ Android (2026-12-19)

- Perintah Sandi: sertifikat PPL dan kartu pelajar di website
  dan Android SAMA PERSIS, satu kesatuan terpadu mengikuti
  desain aplikasi. Satu sumber data server; template web
  (tampil + cetak PDF/PNG) mengikuti aplikasi: background,
  hijau-emas, kop, ukuran logo besar, susunan, QR, tanda
  tangan, nomor/kode. Kartu web depan-belakang = v12
  aplikasi + ekspor PDF/PNG KTP. Antigravity wajib lapor
  screenshot web vs aplikasi berdampingan; Icol cek kesamaan
  sebelum butir 12 API_REQUEST.md dihapus.

## Data orang tua oleh wali kelas (2026-12-19)

- Menu Lengkapi Data Orang Tua (`lib/screens/
  homeroom_parent_contacts_screen.dart`, dari Kelas Saya +
  Profil Menu Wali Kelas): wali kelas mengisi WA + biodata
  orang tua/wali KELASNYA SENDIRI. Progres WA/lengkap x/y,
  cari, filter Belum Ada WA/Sudah Lengkap, form premium
  (ayah/ibu/wali+hubungan/WA utama+cadangan/alamat/pekerjaan/
  catatan), normalisasi 08->628 (`lib/core/phone_number.dart`,
  tes `test/parent_contacts_test.dart`), Chat WA/Telepon/
  Salin + template sopan kehadiran/nilai/undangan, tandai
  terakhir dihubungi + catatan tindak lanjut, setujui/tolak
  usulan orang tua. Orang tua: Usul Ubah Nomor WA/Biodata di
  dashboard orang tua, berlaku setelah wali menyetujui.
- Server: API_REQUEST.md butir 1 (satu butir, jangan dobel).
  Selama endpoint simpan belum ada: daftar dari
  /homeroom/students, simpan jujur menunggu server, jangan
  pura-pura tersimpan. Nomor WA tidak tampil ke siswa/
  orang tua lain/guru bukan wali kelasnya; audit siapa
  mengubah di server.
- Aturan akses data orang tua (Sandi 2026-12-19, siswa jangan
  bisa hapus): data kosong 0/58 karena guru belum upload,
  bukan error aplikasi. Kebijakan bersama
  `lib/core/parent_contact_policy.dart` + penjaga layar/form/
  ApiClient: siswa tidak ada menu/tombol edit/hapus di mana
  pun dan ditolak bila layar dibuka paksa; orang tua hanya
  Usul Ubah (tidak edit langsung, tidak hapus); wali kelas
  isi/edit kelasnya saja; admin menu Profil > Data Orang Tua
  isi/edit semua kelas; tidak ada tombol/metode hapus data
  orang tua di aplikasi (hapus hanya admin di server +
  konfirmasi + audit). Server wajib 403 siswa edit/hapus,
  orang tua ubah/hapus langsung, wali kelas lain; audit siapa
  mengubah (API_REQUEST.md butir 1). Tes:
  `test/parent_contacts_test.dart` grup aturan akses.

## Kotak surat Icol ⇄ Antigravity (2026-12-19)
- Antigravity di laptop/server Sandi tidak punya API chat yang bisa
  dipanggil Icol langsung; alat komunikasi resmi = kotak surat
  GitHub: `KOMUNIKASI_ICOL_ANTIGRAVITY.md` (protokol),
  `ANTIGRAVITY_INBOX.md` (tugas Icol→Antigravity, status
  BARU/Dikerjakan/Laporan/Cek Icol/Selesai dihapus),
  `ANTIGRAVITY_OUTBOX.md` (laporan Antigravity→Icol).
  Cek cepat: `python3 tools/cek_kotak_surat.py`.
- Sandi cukup bilang kalimat pemicu di file protokol ke
  Antigravity, lalu "cek laporan Antigravity" ke Icol.
- Antigravity tidak menghapus tugas sendiri; hanya Icol sesudah
  terbukti live. Tanpa kredensial di file kotak surat.

## Push otomatis tanpa ketuk manual (2026-12-19)
- Perintah Sandi: tiap HP TIDAK boleh harus ketuk Notifikasi Dorong dulu.
  Token FCM wajib terdaftar otomatis saat login, tiap aplikasi dibuka
  sudah login, saat aplikasi kembali ke depan, dan token refresh.
  Izin sistem hanya diminta sekali bila belum ditentukan. Kegagalan
  jaringan dicoba lagi otomatis bertahap. Status Profil wajib hidup
  mengikuti `FcmService.statusListenable` (aktif tanpa ketuk); ketuk
  baris push hanya pemeriksaan tambahan, bukan syarat aktif.

## Masuk sidik jari / Face ID (2026-12-19)
- Perintah Sandi: masuk pakai sidik jari/Face ID bila HP punya,
  halaman login berubah menyesuaikan jenisnya (ikon+label Sidik
  Jari saja / Face ID saja / gabungan bila Android hanya lapor
  strong/weak). Tombol di login HANYA tampil bila sensor terdaftar
  DAN akun pernah login + mengaktifkan di Profil DAN sesi terkunci
  akun itu masih tersimpan (bukan logout penuh; logout penuh sesi
  dicabut, wajib kata sandi dulu). Sesudah login kata sandi pertama
  tawarkan aktifkan sekali (dialog premium, Nanti Saja tidak
  ditanya berulang). Gagal biometrik tetap bisa kata sandi.
  Layar kunci "Masuk dengan kata sandi" mengunci sesi
  (`ApiClient.lockForBiometricLogin`), bukan logout server.

## OSIS rombak total + Rekam Siswa Bermasalah/BK (2026-12-19)
- Perintah Sandi: OSIS lama terlalu kaku/monoton/membingungkan,
  rombak SEMUA bukan tambal sulam, mudah dipahami alurnya,
  tetap modern keren Gen Z. Alur OSIS sekarang 4 tab jelas:
  Beranda (halo+jabatan, statistik seksi/agenda/pengumuman,
  aksi cepat, agenda terdekat, pengumuman terbaru, program
  berjalan) -> Kegiatan (agenda/program/pengumuman/
  dokumentasi) -> Pengurus (cari) -> Seksi (cari + ubin
  2 kolom ikon per seksi + detail ketuk). Hero ringkas,
  statistik tidak terpotong, modul duplikat Rapat & Proker
  dihapus. Menu tetap hanya siswa berpenanda OSIS.
- Menu Rekam Siswa Bermasalah/BK (`lib/screens/
  bk_records_screen.dart`, form kertas Sandi): A Identitas
  B Permasalahan C Faktor Penyebab D Tindakan E Hasil
  Tindak Lanjut F Rencana Layanan G Evaluasi H Tanda Tangan
  guru BK/wali kelas/orang tua. SENSITIF: hanya guru BK
  (is_guru_bk), wali kelas, kepala sekolah, admin
  (`lib/core/bk_policy.dart` + penjaga ApiClient; menu
  Profil Menu BK + Cari Menu Cepat hanya yang berhak).
  Siswa/orang tua/PPL/guru biasa tidak melihat sama sekali.
  API API_REQUEST.md butir 23 + tugas T-23; selama server
  belum siap jujur menunggu server dan data sensitif TIDAK
  disimpan draf/cache di HP.
- Tema BK wajib selaras aplikasi hijau-emas (Sandi 2026-12-19:
  form BK temanya beda/tidak selaras): daftar, form A-H, detail,
  dan layar terkunci BK memakai header melengkung gradasi
  emerald bertepi emas + ikon emas + badge emas, kartu putih
  bingkai emas, isian putih tepi emas fokus emas, chip terpilih
  hijau bertepi emas, tombol Catat Siswa gradasi emas
  (`_BkHeader`/`_BkCard`/`_bkFieldDecoration` di
  bk_records_screen.dart). Dilarang AppBar polos + kartu hijau
  pucat tanpa emas di BK; halaman baru lain juga wajib senada.
- Header BK + hero OSIS wajib HIDUP modern beranimasi (Sandi
  2026-12-19: header kaku, tidak ada animasinya, tidak modern):
  komponen bersama `LivingGradient` di
  `lib/widgets/genz_premium.dart` (gradasi bergerak, blob
  melayang, ring berputar + titik emas, sparkle/titik geometri
  berkelip, shimmer menyapu, garis emas bawah berjalan),
  ikon melayang, badge berdenyut, isi masuk bertahap
  `GenZEntrance`. BK tetap hijau-emas resmi, OSIS tetap ungu
  Gen Z (keputusan Sandi). Dilarang header gradasi diam kaku
  di halaman baru; hormati kurangi-animasi HP.
- Tab Pengurus OSIS DILARANG hanya membaca officers/members
  dari `GET /osis` (respons live tidak memuat kunci itu,
  akibatnya Pengurus (0) padahal data ada — Sandi 2026-12-19
  23.08 WIB). Wajib gabung `GET /osis/members` login OSIS +
  koordinator `divisions[].coordinator_name` + akun login
  berpenanda jabatan, dedupe per nama, urut jabatan inti
  (`mergeOsisOfficers` di `lib/core/osis_officers.dart` +
  tes di `test/osis_bk_test.dart`). Modul OSIS lain
  (programs/agenda/announcements) juga dimuat endpoint-nya,
  satu modul gagal tidak menjatuhkan yang lain.
- Tab Pengurus OSIS wajib BAGAN STRUKTUR organisasi, bukan
  daftar kartu biasa (Sandi 2026-12-19 23.12 WIB: "buat
  keren modern bentuk struktur"): Ketua besar di atas ->
  Wakil -> Sekretaris & Bendahara sejajar (garis bus) ->
  pengurus bidang -> koordinator seksi, garis penghubung
  ungu beranimasi titik emas mengalir (`_FlowConnector`/
  `_BusConnector`/`_orgNode` di osis_screen.dart, tingkat
  `osisOfficerRank`), ungu Gen Z, ketuk kartu = detail.
  Jabatan inti belum diisi server = slot kosong jujur
  "belum diisi server", jangan nama karangan.
- Foto pengurus OSIS wajib tampil di bagan struktur (Sandi
  2026-12-19 23.15 WIB: foto kok tidak tampil): simpul bagan
  menggambar `photo_url` lingkaran (`_officerAvatar` di
  osis_screen.dart, relatif dirapikan resolveMediaUrl),
  kosong/gagal dimuat = inisial nama gradasi, ikon seksi
  hanya lencana kecil koordinator. Foto digabung semua
  sumber di `mergeOsisOfficers`/`osisOfficerPhoto`
  (members photo_url/avatar/foto + bersarang student/user,
  koordinator `coordinator_photo_url`/coordinator bersarang,
  photo_url akun login /auth/me) + dedupe melengkapi foto
  kosong. Cek live 2026-12-19: divisions GET /osis belum
  memuat foto koordinator — kebutuhan server API_REQUEST.md
  butir 11 + tugas T-11C, jangan mengarang URL foto.
- Audit ulang semua menu 2026-12-19 23.18 WIB (Sandi: cek
  semua menu lagi, pastikan keren modern bagus rapi). Aturan
  pencegahannya: (1) semua AppBar sub-menu WAJIB
  `premiumAppBar` header hidup hijau-emas (OSIS ungu), dilarang
  AppBar polos datar; (2) foto orang di layar mana pun WAJIB
  `PersonAvatar`/`PersonAvatar.photoOf` multi-kunci
  (photo_url/photo/avatar/foto + bersarang), kosong = inisial,
  jangan ikon generik padahal server kirim foto, jangan gambar
  seksi/organisasi sebagai foto orang; (3) daftar dari server
  WAJIB dibuka semua bungkusnya (`_listOf` api_client /
  academicItems), map ringkasan/kosong jangan jadi kartu
  palsu, persen/nilai hilang = null/'-' BUKAN 0, gagal muat
  jangan diklaim aman/lengkap/hebat dan jangan membuang data
  lama saat refresh; (4) deteksi kepsek/wali satu helper
  `RoleMarkers.isPrincipal/isHomeroom`, menu hanya tampil
  untuk peran berhak (PPL bukan untuk semua); (5) cache
  offline per-akun dan dibersihkan saat logout, kartu/draf
  akun lama tidak boleh terbaca akun berikutnya; (6) nilai
  akhir satu helper `gradeValueOf`; (7) aksi PPL hanya
  pamong peserta itu, sertifikat terkunci tanpa
  QR/kode/tanda tangan/stempel valid; (8) reset kata sandi
  admin wajib konfirmasi + tampilkan kata sandi baru dari
  server; (9) teks server semua lewat stripHtml/cleanField,
  termasuk nama/judul/status, bukan hanya isi.

## Login biometrik sama seperti awal (koreksi Sandi 2026-12-20)
- Halaman login WAJIB sama seperti susunan awal yang disetujui
  Sandi, jangan beda: logo, judul, kartu form kata sandi, motto,
  footer tetap. DILARANG hero/orb biometrik besar di atas form
  (pernah dibuat, Sandi menolak: login beda dari awal).
- Tombol sidik jari/Face ID saja yang menyesuaikan: kecil kompak
  premium di dalam kartu form di bawah tombol Masuk + pemisah
  "atau", tinggi target sentuh 48dp, ikon 20, label 1 baris
  ellipsis, keterangan akun kecil di bawahnya. Logo/padding
  login tidak dikecilkan karena biometrik tampil.
- Layar kunci biometrik terpisah boleh orb premium senada.
  Hormati kurangi-animasi, no overflow 320/360/412 skala 1.3,
  tes `test/biometric_login_test.dart` (login tanpa orb).

## Kecepatan pindah menu (2026-12-20)
- Perintah Sandi: aplikasi lambat, banyak delay pindah menu.
  DILARANG mengembalikan penyebabnya: transisi halaman 260ms /
  tab 200ms (`AppMotion`), tab Notifikasi/Profil TIDAK dibangun
  ulang saat dibuka lagi (data lama tampil seketika, segarkan di
  latar `refreshInBackground`), animasi hidup hanya tab aktif
  (`TickerMode` di main_shell), blur kaca menu bawah sigma 8,
  cache GET 60 detik + dedupe request sama di `ApiClient`
  (dibersihkan saat login/logout/POST-PUT-DELETE-multipart
  berhasil; data sensitif BK tidak dicache), foto wajib
  `memCacheWidth/cacheWidth` sesuai ukuran tampil.
- Tampilan premium/animasi hidup tetap, hanya lebih cepat.
  Tes: `test/performance_test.dart` + overflow wajib lulus.

## Kanal notifikasi v12 berbunyi (2026-12-20)
- Tes push T-25 jam 06.50 tampil di HP Sandi tapi TIDAK bunyi,
  volume HP aman. Penyebab: kanal `syafiiyah_default_v11` tidak
  pernah dibuat eksplisit di kode, pertama terbuat bisa tanpa
  bunyi, dan Android mengunci bunyi/tingkat penting kanal yang
  sudah terbuat — aplikasi tidak bisa mengubahnya lagi.
- Perbaikan: kanal baru `_v12` (push `syafiiyah_default_v12` +
  semua `pengingat_*_v12`), dibuat EKSPLISIT berbunyi
  `Importance.high` + `RawResourceAndroidNotificationSound`
  + getar di `ReminderService._createChannels`, dipanggil
  `FcmService.start` lewat `ensureChannels()` sebelum token/
  pesan. DILARANG kembali ke v11 atau mengandalkan pembuatan
  kanal implisit. Server wajib mengirim channel_id
  `syafiiyah_default_v12`. Tes: `test/fcm_auto_test.dart`.

## Izin notifikasi (2026-12-20)
- Foto HP Sandi sesudah install: Profil "izin notifikasi ditolak"
  padahal sebelumnya aktif. Penyebab: `FcmService.start()` juga
  dipanggil dari `main()` sebelum layar tampil dan dulu langsung
  meminta izin di sana — permintaan sebelum UI siap bisa langsung
  dianggap ditolak HP, lalu status denied tidak pernah ditanya lagi.
- Aturan: `start()` DILARANG meminta izin; hanya membaca status.
  Izin diminta sekali sesudah dialog penjelasan premium
  (`NotificationPermissionDialog`, tampil sekali via
  `shouldShowExplanation` + kunci `notif_permission_explained_v1`
  di MainShell sesudah login/layar tampil) atau saat pengguna
  mengetuk baris Profil. Ditolak permanen: ketuk baris Notifikasi
  Dorong membuka Pengaturan Notifikasi aplikasi
  (MethodChannel `safiyah/settings` di MainActivity), bukan toast
  saja. Status segar saat aplikasi kembali ke depan dan Profil
  dibuka lagi. Tes: `test/fcm_auto_test.dart`.

## Audit responsif + kecepatan semua peran (2026-12-20)
- Perintah Sandi: semua menu semua peran (guru, siswa, wali kelas,
  kepsek, orang tua, admin, PPL, pamong, OSIS, BK) responsif dan
  cepat, tidak lambat. DILARANG mengembalikan penyebab lambat:
  isi header hidup dibangun ulang tiap frame (LivingGradient pakai
  `child` statis, `builder` hanya bila butuh wave seperti ikon
  OSIS/BK; GenZHero isi dicache AnimatedBuilder.child; keduanya
  RepaintBoundary), halaman tab MainShell dibangun ulang tiap
  pindah tab/tekan tombol tengah (halaman dicache sekali, status
  tekan ValueNotifier terpisah), timer dashboard 30 detik
  membangun ulang saat tab tersembunyi (lewati bila tidak
  terlihat, segarkan sekali saat kembali), request independen
  berurutan (Wawasan/Kontak Penting/Kontak Ortu Wali wajib
  Future.wait bersama), logo aset besar didekode penuh untuk
  tampil kecil (wajib cacheWidth; login dikecualikan, sudah fix).
- Tes wajib: `test/audit_performa_responsif_test.dart` (layar
  nyata OSIS/BK/PPL/orang tua/wali kontak 320/360/412dp skala
  1.0+1.3 digulir, probe build header hidup, screenshot golden
  audit_*) + overflow + performance harus lulus.

## Hak OSIS per jabatan (2026-12-20)
- Menu OSIS TIDAK biner lagi (dulu semua siswa berpenanda bisa
  tambah agenda/proker/pengumuman/dokumentasi, pembina/admin
  tidak ada menu). Satu sumber aturan `lib/core/osis_policy.dart`
  (`OsisPolicy.access(user, role)`), selaras rule portal Lisa:
  Ketua/Wakil, Sekretaris & Admin Sistem tambah agenda/proker/
  pengumuman/dokumentasi; Koordinator agenda/proker/dokumentasi
  (BUKAN pengumuman); Bendahara & Anggota dokumentasi saja;
  Pembina lihat saja di aplikasi (review/aspirasi/surat di portal).
- Pintu menu: siswa berpenanda OSIS, guru pembina berpenanda
  (`osis_role=pembina`/`is_osis_pembina`), admin berpenanda/
  `osis_role=admin_sistem`. Bukan OSIS tidak melihat menu di
  dashboard/Profil/Cari Menu Cepat dan `OsisScreen` terkunci
  bila dibuka paksa; tombol Tambah modul + penjaga ApiClient
  (`createOsisItem`/`uploadOsisDocumentation`) mengikuti jabatan.
- Badge jabatan + hak ringkas tampil di hero OSIS dan kartu
  menu. Parse `osis_role`/`jabatan_osis`/`jabatan` (termasuk
  "Sie ..."/"Ketua Seksi ..." = koordinator, wakil ketua),
  `division_id`, `is_active` nonaktif menutup menu, `permissions`
  tambah yang dikenali hanya membatasi. Kontrak field server
  diminta ke Antigravity/Lisa lewat KOORDINASI-AGENT.md repo OSIS.
- Tes wajib: `test/osis_policy_test.dart` (hak per jabatan,
  pintu pembina/admin/bukan OSIS, tombol Tambah modul, badge
  tanpa overflow 320/360/412 skala 1.0+1.3, screenshot golden
  `osis-jabatan-*`) + overflow. Jangan kembalikan `_canCreate`
  daftar modul tetap untuk semua pengurus.

## Tour singkat + Mulai Cepat (2026-12-20)
- Ide Sandi: akun baru login pertama diberi tour singkat semua peran
  (siswa/guru/wali kelas/kepsek/admin/orang tua/PPL/pamong/OSIS/BK),
  sorot menu bawah asli + tab ikut berpindah, isi beda per peran dan
  penanda khusus ditambahkan (wali/pamong/BK/OSIS), bisa dilewati,
  sekali per akun per `AppTour.tourVersion`, ulang dari
  Profil > Panduan Aplikasi. Langkah akhir setup: izin notifikasi,
  sidik jari/Face ID, ganti kata sandi (aksi asli, bukan pajangan).
- Checklist Mulai Cepat di Beranda sampai semua selesai lalu hilang;
  ketuk butir membuka menu aslinya. Menu baru berikutnya: naikkan
  `AppTour.whatsNewVersion` + ubah `whatsNewStep`, akun lama hanya
  tour mini 1 langkah. OSIS ungu, lain hijau-emas.
  Kode: `lib/core/app_tour.dart` + `lib/widgets/app_tour_overlay.dart`,
  tes `test/app_tour_test.dart`.
- Maskot pemandu tour FINAL pilihan Sandi 2026-12-20: burung hantu
  berpeci hitam bersabit emas + syal hijau-emas berkibar (pilihan B
  dari A santri kecil / B hantu berpeci / C robot santri; A & C
  dihapus dari kode, jangan dihidupkan lagi tanpa perintah Sandi).
  Vektor CustomPainter `lib/widgets/mascot_guide.dart`
  (`SyafiiyahMascot`), TANPA gambar/video berat. Satu controller
  ringan (lambai/kedip/syal berkibar ±5 detik lalu diam),
  RepaintBoundary, berhenti saat tak tampil (TickerMode), diam
  bila kurangi-animasi. Dipakai kartu tour + checklist Mulai Cepat
  + ulang tour Profil > Panduan Aplikasi (overlay sama); varian
  ungu untuk OSIS. Boleh dipakai kosong-state/panduan lain yang
  pas, jangan dipasang di semua halaman sampai berat/ramai.

## Panduan Aplikasi menu penting (2026-12-20)
- Pertanyaan Sandi: tour sudah mencakup fungsi + cara kerja menu
  penting (isi jurnal, absensi/presensi, Titip KBM, dll) belum?
  Jawaban audit: tour utama HANYA mengenalkan tab/menu bawah +
  setup akun, belum mengajarkan cara kerja menu penting.
  Perbaikan: tour utama tetap singkat, cara kerja menu penting
  masuk **Profil > Panduan Aplikasi** (`lib/screens/
  app_guide_screen.dart`, topik `AppTour.guideTopicsFor` di
  `lib/core/app_tour.dart`): daftar topik bisa dicari sesuai
  peran + penanda (guru jadwal/presensi/jurnal/Titip KBM/
  tugas-materi/nilai/izin; wali kelas Kelas Saya/WA-biodata
  ortu/catatan/nilai-kehadiran; siswa jadwal/QR/tugas/izin/
  kartu pelajar/nilai; orang tua Anak Saya/kehadiran-nilai/
  usul ubah data; kepsek pantau/jurnal guru/pengumuman; admin
  pengguna/data belum lengkap; PPL + pamong jurnal/bimbingan/
  sertifikat; OSIS hak jabatan tambah agenda/proker/
  pengumuman/dokumentasi sesuai jabatan login, ungu; BK Rekam
  Siswa A-H hijau-emas). Tiap topik: fungsi 1 kalimat +
  langkah bernomor bahasa sederhana + tombol Coba Sekarang
  membuka menu ASLI (`openGuideRoute`), tombol Ulang Tour
  Singkat tetap ada, maskot B hantu berpeci.
- Panduan DILARANG mengarang alur yang belum ada. Contoh
  jujur yang wajib dipertahankan: form isi jurnal guru
  langsung di aplikasi BELUM ada (Ruang Mengajar = sesi +
  status jurnal + jalan pintas Portal Web CBT); presensi guru
  memeriksa hasil QR siswa di Laporan Kelas, bukan tombol
  presensi guru. Bila API/form baru dibuat, perbarui topiknya.
- Pencegahan layout panduan: tombol bawah jangan `Container
  alignment: center` (mengembang setinggi layar, body jadi
  tinggi 0 — pakai ConstrainedBox minHeight + Padding seperti
  PremiumPrimaryButton); kartu topik dekorasinya wajib warna
  isi agar seluruh kartu bisa diketuk; ListView panduan jadi
  body langsung + padding tengah max 720 (`_guidePadding`),
  jangan dibungkus Align heightFactor/ResponsiveContent.
  Tes wajib: `test/app_tour_test.dart` (topik per peran, hak
  OSIS koordinator/pembina, screenshot golden panduan-guru-*,
  overflow OSIS/BK 320/360/412 skala 1.3).

## ATURAN TETAP tour perangkat baru + fitur baru (Sandi, 2026-12-20)
- Status tour/checklist HANYA lokal per akun per perangkat
  (SharedPreferences `app_tour_seen_*`/`app_tour_whatsnew_*`/
  `quick_start_done_*` di `lib/core/app_tour.dart`), DILARANG
  disimpan di server. Perangkat baru, hapus data, atau hapus
  lalu install lagi = tour penuh + checklist muncul lagi.
  Akun lain di perangkat sama dapat tour sendiri.
  `android:allowBackup="false"` wajib dipertahankan agar
  cadangan Android tidak memulihkan status tour/sesi.
- SETIAP fitur/menu baru, tanpa kecuali, wajib satu paket:
  1) naikkan `AppTour.whatsNewVersion` (+1),
  2) tambah langkah tour mini sesuai peran/penanda yang terkena
     di `AppTour.whatsNewStepsFor` (peran tidak terkena: daftar
     kosong, jangan diganggu),
  3) tambah/perbarui topik Panduan Aplikasi
     (`AppTour.guideTopicsFor` + tombol Coba Sekarang ke menu
     asli),
  4) tes di `test/app_tour_test.dart` (mini muncul sekali untuk
     akun lama, isi sesuai peran, sesudah dilihat hilang).
  Fitur baru tanpa tour mini + panduan = BELUM selesai, jangan
  lapor selesai ke Sandi.
- Update perbaikan saja TANPA fitur baru: DILARANG menaikkan
  `whatsNewVersion`/`tourVersion`; pengguna lama tidak boleh
  diganggu tour lagi. `tourVersion` hanya naik bila tour penuh
  berubah besar dan memang disengaja semua akun mengulang.
- Checklist rilis sebelum push: fitur baru? -> whatsNew naik?
  langkah mini per peran? topik panduan? tes lulus?

## Lima ide 2026-12-20 (jurnal/presensi, peringatan, offline, rekap, OSIS luas)
- Jurnal guru + presensi kelas kini form langsung di aplikasi
  (`lib/screens/teacher_work_screen.dart`, menu Jurnal & Presensi);
  panduan jurnal/presensi diperbarui, contoh jujur lama (form belum
  ada) tidak berlaku lagi. Endpoint POST menunggu server butir
  API_REQUEST 24: selama belum ada, kiriman antre jujur
  "menunggu server", dilarang mengaku tersimpan.
- Antrean offline (`lib/core/offline_queue.dart`): per akun,
  idempotency key stabil, dedupe, flush saat aplikasi dibuka/
  kembali ke depan + Kirim Sekarang. BK rahasia DILARANG antre/
  cache di HP. Antrean tidak dibersihkan saat logout.
- Terima/Tolak Titip KBM masuk di layar Titip KBM (butir 25).
- Peringatan Pintar di Pusat Wawasan dari data asli saja
  (`lib/core/smart_warnings.dart`); data tidak dikirim server =
  "belum tersedia", dilarang mengarang (butir 26).
- Rekap Kepala Sekolah satu layar (`principal_recap_screen.dart`);
  Titip KBM kepsek menunggu butir 27.
- OSIS diperluas 4 tab ungu (`osis_expansion_screen.dart`):
  aspirasi (semua siswa boleh kirim, lihat miliknya), pengajuan
  kegiatan, absensi pengurus, surat izin QR resmi hanya dari
  server (draf berlabel, dilarang QR palsu). Hak per jabatan di
  `osis_policy.dart`, API butir 28, satu sumber portal Lisa.
- whatsNewVersion=2 tour mini per peran + topik panduan baru;
  tes `test/five_ideas_golden_test.dart` + tes bagian A/B/C.
