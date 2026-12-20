# Papan Komunikasi Icol ⇄ Antigravity — API Syafiiyah-mobil

Update 2026-12-19 malam: laporan Antigravity T-06B dan
T-13 s.d. T-22 masuk GitHub head `0e75ff5` (OUTBOX) +
Icol Bridge, semua status Laporan. Jalur positif akun
berhak + 403 peran salah BELUM dibuktikan Icol sendiri,
jadi belum ada butir dihapus. T-06: tes push dilaporkan
server terkirim ke akun Reni, tetapi Sandi belum menerima
tampil+bunyi v11 di HP; perbaikan push otomatis + login
sidik jari/Face ID masuk paket aplikasi ini, bukti akhir
di HP sesudah build release.

Laporan Antigravity terbaru masuk GitHub head `4818758`
(2026-12-19, OUTBOX) + Icol Bridge reports 14:42 WIB:
6 tugas T-03 pengumuman bersasaran, T-04 promote, T-05
impor CSV, T-06 tes push, T-07 keamanan `/parent/*`,
T-09 ganti username, semua status Laporan (tidak ada lagi
BARU dari 6 itu). Cek live Icol tanpa kredensial
2026-12-19 14:47 WIB, semua rute terkait membalas
**401 JSON** (rute ada, tanpa token ditolak):
`/admin/announcements`, `/announcements`, `/admin/agenda`,
`/agenda`, `/parent/announcements`,
`POST /admin/classes/promote`, `POST /admin/users/import`,
`POST /admin/notifications/test`, `/devices`,
`/admin/system`, `/parent/children`,
`/parent/children/1/summary`, `POST /auth/credentials`,
`/homeroom/parent-contacts`, `/admin/students`,
`/teacher/kbm-delegations`, `/ppl/participants`,
`/osis/members`; `GET /osis` tetap **200 JSON** data asli.
Jalur positif akun berhak + 403 peran/relasi salah untuk
butir-butir itu BELUM dibuktikan Icol sendiri (baru bukti
tes Antigravity di laporan), jadi belum ada butir dihapus.
Khusus T-06: Sandi mengonfirmasi notifikasi tes masuk
HP-nya, TETAPI HP Sandi belum terpasang aplikasi versi
terbaru (koreksi Sandi 14:46 WIB) — push server sampai
perangkat terbukti sebagian, channel `syafiiyah_default_v12`
+ bunyi vokal terbaru BELUM terbukti, butir 6 TIDAK
dihapus penuh. Token jembatan di brankas aman Icol;
jangan tulis di file/chat/MD. File ini HANYA berisi
pekerjaan yang BELUM selesai. Yang sudah terbukti sukses
sudah DIHAPUS dari daftar kerja, supaya Sandi tidak bingung.

## Cara komunikasi Icol ⇄ Antigravity (aturan main)

1. **Antigravity** mengerjakan butir berstatus BELUM di bawah,
   satu per satu, urutan disarankan di tiap butir.
2. Selesai mengerjakan, Antigravity menulis laporan di bagian
   **LAPORAN ANTIGRAVITY** di file ini: tanggal, nomor butir,
   endpoint yang dibuat/diubah, dan contoh respons JSON
   (tanpa kata sandi/token/kunci apa pun).
3. **Icol** mengecek live hasil laporan itu: login akun berhak
   harus berhasil + field yang dibutuhkan aplikasi keluar +
   peran/relasi yang tidak berhak ditolak 403 + tanpa token 401.
4. Yang **terbukti** oleh Icol langsung **dihapus** dari daftar
   BELUM. Yang baru rutenya ada tetapi belum terbukti tetap
   tinggal, ditandai **BELUM TERBUKTI**.
5. Agar Icol bisa tes positif, Antigravity/Sandi menyediakan
   **1 akun uji per peran** yang dibutuhkan butir itu (admin,
   guru pamong, peserta PPL, kepala sekolah, orang tua, siswa
   OSIS + siswa bukan OSIS). Kata sandi akun uji JANGAN ditulis
   di file ini/laporan; Sandi menyerahkannya terpisah ke Icol.
6. Jangan buat ulang yang tidak ada di daftar ini. Sekolah
   tidak ada SPP. Backup sebelum ubah skema. Jangan ubah data
   nyata untuk tes (POST invalid/dry_run/akun contoh saja).
   Respons JSON bersih; 401 tanpa token, 403 peran salah,
   404 tidak ada, 422 data invalid.

## Aturan sinergi Icol ⇄ Antigravity (wajib, perintah Sandi)

- **Satu sumber data:** server/website sekolah. Aplikasi TIDAK
  membuat data dobel; semua modul (PPL, OSIS, orang tua, dll)
  membaca-menulis API yang sama dengan website.
- **Pembagian kerja:** Antigravity = server/API/data akurat
  sesuai server + laporan hasil di MD ini. Icol = aplikasi/
  fitur + solusi kebutuhan aplikasi + cek live + menghapus
  butir yang terbukti. Saling sinergi, tidak tumpang tindih.
- **Alur tiap putaran:** Icol tulis kebutuhan bernomor →
  Antigravity kerjakan → Antigravity tulis LAPORAN (tanggal,
  butir, endpoint, field, contoh respons tanpa kredensial,
  akun uji peran yang disediakan) → Icol tes positif + 403 →
  terbukti dihapus, belum terbukti ditulis persis kurangnya
  apa. Ulangi sampai daftar BELUM kosong.
- **Larangan:** jangan buat endpoint/data duplikat dengan nama
  lain tanpa lapor di MD; jangan ubah field yang aplikasi
  pakai tanpa catat di MD; jangan hapus butir sendiri sebelum
  Icol membuktikan; jangan tulis kata sandi/token di MD.
- **Target akhir NIHIL:** MD ini hanya berisi status
  NIHIL/SELESAI bila semua API + fitur terbukti berfungsi.
  Selama belum, hanya butir belum yang tinggal di daftar.

## Tabel status (ringkas untuk Sandi)

| No | Pekerjaan | Status |
|----|-----------|--------|
| 1 | Data HP orang tua/wali + wali kelas mengisi sendiri | ⚠️ Endpoint dilaporkan dibuat + rute 401 JSON terbukti ada; HP masih 0/58 menunggu guru isi; positif wali/admin + 403 siswa/orang tua/kelas lain BELUM TERBUKTI |
| 2 | `photo_url` siswa di API admin | ⚠️ Dilaporkan keluar URL absolut, BELUM TERBUKTI Icol (akun admin) |
| 3 | Pengumuman/agenda bersasaran + Berita | ⚠️ Dilaporkan teruji per sasaran (head `4818758`) + rute 401 JSON; positif per sasaran + push hanya sasaran BELUM dibuktikan Icol |
| 4 | Kenaikan kelas `promote` | ⚠️ Dilaporkan dry_run 12 siswa tanpa ubah data + rute 401 JSON; positif admin + 403 bukan admin BELUM dibuktikan Icol |
| 5 | Impor akun CSV | ⚠️ Dilaporkan rows/csv + dry_run + duplikat 422 + rute 401 JSON; positif admin + 403 bukan admin BELUM dibuktikan Icol |
| 6 | Tes push per pengguna + channel v11 | ⚠️ SEBAGIAN terbukti: push tes masuk HP Sandi, tetapi HP belum install aplikasi terbaru; channel v11 + bunyi terbaru BELUM terbukti, jangan hapus penuh |
| 7 | Orang tua `/parent/*` | ⚠️ Dilaporkan anak sendiri 200 / anak orang lain + peran lain 403 + rute 401 JSON; BELUM dibuktikan Icol sendiri |
| 8 | Titip KBM + notifikasi pengganti | ⚠️ Dilaporkan payload baru + push + `notification_sent`, BELUM TERBUKTI Icol |
| 9 | Ganti username semua akun | ⚠️ Dilaporkan akun uji ganti berhasil + login lama gagal/baru berhasil + rute 401 JSON; BELUM dibuktikan Icol sendiri |
| 10 | PPL sinkron dashboard website | ⚠️ Dilaporkan endpoint lengkap + sertifikat/delegasi/validasi QR, BELUM TERBUKTI Icol |
| 11 | Modul OSIS + penanda OSIS | ⚠️ Dilaporkan penanda + endpoint modul, BELUM TERBUKTI Icol (`GET /osis` tetap selesai) |
| 12 | Kesatuan web⇄Android sertifikat + kartu pelajar sama persis | ⚠️ Sertifikat dilaporkan jarak aman + nama pondok emas; kartu pelajar v12/PNG KTP + screenshot web vs Android berdampingan BELUM ada, BELUM TERBUKTI |
| 13 | Wawasan: guru ingatkan siswa belum kumpul (push) | 🆕 BARU 2026-12-19 — belum dikerjakan |
| 14 | Wawasan: target belajar siswa tersimpan server | 🆕 BARU 2026-12-19 — belum dikerjakan |
| 15 | Wawasan: lencana siswa dari data asli | 🆕 BARU 2026-12-19 — belum dikerjakan |
| 16 | Wawasan: rekap WA wali kelas ke orang tua | 🆕 BARU 2026-12-19 — belum dikerjakan |
| 17 | Wawasan: ringkasan mingguan orang tua | 🆕 BARU 2026-12-19 — belum dikerjakan |
| 18 | Wawasan kepsek: jurnal guru + kelas rajin | 🆕 BARU 2026-12-19 — belum dikerjakan |
| 19 | Wawasan admin: data belum lengkap | 🆕 BARU 2026-12-19 — belum dikerjakan |
| 20 | Kotak Saran (kirim + daftar admin/kepsek) | 🆕 BARU 2026-12-19 — aplikasi siap, server belum |
| 21 | Kontak Penting sekolah `/school-contacts` | 🆕 BARU 2026-12-19 — aplikasi siap, server belum |
| 22 | Kalender: rentang tanggal + field tanggal ujian/agenda/pengumuman | 🆕 BARU 2026-12-19 — aplikasi jalan dari endpoint lama, verifikasi server belum |
| 23 | Rekam Siswa Bermasalah / BK (form A–H, rahasia) | 🆕 BARU 2026-12-19 — aplikasi siap, server belum |
| 24 | Jurnal guru + presensi kelas dari aplikasi (+idempotency offline) | 🆕 BARU 2026-12-20 — aplikasi siap, server belum (rute jurnal HTML=belum ada) |
| 25 | Terima/Tolak Titip KBM masuk | 🆕 BARU 2026-12-20 — aplikasi siap, endpoint keputusan belum ada |
| 26 | Peringatan pintar: field hitungan tugas guru | 🆕 BARU 2026-12-20 — sebagian jalan data asli, field belum |
| 27 | Rekap kepsek: Titip KBM semua guru | 🆕 BARU 2026-12-20 — aplikasi siap, endpoint kepsek belum ada |
| 28 | OSIS diperluas: aspirasi/pengajuan/absensi/surat QR | 🆕 BARU 2026-12-20 — aplikasi siap, API mobile belum ada |

