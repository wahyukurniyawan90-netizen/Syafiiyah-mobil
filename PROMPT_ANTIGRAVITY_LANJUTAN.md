# Prompt Antigravity Lanjutan — Syafiiyah Mobile

Salin semua teks di dalam kotak ini, tempel ke Antigravity.

```text
Lanjutkan pekerjaan API Syafiiyah Mobile. API wali kelas dan admin sebelumnya sudah dicek Icol dan hampir semua sesuai/hidup. Jangan buat ulang endpoint yang sudah ada. Kerjakan hanya 3 hal yang masih kurang ini:

1. DATA HP ORANG TUA / WALI
- Nomor HP orang tua dan HP wali santri masih kosong semua (16/16 di kelas TKJ XI), hubungan wali juga kosong.
- Cek apakah data nomor HP itu sebenarnya ada di database/portal sekolah tetapi belum dikeluarkan API, atau memang belum diisi.
- Kalau ada di database: keluarkan lewat field parent_phone, guardian_phone, guardian_relation pada endpoint wali kelas yang sudah ada. Hanya boleh dilihat wali kelas terkait dan admin, catat audit log.
- Kalau memang belum diisi: jangan mengarang nomor. Laporkan berapa siswa yang kosong per kelas, dan siapkan cara admin mengisinya (lewat portal/API admin yang sudah ada). Format nomor Indonesia 08xx atau +62, validasi 9-15 digit.
- Tes: login wali kelas, GET data siswa kelasnya, pastikan field HP keluar (atau kosong jujur bila memang belum diisi). Peran lain harus 403.

2. AKUN ADMIN CONTOH
- Buatkan satu akun admin contoh untuk pengujian aplikasi, bila belum ada.
- Username dan kata sandi ditentukan saya (Sandi) langsung, jangan ditulis di file, GitHub, atau laporan. Di laporan cukup tulis username-nya saja.
- Pastikan akun itu bisa login lewat API mobile dan role-nya admin, sehingga endpoint /admin/* membalas 200, bukan 403.
- Tes aman: GET /admin/summary dan GET /admin/users dengan akun itu harus 200 dan tidak ada field password di respons. Tanpa token 401, peran guru/siswa 403.

3. KUNCI FIREBASE UNTUK PUSH NOTIFIKASI (FCM)
- Helper push FCM di server sudah ada, tetapi belum bisa mengirim karena file Firebase Service Account JSON belum dipasang.
- Pandu saya menaruh file itu di server di luar folder publik pada path yang sudah disiapkan, permission 640, owner yang benar. File itu jangan dimasukkan ke GitHub dan jangan dikirim lewat chat.
- Setelah terpasang, tes kirim satu push percobaan ke satu perangkat uji saja, laporkan berhasil/gagalnya tanpa menampilkan isi kunci atau token.
- Kalau file belum saya sediakan, cukup laporkan langkah persis yang harus saya lakukan dan berhenti di situ, jangan mengarang kunci.

ATURAN UMUM
- Sekolah kami tidak ada SPP. Jangan tampilkan/aktifkan fitur SPP di mana pun.
- Jangan mengubah data nyata selain yang diminta di atas. Backup dulu sebelum mengubah skema database.
- Semua respons API JSON bersih, tanpa peringatan PHP di depan JSON.
- Keamanan: tanpa token 401, peran salah 403, data invalid 422.
- Jangan menampilkan kata sandi, token, nomor HP pribadi, atau isi kunci Firebase di laporan.

LAPORAN AKHIR (format ini saja)
1. HP orang tua/wali: sudah keluar di API atau masih kosong, berapa siswa terisi per kelas.
2. Akun admin contoh: username saja, hasil tes GET /admin/summary dan /admin/users (200/403/401).
3. Firebase: sudah terpasang dan tes push berhasil/gagal, atau langkah yang masih harus saya lakukan.
4. Endpoint yang diubah/ditambah, bila ada.
```
