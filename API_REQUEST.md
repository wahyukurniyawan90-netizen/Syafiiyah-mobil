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
teruji data asli 2026-12-18**: login admin berhasil,
`/admin/summary` 200 (57 pengguna, 58 siswa, 13 guru, 3 kelas,
pengumuman aktif 0, agenda depan 0, error hari ini 5; jumlah
dokumen + pengguna nonaktif tidak ada di summary, aplikasi
menghitung dari daftar aslinya), `/admin/users` 200 (per_page
didukung), `/admin/documents` 200 kosong, `/admin/system` 200
(`firebase_configured: false`).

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
di aplikasi atau dari portal sekolah.


---

## 3. API alat admin baru — belum ada (diminta 2026-12-18)

UI aplikasi sudah siap + validasi + konfirmasi; tombol kirim
menampilkan balasan server apa adanya sampai API ini dibuat.
Jangan ubah data nyata saat tes; POST kosong/invalid harus 422.

### 3.1 Pengumuman per kelas
`POST /admin/announcements` tambah sasaran kelas:
```json
{"title":"...","body":"...","audience":"kelas","class_id":3,"expires_at":null}
```
- audience lama tetap: `semua|guru|siswa`. Baru: `kelas` wajib
  `class_id` valid (422 bila kosong/tidak ada).
- Pengumuman hanya tampil untuk siswa kelas itu (+ wali kelasnya),
  push FCM hanya ke perangkat sasaran setelah kunci Firebase ada.
- Daftar pengumuman admin mengeluarkan `audience` + `class_id` +
  `class_name`.

### 3.2 Kenaikan kelas massal
`POST /admin/classes/promote`
```json
{"from_class_id":1,"to_class_id":2,"academic_year":"2027/2028"}
```
- Khusus admin; 401 tanpa token, 403 peran lain, 422 bila kelas
  sama/tidak ada/tahun ajaran salah format `YYYY/YYYY`.
- Pindahkan semua siswa aktif kelas asal ke kelas tujuan dalam
  satu transaksi (gagal = tidak ada yang berubah), catat audit log
  (admin, dari, ke, tahun ajaran, jumlah siswa), balas JSON
  `{"moved":16,"from_class_id":1,"to_class_id":2}`.
- Dukung `dry_run:true` membalas jumlah tanpa mengubah data,
  untuk pratinjau/tes aman.

### 3.3 Impor akun massal dari CSV
`POST /admin/users/import`
```json
{"role":"siswa","rows":[{"nama":"...","username":"...","nis":"1001","kelas":"TKJ X"}]}
{"role":"guru","rows":[{"nama":"...","username":"...","kode_guru":"G1","nuptk":"..."}]}
```
- Khusus admin; validasi per baris (nama, username unik min 3
  tanpa spasi, NIS unik siswa, kelas harus ada) — balas 422 dengan
  daftar error per baris, TIDAK ada akun dibuat bila ada error
  (transaksi), atau mode `dry_run:true` untuk cek saja.
- Kata sandi awal dibuat server (acak), pengguna wajib ganti saat
  pertama masuk; jangan balas kata sandi di respons/laporan.
- Balas JSON `{"created":20,"role":"siswa"}` + audit log.
- Batas wajar mis. maks 500 baris sekali impor.