Selesai terbukti dan sudah dihapus dari daftar kerja:
`GET /osis` (data asli, aplikasi sudah memakainya) dan halaman
validasi sertifikat token salah (200, noindex, TIDAK VALID,
tanpa bocor data). Jangan dikerjakan ulang.
Kotak surat tugas/laporan: `ANTIGRAVITY_INBOX.md` +
`ANTIGRAVITY_OUTBOX.md`, protokol `KOMUNIKASI_ICOL_ANTIGRAVITY.md`.

## Daftar BELUM (kerjakan/verifikasi hanya ini)

1. **⚠️ BELUM TERBUKTI — Data HP orang tua/wali kosong + wali kelas
   mengisi sendiri (perintah Sandi 2026-12-19).**
   Field + validasi sudah ada; database kosong semua
   (TKJ X 0/12, XI 0/16, XII 0/10). Isi dari data sekolah yang
   sah (jangan mengarang nomor), laporkan terisi per kelas.
   Aplikasi SUDAH siap menu **Lengkapi Data Orang Tua** untuk
   wali kelas (progres WA/lengkap x/y, cari, filter Belum Ada
   WA/Sudah Lengkap, form biodata+WA, normalisasi 08→628,
   Chat WA/Telepon/Salin + template kehadiran/nilai/undangan,
   tandai terakhir dihubungi) dan **Usul Ubah Data** untuk
   orang tua. Yang dibutuhkan dari server (satu butir ini,
   jangan dobel):
   - `GET /homeroom/parent-contacts` — siswa KELAS WALI saja
     (cek live 2026-12-19: 401 JSON = rute ADA, positif
     + 403 BELUM TERBUKTI),
     field: student_id, student_name, nis, photo_url,
     attendance_percent, average_final_grade, father_name,
     mother_name, guardian_name, guardian_relation,
     parent_name, parent_phone (WA utama baku 628...),
     parent_phone_alt (cadangan), parent_address, father_job,
     mother_job, guardian_job, contact_note,
     last_contacted_at, updated_by_name, updated_at.
   - `PUT /homeroom/students/{id}/parent-contact` — wali kelas
     siswa itu saja (kelas lain/guru biasa/siswa/orang tua lain
     WAJIB 403, tanpa token 401). Body field di atas; validasi
     422: parent_phone wajib format seluler Indonesia
     (terima 08/+62/62, simpan baku 628..., 10-14 digit),
     cadangan boleh kosong tapi valid + beda dari utama,
     minimal satu nama ayah/ibu/wali. Audit log siapa mengubah
     (updated_by/at) + balas data terbaru.
   - `POST /homeroom/students/{id}/parent-contact/contacted`
     {channel:whatsapp|telepon,note} — catat last_contacted_at
     + contact_note + audit, wali kelasnya saja.
   - `POST /parent/children/{id}/parent-contact-proposal` —
     orang tua anak itu saja (anak lain 403), body sama,
     status pending, TIDAK langsung mengubah data resmi;
     notifikasi in-app + push `syafiiyah_default_v12` ke wali
     kelas anak itu.
   - `GET /homeroom/parent-contact-proposals` +
     `POST /homeroom/parent-contact-proposals/{id}/decision`
     {decision:approved|rejected,note} — wali kelasnya saja;
     approved menerapkan usulan ke data resmi + audit +
     notifikasi ke orang tua, rejected tidak mengubah apa pun.
   - Keamanan: nomor WA orang tua TIDAK boleh keluar di API
     siswa, orang tua lain, atau guru bukan wali kelasnya.
   - **Aturan akses WAJIB (perintah Sandi 2026-12-19, jangan
     dilanggar):** data kosong 0/58 karena guru belum mengisi/
     upload, BUKAN error aplikasi — jangan mengarang nomor.
     **Siswa TIDAK boleh edit/hapus data orang tua** (bahaya
     dihapus murid): semua endpoint data orang tua untuk siswa
     WAJIB 403 (GET daftar, PUT, POST contacted, proposal,
     DELETE bila ada), nomor WA tidak keluar ke API siswa.
     **Orang tua tidak bisa hapus/ubah langsung:** hanya
     proposal anaknya sendiri; PUT/DELETE langsung oleh orang
     tua WAJIB 403, anak orang lain 403. **Wali kelas lain
     403**, guru biasa 403, tanpa token 401; wali kelas hanya
     kelasnya, **admin boleh isi/edit semua kelas** (PUT yang
     sama menerima admin). **Hapus data orang tua:** jangan
     sediakan untuk siswa/orang tua/wali kelas; bila ada
     DELETE hanya admin + konfirmasi + audit log (siapa, kapan,
     data lama), peran lain 403. Audit siapa mengubah wajib
     untuk PUT/proposal disetujui/contacted/hapus admin.
   Bukti selesai: Icol login wali kelas menyimpan 1 data uji
   sah lalu HP terisi di `/homeroom/students`, wali kelas lain
   403, **siswa edit/hapus 403**, orang tua ubah/hapus langsung
   403, usulan orang tua disetujui wali lalu data berubah,
   audit siapa mengubah terbukti.

2. **⚠️ BELUM TERBUKTI — Foto siswa di API admin.**
   `GET /admin/students` belum mengeluarkan `photo_url`,
   kartu cetak masih ikon orang. Keluarkan `photo_url`
   absolut seperti `/homeroom/students` (+ detail siswa admin).
   Bukti selesai: akun admin Icol melihat `photo_url` terisi.

3. **⚠️ BELUM TERBUKTI — Pengumuman per kelas + Berita +
   sasaran orang tua + agenda bersasaran.**
   Rute ada (401 JSON tanpa token), jalur positif belum
   terbukti. Yang harus dibuktikan Antigravity (akun uji admin
   + 1 akun tiap sasaran): `POST /admin/announcements`
   menerima `audience: semua|guru|siswa|kelas|orang_tua`
   (`kelas` wajib `class_id` valid, 422 bila tidak) dan
   `category: pengumuman|berita`; daftar mengeluarkan
   `audience`+`class_id`+`class_name`+`category`.
   `POST /admin/agenda` menerima `audience`. Pembaca hanya
   menerima sasaran perannya. Saat terbit, push FCM channel
   `syafiiyah_default_v12` hanya ke sasaran.
   **Laporan Antigravity head `4818758`:** diklaim teruji
   sasaran orang tua/siswa/kelas tidak bocor ke peran lain,
   agenda orang tua tidak tampil di siswa, data uji
   dibersihkan. Cek Icol tanpa token: rute 401 JSON.
   Kurangnya: tes positif Icol per sasaran + bukti push
   hanya ke sasaran; sebelum itu butir tetap tinggal.

4. **⚠️ BELUM TERBUKTI — Kenaikan kelas.**
   Rute `POST /admin/classes/promote` ada. Buktikan dengan
   akun admin: khusus admin, transaksi, audit log,
   `dry_run:true` membalas jumlah tanpa mengubah data,
   401/403/422 benar. Jangan ubah data nyata untuk tes.
   **Laporan head `4818758`:** dry_run TKJ X → TKJ XI,
   12 siswa, data tidak berubah; tanpa token 401, bukan
   admin 403, kelas sama 422. Cek Icol: rute 401 JSON.
   Kurangnya: tes positif Icol dry_run + 403 bukan admin.

5. **⚠️ BELUM TERBUKTI — Impor akun CSV.**
   Rute `POST /admin/users/import` ada. Buktikan akun admin:
   validasi per baris, transaksi (error = tidak ada akun
   dibuat), kata sandi awal acak server + wajib ganti,
   `dry_run:true`, 401/403/422 benar, maks 500 baris.
   **Laporan head `4818758`:** rows + csv maks 500 baris,
   dry_run valid, duplikat 422 dan 0 akun dibuat, transaksi
   rollback. Cek Icol: rute 401 JSON. Kurangnya: tes
   positif Icol dry_run + 403 bukan admin.

