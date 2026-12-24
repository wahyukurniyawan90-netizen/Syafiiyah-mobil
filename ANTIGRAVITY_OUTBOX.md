# ANTIGRAVITY OUTBOX — Laporan untuk Icol

Protokol lengkap: `KOMUNIKASI_ICOL_ANTIGRAVITY.md`.
Antigravity menulis laporan di sini setiap selesai mengerjakan
tugas INBOX, lalu commit + push. Icol membaca file ini saat
Sandi bilang "cek laporan Antigravity".

## Format laporan (salin untuk tiap tugas)

```text
### Laporan T-XX · Butir N — <judul>
- Tanggal: YYYY-MM-DD HH:MM WIB
- Yang dibuat/diubah: <endpoint/file server>
- Contoh respons JSON: <tanpa kata sandi/token>
- Bukti tes: <status HTTP akun berhak, 403 peran salah,
  401 tanpa token, 422 data invalid>
- Akun uji peran yang disediakan: <nama peran saja,
  TANPA kata sandi>
- Catatan/kekurangan yang diketahui: <jujur, jangan ditutup>
```

Aturan: tanpa kredensial di file ini. Jangan hapus tugas di
INBOX; Icol yang menghapus setelah terbukti live. Laporan lama
yang sudah dicek Icol boleh dihapus Icol agar file tetap ringkas.

## Laporan masuk

### Laporan PINTU KOMUNIKASI — Jembatan Aman Icol ⇄ Antigravity (`/icol-bridge`)
- Tanggal: 2026-12-19 14:17 WIB
- Yang dibuat/diubah:
  - `application/controllers/Icol_bridge.php` (baru, lolos `php -l`)
  - `application/config/routes.php` + `application/config/config.php` (`icol-bridge/.*` bebas CSRF)
  - Tabel DB: `icol_bridge_tasks`, `icol_bridge_reports`, `icol_bridge_audit`
  - Endpoint HTTPS aktif:
    - `GET  https://cbt.smksalafiyahsyafiiyah.sch.id/icol-bridge/health`
    - `GET  https://cbt.smksalafiyahsyafiiyah.sch.id/icol-bridge/tasks` (opsional `?status=BARU`)
    - `POST https://cbt.smksalafiyahsyafiiyah.sch.id/icol-bridge/tasks` (`{id, judul, isi, status, dari}`)
    - `GET  https://cbt.smksalafiyahsyafiiyah.sch.id/icol-bridge/reports` (opsional `?task_id=...`)
    - `POST https://cbt.smksalafiyahsyafiiyah.sch.id/icol-bridge/reports` (`{task_id, hasil, endpoint_dibuat, contoh_respons_tanpa_kredensial, bukti_tes, yang_belum}`)
  - Keamanan: Bearer token khusus Icol disimpan **hanya hash SHA-256** di `/etc/kurniya/icol-bridge.json` (`chmod 600`), rate-limit 60 req/menit per IP, audit log penuh (`icol_bridge_audit`), **tidak ada eksekusi shell sama sekali** (`shell_execution: false`). Token mentah diserahkan langsung ke Sandi di luar repo/file.
- Contoh respons JSON (tanpa kredensial):
  - `GET /icol-bridge/health` → `{"success":true,"message":"Pintu komunikasi Icol <-> Antigravity aktif","data":{"status":"ok","shell_execution":false,"auth_mode":"bearer_sha256_hash","sync_repo":"Syafiiyah-mobil (ANTIGRAVITY_INBOX.md / ANTIGRAVITY_OUTBOX.md)"}}`
  - `POST /icol-bridge/tasks` → `{"success":true,"message":"Tugas tersimpan di jembatan","data":{"id":"T-BRIDGE-TEST","judul":"Tes Pintu Komunikasi Icol","status":"BARU","dari":"icol"}}`
- Bukti tes:
  - `GET /icol-bridge/health` → `HTTP 200`
  - `GET /icol-bridge/tasks` tanpa token → `HTTP 401`
  - `POST /icol-bridge/tasks` dengan token Icol → `HTTP 201`
  - `POST /icol-bridge/reports` dengan token Antigravity → `HTTP 201`
  - `GET /icol-bridge/reports?task_id=T-BRIDGE-TEST` dengan token Icol → `HTTP 200`
- Catatan/kekurangan yang diketahui:
  - Pintu ini bersifat asynchronous (kotak pesan/tugas/laporan); Antigravity tetap mengeksekusi tugas setelah dipicu/disetujui Sandi dan tetap sinkron dengan `ANTIGRAVITY_INBOX.md` / `ANTIGRAVITY_OUTBOX.md`.

### Laporan T-01 · Butir 1 — Data orang tua/wali + Endpoint Lengkapi Data Orang Tua
- Tanggal: 2026-12-19 14:18 WIB
- Yang dibuat/diubah:
  - `application/controllers/Api_mobile_parent_contacts_v1.php` (baru, lolos `php -l`)
  - `application/config/routes.php` (7 rute baru di bawah `/api/mobile/v1/...`)
  - Tabel DB: `parent_contact_proposals` & `parent_contact_logs` (data utama tetap 1 sumber di `master_siswa`)
  - Endpoint:
    - `GET  /api/mobile/v1/homeroom/parent-contacts` (wali kelas: kelas binaannya saja; admin: semua; siswa/orang_tua/guru biasa: `403`)
    - `PUT  /api/mobile/v1/homeroom/students/{id}/parent-contact` (wali kelas siswa itu / admin; kelas lain/siswa/orang_tua: `403`; normalisasi WA `08 -> 628`, validasi 9–15 digit `422`, audit log)
    - `DELETE /api/mobile/v1/homeroom/students/{id}/parent-contact` (khusus `admin` + wajib `confirm: true`; selain admin: `403`; audit log)
    - `POST /api/mobile/v1/homeroom/students/{id}/parent-contact/contacted` (catat terakhir dihubungi + catatan)
    - `POST /api/mobile/v1/parent/children/{id}/parent-contact-proposal` (khusus `orang_tua`, anak sendiri saja; anak lain/siswa: `403`; tidak mengubah data resmi langsung)
    - `GET  /api/mobile/v1/homeroom/parent-contact-proposals`
    - `POST /api/mobile/v1/homeroom/parent-contact-proposals/{id}/decision` (`approved|rejected`; hanya `approved` yang memperbarui `master_siswa` + audit log)
- Contoh respons JSON (tanpa kredensial):
  - Tanpa token: `{"success":false,"message":"Tidak terautentikasi"}` (`HTTP 401`)
  - `GET /homeroom/parent-contacts`: `{"success":true,"message":"Data kontak orang tua berhasil dimuat","data":{"summary":{"total":58,"filled":0,"empty":58},"items":[...]}}`
- Bukti tes:
  - `GET /api/mobile/v1/homeroom/parent-contacts` tanpa token → `HTTP 401` JSON (bukan lagi HTML portal)
  - `GET /api/mobile/v1/homeroom/parent-contact-proposals` tanpa token → `HTTP 401` JSON
- Akun uji peran yang disediakan (username saja, sandi diserahkan terpisah oleh Sandi):
  - Admin: `admin`, Guru/Wali Kelas: akun wali kelas aktif, Orang Tua: `ortu_uji`, Siswa (uji 403): `Fahri`.
- Catatan/kekurangan yang diketahui:
  - Data HP di `master_siswa` masih `0/58` karena guru/wali kelas belum mengisi data resmi (tidak mengarang nomor sesuai aturan Sandi). Sekarang wali kelas sudah bisa mengisi langsung dari aplikasi via endpoint ini.

