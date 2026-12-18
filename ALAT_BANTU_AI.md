# Alat Bantu AI untuk Antigravity

File ini untuk Sandi copy ke Antigravity di laptopnya.
Isinya daftar alat yang membuat AI coding lebih lancar dan hasilnya lebih rapi.
Tidak wajib dipasang semua. Pasang yang prioritasnya tinggi dulu.

## Cara pasang MCP di Antigravity

MCP itu colokan tambahan untuk AI. Dengan MCP, AI bisa membuka alat lain,
misalnya dokumentasi terbaru, GitHub, atau browser.

Di Windows, file pengaturannya ada di:

```text
%USERPROFILE%\.gemini\config\mcp_config.json
```

Cara paling gampang: buka Antigravity, masuk Settings, lalu Customizations,
lalu bagian MCP Servers, lalu Open MCP Config. Tempel isi contoh di bawah,
simpan, lalu Refresh atau restart Antigravity.

Syarat untuk alat lokal: Node.js harus terpasang di laptop, karena banyak
alat dijalankan dengan perintah `npx`.

Contoh gabungan yang aman dipasang duluan:

```json
{
  "mcpServers": {
    "context7": {
      "serverUrl": "https://mcp.context7.com/mcp"
    },
    "playwright": {
      "command": "npx",
      "args": ["-y", "@playwright/mcp@latest"]
    },
    "github": {
      "serverUrl": "https://api.githubcopilot.com/mcp/",
      "headers": {
        "Authorization": "Bearer TOKEN_GITHUB_KAMU"
      }
    }
  }
}
```

Ganti `TOKEN_GITHUB_KAMU` dengan token GitHub milikmu sendiri.
Jangan kirim token itu ke siapa pun, termasuk ke chat.

---

## 1. Context7 — dokumentasi terbaru

- Fungsi: AI bisa membaca dokumentasi library versi terbaru sebelum menulis
  kode. Jadi AI tidak memakai cara lama yang sudah diganti, misalnya nama
  pengaturan Flutter yang berubah.
- Cara pasang: tambahkan ke `mcp_config.json` seperti contoh di atas.
  Tanpa API key sudah bisa jalan. Kalau mau batas pemakaian lebih besar,
  buat akun gratis di context7.com, ambil API key, lalu tambahkan header
  `Authorization: Bearer API_KEY_KAMU`.
- Biaya: gratis. Ada paket berbayar untuk pemakaian besar, tidak perlu dulu.
- Prioritas: **tinggi, pasang pertama.**

Contoh dengan API key:

```json
{
  "mcpServers": {
    "context7": {
      "serverUrl": "https://mcp.context7.com/mcp",
      "headers": {
        "Authorization": "Bearer API_KEY_KAMU"
      }
    }
  }
}
```

## 2. GitHub MCP — AI nyambung ke GitHub

- Fungsi: AI bisa membaca repo, issue, pull request, dan melihat kenapa
  build di GitHub Actions gagal, langsung dari Antigravity.
- Cara pasang: buat token di GitHub (Settings, Developer settings, Personal
  access tokens), beri izin seperlunya saja untuk repo kamu, lalu pakai
  contoh `github` di atas.
- Biaya: gratis untuk semua akun GitHub.
- Prioritas: **tinggi**, karena aplikasi Syafiiyah ada di GitHub.

## 3. Playwright MCP — AI bisa membuka browser

- Fungsi: AI bisa membuka halaman web, klik tombol, dan mengambil screenshot
  untuk memeriksa hasil kerjanya sendiri. Berguna untuk website sekolah dan
  halaman admin.
- Cara pasang: contoh `playwright` di atas. Butuh Node.js.
- Biaya: gratis, open source dari Microsoft.
- Prioritas: **tinggi** kalau sering mengerjakan web.

## 4. CodeRabbit — pemeriksa kode otomatis

- Fungsi: setiap ada pull request di GitHub, CodeRabbit memeriksa kode dan
  memberi komentar soal bug, keamanan, dan kerapian. Seperti teman yang
  meneliti sebelum kode digabung.
- Cara pasang: bukan MCP. Buka coderabbit.ai, masuk dengan GitHub, lalu
  pasang aplikasinya ke repo Syafiiyah-mobil. Setelah itu ia bekerja
  otomatis di setiap pull request.
- Biaya: ada paket gratis terbatas, paket berbayar untuk fitur penuh.
  Cek harga terbaru di situsnya sebelum berlangganan.
- Prioritas: **sedang**. Berguna kalau mulai sering pakai pull request.
  Kalau masih push langsung ke main, manfaatnya kecil.

## 5. Mobbin — contoh desain aplikasi asli

- Fungsi: gudang screenshot dan alur aplikasi terkenal. AI bisa mencari
  contoh tampilan, misalnya halaman login atau dashboard, supaya desain
  tidak asal dan tidak kaku.