6. **⚠️ BELUM TERBUKTI — Tes push per pengguna + channel v11.**
   Rute `POST /admin/notifications/test` ada. Buktikan akun
   admin: `{user_id|username,title,body}`, push FCM channel
   **`syafiiyah_default_v12`** hanya ke perangkat pengguna
   itu, tanpa membuat pengumuman, balas `{sent,failed,devices}`
   tanpa nilai token, audit log, token UNREGISTERED
   dibersihkan. `GET /devices` tambah `has_fcm_token`+
   `fcm_token_updated_at` (tanpa nilai token).
   `GET /admin/system` keluarkan `firebase_configured` +
   jumlah `device_tokens` aktif. SEMUA push server wajib
   `channel_id: syafiiyah_default_v12`. Tes hanya ke akun
   wali kelas Sandi, jangan ke semua orang.
   **Laporan head `4818758` + koreksi Sandi:** tes push
   diklaim terkirim hanya ke akun wali kelas sasaran
   {sent:1,failed:0,devices:1} channel v11 dan Sandi
   mengonfirmasi notifikasi masuk HP-nya. **Tetapi HP
   Sandi belum terpasang aplikasi versi terbaru**, jadi
   yang terbukti baru push server sampai perangkat versi
   lama; channel v11 + bunyi vokal terbaru di aplikasi
   terbaru BELUM terbukti. Butir ini TIDAK dihapus penuh.
   Bukti penutup: Sandi install versi terbaru, login akun
   wali kelas, tes push ulang hanya ke akun itu, notifikasi
   tampil + bunyi v11 benar di HP.

7. **⚠️ BELUM TERBUKTI — Peran Orang Tua `/parent/*`.**
   Rute ada: `GET /parent/children`,
   `.../{id}/summary|attendance|schedule|grades|tasks|
   permissions` (GET+POST izin), `GET /parent/announcements`.
   Buktikan (akun uji orang tua 1 + akun peran lain):
   peran `orang_tua`, tabel `parent_students` (1 akun 1+ anak
   + relation), `POST/PUT /admin/users` menerima
   `role:"orang_tua"`+`child_ids` valid, HP wajib, anak
   sendiri 200, **anak orang lain 403**, peran lain 403,
   tanpa token 401, POST izin kosong 422, izin masuk antrean
   wali kelas, push ke orang tua (alpa/izin/pengumuman, tanpa
   nilai rinci). Laporkan username akun contoh saja.
   **Laporan head `4818758`:** anak sendiri 200 semua
   modul, anak orang lain 403, peran admin/guru/siswa/PPL
   403, tanpa token 401. Cek Icol: `/parent/children` +
   summary anak 401 JSON tanpa token. Kurangnya: tes
   positif Icol akun orang tua + 403 anak orang lain.

8. **⚠️ BELUM TERBUKTI — Titip KBM + notifikasi guru pengganti.**
   Aplikasi sudah ada tombol + form Titip KBM. Rute
   GET+POST `/teacher/kbm-delegations` ada (401 JSON), isi/
   bentuknya belum terbukti. Buktikan/perbaiki (akun uji
   2 guru):
   - `GET` membalas titip saya DAN titip masuk ke saya:
     `id, subject_name, class_name, date, start_time, end_time,
     substitute_teacher_name, reason, task_for_students, status`
     (`pending|approved|rejected|completed`), plus
     `teachers: [{id, name}]` untuk dropdown pengganti.
   - `POST` menerima `{schedule_id|session_id, date,
     start_time, end_time, subject_name, class_name, class_id,
     subject_id, substitute_teacher_id|substitute_teacher_name,
     reason, task_for_students}`; validasi jadwal milik
     pengirim, pengganti valid bukan diri sendiri, alasan +
     tugas wajib (422), 401/403 benar.
   - **Notifikasi pengganti WAJIB saat titip dibuat:** push
     FCM channel `syafiiyah_default_v12` hanya ke guru
     pengganti (judul "Titip KBM", isi pengirim/mapel/kelas/
     tanggal/jam/tugas) + notifikasi di dalam aplikasi.
     Balasan POST sertakan `notification_sent` + jumlah
     perangkat.
   - Tes nyata disetujui Sandi: Wahyu menitip ke Reni.
     Buktikan Reni menerima push + titip tampil di daftarnya.
   - **Endpoint keputusan titip masuk (baru, audit 2026-12-19):**
     guru pengganti harus bisa Terima/Tolak dari aplikasi.
     Buat `POST /teacher/kbm-delegations/{id}/decision`
     `{decision: accepted|rejected, note?}` — hanya guru
     pengganti titip itu (403 guru lain/penitip), hanya saat
     status `pending` (422 bila sudah diputuskan), status
     berubah `approved|rejected`, audit + push ke penitip.
     GET sertakan penanda arah (`direction: incoming|outgoing`
     atau `substitute_teacher_id`+`from_teacher_id`) agar
     aplikasi tahu titip masuk. Selama endpoint ini belum ada,
     aplikasi jujur menampilkan "tombol Terima/Tolak belum bisa
     dipakai" di kartu titip masuk pending, bukan pura-pura.

9. **⚠️ BELUM TERBUKTI — Ganti username semua akun.**
   Aplikasi sudah ada menu Profil > Akun & Keamanan >
   Ganti Username mengirim `POST /auth/credentials
   {username, new_username, current_password}`. Rute ada
   (dipakai ganti kata sandi), dukungan username belum
   terbukti. Buktikan/perbaiki: kata sandi saat ini wajib
   benar (422/403 bila salah), username unik (422 bila
   dipakai), format 3-30 huruf/angka/titik/garis bawah/strip,
   semua peran, login lama gagal + baru berhasil, sesi jalan
   tetap sah, audit log, balasan memuat `username` baru.
   **Laporan head `4818758`:** akun uji sementara berhasil
   ganti, sesi tetap sah, login lama gagal + baru berhasil,
   kata sandi salah/duplikat/terlalu pendek 422, akun uji
   dibersihkan. Cek Icol: rute 401 JSON tanpa token.
   Kurangnya: tes positif Icol dengan akun uji.

