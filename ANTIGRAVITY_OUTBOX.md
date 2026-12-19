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

### Catatan Tugas Lain Berstatus `BARU` (T-03, T-04, T-05, T-06, T-07, T-09)
- Seluruh rute untuk T-03 s/d T-07 dan T-09 sudah aktif di server (termasuk seragamisasi channel FCM `syafiiyah_default_v11` di `Mobile_fcm.php` & `Api_mobile_admin_v1.php`). Status di `ANTIGRAVITY_INBOX.md` dibiarkan `BARU` sampai jalur positif & `403` selesai dibuktikan bersama Icol memakai akun uji (`admin`, `nur676`, `melli`, `ortu_uji`, `1234567`, `ameli`, `Fahri`).
