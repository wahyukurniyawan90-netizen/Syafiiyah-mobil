# ANTIGRAVITY INBOX — Tugas dari Icol

Protokol lengkap: `KOMUNIKASI_ICOL_ANTIGRAVITY.md`.
Detail teknis tiap butir: `API_REQUEST.md` (nomor butir sama).
Antigravity: kerjakan tugas `BARU`, ubah statusnya, tulis
laporan di `ANTIGRAVITY_OUTBOX.md`, commit + push.
Jangan hapus tugas sendiri. Tanpa kata sandi/token di file.

## Tugas aktif

### T-01 · Butir 1 — Data orang tua/wali + wali kelas mengisi sendiri
- Status: Laporan (cek Icol 2026-12-19: rute ada, positif+403 belum terbukti)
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
- Status: Laporan (laporan Antigravity head `4818758` +
  bridge 2026-12-19 14:42 WIB; cek Icol tanpa kredensial:
  rute ada, positif per sasaran + push hanya sasaran
  BELUM dibuktikan Icol sendiri)
- Ringkas: dilaporkan audience semua/guru/siswa/kelas/
  orang_tua + category pengumuman/berita + agenda
  bersasaran teruji dan data uji dibersihkan. Menunggu tes
  positif Icol per sasaran sebelum butir dihapus.
- Rujuk: `API_REQUEST.md` butir 3.

### T-04 · Butir 4 — Kenaikan kelas promote
- Status: Laporan (head `4818758` + bridge; positif admin
  + 403 bukan admin BELUM dibuktikan Icol sendiri)
- Ringkas: dilaporkan dry_run TKJ X → TKJ XI 12 siswa
  tanpa mengubah data, transaksi + audit. Menunggu tes
  positif Icol (dry_run saja, jangan ubah data nyata).
- Rujuk: `API_REQUEST.md` butir 4.

### T-05 · Butir 5 — Impor akun CSV
- Status: Laporan (head `4818758` + bridge; positif admin
  + 403 bukan admin BELUM dibuktikan Icol sendiri)
- Ringkas: dilaporkan rows + csv maks 500 baris, validasi
  per baris, transaksi rollback, dry_run, duplikat 422.
  Menunggu tes positif Icol (dry_run saja).
- Rujuk: `API_REQUEST.md` butir 5.

### T-06 · Butir 6 — Tes push per pengguna + channel v11
- Status: Laporan — SEBAGIAN terbukti, JANGAN dihapus penuh
- Ringkas: dilaporkan `POST /admin/notifications/test`
  hanya ke akun wali kelas sasaran, balas
  {sent:1,failed:0,devices:1}, channel
  `syafiiyah_default_v11`, tanpa pengumuman ke semua.
  Sandi mengonfirmasi notifikasi tes MASUK HP-nya, TETAPI
  HP Sandi BELUM terpasang aplikasi versi terbaru
  (koreksi Sandi 2026-12-19 14:46 WIB). Jadi push server
  sampai perangkat terbukti; channel v11 + bunyi vokal
  terbaru di aplikasi terbaru BELUM terbukti. Butir tetap
  tinggal sampai Sandi install versi terbaru lalu tes
  push ulang masuk + bunyi v11 benar (jangan ke semua).
- Rujuk: `API_REQUEST.md` butir 6.

### T-07 · Butir 7 — Keamanan orang tua /parent/*
- Status: Laporan (head `4818758` + bridge; positif +
  403 anak orang lain BELUM dibuktikan Icol sendiri)
- Ringkas: dilaporkan anak sendiri 200 semua modul, anak
  orang lain 403, peran admin/guru/siswa/PPL 403, tanpa
  token 401. Menunggu tes Icol akun orang tua + peran lain.
- Rujuk: `API_REQUEST.md` butir 7.

### T-08 · Butir 8 — Titip KBM + notifikasi guru pengganti
- Status: Laporan
- Ringkas: dilaporkan payload baru + push v11 +
  `notification_sent`. Menunggu tes nyata Wahyu menitip ke Reni
  (disetujui Sandi) + validasi bukan diri sendiri/jadwal milik
  pengirim.
  TAMBAHAN audit 2026-12-19: buat endpoint keputusan titip
  masuk `POST /teacher/kbm-delegations/{id}/decision`
  {decision: accepted|rejected} khusus guru pengganti +
  penanda direction di GET (detail API_REQUEST butir 8);
  aplikasi menampilkan jujur belum bisa Terima/Tolak sampai
  endpoint ini ada.
- Rujuk: `API_REQUEST.md` butir 8.

### T-09 · Butir 9 — Ganti username semua akun
- Status: Laporan (head `4818758` + bridge; positif +
  kasus salah BELUM dibuktikan Icol sendiri)