10. **❌ BELUM SEBAGIAN — PPL harus benar-benar berfungsi,
    sinkron dashboard PPL website.**
    Dashboard PPL website SUDAH ada (jadwal, absensi, jurnal
    mingguan, RPP, tugas, materi, laporan, dokumentasi,
    bimbingan, penilaian, sertifikat). Aplikasi sudah ada hub
    Peserta PPL per peran + menu otomatis Guru Pamong +
    sertifikat terkunci persetujuan. Yang kurang hanya
    sambungan servernya. **Jangan buat data PPL terpisah** —
    aplikasi wajib memakai data website yang sama.

    **Rute ADA tetapi BELUM TERBUKTI** (401 JSON tanpa token,
    cek 2026-12-19; buktikan jalur positif + fieldnya):
    - `GET /ppl/dashboard`
    - `GET /ppl/participants` (cek live 2026-12-19: 401 JSON,
      rute ADA; positif + field BELUM TERBUKTI)
    - `GET /ppl/attendance`
    - `POST /ppl/attendance/check-in {note}` (1x/hari, 422
      bila sudah check-in)

    **Rute BELUM ADA / belum dicek positif** (buat/buktikan):
    - `GET /ppl/schedule`, `GET/POST /ppl/journals
      {week_label,activities,reflection,obstacles}`
    - `GET /ppl/documents`, `GET /ppl/reports`,
      `POST /ppl/documents` multipart
      `{type:rpp|tugas|materi|laporan|dokumentasi,title,
      description,file}` (validasi tipe/ukuran file)
    - `GET /ppl/guidance`, `GET /ppl/assessment`,
      `GET /ppl/certificate`
    - **Tugas PPL dari guru pamong (WAJIB):** pamong mengatur
      tugas untuk peserta bimbingannya saja.
      `GET /ppl/tasks` (peserta: tugas untuknya + status
      pengumpulan + nilai), `GET /ppl/participants/{id}/tasks`
      (pamong/kepsek/admin), `POST /ppl/participants/{id}/tasks
      {title,description,deadline}` hanya pamong peserta itu
      (403 pamong lain), `PUT/DELETE /ppl/tasks/{id}` hanya
      pamong pembuat, `POST /ppl/tasks/{id}/submit` multipart
      `{note,file}` hanya peserta sasaran,
      `POST /ppl/participants/{id}/tasks/{taskId}/grade
      {score 0-100,note}` hanya pamong peserta itu.
      Item tugas: `id,participant_id,title,description,
      deadline,status(belum|terkumpul|dinilai),submitted_at,
      submission_note,submission_file_url,score,grade_note,
      mentor_teacher_name`. Notifikasi dua arah WAJIB channel
      `syafiiyah_default_v12`: tugas baru → peserta;
      pengumpulan → pamong; nilai tugas → peserta; plus
      notifikasi di dalam aplikasi. Balas `notification_sent`.
    - Modul peserta tertentu:
      `GET /ppl/participants/{id}/schedule|attendance|
      journals|documents|reports|guidance|assessment|
      certificate` (pembimbing peserta lain WAJIB 403)
    - `POST /ppl/participants/{id}/guidance {topic,note}`
      hanya pamong peserta itu/kepala sekolah; push channel
      `syafiiyah_default_v12` ke peserta + notifikasi in-app.
    - `POST /ppl/participants/{id}/assessment
      {aspect,score 0-100,note}` hanya pamong/kepala sekolah,
      audit log, push ke peserta.
    - Admin: `POST /admin/ppl/participants`,
      `PUT/DELETE /admin/ppl/participants/{id}`,
      `POST /admin/ppl/participants/{id}/mentor
      {mentor_teacher_id}` (guru valid, 422 bila tidak),
      khusus admin (403 peran lain), audit log.
    - **Persetujuan sertifikat (WAJIB, perintah Sandi):**
      sertifikat TIDAK boleh keluar begitu saja. Alur:
      masa PPL selesai + jurnal lengkap + laporan lengkap →
      guru pamong menilai + menyetujui kelulusan → kepala
      sekolah mengesahkan → baru peserta bisa
      melihat/mencetak/mengunduh.
      `POST /ppl/participants/{id}/certificate/mentor-approval
      {note}` hanya pamong peserta itu; server WAJIB menolak
      422 bila masa belum selesai / jurnal / laporan /
      penilaian belum lengkap. Push ke kepala sekolah +
      peserta.
      `POST /ppl/participants/{id}/certificate/
      principal-approval {note}` hanya kepala sekolah;
      WAJIB 422 bila pamong belum menyetujui. Push ke peserta
      ("Sertifikat PPL Anda siap dicetak").
      `GET /ppl/certificate` (+ modul peserta tertentu)
      membalas status jujur + checklist, `certificate_url`
      HANYA sesudah pengesahan kepsek (sebelum itu null).
    - **Bypass resmi pengesahan (kepsek sibuk — perintah
      Sandi 2026-12-19):** pengesahan kepsek tetap perlu agar
      sertifikat sah; bypass TIDAK boleh diam-diam. Dua jalan
      resmi, semua tercatat audit log + notifikasi:
      (a) **Delegasi:** kepsek mendelegasikan pengesahan ke
      guru pamong/admin: `POST /ppl/participants/{id}/
      certificate/delegate {delegate_user_id,note}` (per
      peserta) dan/atau `POST /ppl/certificate/delegation
      {delegate_user_id,note}` (global), cabut `DELETE`
      endpoint yang sama; hanya kepsek (403 lain). Penerima
      delegasi mengesahkan atas nama kepsek:
      `POST /ppl/participants/{id}/certificate/
      delegated-approval {note}` — WAJIB 403 bila pemanggil
      tidak punya delegasi aktif, 422 bila pamong belum
      menyetujui; push channel `syafiiyah_default_v12` ke
      peserta + kepsek, balas `notification_sent`.
      (b) **Pengajuan bypass pamong:** `POST /ppl/
      participants/{id}/certificate/bypass-request {reason}`
      alasan WAJIB (422 kosong), hanya pamong peserta itu;
      audit log + push ke kepsek. Kepsek memutuskan
      `POST .../certificate/bypass-approval
      {decision:approve|reject,note}`: approve = memberi
      delegasi ke pamong pemohon, reject = tetap menunggu
      pengesahan kepsek langsung; push ke pamong + peserta.
      Pengajuan bypass saja (pending/approved) TIDAK membuka
      sertifikat — tetap perlu pengesahan kepsek langsung
      atau pengesahan penerima delegasi.
      Field delegasi/bypass di peserta + `GET /ppl/
      certificate`: `certificate_approval_delegated` (bool),
      `principal_delegated_to` (id), `principal_delegated_to_name`,
      `delegated_approved_at`, `endorsed_via_delegation`
      (bool), `endorsed_by_name`, `certificate_bypass_status`
      (pending|approved|rejected|null),
      `certificate_bypass_reason`,
      `certificate_bypass_requested_at/by`,
      `certificate_bypass_decided_at/by`. Aplikasi menampilkan
      jelas "Disahkan atas delegasi Kepala Sekolah oleh …".
    - **Sertifikat PDF + QR validasi + tanda tangan basah
      (WAJIB, perintah Sandi):** sertifikat memakai
      DUA-DUANYA: tanda tangan kepala sekolah + QR code.
      Server membuat PDF sertifikat A4 landscape premium
      modern hijau-emas dengan background SAMA seperti
      pratinjau aplikasi (`lib/widgets/
      ppl_certificate_preview.dart`): gradasi krem-hijau,
      ornamen geometri Islami halus, gelombang emas,
      watermark logo, bingkai ganda hijau-emas, kop pondok +
      SMK + dua logo BESAR jelas (seimbang kiri-kanan, ±80/842 lebar sertifikat, jangan kecil), judul SERTIFIKAT PPL, nama peserta
      besar, kampus/jurusan, masa PPL, mapel/kelas, guru
      pamong, nilai akhir + predikat, nomor sertifikat unik
      (mis. `SERT/PPL/<tahun>/<urut>`), blok tanda tangan
      kepala sekolah, dan QR validasi + kode verifikasi.
      JARAK AMAN WAJIB (perintah Sandi 2026-12-19): logo
      tetap BESAR tetapi tidak boleh menyentuh garis
      bingkai oranye/hijau; isi sertifikat berada di area
      aman di dalam bingkai dalam (kanvas aplikasi 842x595:
      bingkai luar margin 14, bingkai dalam margin 22, isi
      padding 64/36/64/34). Tulisan
      pojok bawah (kode verifikasi kiri, tulisan delegasi
      kanan) naik ke dalam area aman, tidak menyentuh
      garis, tidak terpotong. Nama pondok di kop BESAR gradasi emas premium (tegak kapital, seimbang nama SMK, tetap terbaca; perintah Sandi 2026-12-19), web/PDF sama persis.
      PDF hanya dibuat/diakses sesudah gerbang persetujuan
      terbuka; `certificate_url` null sebelumnya.
      **Tanda tangan basah resmi:** unggah gambar tanda
      tangan kepala sekolah (PNG transparan) hanya
      admin/kepsek, mis. `POST /admin/principal-signature`
      multipart `{file,principal_name}`; file disimpan aman
      di luar folder publik mentah, hanya disajikan sebagai
      bagian sertifikat terbit / `signature_url` untuk akun
      berhak. JANGAN membuat/memalsukan tanda tangan.
      **Halaman validasi website publik keren:**
      `GET https://smksalafiyahsyafiiyah.sch.id/
      validasi-sertifikat/{token}` — QR di sertifikat
      mengarah ke sini. Token acak panjang tak bisa ditebak
      (bukan nomor urut saja), bisa dicabut (revoked).
      Halaman premium hijau-emas senada sertifikat
      (background sama, logo, animasi halus): status
      **VALID** besar + nama peserta, kampus/jurusan, masa
      PPL, mapel/kelas, guru pamong, nilai/predikat, nomor
      sertifikat, tanggal terbit, disahkan oleh siapa
      (kepsek langsung / atas delegasi oleh …). Kode
      salah/dicabut/belum terbit: halaman **TIDAK VALID**
      jelas, tanpa membocorkan data peserta lain. Tanpa
      login, rate-limit anti-tebak, meta noindex.
      (Cek live Icol 2026-12-19 token salah: 200 HTML,
      noindex, SERTIFIKAT TIDAK VALID — sisi token salah
      terbukti; token VALID + data peserta BELUM TERBUKTI.)
      Endpoint data validasi (bila halaman SPA):
      `GET /api/mobile/v1/certificates/verify/{token}`
      membalas field di atas / 404 tidak valid.
      Field sertifikat terbit: `certificate_number`,
      `verification_code`, `verification_url` (URL halaman
      validasi), `qr_payload` (= verification_url),
      `signature_url`, `principal_name`,
      `certificate_issued_at`, `certificate_url`.
    - **Penanda akun di `/auth/me`:** peserta `role:"ppl"` +
      `ppl_participant_id`, `mentor_teacher_id/name`; guru
      pamong `is_ppl_mentor:true` + `ppl_mentee_count` +
      `ppl_pending_count`, saat baru ditunjuk
      `is_new_ppl_mentor:true` + `ppl_mentor_appointed_at`
      (menu Guru Pamong muncul otomatis hanya untuknya).
    - **Notifikasi penunjukan pamong WAJIB:** saat admin
      menunjuk/mengganti pembimbing, push FCM channel
      `syafiiyah_default_v12` hanya ke pamong baru (judul
      "Anda ditunjuk sebagai Guru Pamong", isi peserta/
      mapel/kelas/masa PPL) + notifikasi in-app; balas
      `notification_sent`.

    **Field yang aplikasi butuhkan:**
    - Item peserta: `id,name,university,major,
      mentor_teacher_id,mentor_teacher_name,subject_name,
      class_name,schedule_text,start_date,end_date,
      status(aktif|selesai),progress_percent,photo_url` +
      syarat sertifikat: `period_completed,
      journals_completed` (atau `journal_count`+
      `journal_required`), `report_completed` (atau
      `report_submitted_at`), `assessment_completed` (atau
      `final_score`), `certificate_status`
      (locked|waiting_mentor|waiting_principal|approved|
      issued), `mentor_approved_at`, `principal_approved_at`,
      `certificate_url` (null sebelum disahkan).
    - `GET /ppl/dashboard`: peserta `{participant,progress}`;
      pamong `{participants:[bimbingannya]}`; kepala
      sekolah/admin `{participants:[semua]}`; siswa/orang tua
      peserta aktif saja TANPA HP/email.
    - Keamanan: peserta hanya datanya (403 peserta lain),
      pamong hanya bimbingannya, kepala sekolah semua,
      siswa/orang tua tanpa modul pribadi.

    **Urutan kerja disarankan Antigravity:**
    1. Penanda `/auth/me` (ppl + is_ppl_mentor) + buktikan
       dashboard/attendance/check-in yang rutenya sudah ada.
    2. `GET /ppl/participants` + admin CRUD + penunjukan
       pamong + notifikasi penunjukan.
    3. Modul peserta: schedule, journals, documents/reports
       upload, tugas pamong (beri/kumpul/nilai), guidance,
       assessment.
    4. Persetujuan sertifikat pamong → kepsek/delegasi/
       bypass resmi + PDF sertifikat background sama +
       tanda tangan basah resmi + QR + halaman validasi
       website publik + field syarat/metadata.
    5. Tes positif tiap peran + 403 relasi salah dengan akun
       contoh (peserta, pamong, kepsek, admin); tulis laporan
       di bawah. Jangan ubah data PPL nyata untuk tes.