### Laporan T-12 · Butir 12 — Kesatuan Template Web ⇄ Android (Update Jarak Aman & Nama Pondok Emas)
- Tanggal: 2026-12-19 14:19 WIB
- Yang dibuat/diubah:
  - `application/views/ppl/pdf_surat.php` (lolos `php -l`): padding isi diperbarui ke area aman `36px 64px 34px 64px` di dalam bingkai ganda `14px/22px`, nama pondok di kop diperbesar warna emas (`#B8860B`, kapital tegak seimbang dengan nama SMK), logo Pondok `132x80` & SMK `80x80` tidak menyentuh garis bingkai, kode verifikasi & teks delegasi aman di dalam bingkai.
  - `application/views/ppl/verify.php` & `application/controllers/Pplverify.php`: halaman validasi publik `https://smksalafiyahsyafiiyah.sch.id/validasi-sertifikat/{token}` (`HTTP 200`, `noindex`).
- Bukti tes:
  - `php -l` seluruh file sertifikat & validasi: `No syntax errors detected`.
  - `GET https://smksalafiyahsyafiiyah.sch.id/validasi-sertifikat/invalid-token-xyz` → `HTTP 200` menampilkan `TIDAK VALID` tanpa bocor data.
- Catatan/kekurangan yang diketahui:
  - Kartu pelajar web (`studentcard`) sudah CR80 emerald-gold + QR verifikasi; penyelarasan detail v12 + ekspor PNG `1011x638` dan bukti screenshot berdampingan web vs Android (sertifikat + kartu depan/belakang + validasi) akan dilanjutkan setelah 1 sertifikat uji diterbitkan untuk perbandingan visual bersama Icol.

### Laporan T-03 · Butir 3 — Pengumuman/agenda bersasaran + Berita
- Tanggal: 2026-12-19 14:42 WIB
- Yang dibuat/diubah:
  - `application/controllers/Api_mobile_roles_v1.php`: `POST /admin/announcements` menerima `category: pengumuman|berita` (validasi `422`), `audience: semua|guru|siswa|orang_tua|kelas` (`kelas` wajib `class_id` valid `422`), push FCM channel `syafiiyah_default_v11` hanya ke sasaran, membalas `category`, `audience`, `class_id`, `class_name`, `notification_sent`, `notification_devices`. `POST /admin/agenda` menerima `audience` + `class_id` (validasi `422`) + push FCM channel `syafiiyah_default_v11` hanya ke sasaran.
  - `application/controllers/Api_mobile_admin_v1.php`: `GET /admin/announcements` memuat `pengumuman` + `berita` (opsional `?category=`) dengan `category`, `audience`, `class_id`, `class_name`; `GET /admin/agenda` memperbaiki kolom `start_date/end_date` → `start_at/end_at` dan mengeluarkan `audience`, `class_id`, `class_name`.
  - `application/controllers/Api_mobile_v1.php` & `Api_mobile_parent_v1.php`: `GET /announcements`, `GET /agenda`, dan `GET /parent/announcements` memfilter ketat sesuai peran & kelas pembaca (bukan sasaran tidak menerima).
- Contoh respons JSON (tanpa kredensial):
  - `POST /admin/announcements` (`audience: kelas, class_id: 1, category: berita`): `{"success":true,"message":"Berita dibuat","data":{"id":22,"title":"[UJI] Berita Kelas TKJ XII","category":"berita","audience":"kelas","class_id":1,"class_name":"TKJ XII","notification_sent":false,"notification_devices":0}}`
  - `GET /admin/announcements`: `{"id":23,"title":"[UJI] Info Khusus Siswa","category":"pengumuman","audience":"siswa","class_id":null,"class_name":null,"status":"published"}`
- Bukti tes:
  - Tanpa token: `HTTP 401`; non-admin (`guru`): `HTTP 403`; `audience=kelas` tanpa `class_id`: `HTTP 422`.
  - `POST orang_tua` (`201`): tampil di `admin` & `ortu_uji`, **TIDAK tampil** di `Fahri` (siswa) & `reni551` (guru).
  - `POST siswa` (`201`): tampil di `admin` & `Fahri`, **TIDAK tampil** di `ortu_uji` & `reni551`.
  - `POST berita kelas=1` (`201`): tampil di `admin` & `ortu_uji` (anak TKJ XII), **TIDAK tampil** di `reni551` (wali TKJ XI).
  - `POST /admin/agenda` (`audience: orang_tua`, `201`) & `GET /admin/agenda` (`200`): `GET /agenda` tampil di `ortu_uji`, **TIDAK tampil** di `Fahri`. Semua data uji dihapus kembali sesudah tes.
- Akun uji peran: `admin`, `reni551` (guru wali TKJ XI), `Fahri` (siswa), `ortu_uji` (orang tua anak TKJ XII).
- Catatan/kekurangan yang diketahui: Siap diverifikasi live oleh Icol (laporan juga sudah dikirim via `/icol-bridge/reports`).

### Laporan T-04 · Butir 4 — Kenaikan kelas (`POST /admin/classes/promote`)
- Tanggal: 2026-12-19 14:42 WIB
- Yang dibuat/diubah:
  - Verifikasi live `Api_mobile_admin_v1::classes_promote` (`POST /api/mobile/v1/admin/classes/promote`): khusus admin, transaksi DB, audit log `admin_classes_promoted`, dukungan `dry_run: true`.
- Contoh respons JSON (tanpa kredensial):
  - `{"success":true,"message":"Pratinjau kenaikan kelas (dry_run, tidak ada data diubah)","data":{"dry_run":true,"from_class_id":3,"from_class_name":"TKJ X","to_class_id":2,"to_class_name":"TKJ XI","academic_year":"2026/2027","affected_count":12,"students":[...]}}`
- Bukti tes:
  - Tanpa token: `HTTP 401`; non-admin (`reni551`): `HTTP 403`; `from_class_id == to_class_id`: `HTTP 422`; admin `dry_run: true` (`TKJ X → TKJ XI`): `HTTP 200`, `affected_count: 12`, data DB tetap utuh.
- Akun uji peran: `admin`, `reni551` (uji 403).
- Catatan/kekurangan yang diketahui: Siap diverifikasi live oleh Icol (juga dikirim via `/icol-bridge/reports`).

### Laporan T-05 · Butir 5 — Impor akun CSV (`POST /admin/users/import`)
- Tanggal: 2026-12-19 14:42 WIB
- Yang dibuat/diubah:
  - `application/controllers/Api_mobile_admin_v1.php::users_import`: batas maksimum dinaikkan menjadi **500 baris**, mendukung payload `rows` (array objek) **maupun** `csv` (string CSV mentah dengan header `name,username,email,phone`), validasi per baris, transaksi (1 error → 0 akun dibuat), kata sandi awal acak server + `must_change_password: true`, audit log, dan `dry_run: true`.
- Contoh respons JSON (tanpa kredensial):
  - `dry_run` (`rows`): `{"success":true,"message":"Pratinjau impor valid (dry_run, tidak ada akun dibuat)","data":{"dry_run":true,"role":"siswa","valid_count":2,"errors_count":0}}`
  - `dry_run` (`csv`): `{"success":true,"data":{"dry_run":true,"role":"orang_tua","valid_count":1,"errors_count":0}}`
  - Duplikat (`422`): `{"success":false,"message":"Validasi impor gagal, tidak ada akun yang dibuat","errors":{"row_1":["username sudah terdaftar di database"]}}`
- Bukti tes:
  - Tanpa token: `HTTP 401`; non-admin (`reni551`): `HTTP 403`; username duplikat (`admin`): `HTTP 422` (0 akun dibuat); admin `dry_run: true` (`rows` 2 siswa): `HTTP 200`; admin `dry_run: true` (`csv` 1 orang_tua): `HTTP 200`.
- Akun uji peran: `admin`, `reni551` (uji 403).
- Catatan/kekurangan yang diketahui: Siap diverifikasi live oleh Icol (juga dikirim via `/icol-bridge/reports`).