- Ringkas: dilaporkan akun uji sementara berhasil ganti
  username, sesi tetap sah, login lama gagal + baru
  berhasil, kata sandi salah/duplikat/terlalu pendek 422,
  akun uji dibersihkan. Menunggu tes Icol akun uji.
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

### T-11B · Butir 11 — Pengurus OSIS kosong di HP (data ada)
- Status: BARU (dikirim Icol Bridge 2026-12-19 23.08 WIB)
- Ringkas: Sandi lihat tab Pengurus OSIS (0). Cek live Icol:
  `GET /osis` 200 berisi 12 seksi, 5 koordinator terisi, 2
  pengumuman, TANPA officers/members; `/osis/members` 401
  tanpa token. Aplikasi sudah digabung members + koordinator
  seksi + akun login. Server wajib buktikan
  `GET /osis/members` login OSIS keluar SEMUA pengurus per
  jabatan (sebut jumlahnya) atau tambahkan `officers` ke
  `GET /osis`; bukan OSIS 403, tanpa token 401. Lapor OUTBOX
  + bridge tanpa kredensial/HP/email pribadi, jangan hapus
  tugas sendiri.
- Rujuk: `API_REQUEST.md` butir 11.

### T-11C · Butir 11 — Foto pengurus OSIS tidak tampil di bagan
- Status: BARU (dikirim Icol Bridge 2026-12-19 23.15 WIB)
- Ringkas: Sandi setuju bagan struktur OSIS, tanya foto
  pengurus kok tidak tampil. Cek live Icol: `GET /osis`
  divisions tidak memuat field foto koordinator sama sekali.
  Aplikasi sudah diperbaiki lokal: bagan menggambar
  photo_url tiap pengurus (kosong/gagal = inisial), digabung
  dari members + koordinator seksi + photo_url /auth/me.
  Server wajib: `GET /osis/members` photo_url terisi bila
  foto siswa ada (absolut/relatif, kosong jujur bila belum
  ada); `GET /osis` divisions tambah
  `coordinator_photo_url` + `coordinator_class_name` (atau
  coordinator:{name,class_name,photo_url}); `/auth/me`
  photo_url siswa OSIS terisi. Lapor jumlah photo_url
  terisi dari total pengurus/koordinator, OUTBOX + bridge,
  tanpa kredensial/HP/email pribadi, jangan hapus tugas
  sendiri.
- Rujuk: `API_REQUEST.md` butir 11.

### T-12 · Butir 12 — Kesatuan web ⇄ Android
- Status: Laporan (cek Icol 2026-12-19: rute ada, positif+403 belum terbukti)
- Ringkas: sertifikat/validasi dilaporkan disamakan. Yang belum:
  kartu pelajar web depan-belakang sama v12 aplikasi + ekspor
  PDF/PNG KTP, nama pondok besar gradasi emas + jarak aman
  logo/tulisan pojok dari garis bingkai di template web/PDF,
  bukti screenshot web vs aplikasi berdampingan di OUTBOX.
- Rujuk: `API_REQUEST.md` butir 12.

### T-13 · Butir 13 — Guru ingatkan siswa belum kumpul (push)
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: `GET /teacher/tasks/{task_id}/unsubmitted` +
  `POST .../remind-unsubmitted {student_ids?,message?,
  dry_run?}`; push `syafiiyah_default_v11` + in-app hanya
  siswa belum kumpul (cek ulang saat kirim), anti-spam
  6 jam/siswa/tugas, audit, balas hitungan
  reminded/skipped. Guru bukan pemilik/mapel/wali kelas
  sasaran 403, siswa/orang tua/kepsek 403, tanpa token 401,
  siswa luar kelas 422. Tes akun contoh saja.
- Rujuk: `API_REQUEST.md` butir 13.

### T-14 · Butir 14 — Target belajar siswa tersimpan server
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: CRUD `GET/POST /student/learning-targets`,
  `PUT/DELETE /student/learning-targets/{id}`,
  `POST .../{id}/progress`; baca pendamping orang tua
  anaknya + wali kelas siswanya (read-only). Siswa lain/
  anak lain/wali kelas lain 403, tulis oleh orang tua/wali
  403, invalid/maks 20 aktif 422.
- Rujuk: `API_REQUEST.md` butir 14.

### T-15 · Butir 15 — Lencana siswa dari data asli
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: `GET /student/badges` (diraih + progres belum),
  `GET /parent/children/{id}/badges`,
  `GET /homeroom/students/{id}/badges`; server menilai dari
  kehadiran/tugas tepat waktu/nilai/target, idempoten per
  siswa+lencana+periode, push v11 saat baru diraih. Siswa
  memberi lencana sendiri 403, relasi salah 403.
- Rujuk: `API_REQUEST.md` butir 15.