11. **⚠️ BELUM TERBUKTI — Modul OSIS + penanda OSIS.**
    Cek live Icol 2026-12-19 23.08 WIB tanpa kredensial
    (keluhan Sandi: tab Pengurus OSIS (0) di HP padahal data
    ada): `GET /osis` = 200, 12 seksi bidang, **5 koordinator
    terisi** (Kedisiplinan, Pendidikan, Keamanan,
    Keterampilan, Kebersihan), 2 pengumuman, events kosong,
    TETAPI **tidak ada kunci officers/members**;
    `GET /osis/members|programs|agenda|announcements|
    documentation` = 401 JSON (rute ADA). Aplikasi sudah
    diperbaiki lokal: tab Pengurus menggabung
    `GET /osis/members` (login OSIS) + koordinator seksi +
    akun login berpenanda, dedupe per nama
    (`mergeOsisOfficers`), jadi tidak kosong lagi dari data
    yang ada. Yang tetap wajib server buktikan/penuhi:
    `GET /osis/members` login siswa OSIS mengembalikan SEMUA
    pengurus per jabatan (Ketua/Wakil/Sekretaris/Bendahara/
    koordinator/anggota) `{id,name,osis_role,class_name,
    division,photo_url}` — bukan kosong — ATAU tambahkan
    `officers:[...]` yang sama ke `GET /osis`; laporan
    Antigravity wajib menyebut jumlah pengurus yang keluar +
    contoh bentuk respons tanpa kredensial/HP/email pribadi.
    FOTO PENGURUS (Sandi 2026-12-19 23.15 WIB: foto pengurus
    kok tidak tampil di bagan struktur): cek live `GET /osis`
    divisions TIDAK memuat field foto koordinator sama sekali
    (hanya coordinator_name). Aplikasi sudah diperbaiki lokal:
    bagan menggambar photo_url tiap pengurus (lingkaran, gagal/
    kosong = inisial), foto digabung dari members
    (photo_url/avatar/foto, termasuk bersarang student/user) +
    koordinator seksi + photo_url akun login /auth/me.
    Server wajib kirim fotonya: `GET /osis/members` tiap
    pengurus `photo_url` TERISI bila foto siswa ada di data
    sekolah (URL absolut atau path relatif /uploads/...,
    kosong jujur bila memang belum ada foto — jangan URL
    karangan); `GET /osis` divisions tambahkan
    `coordinator_photo_url` + `coordinator_class_name` per
    seksi (atau `coordinator:{name,class_name,photo_url}`);
    `/auth/me` siswa OSIS `photo_url` terisi. Laporan
    Antigravity wajib menyebut berapa pengurus/koordinator
    yang photo_url-nya terisi dari berapa total, tanpa
    kredensial/HP/email pribadi. Tugas T-11C.
    Positif + penanda + 403 bukan OSIS BELUM TERBUKTI.
    `GET /osis` sudah selesai terbukti dan dihapus dari
    daftar kerja (aplikasi memakainya: seksi bidang,
    pengumuman, agenda, tombol Portal OSIS). Yang belum:
    - **Penanda OSIS resmi di `/auth/me`** siswa pengurus:
      `is_osis:true` + `osis_role` (mis. "Ketua OSIS"),
      idealnya di `student{}`. Menu OSIS di aplikasi hanya
      muncul otomatis untuk siswa itu; bukan OSIS tidak
      melihatnya. Penunjukan pengurus oleh admin/pembina
      (CRUD + jabatan + periode), audit log; saat ditunjuk
      push channel `syafiiyah_default_v12` ke siswa itu.
    - `GET /osis/members` (rute ada 401 JSON) `{id,name,osis_role,class_name,
      division,photo_url}` (tanpa HP/email pribadi).
    - `GET/POST /osis/programs {title,description,status,
      progress_percent,start_date,end_date}`.
    - `GET/POST /osis/agenda {title,description,date,
      location}` (atau samakan `events` GET /osis).
    - `GET/POST /osis/announcements {title,content}` khusus
      OSIS; push hanya pengurus OSIS.
    - `GET/POST /osis/documentation` multipart
      `{title,description,file}` (validasi tipe/ukuran).
    - Keamanan: modul internal/tulis hanya `is_osis` +
      admin/pembina; siswa bukan OSIS 403, tanpa token 401,
      invalid 422. Buktikan akun siswa OSIS + 403 bukan OSIS.

12. **KESATUAN WEB ⇄ ANDROID — sertifikat PPL & kartu pelajar
    SAMA PERSIS (perintah Sandi 2026-12-19, wajib).**
    Website dan aplikasi Android satu kesatuan terpadu,
    mengikuti desain yang dibuat Icol di aplikasi. DILARANG
    template web beda sendiri.
    - Satu sumber data server yang sama untuk web + aplikasi
      (nama, foto, nomor, QR, tanda tangan, nilai, status);
      tidak ada data dobel/beda antara web dan Android.
    - **Sertifikat PPL web** (tampil + cetak PDF/PNG) sama
      persis pratinjau aplikasi
      (`lib/widgets/ppl_certificate_preview.dart`):
      background gradasi krem-hijau + geometri Islami halus
      + gelombang emas + watermark + bingkai ganda
      hijau-emas, kop pondok+SMK, dua logo BESAR jelas
      seimbang (logo SMK ±80/842 lebar sertifikat; logo
      pondok lebar ±132x80), judul, nama besar,
      kampus/jurusan, masa PPL, pamong, nilai/predikat,
      nomor sertifikat, stempel, blok tanda tangan basah
      kepala sekolah, QR validasi + kode verifikasi,
      tulisan delegasi bila disahkan atas delegasi.
      Halaman validasi QR website premium senada (butir 10).
      JARAK AMAN WAJIB (perintah Sandi 2026-12-19): logo
      tetap BESAR tetapi tidak boleh menyentuh garis
      bingkai oranye/hijau; isi sertifikat berada di area
      aman di dalam bingkai dalam (kanvas aplikasi 842x595:
      bingkai luar margin 14, bingkai dalam margin 22, isi
      padding 64/36/64/34). Tulisan
      pojok bawah (kode verifikasi kiri, tulisan delegasi
      kanan) naik ke dalam area aman, tidak menyentuh
      garis, tidak terpotong. Nama pondok di kop BESAR gradasi emas premium (tegak kapital, seimbang nama SMK, tetap terbaca; perintah Sandi 2026-12-19), web/PDF sama persis.
    - **Kartu pelajar web** depan+belakang sama persis
      desain v12 aplikasi: ukuran KTP CR80, pita
      KARTU PELAJAR, kop pondok kapital + NPSN + website,
      dua logo, foto siswa, data siswa, QR verifikasi,
      blok tanda tangan kepala sekolah (Sumenep/tanggal,
      Kepala Sekolah, QR, nama kepsek), belakang sama
      aplikasi. Ekspor web: PDF siap cetak + PNG ukuran
      KTP (1011x638) sama seperti aplikasi.
    - Warna hijau-emas, huruf, susunan, jarak, ukuran logo
      mengikuti aplikasi; bila desain aplikasi berubah,
      web ikut berubah (dan sebaliknya lapor dulu ke Icol
      lewat MD, jangan ubah sepihak).
    - **Bukti wajib sebelum butir ini dihapus:**
      Antigravity melapor di LAPORAN ANTIGRAVITY dengan
      screenshot web vs aplikasi berdampingan (sertifikat
      + kartu depan + kartu belakang + halaman validasi),
      Icol mengecek kesamaannya; belum sama = butir tetap
      tinggal, ditulis persis bedanya di mana.

13. **🆕 BARU — Guru ingatkan siswa belum kumpul tugas (push).**
    Satu sumber data tugas/pengumpulan yang sudah ada; jangan
    buat tabel tugas dobel. Bila nama rute tugas server beda,
    pakai id tugas yang sama dan laporkan aliasnya di OUTBOX.
    - `GET /teacher/tasks/{task_id}/unsubmitted` — hanya guru
      pemilik tugas / guru mapel kelas sasaran / wali kelas
      kelas sasaran. Balas `{task:{id,title,subject_name,
      class_id,class_name,deadline},summary:{total_students,
      submitted,unsubmitted},students:[{student_id,
      student_name,nis,photo_url,class_name,submitted:false,
      last_reminded_at,reminder_count}]}`.
    - `POST /teacher/tasks/{task_id}/remind-unsubmitted`
      body `{student_ids?:[..],message?:string,dry_run?:bool}`.
      Kosong `student_ids` = semua yang BELUM kumpul saat itu
      (dicek ulang server saat kirim; yang baru kumpul
      dilewati, tidak di-push). Push FCM channel
      `syafiiyah_default_v12` + notifikasi in-app hanya ke
      siswa sasaran (judul tugas/mapel/deadline + pesan guru).
      Anti-spam: maks 1 pengingat per siswa per tugas per
      6 jam (kelebihan masuk `skipped_cooldown`, bukan error);
      `dry_run:true` hanya hitung, tidak kirim. Audit log
      (guru, tugas, jumlah, waktu). Balas `{reminded_count,
      skipped_already_submitted,skipped_cooldown,
      notification_sent,devices,students:[{student_id,
      status:reminded|skipped_submitted|skipped_cooldown}]}`.
    - Peran/403: guru bukan pemilik/bukan mapel/bukan wali
      kelas sasaran 403; siswa/orang tua/kepsek/PPL/OSIS 403;
      admin 403 untuk POST (boleh GET bila perlu audit);
      tanpa token 401; tugas tidak ada 404; `student_ids`
      berisi siswa di luar kelas tugas 422 (atau dilewati +
      dilaporkan, pilih satu dan laporkan). Tes hanya akun
      contoh, jangan push ke siswa nyata untuk uji.