- Cara pasang: tambahkan server ini, lalu masuk dengan akun Mobbin saat
  diminta:

```json
{
  "mcpServers": {
    "mobbin": {
      "serverUrl": "https://api.mobbin.com/mcp"
    }
  }
}
```

- Biaya: **berbayar**. MCP Mobbin hanya ada di paket Pro ke atas, sekitar
  10 dolar per bulan bila bayar tahunan. Paket gratis tidak termasuk MCP.
- Prioritas: **rendah**. Bagus untuk inspirasi desain, tapi tidak wajib.
  Icol juga bisa mencarikan referensi desain tanpa ini.

## 6. Figma MCP — dari desain jadi kode

- Fungsi: kalau desain dibuat di Figma, AI bisa membaca ukuran, warna, dan
  jarak aslinya, lalu membuat kode yang mirip desain itu.
- Cara pasang:

```json
{
  "mcpServers": {
    "figma": {
      "serverUrl": "https://mcp.figma.com/mcp"
    }
  }
}
```

  Lalu masuk dengan akun Figma saat diminta.
- Biaya: gratis terbatas, sekitar 20 kali pakai per bulan untuk akun gratis.
  Kursi berbayar dapat jatah jauh lebih besar.
- Prioritas: **rendah**, hanya perlu kalau kamu mendesain di Figma dulu.

## 7. Composer / Cursor — bukan untuk Antigravity

- Fungsi: Composer adalah model AI cepat di aplikasi Cursor untuk menulis
  dan mengubah kode. Itu aplikasi lain, bukan alat yang dipasang ke
  Antigravity.
- Cara pasang: tidak bisa dipasang ke Antigravity. Kalau penasaran, Cursor
  dipasang terpisah sebagai editor lain.
- Biaya: Cursor ada paket gratis terbatas dan berbayar.
- Prioritas: **tidak perlu**. Antigravity sudah punya model AI sendiri.

## 8. Anti-slop — aturan supaya hasil AI tidak asal

- Fungsi: bukan alat, tapi aturan tertulis untuk AI supaya hasilnya rapi:
  tidak membuat tombol pajangan, tidak mengarang data, memeriksa hasil
  build, dan mengikuti gaya proyek.
- Cara pasang: tulis aturannya di file aturan proyek, misalnya `AGENTS.md`
  di repo. Di repo Syafiiyah-mobil file itu sudah ada dan sudah berisi
  aturan responsif, tampilan kompak, fitur harus berfungsi, dan cocok
  dengan Flutter di laptop Sandi.
- Biaya: gratis.
- Prioritas: **tinggi**, dan untuk Syafiiyah sudah terpasang.

Contoh aturan anti-slop yang bisa ditambah:

```text
- Setiap tombol harus berfungsi dengan data asli, bukan pajangan.
- Jangan mengarang data. Kalau data kosong, tampilkan kosong dengan jujur.
- Setelah mengubah kode, jalankan analyze/build dan perbaiki errornya.
- Pakai API yang cocok dengan versi Flutter di laptop ini.
- Jangan mengubah halaman login tanpa perintah.
```

## 9. Dart format dan analyze — perapi kode Flutter

- Fungsi: `dart format` merapikan tulisan kode, `flutter analyze` mencari
  error dan peringatan sebelum build. Untuk proyek web, pasangannya ESLint
  dan Prettier.
- Cara pasang: sudah ikut Flutter, tidak perlu MCP. Jalankan di terminal:

```text
dart format lib
flutter analyze
```

- Biaya: gratis.
- Prioritas: **tinggi**. Minta AI menjalankannya setiap selesai mengubah kode.

## 10. Sentry — laporan error dari HP pengguna

- Fungsi: kalau aplikasi error di HP siswa atau guru, Sentry mencatat
  errornya dan mengirim laporan, jadi tidak menunggu ada yang melapor.
- Cara pasang: buat akun di sentry.io, buat proyek Flutter, pasang paket
  `sentry_flutter` di aplikasi. MCP-nya untuk AI membaca laporan error:

```json
{
  "mcpServers": {
    "sentry": {
      "serverUrl": "https://mcp.sentry.dev/mcp"
    }
  }
}
```

- Biaya: ada paket gratis terbatas.
- Prioritas: **sedang**, berguna setelah aplikasi dipakai banyak orang.

## 11. Supabase / Firebase MCP — hanya kalau dipakai

- Fungsi: AI bisa mengelola database dan layanan Supabase atau Firebase
  langsung.
- Cara pasang Supabase:

```json
{
  "mcpServers": {
    "supabase": {
      "serverUrl": "https://mcp.supabase.com/mcp"
    }
  }
}
```