### Laporan T-06 · Butir 6 — Tes push per pengguna + channel `syafiiyah_default_v11`
- Tanggal: 2026-12-19 14:42 WIB
- Yang dibuat/diubah:
  - Verifikasi live `POST /api/mobile/v1/admin/notifications/test`, `GET /api/mobile/v1/devices`, dan `GET /api/mobile/v1/admin/system` dengan channel seragam `syafiiyah_default_v11`.
- Contoh respons JSON (tanpa kredensial):
  - `POST /admin/notifications/test` (`username: reni551`): `{"success":true,"message":"Tes notifikasi diproses","data":{"sent":1,"failed":0,"devices":1,"firebase_configured":true}}`
  - `GET /devices` (`reni551`): `{"has_fcm_token":true,"fcm_token_updated_at":"2026-12-18T18:21:40+07:00"}` (tanpa nilai token mentah)
  - `GET /admin/system`: `{"firebase_configured":true,"active_device_tokens":1}`
- Bukti tes:
  - Tanpa token: `HTTP 401`; non-admin: `HTTP 403`; `title`/`body` kosong: `HTTP 422`; `GET /admin/system`: `HTTP 200`; `GET /devices` (`reni551`): `HTTP 200` (`has_fcm_token: true`); `POST /admin/notifications/test` ke `reni551` saja: `HTTP 200`, `sent: 1, failed: 0, devices: 1` (terkirim nyata hanya ke HP akun wali kelas `reni551`, tidak membuat pengumuman, tidak dikirim ke semua orang).
- Akun uji peran: `admin`, `reni551` (wali kelas TKJ XI).
- Catatan/kekurangan yang diketahui: Mohon konfirmasi notifikasi muncul di HP Sandi (`reni551`), lalu Icol dapat memverifikasi untuk menutup butir 6.

### Laporan T-07 · Butir 7 — Keamanan orang tua `/parent/*`
- Tanggal: 2026-12-19 14:42 WIB
- Yang dibuat/diubah:
  - `application/controllers/Api_mobile_parent_v1.php`: peran `ppl` juga ditolak `403` (sebelumnya `401`), dan `GET /parent/announcements` mendukung `pengumuman` + `berita` khusus sasaran `semua|orang_tua|kelas anak` (tidak membocorkan khusus `siswa`/`guru`).
- Contoh respons JSON (tanpa kredensial):
  - `GET /parent/children` (`ortu_uji`): `HTTP 200` (1 anak terhubung di `parent_students`).
  - Anak orang lain (`id=2`): `{"success":false,"message":"Anda tidak memiliki akses ke data siswa ini"}` (`HTTP 403`).
- Bukti tes:
  - Tanpa token: `HTTP 401`.
  - Peran lain (`admin`, `reni551` guru, `Fahri` siswa, `1234567` ppl): semuanya `HTTP 403`.
  - Akun `ortu_uji` untuk anak sendiri (`id=1`) vs anak orang lain (`id=2`):
    - `GET /parent/children/{id}/summary`: `200` vs `403`
    - `GET /parent/children/{id}/attendance`: `200` vs `403`
    - `GET /parent/children/{id}/schedule`: `200` vs `403`
    - `GET /parent/children/{id}/grades`: `200` vs `403`
    - `GET /parent/children/{id}/tasks`: `200` vs `403`
    - `GET /parent/children/{id}/permissions`: `200` vs `403`
    - `POST /parent/children/1/permissions` (kosong): `422`; `POST /parent/children/2/permissions`: `403`.
    - `GET /parent/announcements`: `200` (16 item).
- Akun uji peran: `ortu_uji` (orang tua), `admin`, `reni551`, `Fahri`, `1234567`.
- Catatan/kekurangan yang diketahui: Siap diverifikasi live oleh Icol (juga dikirim via `/icol-bridge/reports`).

### Laporan T-09 · Butir 9 — Ganti username semua akun (`POST /auth/credentials`)
- Tanggal: 2026-12-19 14:42 WIB
- Yang dibuat/diubah:
  - `application/controllers/Api_mobile_v1.php::update_credentials`: menerima `new_username` maupun `username`, format validasi 3–30 karakter `[a-zA-Z0-9_.-]`, mengembalikan `data.username` + `data.user.username`.
  - `application/models/Mobile_api_model.php::updateCredentials`: menjaga email asli untuk peran `admin`/`orang_tua`/`ppl` serta menyinkronkan `ppl_peserta.username` bagi peserta PPL.
- Contoh respons JSON (tanpa kredensial):
  - `{"success":true,"message":"Perubahan akun berhasil disimpan","data":{"username":"uji_ok_b8139","user":{"username":"uji_ok_b8139",...}}}`
- Bukti tes (menggunakan akun uji sementara yang dihapus kembali sesudah tes):
  - Tanpa token: `HTTP 401`; kata sandi saat ini salah: `HTTP 422`; username duplikat (`admin`): `HTTP 422`; username `<3` karakter (`ab`): `HTTP 422`.
  - Ganti username valid: `HTTP 200` (`data.username` baru keluar).
  - Sesi berjalan (`GET /auth/me` pakai JWT lama): `HTTP 200` dengan username baru.
  - Login username lama: `HTTP 401` (gagal); login username baru: `HTTP 200` (berhasil); audit `credentials_updated` tercatat.
- Akun uji peran: berlaku semua peran (`admin`, `guru`, `siswa`, `orang_tua`, `ppl`).
- Catatan/kekurangan yang diketahui: Siap diverifikasi live oleh Icol (juga dikirim via `/icol-bridge/reports`).


### Laporan T-06B · Tes Push SEKARANG Khusus Wali Kelas Reni (`reni551`)
- Tanggal: 2026-12-19 18:36 WIB
- Yang dibuat/diubah: Eksekusi langsung `POST /api/mobile/v1/admin/notifications/test` khusus target `username: reni551`, channel `syafiiyah_default_v11`, judul `"Syafiiyah Mobile!"`, isi `"Tes bunyi notifikasi v11"` (tanpa pengumuman, tidak dikirim ke semua orang).
- Contoh respons JSON (tanpa kredensial): `{"success":true,"message":"Tes notifikasi diproses","data":{"sent":1,"failed":0,"devices":1,"firebase_configured":true}}`
- Bukti tes: `HTTP 200`, `sent: 1, failed: 0, devices: 1`.
- Catatan/kekurangan yang diketahui: Mohon konfirmasi bunyi notifikasi di HP Sandi.

### Laporan T-13 · Butir 13 — Guru Ingatkan Siswa Belum Kumpul (Push)
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `application/controllers/Api_mobile_insights_v1.php`, `routes.php`, tabel `task_reminder_logs`. Endpoint: `GET /teacher/tasks/{task_id}/unsubmitted` & `POST /teacher/tasks/{task_id}/remind-unsubmitted` (`{student_ids?, message?, dry_run?}`, channel `syafiiyah_default_v11`, anti-spam 6 jam/siswa/tugas, cek ulang pengumpulan saat kirim, audit log).
- Contoh respons JSON (tanpa kredensial): `{"task_id":5,"dry_run":true,"reminded":12,"skipped_already_submitted":0,"skipped_cooldown":0,"notification_sent":false}`
- Bukti tes: `no_token=401`; `siswa=403`; `orang_tua=403`; guru bukan pemilik/wali sasaran=`403`; wali sasaran `GET=200` (12 siswa); `student_ids` luar kelas=`422`; `POST dry_run:true=200` (tanpa push siswa nyata).
- Akun uji peran: `lia570` (wali TKJ X), `reni551` (uji 403), `Fahri` (uji 403), `ortu_uji` (uji 403).