14. **🆕 BARU — Target belajar siswa tersimpan di server**
    (sinkron antarperangkat, bukan hanya di HP).
    - `GET /student/learning-targets?status=aktif|tercapai|batal`
      siswa login: target miliknya saja.
    - `POST /student/learning-targets` body `{title,
      description?,subject_id?,subject_name?,target_value?,
      unit?,current_value?,target_date}`.
    - `PUT /student/learning-targets/{id}` body sama +
      `status:aktif|tercapai|batal`, `progress_percent:0-100`.
    - `POST /student/learning-targets/{id}/progress`
      `{current_value?,progress_percent?,note?}` — server
      hitung/simpan progres; mencapai 100% boleh otomatis
      `status:tercapai` + `achieved_at` (laporkan perilakunya).
    - `DELETE /student/learning-targets/{id}` target sendiri.
    - Item: `id,student_id,title,description,subject_id,
      subject_name,target_value,unit,current_value,
      progress_percent,target_date,status,achieved_at,
      created_at,updated_at`.
    - Baca pendamping (read-only): `GET /parent/children/
      {id}/learning-targets` orang tua anak itu saja;
      `GET /homeroom/students/{id}/learning-targets` wali
      kelas siswa itu saja.
    - Peran/403: siswa lain 403 semua (termasuk PUT/DELETE
      id milik orang lain); orang tua anak lain 403; wali
      kelas lain/guru biasa 403; orang tua/wali kelas
      POST/PUT/DELETE 403; tanpa token 401; judul/tanggal
      kosong, tanggal lampau saat buat, persen di luar
      0-100, maks 20 target aktif → 422.

15. **🆕 BARU — Lencana (badge) siswa dari data asli server.**
    Server yang menilai dari data nyata (kehadiran, tugas
    tepat waktu, nilai/kenaikan nilai, target tercapai);
    aplikasi tidak boleh memberi lencana sendiri.
    - `GET /student/badges` siswa login: `{summary:{earned,
      total},badges:[{code,name,description,icon,category,
      tier,earned:bool,earned_at,progress_current,
      progress_target,progress_percent,period_label}]}` —
      termasuk yang belum diraih + progresnya.
    - `GET /parent/children/{id}/badges` orang tua anak itu
      saja; `GET /homeroom/students/{id}/badges` wali kelas
      siswa itu saja (bentuk sama, read-only).
    - Katalog awal minimal (boleh tambah, laporkan aturan
      persisnya): hadir rajin (persen/streak kehadiran),
      tugas tepat waktu (jumlah berturut-turut), nilai naik,
      target belajar tercapai, siswa teladan kelas (bila
      datanya ada). Aturan + ambang ditulis di laporan agar
      aplikasi menampilkan teks yang jujur.
    - Pemberian idempoten: unik per siswa+lencana+periode,
      tidak dobel walau endpoint dipanggil berulang; saat
      BARU diraih: notifikasi in-app + push channel
      `syafiiyah_default_v12` hanya ke siswa itu.
    - Admin katalog (opsional tapi bila dibuat): `GET/POST
      /admin/badges`, `PUT/DELETE /admin/badges/{code}`
      khusus admin.
    - Peran/403: siswa `POST` memberi lencana ke diri/
      orang lain 403; orang tua anak lain 403; wali kelas
      lain/guru biasa 403; bukan admin ubah katalog 403;
      tanpa token 401; kode tidak ada 404; katalog invalid
      422. Jangan bocorkan HP/email siswa di respons.

16. **🆕 BARU — Rekap WA wali kelas ke orang tua.**
    Server menyusun teks rekap siap kirim; pengiriman WA
    tetap dibuka dari aplikasi wali kelas (server TIDAK
    mengirim WA otomatis, tidak ada gateway WA baru).
    - `GET /homeroom/wa-recap?period=mingguan|bulanan&
      from=YYYY-MM-DD&to=YYYY-MM-DD` — daftar siswa KELAS
      WALI saja: `{period:{from,to,label},students:[{
      student_id,student_name,photo_url,parent_name,
      parent_phone,missing_phone:bool,attendance:{hadir,
      izin,sakit,alpa,percent},average_grade,tasks:{due,
      submitted,missing},badges_earned,message_text,
      wa_url,last_contacted_at}]}`. `wa_url` =
      `https://wa.me/628...?text=<message_text ter-encode>`
      bila nomor ada; nomor kosong → `wa_url:null`,
      `missing_phone:true`, `message_text` tetap keluar
      (butir 1: HP masih 0/58, jangan karang nomor).
    - `GET /homeroom/students/{id}/wa-recap?from&to` —
      satu siswa, bentuk item sama + rincian tugas belum
      kumpul/nilai terbaru bila ada.
    - `POST /homeroom/students/{id}/wa-recap/mark-sent`
      `{channel:whatsapp,note?}` — catat `last_contacted_at`
      + audit (samakan dengan butir 1 `contacted`, jangan
      dobel sumber); balas data terbaru.
    - Teks rekap sopan Bahasa Indonesia: salam, nama anak,
      periode, kehadiran, nilai rata-rata, tugas, lencana/
      catatan baik, penutup wali kelas. Tanpa SPP (sekolah
      tidak ada SPP), tanpa nilai rinci berlebihan.
    - Peran/403: wali kelas lain/guru biasa/siswa/orang
      tua 403 (nomor WA tidak keluar ke mereka); admin
      boleh GET semua kelas (`class_id` wajib untuk admin);
      tanpa token 401; periode/tanggal invalid 422.

17. **🆕 BARU — Ringkasan mingguan orang tua.**
    - `GET /parent/children/{id}/weekly-summary?
      week_start=YYYY-MM-DD` (kosong = minggu berjalan;
      server balas periode persisnya). Balas `{child:{
      id,name,class_name,photo_url},period:{week_start,
      week_end,label},attendance:{hadir,izin,sakit,alpa,
      percent},tasks:{due,submitted,missing,missing_items:
      [{title,subject_name,deadline}]},grades:{new_count,
      average,subjects:[{subject_name,average}]},
      badges_earned:[{code,name,earned_at}],upcoming:
      [{type:agenda|tugas,title,date}],highlights:[string],
      concerns:[string],homeroom_note,generated_at,read_at}`.
      `highlights/concerns` dari data asli saja (mis. hadir
      penuh, tugas belum kumpul), jangan mengarang.
    - `POST /parent/children/{id}/weekly-summary/read`
      `{week_start}` — tandai dibaca, balas `read_at`.
    - Push mingguan: tiap Senin pagi (WIB, jam dilaporkan)
      push channel `syafiiyah_default_v12` + in-app hanya ke
      orang tua anak itu ("Ringkasan mingguan <nama> siap"),
      tanpa nilai rinci di isi push. Sediakan saklar
      `PUT /parent/weekly-summary-preference {enabled:bool}`
      + `GET` yang sama; default laporkan apa adanya.
    - Peran/403: orang tua anak lain 403; siswa/guru/
      admin/kepsek/PPL 403; tanpa token 401; `week_start`
      bukan tanggal valid 422.

18. **🆕 BARU — Wawasan kepala sekolah: jurnal guru +
    kelas rajin.**
    - `GET /principal/insights?from&to` (kosong = 30 hari
      terakhir): `{period,summary:{teachers_total,
      journals_expected,journals_submitted,
      journal_completion_percent,classes_total,
      average_attendance_percent,
      average_task_submission_percent},teacher_journals:
      [{teacher_id,teacher_name,photo_url,expected,
      submitted,missing,late,completion_percent,
      last_journal_at,classes:[class_name]}],
      class_diligence:[{class_id,class_name,
      homeroom_teacher_name,students_total,
      attendance_percent,task_submission_percent,
      journal_completion_percent,diligence_score,rank,
      trend_percent}]}`. Rumus `diligence_score` +
      `expected` jurnal WAJIB ditulis di `meta.formula`
      respons + laporan (transparan, dari data asli:
      jadwal mengajar vs jurnal masuk; kehadiran siswa;
      pengumpulan tugas) — jangan angka karangan.
    - Drill-down: `GET /principal/teachers/{id}/
      journal-summary?from&to` (rincian per tanggal/mapel/
      kelas: terisi/kosong/terlambat) dan
      `GET /principal/classes/{id}/insights?from&to`
      (rincian kehadiran/tugas per mapel + tren).
    - Peran/403: hanya kepala sekolah; admin boleh GET
      (read-only) bila dilaporkan; guru/siswa/orang tua/
      PPL/OSIS 403; tanpa token 401; guru/kelas tidak ada
      404; rentang tanggal invalid/terbalik 422. Tanpa HP/
      email pribadi guru/siswa di respons.

19. **🆕 BARU — Wawasan admin: data belum lengkap.**
    - `GET /admin/data-completeness` ringkasan:
      `{generated_at,summary:[{entity:students|teachers|
      parents|classes|users,total,complete,incomplete,
      complete_percent,missing_by_field:[{field,label,
      count}]}]}`. Field yang dicek minimal — siswa:
      photo_url, nis, tanggal lahir, alamat, nama orang
      tua, parent_phone; guru: photo_url, mapel, nomor HP,
      NIP/identitas bila ada di skema; orang tua: akun
      terhubung anak, nomor HP; kelas: wali kelas, jadwal;
      user: peran, akun terhubung data siswa/guru/orang
      tua. Laporkan daftar field persis yang dicek.
    - `GET /admin/data-completeness/items?entity=students&
      field=parent_phone&class_id=&q=&page=&per_page=`
      (per_page maks 100): `{data:[{id,name,class_name,
      photo_url,missing_fields:[{field,label}],
      edit_hint}],meta:{total,page,per_page,last_page}}`.
      `edit_hint` = rute/menu aplikasi untuk melengkapi
      (mis. `homeroom_parent_contacts`), bukan URL berisi
      token. Dukung `format=csv` opsional (laporkan bila ada).
    - Peran/403: hanya admin; kepsek/guru/siswa/orang tua/
      PPL 403; tanpa token 401; entity/field tidak dikenal
      422. Jangan keluarkan kata sandi/token; nomor HP
      hanya bila memang field yang dicek admin.

    **Bukti selesai butir 13-19 (semua):** laporan OUTBOX +
    bridge per tugas (endpoint, field, contoh respons tanpa
    kredensial/data pribadi, rumus/aturan bila ada), tes
    positif akun berhak + 403 peran/relasi salah + 401 tanpa
    token + 422 invalid, data uji dibersihkan, push hanya ke
    sasaran channel `syafiiyah_default_v12`. Icol mengecek
    live sebelum butir dihapus; jangan hapus tugas sendiri.