- Biaya: ada paket gratis.
- Prioritas: **rendah untuk sekarang**. Aplikasi Syafiiyah memakai API dan
  server sendiri, jadi ini belum perlu. Pasang hanya kalau nanti memakai
  Supabase atau Firebase.

## 12. Chrome DevTools MCP — periksa kecepatan web

- Fungsi: AI bisa memeriksa kecepatan dan error halaman web lewat Chrome.
  Mirip Playwright, tapi fokusnya performa.
- Cara pasang:

```json
{
  "mcpServers": {
    "chrome-devtools": {
      "command": "npx",
      "args": ["-y", "chrome-devtools-mcp@latest"]
    }
  }
}
```

- Biaya: gratis.
- Prioritas: **rendah**. Playwright saja biasanya cukup, pilih salah satu.

---

## Urutan pasang yang disarankan

1. Context7 — gratis, langsung terasa manfaatnya.
2. GitHub MCP — gratis, nyambung ke repo Syafiiyah.
3. Playwright — gratis, untuk memeriksa web.
4. Aturan anti-slop di `AGENTS.md` — sudah ada, tinggal dijaga.
5. CodeRabbit dan Sentry — nanti kalau pemakaian makin besar.
6. Mobbin dan Figma — hanya kalau butuh referensi atau desain Figma.

## Catatan keamanan

- Token dan API key jangan dikirim ke chat dan jangan diunggah ke GitHub.
- Beri token izin seperlunya saja, jangan izin penuh.
- Alat MCP dari pihak ketiga bisa membaca data yang kamu izinkan.
  Pasang hanya dari situs resmi alatnya.
- Harga dan batas gratis bisa berubah. Cek situs resmi sebelum berlangganan.

---

# Bagian Desain: Tampilan Bagus, Tidak Kaku

Kenapa desain Claude terasa bagus? Bukan karena alat rahasia.
Rahasianya tiga: banyak melihat contoh bagus, aturan jarak dan huruf yang
rapi, lalu hasil akhir diperiksa dengan screenshot dan diperbaiki lagi.
Alat di bawah membantu tiga hal itu di Antigravity.

## A. Tempat mencari contoh desain bagus

### Mobbin (mobbin.com)
Gudang screenshot aplikasi asli terkenal. Cari misalnya "dashboard",
"login", "profile", lalu tunjukkan contohnya ke AI: "buat mirip pola ini,
tapi warna hijau-emas sekolah kita". MCP-nya berbayar (lihat bagian 5 di
atas), tapi melihat contoh di websitenya saja sudah sangat membantu.

### Refero (refero.design)
Mirip Mobbin, kumpulan contoh tampilan web dan aplikasi. Ada paket gratis
untuk melihat-lihat. Cocok untuk inspirasi halaman dashboard dan landing.

### Dribbble dan Behance (dribbble.com, behance.net)
Tempat desainer memamerkan karya. Bagus untuk ide warna, kartu, dan
header premium. Hati-hati: banyak desain di sini hanya gambar cantik,
belum tentu enak dipakai. Ambil idenya, jangan ditiru mentah-mentah.

### 21st.dev
Kumpulan komponen web siap pakai yang tampilannya modern, misalnya kartu,
tombol, dan menu. Untuk proyek web, AI bisa meniru polanya. Untuk Flutter,
jadikan referensi tampilan saja.

### v0 dan Lovable (v0.app, lovable.dev)
Alat AI pembuat tampilan web dari perintah teks. Hasilnya sering bagus.
Pakai sebagai referensi: buat contoh di sana, screenshot, lalu minta
Antigravity membuat versi Flutter-nya dengan gaya yang sama.

Cara pakai di Antigravity: simpan 2-3 screenshot contoh yang kamu suka,
lalu perintahkan: "Lihat contoh ini. Tiru pola jarak, ukuran huruf, dan
bentuk kartunya. Warna dan isi tetap punya kita."

## B. Komponen dan gaya siap pakai

### shadcn/ui (ui.shadcn.com) — untuk web
Kumpulan komponen web (tombol, kartu, tabel, dialog) yang rapi dan
modern. Ini salah satu alasan tampilan web buatan AI sekarang bagus.
Kalau nanti membuat web admin sekolah, minta AI memakai shadcn/ui.

### Material 3 — untuk Flutter
Gaya desain resmi Google untuk Android. Di Flutter sudah bawaan, tinggal
diaktifkan di tema: `useMaterial3: true`. Tombol, kartu, dan dialog jadi
lebih modern dan lembut. Minta AI: "pakai Material 3, warna utama hijau
emerald, aksen emas".

### Figma MCP
Sudah dibahas di bagian 6. Berguna kalau desain dibuat dulu di Figma,
AI membaca ukuran dan warnanya persis.

## C. Ikon, huruf, animasi, gambar, warna