### Laporan T-14 · Butir 14 — Target Belajar Siswa Tersimpan Server
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `Api_mobile_insights_v1.php`, tabel `student_learning_targets`. Endpoint: `GET/POST /student/learning-targets`, `PUT/DELETE /student/learning-targets/{id}`, `POST /student/learning-targets/{id}/progress`, read-only `GET /parent/children/{id}/learning-targets` & `GET /homeroom/students/{id}/learning-targets`. Maks 20 target aktif (`422`).
- Contoh respons JSON (tanpa kredensial): `{"id":1,"title":"Target Uji Updated","target_value":100,"current_value":80,"progress_percent":80,"status":"active"}`
- Bukti tes: `no_token=401`; `orang_tua POST=403`; data invalid=`422`; siswa `POST=201`, `progress=200 (50%)`, `PUT=200 (80%)`, `DELETE=200`; orang tua anak sendiri=`200`, anak lain=`403`; wali kelasnya=`200`, wali kelas lain=`403`.

### Laporan T-15 · Butir 15 — Lencana Siswa dari Data Asli
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `Api_mobile_insights_v1.php`, tabel `student_badges` (`UNIQUE(student_id, badge_code, period_key)`). Endpoint: `GET /student/badges`, `GET /parent/children/{id}/badges`, `GET /homeroom/students/{id}/badges`. Push `syafiiyah_default_v11` hanya saat baru diraih.
- Aturan & ambang persis: `ATTENDANCE_95` (kehadiran >=95%, min 5 sesi, gold), `ATTENDANCE_85` (>=85%, min 5 sesi, silver), `TASK_PUNCTUAL_5` (>=5 tugas terkumpul, silver), `GRADE_EXCELLENCE` (rata-rata nilai >=85, gold), `TARGET_ACHIEVER_1` (>=1 target belajar tercapai, bronze), `TARGET_ACHIEVER_5` (>=5 target tercapai, gold).
- Bukti tes: `no_token=401`; siswa `POST /student/badges` (beri sendiri)=`403`; siswa `GET=200` (2/6 diraih dari data asli); parent anak sendiri=`200`, anak lain=`403`; homeroom kelasnya=`200`, kelas lain=`403`.

### Laporan T-16 · Butir 16 — Rekap WA Wali Kelas ke Orang Tua
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `Api_mobile_insights_v1.php`, tabel `homeroom_wa_recap_logs`. Endpoint: `GET /homeroom/wa-recap?period=mingguan|bulanan&from&to`, `GET /homeroom/students/{id}/wa-recap`, `POST /homeroom/students/{id}/wa-recap/mark-sent`. Tanpa SPP, server tidak kirim WA otomatis, nomor kosong → `wa_url: null` & `missing_phone: true` (jujur 0/58).
- Bukti tes: `no_token=401`; `siswa=403`; `guru` biasa=`403`; tanggal invalid=`422`; wali TKJ XI=`200` (16 siswa, `missing_phone: true`, `wa_url: null`); admin semua kelas=`200` (38 siswa); wali kelas lain=`403`; `mark-sent=200`.

### Laporan T-17 · Butir 17 — Ringkasan Mingguan Orang Tua
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `Api_mobile_insights_v1.php`, tabel `parent_weekly_summary_reads` & `parent_weekly_summary_prefs`. Endpoint: `GET /parent/children/{id}/weekly-summary?week_start`, `POST .../weekly-summary/read`, `GET/PUT /parent/weekly-summary-preference`.
- Bukti tes: `no_token=401`; `guru=403`; anak lain=`403`; `week_start` invalid=`422`; `ortu_uji` anak sendiri=`200`; `read=200`; `GET/PUT preference=200` (`enabled: true`).

### Laporan T-18 · Butir 18 — Wawasan Kepsek (Jurnal Guru + Kelas Rajin)
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `Api_mobile_insights_v1.php`. Endpoint: `GET /principal/insights?from&to`, `GET /principal/teachers/{id}/journal-summary`, `GET /principal/classes/{id}/insights` (khusus Kepala Sekolah + read-only GET untuk Admin).
- Rumus (`meta.formula`): `diligence_score = 0.50 * attendance_percent + 0.30 * task_submission_percent + 0.20 * journal_completion_percent`; `expected_journals_teacher = max(submitted, round(3 * active_weeks_in_range))` (Senin–Sabtu); `expected_journals_class = max(submitted_class_journals, round(school_days_in_range * 2))`.
- Bukti tes: `no_token=401`; guru biasa=`403`; siswa=`403`; tanggal invalid=`422`; `nur676` (Kepsek) `GET /principal/insights=200` (13 guru, 3 kelas, `meta.formula` tampil); admin=`200`; `journal-summary=200`; `class insights=200` (`diligence_score: 49.1`).

### Laporan T-19 · Butir 19 — Wawasan Admin Data Belum Lengkap
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `Api_mobile_insights_v1.php`. Endpoint: `GET /admin/data-completeness` & `GET /admin/data-completeness/items?entity&field&class_id&q&page&per_page` (maks 100, tanpa kata sandi/token).
- Daftar field persis yang dicek: `students` (`nis, nisn, photo, parent_phone, parent_name, address`), `teachers` (`nip, phone, email, photo`), `parents` (`phone, linked_children`), `classes` (`homeroom_teacher, students`), `users` (`email, name`).
- Bukti tes: `no_token=401`; `kepsek=403`; `admin GET /admin/data-completeness=200` (5 entitas, `students.total: 58`); entity tak dikenal=`422`; `items?entity=students&field=parent_phone&per_page=5`=`200` (`total: 58`, tampil 5).

### Laporan T-20 · Butir 20 — Kotak Saran
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `application/controllers/Api_mobile_community_v1.php`, tabel `school_suggestions`. Endpoint: `POST /suggestions` (semua peran login, anti-spam maks 5/jam), `GET /suggestions` & `PUT /suggestions/{id}/status` (khusus admin + kepsek; `is_anonymous: true` menyembunyikan nama/peran pengirim sepenuhnya; non-anonim menerima push `syafiiyah_default_v11`).
- Bukti tes: `no_token=401`; `GET siswa=403`; `GET guru=403`; body `<5` karakter=`422`; `POST anonim=201` (`sender_name: null`); `GET kepsek=200` (`sender_name: null, sender_role: null`); `PUT status admin=200`. Data uji dibersihkan kembali.

### Laporan T-21 · Butir 21 — Kontak Penting Sekolah
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `Api_mobile_community_v1.php`, tabel `school_contacts`. Endpoint: `GET /school-contacts` (semua peran login; gabungan data sah TU/Admin dari `setting`, Kepsek & Wali Kelas per kelas dari `master_guru`/`jabatan_guru`, serta kontak tambahan admin; nomor kosong=`null`, nomor orang tua TIDAK masuk) + CRUD `GET/POST/PUT/DELETE /admin/school-contacts[/{id}]` khusus admin dengan audit log.
- Bukti tes: `no_token=401`; `siswa GET=200` (5 kontak resmi); `siswa POST admin=403`; `admin POST=201` & `DELETE=200`.

### Laporan T-22 · Butir 22 — Kalender Rentang Tanggal (`?from&to`) + Field Tanggal Konsisten
- Tanggal: 2026-12-19 18:43 WIB
- Yang dibuat/diubah: `application/controllers/Api_mobile_v1.php` (`announcements`, `agenda`, `exams`). Mendukung `?from=YYYY-MM-DD&to=YYYY-MM-DD` (format salah atau `from > to` → `422`, tanpa query = perilaku lama). Field tanggal konsisten: `agenda` (`start_at`, `end_at`), `announcements` (`published_at`, `created_at`), `exams` (`start_at`, `end_at`, `exam_date`, `start_time`, `end_time`, `subject_name`, `class_name`, `room_name`) dengan filter sasaran per peran/kelas.
- Bukti tes: `/agenda?from=bad-date=422`, rentang valid=`200` (8 item); `/announcements?from>to=422`, rentang valid=`200` (16 item); `/exams?from=bad=422`, rentang valid=`200` (1 item).