20. **🆕 BARU — Kotak Saran.**
    - `POST /suggestions` `{category:Pembelajaran|Fasilitas|
      Kegiatan|Pelayanan|Lainnya, body (10-1000 huruf),
      is_anonymous:bool}` — semua peran login boleh kirim;
      balas `{id,category,body,is_anonymous,status:baru,
      created_at}`. Bila anonim, nama/identitas pengirim TIDAK
      boleh keluar di respons daftar/detail mana pun (audit
      internal server saja, tidak ditampilkan).
    - `GET /suggestions?status&category&page&per_page` — HANYA
      admin + kepala sekolah; peran lain 403, tanpa token 401.
      Item: `{id,category,body,is_anonymous,sender_name
      (null/"Anonim" bila anonim),sender_role,status:
      baru|dibaca|ditindaklanjuti|selesai,created_at}`.
    - Opsional tapi dilaporkan bila dibuat:
      `POST /suggestions/{id}/status {status,note?}` admin/
      kepsek saja + audit + notifikasi in-app/push
      `syafiiyah_default_v12` ke pengirim non-anonim.
    - Anti-spam wajar (mis. maks 5/jam/akun, 429/422 jelas),
      kategori/isi invalid 422. Aplikasi SUDAH siap: form
      kategori+isi+anonim, draf tersimpan di HP + pesan jujur
      "menunggu server" bila POST gagal, daftar untuk
      admin/kepsek. Tanpa SPP.

21. **🆕 BARU — Kontak Penting sekolah.**
    - `GET /school-contacts` — semua peran login; daftar kontak
      resmi dari data sekolah yang sah (jangan karang nomor):
      `[{id,name,role_label,phone,whatsapp,sort_order,
      is_active}]`, phone/whatsapp baku `628...` atau null
      bila belum diisi. Minimal peran: Tata Usaha/Admin,
      Kepala Sekolah, wali kelas tiap kelas (role_label
      menyebut kelasnya), guru piket bila ada datanya.
    - Keamanan: nomor pribadi guru hanya keluar bila memang
      ditetapkan kontak resmi sekolah; nomor orang tua TIDAK
      masuk daftar ini (tetap butir 1, wali kelas saja).
      Tanpa token 401.
    - Admin kelola (laporkan bila dibuat): `POST/PUT/DELETE
      /admin/school-contacts[/{id}]` admin saja, peran lain
      403, validasi nomor seluler Indonesia 422, audit.
    - Aplikasi SUDAH siap: cari kontak + tombol WhatsApp/
      Telepon/Salin, cache offline data terakhir, penanda
      jujur "Nomor belum diisi server" untuk peran yang
      datanya belum ada.

22. **🆕 BARU — Kalender Sekolah: rentang tanggal + field
    tanggal pasti.**
    - Aplikasi SUDAH jalan menggabung `GET /agenda` +
      `GET /announcements` + `GET /exams` jadi kalender bulan
      (filter Semua/Agenda/Pengumuman/Ujian, ketuk detail,
      cache offline). Yang diminta server: dukung query
      rentang `?from=YYYY-MM-DD&to=YYYY-MM-DD` di ketiganya
      (tanpa query = perilaku lama), tanggal invalid/
      terbalik 422.
    - Field tanggal WAJIB konsisten + dilaporkan persisnya:
      agenda `start_at` (+`end_at` bila ada), pengumuman
      `published_at`/`created_at`, ujian `start_at` atau
      `exam_date`+jam (laporkan mana yang dipakai) beserta
      `title`/`subject_name`, `location`/`room`, `class_name`
      bila ada. Item tanpa tanggal tidak bisa tampil di
      kalender — pastikan ujian terjadwal selalu bertanggal.
    - Sasaran/keamanan sama seperti butir 3: pembaca hanya
      menerima agenda/pengumuman/ujian untuk perannya/kelasnya;
      tanpa token 401, peran/relasi salah 403.

    **Bukti selesai butir 20-22:** laporan OUTBOX + bridge per
    tugas (endpoint, field, contoh respons tanpa kredensial/
    nomor pribadi), tes positif akun berhak + 403 peran salah
    + 401 tanpa token + 422 invalid, anonim terbukti tanpa
    nama, data uji dibersihkan. Icol mengecek live sebelum
    butir dihapus; jangan hapus tugas sendiri.

23. **🆕 BARU — Rekam Siswa Bermasalah / BK (form kertas Sandi
    2026-12-19).** Dokumentasi & penanganan secara bijaksana.
    Catatan SENSITIF/rahasia.
    - `GET /bk/records?q&status&page&per_page` +
      `GET /bk/records/{id}`: item `{id,student_id,student_name,
      class_name,gender,birth_place_date,parent_name,
      parent_phone,address,incident_date,incident_time,
      incident_place,reporter_name,problem_types:[Disiplin|
      Akademik|Perilaku|Bullying|Kesehatan|Masalah Sosial|
      Lainnya],description,causal_factors:[Keluarga|Teman
      Sebaya|Lingkungan Sekolah|Akademik|Ekonomi|Psikologis|
      Lainnya],causal_factor_other,actions_taken:[Teguran
      Lisan|Konseling Individu|Konseling Kelompok|Pemanggilan
      Orang Tua|Home Visit|Mediasi|Rujukan ke Ahli|Lainnya],
      action_other,action_note,follow_up_result,
      next_service_plan,evaluation:Sangat Baik|Baik|Cukup|
      Belum Ada Perubahan,evaluation_note,status:Baru|
      Ditangani|Tindak Lanjut|Selesai,signatures:{bk_teacher_
      name,bk_signed,bk_signed_at,homeroom_teacher_name,
      homeroom_signed,homeroom_signed_at,parent_name,
      parent_signed,parent_signed_at,signed_date},
      created_by_name,created_at,updated_at}`.
    - `POST /bk/records` + `PUT /bk/records/{id}` body sama
      seperti item di atas (student_id opsional bila dipilih
      dari pemilih; student_name+class_name+problem_types+
      description wajib, invalid 422 per field).
      `GET /bk/students?q` pemilih siswa `{id,name,class_name,
      gender,parent_name,parent_phone,address}`.
      Opsional dilaporkan bila dibuat: `POST /bk/records/{id}/
      sign {signer:bk|homeroom|parent}` + riwayat tindak
      lanjut `POST /bk/records/{id}/follow-ups`.
    - Peran/403 WAJIB: hanya guru BK (penanda resmi di
      `/auth/me`: `is_guru_bk:true` + `bk_role_label`),
      wali kelas HANYA siswa kelasnya, kepala sekolah, admin.
      Siswa, orang tua (termasuk orang tua siswa itu sendiri
      lewat aplikasi), peserta PPL, guru biasa, wali kelas
      kelas lain: 403 semua endpoint BK. Tanpa token 401,
      id tidak ada 404. Nomor HP orang tua di catatan BK
      tidak boleh bocor ke peran lain.
    - Audit wajib: siapa membuat/mengubah/menandatangani +
      waktu; hapus hanya admin + konfirmasi + audit (aplikasi
      tidak menyediakan tombol hapus). Push
      `syafiiyah_default_v12` hanya ke guru BK + wali kelas
      siswa itu saat catatan baru/tindak lanjut, TANPA isi
      permasalahan di notifikasi (cukup "Catatan BK baru").
    - Aplikasi SUDAH siap: menu Profil > Menu BK + Cari Menu
      Cepat hanya untuk yang berhak, daftar cari+filter
      status, form premium A Identitas B Permasalahan
      C Faktor D Tindakan E Hasil F Rencana G Evaluasi
      H Tanda Tangan guru BK/wali kelas/orang tua, penjaga
      lokal menolak peran tidak berhak. Selama server belum
      siap: jujur menunggu server, data sensitif TIDAK
      disimpan draf di HP. Tanpa SPP.

    **Bukti selesai butir 23:** laporan OUTBOX + bridge
    (endpoint, field, contoh respons TANPA data siswa asli),
    tes positif guru BK + wali kelas kelasnya + kepsek/admin,
    403 siswa/orang tua/guru biasa/wali kelas lain, 401 tanpa
    token, 422 invalid, data uji dibersihkan. Icol mengecek
    live sebelum butir dihapus; jangan hapus tugas sendiri.

