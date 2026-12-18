# API yang Masih BELUM Selesai — Syafiiyah-mobil

Terakhir dicek live: **2026-12-18 19.21 WIB**.
Dokumen ini HANYA berisi yang belum selesai. Yang sudah sukses
sudah dihapus. Jangan buat ulang yang tidak ada di daftar ini.

Catatan cek live 17.38 WIB: rute `/parent/*`,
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

8. **BELUM terverifikasi — Titip KBM + notifikasi guru pengganti.**
   Aplikasi sudah ada tombol + form Titip KBM (pilih jadwal
   mengajar sendiri 7 hari, guru pengganti, alasan, tugas/pesan
   siswa) mengirim `POST /teacher/kbm-delegations` dan daftar
   menampilkan status. Rute GET+POST terdeteksi ada (401 JSON
   tanpa token, cek 2026-12-18 19.17 WIB), tetapi isi/bentuknya
   belum terverifikasi. Buktikan/perbaiki:
   - `GET /teacher/kbm-delegations` membalas daftar titip saya
     DAN titip masuk ke saya sebagai pengganti, tiap item:
     `id, subject_name, class_name, date, start_time, end_time,
     substitute_teacher_name, reason, task_for_students, status`
     (`pending|approved|rejected|completed`), plus pilihan guru
     pengganti `teachers: [{id, name}]` (semua guru selain saya)
     agar aplikasi menampilkan dropdown (sekarang aplikasi
     menerima `teachers`/`substitute_teachers` bila ada, bila
     tidak guru mengetik nama).
   - `POST /teacher/kbm-delegations` menerima
     `{schedule_id|session_id, date, start_time, end_time,
     subject_name, class_name, class_id, subject_id,
     substitute_teacher_id|substitute_teacher_name, reason,
     task_for_students}`; validasi: hanya guru, jadwal memang
     milik pengirim, pengganti guru valid bukan diri sendiri,
     alasan + tugas wajib (422 bila kosong/salah), 401/403 benar.
   - **Notifikasi guru pengganti WAJIB saat titip dibuat:**
     push FCM channel `syafiiyah_default_v11` hanya ke perangkat
     guru pengganti, judul "Titip KBM", isi memuat pengirim,
     mapel, kelas, tanggal/jam, dan tugas untuk siswa; plus
     catatan notifikasi di dalam aplikasi untuk pengganti.
     Endpoint notify terpisah tidak ada (HTML portal), jadi
     kirim otomatis dari server pada POST ini. Balasan POST
     sertakan `notification_sent: true/false` + jumlah perangkat.
   - Tes nyata yang disetujui Sandi: titip dari guru Wahyu ke
     Reni (akun sudah ada, belum ada yang memakai aplikasi,
     aman). Buktikan Reni menerima push + titip tampil di
     daftarnya, status awal `pending`.

9. **BELUM — Ganti username semua akun.**
   Aplikasi sudah ada menu Profil > Akun & Keamanan >
   Ganti Username (semua peran) mengirim
   `POST /auth/credentials {username, new_username,
   current_password}` lalu verifikasi `/auth/me`.
   `POST /auth/credentials` terdeteksi ada (401 JSON tanpa
   token; dipakai ganti kata sandi), tetapi dukungan ganti
   username di dalamnya BELUM terverifikasi; rute
   `/profile/username`, `/auth/username`,
   `/profile/change-username` tidak ada (HTML portal).
   Buktikan/perbaiki: kata sandi saat ini wajib benar (422/403
   bila salah), username baru unik untuk semua akun (422 bila
   sudah dipakai), format 3-30 huruf/angka/titik/garis
   bawah/strip tanpa spasi, berlaku semua peran
   (siswa/guru/wali kelas/kepala sekolah/admin/orang tua),
   sesudah sukses login username lama gagal + username baru
   berhasil, token/sesi yang sedang jalan tetap sah, audit log.
   Balasan sertakan user dengan `username` baru.

## Aturan umum
- Sekolah tidak ada SPP: jangan tampilkan/aktifkan SPP.
- Backup sebelum ubah skema. Jangan ubah data nyata untuk tes
  (POST invalid/dry_run saja).
- Respons JSON bersih; 401 tanpa token, 403 peran salah,
  422 data invalid.
- Jangan tampilkan kata sandi/token/kunci Firebase di laporan.