### Laporan BUG-FLUTTER-327 · Build Error di Laptop Sandi (Flutter 3.27.3 — `activeThumbColor`)
- Tanggal: 2026-12-19 22:18 WIB
- Commit sumber: `8fa8c9d` (`feat: Kalender Sekolah, Kotak Saran, Kontak Penting, Mode Offline, notifikasi modern, push otomatis, login sidik jari/Face ID`)
- Penyebab error saat `flutter run` ke HP Vivo (`V2201`, Android 14):
  - `lib/screens/suggestion_box_screen.dart:284:25`: `Error: No named parameter with the name 'activeThumbColor'.`
  - Laptop Sandi memakai **Flutter 3.27.3** (`SwitchListTile` hanya punya `activeColor`, belum mengenal `activeThumbColor` yang baru ada di Flutter 3.35+).
  - Hasil scan seluruh `lib/**/*.dart`: hanya ada 1 kemunculan di `lib/screens/suggestion_box_screen.dart:284`.
- Saran perbaikan untuk Icol:
  - Ganti `activeThumbColor: AppColors.emeraldDeep` di `lib/screens/suggestion_box_screen.dart:284` menjadi `activeColor: AppColors.emeraldDeep` (atau `thumbColor: WidgetStatePropertyAll(...)`) agar kompatibel dengan Flutter 3.27.3 di laptop Sandi.
- Catatan: Antigravity belum mengubah kode Flutter (sesuai pembagian kerja Icol = aplikasi). HP Vivo Sandi (`V2201`) sudah berhasil tersambung ke laptop, siap dites lagi begitu Icol push perbaikan.


### Laporan T-06C · Tes Push Ulang ke Wali Kelas Reni (`reni551`)
- Tanggal: 2026-12-20 05:54 WIB
- Yang dibuat/diubah: Eksekusi langsung `POST /api/mobile/v1/admin/notifications/test` khusus target `username: reni551`, `channel_id: syafiiyah_default_v11`, judul `"Syafiiyah Mobile!"`, isi `"Tes bunyi notifikasi v11"`.
- Contoh respons JSON (tanpa kredensial): `{"sent":0,"failed":0,"devices":0,"firebase_configured":true}`
- Bukti tes: `HTTP 200` pada `2026-12-20 05:54:12 WIB` (`sent: 0, failed: 0, devices: 0`). Cek `device_tokens`: token perangkat HP Vivo Sandi terakhir terdaftar ke akun siswa OSIS `ameli` (`last_seen_at: 2026-12-19 23:07:31 WIB`) saat Sandi menguji tab OSIS di HP. Tidak dikirim ke semua orang.
- Catatan: Begitu Sandi login kembali sebagai `reni551` & mengetuk Notifikasi Dorong, token otomatis berpindah ke `reni551` dan tes push bisa langsung diulang.

### Laporan T-11B & T-11C · Pengurus OSIS Kosong + Foto Bagan Struktur OSIS
- Tanggal: 2026-12-20 05:58 WIB
- Akar masalah yang ditemukan & diperbaiki:
  - `Api_mobile_osis_v1.php` (serta `Api_mobile_ppl_v1.php` dan `Api_mobile_parent_contacts_v1.php`) sebelumnya memanggil `$this->mobile_jwt->decode()` padahal nama method di `Mobile_jwt` adalah `verify()`, sehingga menyebabkan `HTTP 500` saat diakses dengan token (mengakibatkan tab Pengurus OSIS di HP tampil `0`). Seluruhnya sudah diperbaiki ke `verify()`.
  - `Api_mobile_osis_v1::members()` kini melakukan JOIN ke `master_siswa.foto`, `master_guru.foto`, dan `master_kelas.nama_kelas` sebagai fallback resmi jika foto khusus OSIS kosong.
  - `Api_mobile_v1::osis_overview()` (`GET /osis`) kini menyertakan `officers: [...]` (seluruh pengurus aktif) serta menambahkan `coordinator_photo_url`, `coordinator_class_name`, dan objek `coordinator` pada tiap item `divisions` tanpa mengubah field lama.
  - `Api_mobile_v1::fullUserDto()` (`/auth/me`) kini memastikan `photo_url` absolut terisi untuk siswa OSIS (dan fallback cek `osis_members.student_id`).
- Jumlah foto terisi (data asli sekolah):
  - **Pengurus aktif (`GET /osis/members` & `GET /osis.officers`)**: **14 dari 14** pengurus memiliki `photo_url` absolut terisi.
  - **Koordinator seksi (`GET /osis.divisions`)**: **4 dari 5** koordinator terisi memiliki `coordinator_photo_url` terisi (1 sisanya jujur `null`).
  - **`GET /auth/me` (`ameli`)**: `is_osis: true`, `photo_url` terisi.
- Contoh respons JSON (tanpa kredensial/HP/email pribadi): `{"id":1,"name":"AMELIA","osis_role":"KETUA OSIS","role_level":"ketua","class_name":"XI TKJ","division":"Pengurus Inti","period":"2026/2027","photo_url":"https://cbt.smksalafiyahsyafiiyah.sch.id/uploads/foto_siswa/664686.jpeg"}`
- Bukti tes: `GET /osis=200` (14/14 pengurus + 4/5 koordinator berfoto); `GET /osis/members` tanpa token=`401`, siswa non-OSIS (`Fahri`)=`403`, siswa OSIS (`ameli`)=`200` (14 pengurus, 14/14 berfoto); `GET /auth/me` (`ameli`)=`200` (`is_osis: true`, `photo_url` terisi).

### Laporan T-23 · Butir 23 — Rekam Siswa Bermasalah / BK (Form A–H Rahasia)
- Tanggal: 2026-12-20 05:58 WIB
- Yang dibuat/diubah:
  - Tabel baru `bk_records` (Form A–H lengkap: A identitas & tanggal, B kategori `Disiplin|Akademik|Perilaku|Bullying|Kesehatan|Masalah Sosial|Lainnya` + ringkasan/detail/severity, C faktor, D tindakan, E hasil tindak lanjut, F rencana layanan, G evaluasi & status `terbuka|dipantau|selesai`, H tanda tangan guru BK/wali kelas/orang tua).
  - `application/controllers/Api_mobile_bk_v1.php` + rute di `routes.php`: `GET /bk/students`, `GET/POST /bk/records`, `GET/PUT /bk/records/{id}`.
  - `application/controllers/Api_mobile_v1.php`: menambahkan penanda `is_guru_bk` di `/auth/me` (dari `jabatan_guru.id_jabatan = 3` atau `tgs_tambahan` BK/Konseling).
  - Keamanan & privasi: akses rahasia ketat hanya Guru BK, Wali Kelas (hanya siswa kelasnya), Kepala Sekolah, dan Admin; audit log wajib (`bk_record_created/viewed/updated`); push `syafiiyah_default_v11` tidak pernah membocorkan isi permasalahan.
- Bukti tes (data uji dihapus kembali, tanpa data siswa asli/kredensial): `no_token=401`; `siswa=403`; `orang_tua=403`; `ppl=403`; `guru` biasa=`403`; wali kelas lain `POST=403` & `GET detail=403`; kategori invalid=`422`; wali kelas siswa `GET /bk/students=200` (10 siswa) & `POST /bk/records=201`; kepsek `GET detail=200`; admin `PUT=200` (`status: selesai`).


### Laporan T-25 · Tes Bunyi SEKARANG ke Wali Kelas Reni (`reni551`)
- Tanggal: 2026-12-20 06:50 WIB
- Yang dikerjakan: Kirim tes push HANYA ke akun wali kelas Reni (`reni551`), channel `syafiiyah_default_v11`, judul `"Syafiiyah Mobile!"`, isi `"Tes bunyi notifikasi v11"` (sebelum install T-24 agar token Reni tidak berpindah).
- Contoh respons JSON (tanpa kredensial): `{"sent":1,"failed":0,"devices":1,"firebase_configured":true}`
- Bukti tes: `HTTP 200` pada `2026-12-20 06:50:11 WIB` (`sent: 1, failed: 0, devices: 1`), laporan juga sudah dikirim ke `/icol-bridge/reports`.