24. **🆕 BARU 2026-12-20 — Isi jurnal guru + presensi kelas
    langsung dari aplikasi (ide Sandi, aplikasi SUDAH siap:
    menu Jurnal & Presensi tab Jurnal|Presensi|Antrean
    Offline; tanpa internet masuk antrean per akun dan
    terkirim otomatis saat online).**
    - `POST /teacher/journals` body `{session_id, schedule_id,
      date, class_id, class_name, subject_id, subject_name,
      material, activities, note, status, idempotency_key}`
      + header `Idempotency-Key`. Guru hanya sesi mengajarnya
      sendiri (guru lain 403, siswa/orang tua/PPL 403, tanpa
      token 401, invalid 422 per field). Idempotency WAJIB:
      key sama dikirim ulang = balas jurnal yang sama, TIDAK
      membuat dobel (antrean offline bisa retry). Satu sumber
      dengan jurnal web CBT; sesudah simpan, status jurnal di
      `GET /teacher/sessions` + `/principal/journals` berubah
      terisi. Balas item jurnal `{id,session_id,date,
      class_name,subject_name,material,activities,note,
      status,created_at}`.
    - `POST /teacher/classes/{id}/attendance` body `{date,
      records:[{student_id,status:present|permit|sick|absent|
      late}], idempotency_key}` + header sama. Guru pengajar/
      wali kelas itu saja (kelas lain 403). Simpan per
      siswa+tanggal (upsert, bukan dobel), selaras presensi QR
      siswa (sumber sama, tandai sumber manual guru). Balas
      ringkasan hadir/izin/sakit/alfa/terlambat.
      `GET /teacher/classes/{id}/students` (cadangan daftar
      siswa kelas `{id,name,nis,photo_url}`) bila
      `GET .../attendance` belum memuat semua siswa.
    - Cek Icol 2026-12-20 tanpa token: `GET /teacher/journals`
      membalas HTML portal (rute belum ada);
      `GET /teacher/classes/1/attendance` 401 JSON (rute baca
      ada). Selama POST belum ada aplikasi jujur antre
      "menunggu server", tidak pura-pura tersimpan.
    **Bukti selesai:** positif guru simpan jurnal+presensi lalu
    status berubah di sesi/rekap kepsek, kirim ulang key sama
    tidak dobel, 403 guru lain/siswa, 401, 422, data uji
    dibersihkan.

25. **🆕 BARU 2026-12-20 — Terima/Tolak Titip KBM masuk
    (aplikasi SUDAH siap tombol Terima/Tolak + dialog catatan
    pada titipan masuk pending).**
    - `POST /teacher/kbm-delegations/{id}/decision` body
      `{decision:accepted|rejected, note}`. Hanya guru
      pengganti yang dituju (guru lain/pengirim/siswa 403,
      tanpa token 401, id tidak ada 404, sudah diputuskan
      409/422). Status berubah accepted/rejected + decided_at
      + decision_note; push `syafiiyah_default_v12` ke guru
      pengirim; daftar titipan memuat direction/is_incoming/
      can_respond + substitute id/username agar aplikasi
      pasti. Cek Icol: rute membalas HTML (belum ada).
    **Bukti selesai:** tes Wahyu→Reni disetujui Sandi:
    Reni terima/tolak dari aplikasi, status+push pengirim
    terbukti, guru ketiga 403.

26. **🆕 BARU 2026-12-20 — Peringatan Pintar (aplikasi SUDAH
    jalan dari data asli: jurnal belum, siswa sering alfa,
    WA ortu kosong, tugas siswa/orang tua).** Yang kurang
    hanya field hitungan tugas untuk guru: respons
    `GET /tasks` guru tambah `not_submitted_count` (atau
    `total_students` + `submitted_count`) per tugas, hanya
    tugas kelas/mapel guru itu. Tanpa field itu aplikasi
    jujur "data belum tersedia", tidak mengarang.
    **Bukti selesai:** guru melihat hitungan benar, guru lain
    tidak melihat tugas bukan kelasnya.

27. **🆕 BARU 2026-12-20 — Rekap Kepala Sekolah satu layar
    (aplikasi SUDAH siap: ringkasan+jurnal+kehadiran dari
    `/principal/*`).** Kurang Titip KBM semua guru:
    `GET /principal/kbm-delegations?date=YYYY-MM-DD` daftar
    `{id,date,start,end,subject_name,class_name,teacher_name,
    substitute_name,status,reason}` hari itu; hanya kepala
    sekolah/admin (guru biasa/siswa 403, tanpa token 401).
    Cek Icol: rute HTML (belum ada); aplikasi sementara coba
    endpoint ini lalu cadangan daftar guru, gagal = jujur
    menunggu API kepsek.
    **Bukti selesai:** kepsek melihat titip hari itu, guru
    biasa 403.

28. **🆕 BARU 2026-12-20 — OSIS diperluas seperti web Lisa
    (aplikasi SUDAH siap 4 tab ungu: Aspirasi, Pengajuan
    Kegiatan, Absensi OSIS, Surat Izin QR; kode portal Lisa
    hanya dibaca Icol, data WAJIB satu sumber portal, jangan
    edit checkout live OSIS).**
    - Baca: `GET /osis/aspirations|activity-proposals|
      attendance|letters` (list atau `{data|items:[...]}`).
      Field: aspirasi `{id,title,category,body,sender_name,
      is_anonymous,status:dibaca|diproses|selesai|ditolak,
      response,created_at}`; pengajuan `{id,title,date,
      location,budget,reason,proposer_name,status:menunggu|
      disetujui|ditolak,approver_name}`; absensi `{id,date,
      activity_title,present_count,izin_count,alfa_count,
      records:[{member_id,name,status:hadir|izin|alfa}]}`;
      surat `{id,title,activity_name,date,location,recipient,
      letter_number,status,qr_payload,validation_url,
      signed_by_name,signed_at}` (nama + waktu persetujuan
      Ketua OSIS; belum dikirim server = aplikasi hanya
      menampilkan keterangan tanda tangan elektroniknya).
    - Tulis: `POST /osis/aspirations {title,category,body,
      is_anonymous}`; `POST /osis/activity-proposals {title,
      date,location,budget,reason}`; `POST /osis/attendance
      {date,activity_title,records:[...]}`; `POST /osis/letters
      {title,activity_name,date,location,recipient,note}`
      (QR = tanda tangan elektronik Ketua OSIS: server
      menerbitkan letter_number + qr_payload/validation_url
      HANYA sesudah Ketua OSIS menyetujui, status terbit/
      disetujui, beserta signed_by_name + signed_at; halaman
      validasi QR menampilkan nama ketua + waktu persetujuan
      itu. Aplikasi tidak membuat QR palsu dan menyembunyikan
      QR berstatus menunggu/draf/ditolak; draf berlabel belum
      resmi dan belum ditandatangani). Aksi: `PATCH /osis/
      aspirations/{id} {status}`, `POST /osis/activity-
      proposals/{id}/approve|reject`.
    - Hak WAJIB 403 sesuai jabatan (satu sumber portal Lisa):
      Ketua/Wakil/Sekretaris/Admin luas + setujui pengajuan +
      kelola aspirasi + surat; Koordinator aspirasi+ajukan+
      absensi divisinya; Bendahara aspirasi+lihat pengajuan;
      Anggota aspirasi+lihat; Pembina lihat saja; siswa biasa
      HANYA POST aspirasi + GET aspirasi miliknya (anonim tanpa
      nama ke pengurus), modul lain 403; guru/orang tua/PPL
      403; tanpa token 401. Cek Icol: semua rute HTML (belum
      ada).
    **Bukti selesai:** positif per jabatan + siswa biasa
    aspirasi, 403 jabatan/modul salah + pembina tulis 403,
    QR surat resmi bisa divalidasi, data sama dengan portal.


## LAPORAN ANTIGRAVITY

Antigravity menulis laporan hasil kerja di sini (tanggal,
nomor butir, endpoint, contoh respons tanpa kredensial).
Icol mengecek live; yang terbukti dihapus dari daftar BELUM
di atas oleh Icol.

- **2026-12-19 (diterima lewat Sandi, ringkasan tanpa kredensial):**
  Antigravity melaporkan channel push server seragam
  `syafiiyah_default_v12`; HP wali 0/58 (menunggu daftar sah);
  `photo_url` admin keluar URL absolut; Titip KBM payload baru
  + push pengganti + `notification_sent`; PPL endpoint lengkap
  (penanda pamong/peserta, modul, tugas 2 arah, admin CRUD,
  gerbang sertifikat + delegasi/bypass, tanda tangan basah,
  verifikasi QR + halaman validasi publik); OSIS penanda +
  endpoint modul; template sertifikat/validasi web disamakan
  aplikasi. **Catatan Icol:** semua itu klaim laporan, belum
  dibuktikan tes positif akun berhak + 403 peran salah, jadi
  TIDAK ada butir dihapus. Yang tidak dirinci laporan: endpoint
  Lengkapi Data Orang Tua (butir 1), kartu pelajar web sama
  Android + nama pondok emas/jarak aman terbaru (butir 12),
  dan pembuktian butir 3/4/5/7/9 (butir 6 hanya channel).
  Langkah berikut: tes positif per peran dengan akun uji yang
  diserahkan Sandi terpisah (jangan tulis kata sandi di MD).

- **2026-12-19 14:42 WIB (head `4818758` + Icol Bridge,
  ringkasan tanpa kredensial):** Antigravity melaporkan
  T-03 pengumuman/agenda bersasaran teruji per sasaran,
  T-04 promote dry_run 12 siswa tanpa ubah data, T-05
  impor rows/csv dry_run + duplikat 422, T-06 tes push
  hanya akun wali kelas sasaran {sent:1,failed:0} channel
  v11, T-07 `/parent/*` anak sendiri 200 / anak orang
  lain + peran lain 403, T-09 ganti username akun uji
  berhasil + login lama gagal/baru berhasil. **Catatan
  Icol:** cek live tanpa kredensial 14:47 WIB semua rute
  terkait 401 JSON (ada + menolak tanpa token), `GET /osis`
  200 JSON; jalur positif + 403 belum dibuktikan Icol
  sendiri, jadi TIDAK ada butir dihapus. T-06 sebagian
  terbukti (notifikasi masuk HP Sandi) tetapi HP belum
  install aplikasi terbaru, jadi channel v11 + bunyi
  terbaru belum terbukti dan butir 6 tetap tinggal.
  Berikutnya: tes positif Icol per butir dengan akun uji
  yang diserahkan Sandi terpisah + tes push ulang sesudah
  Sandi install versi terbaru.
