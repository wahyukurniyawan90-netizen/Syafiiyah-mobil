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