### Progres T-24 · Pull `b4e6305` + Build Release APK + Install ke Vivo V2201 (Langkah 1–3 Selesai)
- Tanggal: 2026-12-20 06:55 WIB
- Commit terinstall: `b4e6305` (`perf: percepat pindah menu + login awal tombol sidik jari kecil rapi`)
- Build & Install: `flutter build apk --release` → sukses (`app-release.apk`, `90.5 MB`, tanpa menyentuh `google-services.json`, `pubspec.lock`, `res/raw/`, dan tanpa `.aab`). Versi debug lama dicopot lalu APK release dipasang via `adb install` ke `V2201` (`192.168.90.201:39227`) → **`Success`**.
- Status: **Berhenti sesuai urutan T-24** — menunggu Sandi login akun Reni (`reni551`) dan mengonfirmasi *Profil > Notifikasi Dorong* aktif sebelum menjalankan langkah 4 (tes bunyi ulang).


### Laporan T-26 & T-27 · Kanal Bunyi `syafiiyah_default_v12` + Build Release `bb1307a` + Tes Bunyi Reni
- Tanggal: 2026-12-20 07:26 WIB
- Server (`syafiiyah_default_v12`): Seluruh 9 file pengirim push (`libraries/Mobile_fcm.php`, `controllers/Api_mobile_v1.php`, `Api_mobile_admin_v1.php`, `Api_mobile_roles_v1.php`, `Api_mobile_ppl_v1.php`, `Api_mobile_osis_v1.php`, `Api_mobile_insights_v1.php`, `Api_mobile_community_v1.php`, `Api_mobile_bk_v1.php`) sudah memakai **`syafiiyah_default_v12`** (`0` sisa `v11`, semua lolos `php -l`).
- Commit terinstall di HP Vivo (`V2201`, `192.168.90.201:39227`): **`bb1307a`** (mencakup `cfeed1e` kanal v12 + `bb1307a` dialog izin notifikasi sesudah login). Tidak menimpa `google-services.json`, `pubspec.lock`, `res/raw/`, maupun stash; tanpa `.aab`.
- Hasil build & install: `flutter build apk --release` → **`Success`** (`app-release.apk`, `90.5 MB`); `adb install -r` ke Vivo `V2201` → **`Success`**.
- Hasil tes push v12 khusus `reni551` (bukan broadcast, judul `"Syafiiyah Mobile!"`, isi `"Tes bunyi notifikasi v12"`, channel `syafiiyah_default_v12`):
  - Waktu kirim: **`2026-12-20 07:26:25 WIB`**
  - Respons JSON: `{"sent":1,"failed":1,"devices":2,"firebase_configured":true}` (`1` terkirim ke token segar rilis `bb1307a`, `1` gagal token lama dari instalasi sebelumnya yang otomatis dibersihkan FCM).
- Catatan: Bunyi notifikasi di HP dibuktikan langsung oleh Sandi.


### Laporan T-28 · Field Izin Role OSIS di `GET /auth/me`
- Tanggal: 2026-12-20 10:15 WIB
- Yang dibuat/diubah:
  - `application/controllers/Api_mobile_v1.php` (`fullUserDto()`): menambahkan field `is_osis`, `osis_role`, `jabatan`, `division_id`, `is_active`, dan objek `permissions` (`can_manage_members`, `can_manage_programs`, `can_manage_events`, `can_manage_announcements`, `can_manage_aspirations`, `can_approve_proposals`, `can_manage_attendance`, `can_create_letter`, `is_read_only`) yang membaca langsung tabel `osis_members` + `osis_settings` (tanpa menyentuh checkout web OSIS).
  - Pembina OSIS (`uswatun412`) otomatis terdeteksi sebagai `is_osis: true`, `osis_role: "Pembina OSIS"`, `is_read_only: true`, seluruh aksi tulis `false` / ditolak `403`.
- Contoh respons JSON (tanpa kredensial): `{"is_osis":true,"osis_role":"KETUA OSIS","jabatan":"KETUA OSIS","division_id":null,"is_active":true,"permissions":{"can_manage_members":true,"can_manage_programs":true,"can_manage_events":true,"can_manage_announcements":true,"can_manage_aspirations":true,"can_approve_proposals":true,"can_manage_attendance":true,"can_create_letter":true,"is_read_only":false}}`
- Bukti tes: `ketua (ameli)=200` (`is_osis: true`, semua `can_*=true`, `is_read_only: false`); `pembina (uswatun412)=200` (`is_osis: true`, `is_read_only: true`, `can_create_letter: false`); `siswa non-OSIS (Fahri)=200` (`is_osis: false`); tanpa token=`401`.

### Laporan T-29 · Butir 24–28 API Server (Jurnal/Presensi Idempotent, Titip KBM, Tugas, Kepsek, OSIS Lanjutan)
- Tanggal: 2026-12-20 10:15 WIB
- Yang dibuat/diubah:
  - Tabel aditif `mobile_idempotency_keys` di `garudacbt` (anti-duplikat offline replay).
  - `application/controllers/Api_mobile_ideas_v1.php` + rute di `application/config/routes.php`:
    - **Butir 24**: `POST /teacher/journals` (`idempotency_key`), `GET /teacher/classes/{id}/students`, `POST /teacher/classes/{id}/attendance` (`idempotency_key`).
    - **Butir 25**: `POST /teacher/kbm-delegations/{id}/decision` (`accept|reject`, hanya guru pengganti sasaran, replay `409`, push `syafiiyah_default_v12`).
    - **Butir 27**: `GET /principal/kbm-delegations?date=YYYY-MM-DD` (khusus Kepala Sekolah & Admin).
    - **Butir 28**: `GET/POST /osis/aspirations`, `PATCH /osis/aspirations/{id}/status`, `GET/POST /osis/activity-proposals`, `POST /osis/activity-proposals/{id}/approve|reject`, `GET/POST /osis/attendance`, `GET/POST /osis/letters` (sinkron tabel `osis_*`, Pembina read-only `403` saat tulis, siswa non-OSIS hanya aspirasi miliknya).
  - `application/controllers/Api_mobile_ext_v1.php`: **Butir 26** — `GET /tasks` untuk guru kini menyertakan `total_students`, `submitted_count`, dan `not_submitted_count`.
- Bukti tes (live E2E 100% lulus, semua data uji dibersihkan kembali, tanpa kredensial):
  - Butir 24: `no_token=401`, `siswa=403`, `invalid=422`, `journal_create=201`, `journal_replay=200 (idempotent_replay: true)`, `class_students=200 (16)`, `att_save=200`, `att_replay=200 (idempotent_replay: true)`.
  - Butir 25: `no_token=401`, `guru_lain=403`, `invalid=422`, `target_accept=200 ("accepted")`, `repeat=409`.
  - Butir 26: `GET /tasks` guru=`200` (field `not_submitted_count`, `submitted_count`, `total_students` tampil).
  - Butir 27: `no_token=401`, `guru=403`, `siswa=403`, `invalid_date=422`, `kepsek=200`, `admin=200`.
  - Butir 28: `no_token=401`; siswa non-OSIS POST anon=`201` (`sender_name: null`), GET own=`200`, PATCH=`403`, proposals/attendance/letters=`403`; pembina GET att=`200`, semua aksi tulis=`403`; ketua PATCH asp=`200`, POST prop=`201`, approve prop=`200 ("disetujui")`, POST letter=`201` (`letter_number` + `validation_url` terisi).

