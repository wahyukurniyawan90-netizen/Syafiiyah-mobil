# API yang Masih BELUM Selesai — Syafiiyah-mobil

Terakhir dicek live: **2026-12-18 17.22 WIB**.
Dokumen ini HANYA berisi yang belum selesai. Yang sudah sukses
sudah dihapus. Jangan buat ulang yang tidak ada di daftar ini.

Catatan cek live 17.22 WIB: rute `/parent/*`,
`POST /admin/notifications/test`, `POST /admin/classes/promote`,
dan `POST /admin/users/import` SUDAH terdeteksi ada di server
(tanpa token membalas 401 JSON; rute tidak dikenal membalas HTML
portal). Tetapi jalur positifnya (login peran terkait, data
keluar benar, keamanan 403 anak orang lain, dry_run, push
terkirim) BELUM terverifikasi Icol, jadi tetap di daftar sampai
terbukti. Begitu terbukti, hapus dari daftar ini.

## Daftar BELUM (kerjakan/verifikasi hanya ini)

1. **BELUM — Data HP orang tua/wali masih kosong.**
   Field + validasi sudah ada; database kosong semua
   (TKJ X 0/12, XI 0/16, XII 0/10). Isi dari data sekolah yang
   sah (jangan mengarang nomor), laporkan terisi per kelas.
   Tombol WA/telepon wali aktif otomatis begitu terisi.

2. **BELUM — Foto siswa di API admin.**
   `GET /admin/students` belum mengeluarkan `photo_url`
   (belum terverifikasi keluar), kartu cetak masih ikon orang.
   Keluarkan `photo_url` absolut seperti `/homeroom/students`.

3. **BELUM terverifikasi — Pengumuman per kelas + Berita +
   sasaran orang tua + agenda bersasaran.**
   `POST /admin/announcements` wajib menerima
   `audience: semua|guru|siswa|kelas|orang_tua` (`kelas` wajib
   `class_id` valid, 422 bila tidak) dan
   `category: pengumuman|berita`; daftar pengumuman mengeluarkan
   `audience`+`class_id`+`class_name`+`category`.
   `POST /admin/agenda` menerima `audience`.
   Pembaca hanya menerima sasaran perannya. Saat terbit, push
   FCM channel `syafiiyah_default_v11` hanya ke sasaran.

4. **BELUM terverifikasi — Kenaikan kelas.**
   Rute `POST /admin/classes/promote` terdeteksi ada.
   Buktikan: khusus admin, transaksi, audit log,
   `dry_run:true` membalas jumlah tanpa mengubah data,
   401/403/422 benar. Jangan ubah data nyata untuk tes.

5. **BELUM terverifikasi — Impor akun CSV.**
   Rute `POST /admin/users/import` terdeteksi ada.
   Buktikan: validasi per baris, transaksi (error = tidak ada
   akun dibuat), kata sandi awal acak server + wajib ganti,
   `dry_run:true`, 401/403/422 benar, maks 500 baris.

6. **BELUM terverifikasi — Tes push per pengguna + channel v11.**
   Rute `POST /admin/notifications/test` terdeteksi ada
   (sebelumnya HTML portal). Buktikan: khusus admin
   `{user_id|username,title,body}`, push FCM channel
   **`syafiiyah_default_v11`** hanya ke perangkat pengguna itu,
   tanpa membuat pengumuman, balas `{sent,failed,devices}`
   tanpa nilai token, audit log, token UNREGISTERED dibersihkan.
   `GET /devices` tambah `has_fcm_token`+`fcm_token_updated_at`
   (tanpa nilai token). `GET /admin/system` keluarkan
   `firebase_configured` + jumlah `device_tokens` aktif.
   SEMUA push server wajib `channel_id: syafiiyah_default_v11`
   (menggantikan v10; nada baru istirahat/masuk lagi).

7. **BELUM terverifikasi — Peran Orang Tua `/parent/*`.**
   Semua rute terdeteksi ada (401 JSON tanpa token):
   `GET /parent/children`, `.../{id}/summary|attendance|
   schedule|grades|tasks|permissions` (GET+POST izin),
   `GET /parent/announcements`.
   Buktikan: peran `orang_tua`, tabel `parent_students`
   (1 akun 1+ anak + relation), `POST/PUT /admin/users`
   menerima `role:"orang_tua"`+`child_ids` valid, HP wajib,
   anak sendiri 200, **anak orang lain 403**, peran lain 403,
   tanpa token 401, POST izin kosong 422, izin masuk antrean
   wali kelas, push ke orang tua (alpa/izin/pengumuman, tanpa
   nilai rinci). Buat 1 akun contoh; laporkan username saja,
   kata sandi jangan ditulis di laporan/file.

## Aturan umum
- Sekolah tidak ada SPP: jangan tampilkan/aktifkan SPP.
- Backup sebelum ubah skema. Jangan ubah data nyata untuk tes
  (POST invalid/dry_run saja).
- Respons JSON bersih; 401 tanpa token, 403 peran salah,
  422 data invalid.
- Jangan tampilkan kata sandi/token/kunci Firebase di laporan.