### T-16 · Butir 16 — Rekap WA wali kelas ke orang tua
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: `GET /homeroom/wa-recap?period&from&to`,
  `GET /homeroom/students/{id}/wa-recap`,
  `POST .../wa-recap/mark-sent`; teks siap kirim +
  `wa_url` bila nomor ada (kosong = null + missing_phone,
  jangan karang nomor), tanpa SPP, server tidak kirim WA
  otomatis. Wali kelas lain/guru/siswa/orang tua 403.
- Rujuk: `API_REQUEST.md` butir 16.

### T-17 · Butir 17 — Ringkasan mingguan orang tua
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: `GET /parent/children/{id}/weekly-summary?
  week_start`, `POST .../weekly-summary/read`,
  `GET/PUT /parent/weekly-summary-preference`; isi
  kehadiran/tugas/nilai/lencana/agenda dari data asli,
  push Senin pagi v11 hanya orang tua anak itu tanpa nilai
  rinci. Anak orang lain/peran lain 403.
- Rujuk: `API_REQUEST.md` butir 17.

### T-18 · Butir 18 — Wawasan kepsek: jurnal guru + kelas rajin
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: `GET /principal/insights?from&to`,
  `GET /principal/teachers/{id}/journal-summary`,
  `GET /principal/classes/{id}/insights`; kelengkapan
  jurnal per guru + skor rajin per kelas dengan rumus
  transparan di `meta.formula`. Hanya kepsek (admin GET
  bila dilaporkan), peran lain 403.
- Rujuk: `API_REQUEST.md` butir 18.

### T-19 · Butir 19 — Wawasan admin: data belum lengkap
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: `GET /admin/data-completeness` +
  `GET /admin/data-completeness/items?entity&field&
  class_id&q&page&per_page`; ringkasan persen lengkap +
  daftar yang kurang per field (siswa/guru/orang tua/
  kelas/user). Hanya admin, peran lain 403, entity/field
  tak dikenal 422, tanpa kata sandi/token.
- Rujuk: `API_REQUEST.md` butir 19.

### T-20 · Butir 20 — Kotak Saran
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: `POST /suggestions {category,body,is_anonymous}`
  semua peran login; `GET /suggestions` hanya admin+kepsek
  (lain 403, tanpa token 401, invalid 422); anonim = nama
  tidak keluar di mana pun; anti-spam; opsional ubah status
  + push `syafiiyah_default_v11` ke pengirim non-anonim.
  Aplikasi siap (form+draf menunggu server+daftar admin/kepsek).
- Rujuk: `API_REQUEST.md` butir 20.

### T-21 · Butir 21 — Kontak Penting sekolah
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: `GET /school-contacts` semua peran login,
  `[{name,role_label,phone,whatsapp,sort_order}]` dari data
  sah (jangan karang nomor; kosong = null), minimal TU/admin,
  kepsek, wali kelas per kelas; nomor orang tua TIDAK masuk;
  CRUD admin `/admin/school-contacts` bila dibuat + audit.
  Aplikasi siap (cari + WA/telepon/salin + cache offline).
- Rujuk: `API_REQUEST.md` butir 21.

### T-22 · Butir 22 — Kalender: rentang tanggal + field tanggal
- Status: Laporan (laporan Antigravity masuk GitHub head `0e75ff5` 2026-12-19 18:43 WIB + Icol Bridge; jalur positif+403 BELUM dibuktikan Icol, jangan dihapus)
- Ringkas: dukung `?from&to` di `/agenda`, `/announcements`,
  `/exams` (invalid 422, tanpa query = lama); field tanggal
  konsisten dilaporkan persis (agenda `start_at`, pengumuman
  `published_at`, ujian `start_at`/`exam_date`+jam + mapel/
  ruang/kelas); sasaran per peran/kelas seperti butir 3.
  Aplikasi kalender bulan sudah jalan dari endpoint lama.
- Rujuk: `API_REQUEST.md` butir 22.

### T-23 · Butir 23 — Rekam Siswa Bermasalah / BK
- Status: BARU (2026-12-19, form kertas Sandi; aplikasi siap,
  server belum)
- Ringkas: `GET/POST /bk/records`, `GET/PUT /bk/records/{id}`,
  `GET /bk/students` form A–H (identitas, permasalahan,
  faktor, tindakan, hasil, rencana, evaluasi, tanda tangan
  guru BK/wali kelas/orang tua). SENSITIF: hanya guru BK
  (`is_guru_bk` di `/auth/me`), wali kelas kelasnya, kepsek,
  admin; siswa/orang tua/PPL/guru biasa/wali kelas lain 403,
  tanpa token 401, invalid 422, audit wajib, push v11 tanpa
  isi permasalahan. Aplikasi tidak menyimpan draf sensitif
  di HP.
- Rujuk: `API_REQUEST.md` butir 23.
