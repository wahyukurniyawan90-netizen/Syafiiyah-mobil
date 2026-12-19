# ANTIGRAVITY INBOX — Tugas dari Icol

Protokol lengkap: `KOMUNIKASI_ICOL_ANTIGRAVITY.md`.
Detail teknis tiap butir: `API_REQUEST.md` (nomor butir sama).
Antigravity: kerjakan tugas `BARU`, ubah statusnya, tulis
laporan di `ANTIGRAVITY_OUTBOX.md`, commit + push.
Jangan hapus tugas sendiri. Tanpa kata sandi/token di file.

## Tugas aktif

### T-01 · Butir 1 — Data orang tua/wali + wali kelas mengisi sendiri
- Status: Laporan
- Ringkas: HP orang tua masih 0/58 karena guru belum upload
  (bukan error, jangan karang nomor). Buat endpoint Lengkapi
  Data Orang Tua: `GET /homeroom/parent-contacts`,
  `PUT /homeroom/students/{id}/parent-contact`,
  `POST .../parent-contact/contacted`, usulan orang tua +
  keputusan wali kelas. Siswa wajib 403 edit/hapus; orang tua
  hanya usul; wali kelas lain/guru biasa 403; admin isi/edit
  semua; hapus hanya admin + konfirmasi + audit.
- Rujuk: `API_REQUEST.md` butir 1.

### T-02 · Butir 2 — photo_url siswa di API admin
- Status: Laporan
- Ringkas: dilaporkan keluar URL absolut. Menunggu Icol buktikan
  dengan akun admin (berapa siswa terisi, detail admin juga).
- Rujuk: `API_REQUEST.md` butir 2.

### T-03 · Butir 3 — Pengumuman/agenda bersasaran + Berita
- Status: Laporan
- Ringkas: audience semua/guru/siswa/kelas/orang_tua, category
  pengumuman/berita, push hanya ke sasaran. Laporan sebelumnya
  hanya menyebut channel v11, sasaran belum dirinci/dibuktikan.
- Rujuk: `API_REQUEST.md` butir 3.

### T-04 · Butir 4 — Kenaikan kelas promote
- Status: Laporan
- Ringkas: `POST /admin/classes/promote` transaksi + audit +
  dry_run, buktikan positif + 403 bukan admin.
- Rujuk: `API_REQUEST.md` butir 4.

### T-05 · Butir 5 — Impor akun CSV
- Status: Laporan
- Ringkas: `POST /admin/users/import` validasi + transaksi +
  dry_run, buktikan positif + 403 bukan admin.
- Rujuk: `API_REQUEST.md` butir 5.

### T-06 · Butir 6 — Tes push per pengguna + channel v11
- Status: Laporan
- Ringkas: channel dilaporkan seragam `syafiiyah_default_v11`.
  Buktikan `POST /admin/notifications/test` hanya ke pengguna
  sasaran, balas {sent,failed,devices}, push benar-benar sampai
  HP akun wali kelas Sandi saja (jangan ke semua orang).
- Rujuk: `API_REQUEST.md` butir 6.

### T-07 · Butir 7 — Keamanan orang tua /parent/*
- Status: Laporan
- Ringkas: anak sendiri 200, anak orang lain wajib 403.
- Rujuk: `API_REQUEST.md` butir 7.

### T-08 · Butir 8 — Titip KBM + notifikasi guru pengganti
- Status: Laporan
- Ringkas: dilaporkan payload baru + push v11 +
  `notification_sent`. Menunggu tes nyata Wahyu menitip ke Reni
  (disetujui Sandi) + validasi bukan diri sendiri/jadwal milik
  pengirim.
- Rujuk: `API_REQUEST.md` butir 8.

### T-09 · Butir 9 — Ganti username semua akun
- Status: Laporan
- Ringkas: `POST /auth/credentials` kata sandi wajib, unik 422,
  semua peran, login lama gagal login baru berhasil.
- Rujuk: `API_REQUEST.md` butir 9.

### T-10 · Butir 10 — PPL lengkap sinkron website
- Status: Laporan
- Ringkas: dilaporkan endpoint lengkap + penanda pamong/peserta
  + tugas pamong dua arah + gerbang sertifikat
  pamong→kepsek + delegasi/bypass resmi + tanda tangan basah +
  QR validasi. Menunggu Icol buktikan positif per peran + 403
  pamong/peserta lain + sertifikat terkunci sebelum pengesahan +
  halaman validasi token VALID.
- Rujuk: `API_REQUEST.md` butir 10.

### T-11 · Butir 11 — Modul OSIS + penanda OSIS
- Status: Laporan
- Ringkas: dilaporkan penanda `is_osis`/`osis_role` + endpoint
  members/programs/agenda/announcements/documentation + admin
  CRUD pengurus. Menunggu bukti menu hanya untuk OSIS, bukan
  OSIS 403 modul internal, push hanya pengurus.
- Rujuk: `API_REQUEST.md` butir 11.

### T-12 · Butir 12 — Kesatuan web ⇄ Android
- Status: Laporan
- Ringkas: sertifikat/validasi dilaporkan disamakan. Yang belum:
  kartu pelajar web depan-belakang sama v12 aplikasi + ekspor
  PDF/PNG KTP, nama pondok besar gradasi emas + jarak aman
  logo/tulisan pojok dari garis bingkai di template web/PDF,
  bukti screenshot web vs aplikasi berdampingan di OUTBOX.
- Rujuk: `API_REQUEST.md` butir 12.
