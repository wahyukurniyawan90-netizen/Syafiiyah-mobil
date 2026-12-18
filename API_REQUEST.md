# API yang Masih Belum Ada — Syafiiyah-mobil

Dokumen ini hanya berisi yang **belum ada / belum aktif / belum
teruji** di server. Yang sudah jadi sudah dihapus dari daftar ini
supaya enak dibaca. Terakhir dicek nyata: **2026-12-18**
(API baru buatan Antigravity Sandi).

Sudah hidup dan tersambung ke aplikasi (tidak perlu dibuat lagi):
dokumen siswa, perizinan siswa + persetujuan guru, SPP siswa,
kelas/nilai/kehadiran guru, submit tugas + field `GET /tasks`,
daftar perangkat (`POST /devices`), penanda `is_homeroom` di
`/auth/me`, kepala sekolah `/principal/*`, edit data diri
`POST /profile`, dan helper push FCM HTTP v1 di server.

Wali kelas — API baru terverifikasi hidup 2026-12-18 dengan akun
wali kelas aktif (TKJ XI, 16 siswa), semua tersambung ke aplikasi:
- `GET /homeroom/students` kini mengeluarkan data orang tua/wali:
  `father_name`/`mother_name`/`father_job`/`mother_job` terisi
  14/16, `guardian_name` 2/16, `parent_address` 13/16,
  `average_final_grade` terisi 16/16.
- `attendance_today` di `GET /homeroom/class` sudah cocok:
  hadir 16, izin/sakit/alpa 0. Rata-rata nilai kelas 77,1.
- `GET /homeroom/grades` hidup: rata-rata kelas + per siswa per
  mata pelajaran (14 mapel; nilai yang belum diinput jujur kosong).
- `GET /homeroom/notes` hidup (masih kosong), `PUT/DELETE
  /homeroom/students/{id}/notes/{noteId}` ada (id tidak ada 404).
- `GET /homeroom/payments` hidup: status SPP per siswa kelas wali
  (saat ini belum ada tagihan: lunas/belum/terlambat 0).
- `POST /homeroom/announcements` ada (data kosong 422, judul+isi
  wajib); menu Info Kelas di aplikasi sudah tersambung.
- Keamanan: tanpa token 401 JSON, peran salah 403 JSON.

Admin — endpoint kontrol baru ADA 2026-12-18 (dicek: tanpa token
401, wali kelas 403 "Akses khusus Administrator", rute tidak
dikenal membalas HTML portal sehingga 401/403 di atas membuktikan
rutenya ada): `/admin/students`, `/admin/teachers`,
`/admin/classes`, `/admin/subjects`, `/admin/schedules`,
`/admin/announcements` (daftar), `/admin/agenda` (daftar),
`/admin/attendance`, `/admin/journals`, `/admin/audit-log`,
`/admin/system`, `POST/PUT /admin/users...` termasuk
reset-password/activate/deactivate, `POST/PUT /admin/payments`,
`PUT/DELETE` pengumuman/agenda/dokumen,
`POST /admin/crash-reports/{id}/resolve`. Menu kontrol admin di
aplikasi sudah tersambung ke endpoint itu. **Jalur positif admin
BELUM teruji** karena akun admin contoh belum diberikan ke Icol
(lihat bagian 3).

---

## 1. Kunci Firebase untuk notifikasi push (FCM) — belum dipasang

Helper server FCM HTTP v1 sudah terpasang (channel
`syafiiyah_default`, payload `data` serba string, token
`UNREGISTERED` otomatis dihapus). Agar notifikasi push
benar-benar terkirim ke HP, tinggal taruh file Firebase Service
Account JSON di server, di luar folder publik:

```text
/var/www/server-storage/firebase-service-account.json
```

- Permission `chmod 640`, owner `www:kurniyawan`.
- **Jangan** dimasukkan ke GitHub dan jangan kirim ke aplikasi/chat.
- Selama file ini belum ada, seluruh API tetap berjalan normal
  tanpa error; pengumuman tetap tampil di aplikasi, hanya
  notifikasi dorongnya yang belum terkirim.
- Isi notifikasi jangan memuat data sensitif (nilai, nominal SPP,
  alasan izin lengkap). Cukup pemberitahuan umum + `data`
  (`type`, `id`, `route`) untuk membuka halaman tepat saat diketuk.
- Push ke wali kelas (siswa mengajukan izin, ringkasan mingguan
  kehadiran <90%) juga menunggu kunci ini; belum bisa dites
  sebelum terpasang.

Sesudah kunci terpasang, kabari Icol: pengiriman push dites dari
pengumuman kepala sekolah/admin/wali kelas ke HP, lalu bagian ini
dihapus dari dokumen.

---

## 2. Data orang tua/wali yang masih kosong di database

Field API-nya sudah keluar (lihat di atas), tetapi datanya masih
kosong untuk TKJ XI:

- `parent_phone` (WhatsApp orang tua) kosong **16/16** dan
  `guardian_phone` kosong **16/16** — tombol WhatsApp/telepon +
  template pesan orang tua di aplikasi belum bisa aktif sampai
  nomor diisi admin (tombol aktif otomatis begitu terisi).
- `guardian_relation` (hubungan wali santri) kosong 16/16.
- Nama ayah/ibu + pekerjaan terisi 14/16, alamat 13/16 — sisanya
  tolong dilengkapi dari data sekolah bila ada (jangan dikarang).

Ini kekurangan data, bukan API. Mengisinya bisa lewat menu admin
di aplikasi setelah akun admin contoh ada (bagian 3), atau dari
portal sekolah.

---

## 3. Akun admin contoh — belum diberikan ke Icol

Endpoint kontrol admin sudah ada dan menu admin aplikasi sudah
tersambung, tetapi jalur positifnya belum pernah teruji karena
**akun admin contoh belum ada di tangan Icol**. Sandi perlu
menyampaikan username + kata sandi akun admin contoh langsung ke
Icol (kata sandi jangan ditulis di file/GitHub). Setelah itu
Icol mengecek nyata: login admin, `/admin/summary`, data induk,
kehadiran/jurnal, audit log, status sistem, dan bentuk respons
tiap endpoint disesuaikan di aplikasi bila perlu.