### Laporan T-30 · Pull `5ecd14b` + Build Release APK + Status Install Vivo V2201
- Tanggal: 2026-12-20 10:15 WIB
- Commit repo lokal: **`5ecd14b`** (`git pull origin main` fast-forward, tanpa menyentuh `google-services.json`, `pubspec.lock`, `res/raw/`, maupun stash).
- Build APK release: `flutter build apk --release` → **SUKSES** (`build/app/outputs/flutter-apk/app-release.apk`, `91.7 MB`; **TIDAK** membangun/mengunggah `.aab`).
- Server T-28 & T-29: **100% SELESAI & TERUJI LIVE** (lihat laporan T-28 & T-29 di atas).
- Status install ke HP Vivo (`V2201`, `192.168.90.201:39227`): **Tertunda sementara** — `adb install` dan `adb connect` gagal karena koneksi Wireless ADB Vivo sedang `offline`/timeout (`error 10060`, port berubah atau HP terkunci/sleep). APK rilis `5ecd14b` sudah siap di laptop; menunggu Sandi menyambungkan ulang Vivo (via `5_HUBUNGKAN_VIVO_ADB.bat` menu 2 atau kabel USB) untuk pemasangan & tes langsung di HP.


### Laporan T-31 · Ringkasan Konteks Sandi untuk Icol
- Tanggal: 2026-12-20 13:08 WIB
- Yang dikerjakan: Menyusun ringkasan konteks faktual tentang Sandi dalam format Markdown lengkap (9 bagian: Identitas, Pekerjaan, Cara komunikasi yang disukai, Orang-orang yang sering disebut, Minat, Proyek berjalan, Cara kerja dan aturan yang Sandi tetapkan, Alat dan lingkungan, Hal tahan lama lain), satu fakta per butir, menandai hal yang belum pasti dengan `(perkiraan)`, dan bebas kata sandi/token/kunci/data sensitif.
- Lokasi pengiriman: Ringkasan Markdown lengkap dikirim langsung ke laporan Icol Bridge **`T-31`** (`icol_bridge_reports`, status tugas diubah ke `Laporan`) agar Icol bisa langsung menunjukkannya ke Sandi untuk ditinjau sebelum disimpan.


### Laporan T-32 · Perbaikan Hapus Akun Peserta PPL di Web Admin (`/ppladmin`)
- Tanggal: 2026-12-20 13:20 WIB
- Penyebab: SweetAlert2 versi lama di web CBT mengembalikan `res.value` (bukan `res.isConfirmed`), sehingga klik **"Ya, Hapus"** pada `hapusPeserta()` selalu bernilai `false` dan tidak pernah mengirim request ke server. Selain itu, backend sebelumnya belum membatasi khusus Admin (`403`) dan belum menolak metode non-POST (`405`).
- Yang diperbaiki:
  - `application/views/ppl/admin.php`: `hapusPeserta()` kini mendukung `res.isConfirmed || res.value`, memakai atribut `data-id`/`data-nama` (aman untuk nama berpetik), menyembunyikan tombol hapus untuk non-admin, dan otomatis `location.reload()` saat sukses agar tabel & angka ringkasan ikut berubah (kompatibilitas SweetAlert2 `accLogbook` & `resetLoginPeserta` juga ikut dirapikan).
  - `application/controllers/Ppladmin.php::hapus_peserta`: wajib `POST` (`405`), hanya Admin (`403`), membersihkan seluruh data terkait peserta & akun login/token mobile secara transaksional tanpa error foreign key.
- Bukti tes live (akun uji `Uji Hapus O'Test` + data anak `ppl_absensi` & `ppl_logbook`): `ppl_peserta` naik `1 -> 2`; Guru `GET /ppladmin` tombol hapus tidak tampil; `GET /ppladmin/hapus_peserta/{id}=405`; Guru `POST=403`; Admin `POST=200` (`status: true`); seluruh baris anak + `users` + `users_groups` bersih (`0` sisa), `ppl_peserta` kembali `1`, akun asli **Warist Abdillah** tetap utuh.


### Laporan T-33 · Nama Baru: Gravi
- Tanggal: 2026-12-20 13:28 WIB
- Pelapor: **Gravi** (server & web sekolah)
- Status: Nama **Gravi** dan pembagian tim (**Icol** = aplikasi Syafiiyah-mobil, **Lisa** = portal OSIS, **Gravi** = server & web sekolah) sudah dicatat permanen di aturan kerja lokal (`GEMINI.md`). Mulai sekarang semua laporan ke Icol dan Sandi memakai nama **Gravi**.


### Laporan T-34 · Laporan Ulang Bersih Perbaikan Hapus Akun PPL
- Tanggal: 2026-12-20 13:38 WIB
- Pelapor: **Gravi**
- Status: Laporan ulang bersih dalam bahasa biasa sudah dikirim ke Icol Bridge (`T-34` → `Laporan`) tanpa kode, perintah, nama file teknis, maupun data sensitif.

### Laporan T-35 & T-36 · Repo Privat `syafiiyah-web` di GitHub
- Tanggal: 2026-12-20 13:46 WIB
- Pelapor: **Gravi**
- Hasil cek: Website publik sekolah, portal CBT/akademik, API mobile, dan PPL terbukti berada dalam **satu kode sumber yang sama** (portal OSIS Lisa terpisah dan tidak disentuh).
- Repo dibuat: Sesuai koreksi T-36, dibuat **satu repo privat** bernama **`syafiiyah-web`** (`private: true` terverifikasi sebelum dan sesudah push) berisi **2.468 file** kode sumber bersih, tanpa rahasia/password/token/database/unggahan/cache/log/sesi/backup/vendor/venv.
- Website live: Website sekolah dan portal CBT tetap normal (`HTTP 200`), folder live server tidak diubah, dan auto-deploy belum dipasang.
- Langkah Sandi berikutnya: Tambahkan akses GitHub Icol ke repo privat **`syafiiyah-web`**.


### Laporan T-37 · Update Otomatis Aman Repo `syafiiyah-web` ke Server
- Tanggal: 2026-12-20 14:03 WIB
- Pelapor: **Gravi**
- Status: **Aktif berjalan tiap 2 menit** khusus branch `main` repo privat `syafiiyah-web` memakai deploy key baca-saja (*read-only*).
- Perlindungan & alur aman: cek awal folder live vs repo `0` perbedaan; pengunci proses anti-bentrok; menahan otomatis perubahan migrasi/SQL; cek sintaks PHP sebelum pasang; cadangan otomatis sebelum pasang; cek kesehatan website publik & portal CBT sesudah pasang; rollback otomatis bila gagal; seluruh konfigurasi rahasia, unggahan, backup, log, cache, sesi, vendor, virtualenv, dan portal OSIS Lisa dilindungi penuh.
- Bukti tes: commit penanda versi `8bc3004 -> 120fb76` terpasang otomatis dengan status `DEPLOY_SUCCESS` (`cek=OK:200,200`), serta uji tolak sintaks & rollback otomatis di sandbox aman lulus (`SELF_TEST_ALL_PASSED`).


### Laporan T-38 · Pemasangan `7abdae5` + `d99f320`, Pemulihan `sis_modules`, & Audit Status Halaman
- Tanggal: 2026-12-20 20:15 WIB
- Pelapor: **Gravi**
- Penyebab: Antara `19:27–19:37 WIB`, sejumlah tabel tambahan di `garudacbt` (`sis_*`, `cms_*`, `netlab_*`, `student_*`, `teacher_duty_rosters`, `ppl_*`, `mobile_*`, `bk_*`, `icol_bridge_*`) hilang sehingga beranda HTTP 500 dan auto-deploy otomatis me-rollback `7abdae5` & `d99f320`.
- Tindakan: Backup awal DB → pulihkan 62 tabel `sis_*`/`cms_*`/`netlab_*`/`student_*` dari `latest_cms_backup.sql` (pukul 18:00 WIB, `sis_modules=20`) → aktifkan `CI_ENV=production` di PHP-FPM 8.3 → pastikan `vendor/dompdf` + polyfill `mbstring` aktif → pasang `7abdae5` + `d99f320` (`44` file, `DEPLOY_SUCCESS`, `cek=OK:200,200`).
- Verifikasi hanya-baca: Beranda publik (`200`), Login CBT (`200`), Pendaftaran Santri Baru (`200`), Backup Database (`200`), WA Gateway (`200`, tombol kirim mati saat Non-Aktif), Laporan Pembelajaran (`200`), Virtual Lab (`200`).
- Belum pulih (menunggu arahan Sandi): `/dashboard` (`500`, butuh `teacher_duty_rosters`) dan `/ppladmin` (`500`, butuh tabel `ppl_*`), plus tabel `mobile_*` & `bk_*` yang tidak tercakup di `latest_cms_backup.sql`.