### Ikon: Lucide dan Phosphor
Ikon garis yang bersih dan konsisten, jauh lebih bagus daripada ikon
campur-campur. Lucide (lucide.dev) untuk web, di Flutter ada paket
`lucide_icons`. Phosphor (phosphoricons.com) pilihannya lebih banyak.
Aturan: satu aplikasi pakai satu keluarga ikon saja, ukuran seragam.

### Huruf: Google Fonts (fonts.google.com)
Huruf yang bagus membuat tampilan langsung naik kelas. Yang aman dan
elegan: Plus Jakarta Sans (sudah dipakai Syafiiyah), Inter, Poppins,
Manrope. Untuk judul premium bisa serif seperti Playfair Display.
Aturan: maksimal dua jenis huruf, satu untuk judul, satu untuk isi.

### Animasi: Lottie dan Rive
Animasi kecil yang halus, misalnya centang berhasil, loading, atau
sambutan. Lottie (lottiefiles.com) banyak yang gratis, di Flutter pakai
paket `lottie`. Rive (rive.app) untuk animasi yang bisa disentuh.
Pakai sedikit saja, jangan sampai aplikasi terasa berat.

### Gambar: Unsplash dan Pexels
Foto gratis berkualitas tinggi (unsplash.com, pexels.com) untuk latar,
banner, dan contoh isi. Jauh lebih bagus daripada gambar asal.
Periksa lisensinya, umumnya bebas dipakai.

### Warna: Coolors (coolors.co)
Pembuat palet warna yang serasi. Masukkan warna utama hijau sekolah,
Coolors memberi warna pendamping yang cocok. Aturan: satu warna utama,
satu aksen (emas), sisanya netral (putih, abu lembut). Jangan ramai.

## D. Aturan desain anti-kaku

Tulis aturan ini di `AGENTS.md` proyek, lalu AI akan mengikutinya.
Ini inti kenapa tampilan bisa terasa premium, bukan alatnya.

1. **Jarak (spacing) konsisten.** Pakai kelipatan 4 atau 8: 4, 8, 12, 16,
   24, 32. Jangan jarak acak. Kartu diberi napas, jangan mepet tepi.
2. **Ukuran huruf bertingkat jelas.** Judul besar tebal, subjudul sedang,
   isi kecil abu. Contoh: judul 20-22, subjudul 15-16, isi 13-14,
   keterangan 11-12. Jangan semua huruf sama besar.
3. **Warna sedikit tapi berani.** Latar netral lembut, kartu putih,
   satu warna utama, satu aksen emas untuk tombol penting dan badge.
4. **Sudut membulat seragam.** Kartu radius 16-20, tombol 12-14, chip
   bulat penuh. Jangan campur kotak tajam dan bulat di satu halaman.
5. **Bayangan halus, bukan garis keras.** Bayangan tipis dan menyebar
   membuat kartu terasa melayang lembut. Hindari border hitam tebal.
6. **Ikon dalam wadah.** Ikon menu ditaruh di kotak membulat berwarna
   lembut, bukan ikon polos melayang. Ini trik dashboard premium.
7. **Header hidup.** Gradasi warna, garis lengkung tipis, pola halus,
   foto berbingkai. Jangan header datar satu warna polos.
8. **Animasi halus secukupnya.** Tombol mengecil sedikit saat ditekan,
   halaman masuk dengan fade dan geser pelan, angka berubah halus.
   Durasi 150-300 milidetik. Jangan berlebihan.
9. **Keadaan kosong tetap cantik.** Kalau data kosong, tampilkan ikon
   lembut dan kalimat ramah, bukan halaman putih kosong.
10. **Sentuh nyaman.** Tombol dan menu minimal 48dp tingginya, teks tidak
    terpotong, aman di layar kecil 320dp sampai tablet.

## E. Cara kerja supaya hasil Antigravity bagus

1. Beri contoh dulu: screenshot Mobbin/Refero/v0 yang kamu suka.
2. Sebut gaya dengan kata jelas: "premium, kompak, hijau emerald dan
   emas, kartu membulat, bayangan halus, ikon dalam kotak lembut".
3. Minta AI membuat satu halaman dulu, jangan semua sekaligus.
4. Minta screenshot hasil (Playwright untuk web, emulator/HP untuk
   Flutter), lalu nilai: mana yang kaku, mana yang kosong, mana yang
   kebesaran. Beri masukan satu-satu, seperti yang Sandi lakukan ke Icol.
5. Ulangi sampai rapi, baru lanjut halaman berikutnya dengan gaya sama.
6. Simpan gaya final sebagai aturan di `AGENTS.md`, supaya halaman baru
   otomatis mengikuti gaya yang sama.

Ingat: alat hanya membantu. Yang membuat desain bagus adalah contoh yang
jelas, aturan yang rapi, dan berani meminta revisi dari screenshot.