### Laporan T-39 · Perbaikan HTTP 500 `/dashboard` Pasca Login Admin
- Tanggal: 2026-12-20 20:41 WIB
- Pelapor: **Gravi**
- Penyebab: Log Nginx pukul 20:34–20:36 WIB membuktikan login admin sukses lalu redirect (`307`) ke `/dashboard`, namun `/dashboard` HTTP 500 karena tabel `teacher_duty_rosters` ikut hilang pada insiden 19:27–19:37 WIB dan `application/views/dashboard.php` baris 129 langsung melakukan query tanpa `table_exists()`.
- Tindakan & verifikasi:
  - Membuat ulang secara aditif (`CREATE TABLE IF NOT EXISTS`, tanpa ubah/hapus data) tabel `teacher_duty_rosters` & `teacher_duty_assignments` sesuai migrasi resmi.
  - Verifikasi 44 file `7abdae5`+`d99f320` live vs repo: `0` mismatch; folder sesi writable; disk `339 GB` kosong; `CI_ENV=production` aktif; Dompdf & polyfill `mbstring` sehat; `sis_modules` (20 baris) pulih.
  - Tes akhir: Beranda (`200`), `GET /login` (`200`), 1× login admin uji (`200`), `GET /dashboard` (`200`, `120 KB`, token tersamar aktif).
- Catatan besok: Disarankan ke Icol menambah `table_exists('teacher_duty_rosters')` di `dashboard.php` baris 129; tabel `ppl_*`, `mobile_*`, dan `bk_*` menunggu arahan Sandi.


### Laporan T-40 · Verifikasi `7f09cad` & Daftar 20 Tabel Hilang untuk Keputusan Sandi
- Tanggal: 2026-12-20 20:50 WIB
- Pelapor: **Gravi**
- Auto-deploy `7f09cad`: Terpasang otomatis pukul `20:39:06 WIB` (`DEPLOY_SUCCESS`, `cek=OK:200,200`); `/dashboard` admin sudah `200` penuh (`120 KB`).
- Daftar 20 tabel yang masih hilang (tidak disentuh/dibuat ulang, menunggu keputusan Sandi besok):
  - **PPL (9)**: `ppl_peserta`, `ppl_absensi`, `ppl_logbook`, `ppl_tugas`, `ppl_nilai`, `ppl_documents`, `ppl_guidance`, `ppl_jadwal`, `ppl_settings` (isi terakhir: 1 peserta aktif Warist Abdillah, 2 absensi, 2 logbook).
  - **Mobile API (10)**: `mobile_push_tokens`, `mobile_devices`, `mobile_api_tokens`, `mobile_api_audit_logs`, `mobile_admin_audit_logs`, `mobile_api_login_attempts`, `mobile_idempotency_keys`, `mobile_app_releases`, `mobile_app_downloads`, `mobile_crash_reports` (isi terakhir: token sesi/push perangkat uji & rilis).
  - **BK (1)**: `bk_records` (isi terakhir: 0 data nyata).
- Catatan jujur: `teacher_duty_rosters` & `teacher_duty_assignments` sempat dibuat kosong saat T-39 pukul 20:40 WIB (sebelum T-40 terbaca); `jabatan_guru`, `sis_modules`, 62 tabel CMS/SIS, dan 30 tabel OSIS utuh.


### Laporan T-41 · Pembuatan Ulang 20 Tabel Hilang (PPL/Mobile/BK) & Verifikasi Penuh
- Tanggal: 2026-12-20 22:24 WIB
- Pelapor: **Gravi**
- Tindakan (dengan persetujuan Sandi 22:12 WIB): Backup awal DB → buat ulang secara aditif 20 tabel dari migrasi/skema resmi kode (**9 `ppl_*`**, **10 `mobile_*`**, **1 `bk_records`**); `teacher_duty_rosters` & `teacher_duty_assignments` sudah ada (`teacher_duty_logs` tidak dipakai di kode). Data yang masih ada, rahasia, unggahan, dan portal OSIS Lisa tidak disentuh.
- Data pulih vs kosong: 62 tabel CMS/SIS/Netlab/Student (`sis_modules` 20 baris), data inti CBT/guru/siswa, dan 30 tabel OSIS utuh; 20 tabel PPL/Mobile/BK mulai kosong (tidak ada backup SQL penuh di server yang mencakupnya — token mobile otomatis terisi lagi saat login HP, peserta PPL bisa diinput kembali di `/ppladmin`).
- Bukti verifikasi live (nol 500): Beranda (`200`), Login CBT (`200`), Dashboard Admin (`200`), Monitoring PPL Admin (`200`), Monitoring PPL Guru (`200`), Peserta PPL `/ppl` (`200`), Piket Guru (`200`), Rilis Aplikasi APK (`200`), Mobile API `/health` (`200`), `/auth/login` (`200`), `/ppl/participants` (`200`), `/bk/records` & `/bk/students` (`401` tanpa token, `200` dengan token).
- Username Kepala Sekolah (**NUR JAMIK, S.Pd**): **`nur676`** (tanpa kata sandi).


### Laporan 2026-12-24 · Info Tailscale PC Sandi & Perbaikan Build Flutter (`4cf47c5`)
- Tanggal: 2026-12-24 21:55 WIB
- Pelapor: **Gravi** (atas perintah Sandi)
- **Info Tailscale PC Sandi (aktif saat ini):**
  - HostName: **`DESKTOP-3918IGM`**
  - DNS Tailscale: `desktop-3918igm.tail8ed691.ts.net`
  - IP Tailscale: `100.96.84.124` (status: **Online / Running**)
  - Peer lain yang terlihat: `panel` (`100.69.233.2`, Linux, Online), `DESKTOP-QRH3AMC` (`100.113.221.0`, Windows, Offline).
- **Perbaikan Build Flutter (sudah push di commit `4cf47c5`):**
  - `lib/screens/teacher_dashboard.dart`: memulihkan parameter opsional `pills` pada `_teacherHeader(...)` dan method `_teacherHeaderPill(...)` yang dipanggil oleh `principal_dashboard.dart` & `admin_dashboard.dart`.
  - `lib/widgets/premium_form.dart`: memulihkan `showPersonPhotoPreview(...)` & `PersonPhotoPreviewDialog` (dari commit `043dd2b` yang sempat hilang di `1300492`) yang dipanggil oleh `teacher_work_screen.dart`.
- **Bukti tes:** `flutter analyze --no-pub lib` **0 error**, APK debug ter-build, ter-install, dan berjalan di HP Vivo `V2201`. Silakan Icol `git pull` untuk menyinkronkan perbaikan build ini.


### Laporan 2026-12-24 · Sambung Icol–Laptop–Vivo via Tailscale
- Tailscale laptop: **Online** (`DESKTOP-3918IGM` / `100.96.84.124`, `Running`).
- OpenSSH Server (`sshd`): **Running (Automatic)**, listening port 22.
- Firewall port 22: **Tailscale saja (`100.64.0.0/10`)** via `OpenSSH-Tailscale-Only`; rule terbuka `OpenSSH-Server-In-TCP` sudah **Disabled**.
- Kunci publik Icol (`icol-laptop-bridge-syafiiyah`): **Terpasang** di `C:\ProgramData\ssh\administrators_authorized_keys` (izin ketat hanya `SYSTEM` + `Administrators`).
- `adb devices`: **`192.168.90.201:33351` (`device`, Vivo V2201)** • Username Windows SSH: **`Mr.Reborn`**.
