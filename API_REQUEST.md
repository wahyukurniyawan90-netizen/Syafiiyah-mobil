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
`POST /profile`, dan helper push FCM HTTP v1 di server (kunci Firebase SUDAH terpasang, `firebase_configured: true`, dicek live 2026-12-18; aplikasi sudah menyambungkan FCM + daftar token ke `POST /devices`).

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
(`firebase_configured: true` sesudah kunci Firebase terpasang 2026-12-18).

---

## 1. Data orang tua/wali yang masih kosong di database

Field API-nya sudah keluar dan validasi nomor HP Indonesia
(08xx/+62, 9-15 digit, 422 invalid) sudah ada di
`POST/PUT /admin/students` (dicek live 2026-12-18), tetapi datanya
masih kosong semua: TKJ X 0/12, TKJ XI 0/16, TKJ XII 0/10.

- `parent_phone` + `guardian_phone` kosong semua — tombol
  WhatsApp/telepon + template pesan orang tua belum bisa aktif
  sampai nomor diisi operator/admin (aktif otomatis begitu terisi).
- `guardian_relation` juga masih kosong.
- Nama ayah/ibu + pekerjaan terisi 14/16, alamat 13/16 (TKJ XI) —
  sisanya tolong dilengkapi dari data sekolah bila ada.

Ini kekurangan data, bukan API. Mengisinya lewat web/aplikasi admin.

Foto siswa juga belum keluar di API admin (`/admin/students`
tanpa `photo_url`), sehingga kartu pelajar cetak massal masih
ikon orang. Tolong keluarkan `photo_url` absolut di
`/admin/students` (+ detail siswa admin) seperti di
`/homeroom/students`; begitu keluar, foto asli otomatis ikut
tercetak di PDF/PNG kartu.


---

## 2. API alat admin baru — belum ada (diminta 2026-12-18)

UI aplikasi sudah siap + validasi + konfirmasi; tombol kirim
menampilkan balasan server apa adanya sampai API ini dibuat.
Jangan ubah data nyata saat tes; POST kosong/invalid harus 422.

### 2.1 Pengumuman per kelas
`POST /admin/announcements` tambah sasaran kelas:
```json
{"title":"...","body":"...","audience":"kelas","class_id":3,"expires_at":null}
```
- audience lama tetap: `semua|guru|siswa`. Baru: `kelas` wajib
  `class_id` valid (422 bila kosong/tidak ada).
- Pengumuman hanya tampil untuk siswa kelas itu (+ wali kelasnya),
  push FCM hanya ke perangkat sasaran.
- Daftar pengumuman admin mengeluarkan `audience` + `class_id` +
  `class_name`.

### 2.2 Kenaikan kelas massal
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

### 2.3 Impor akun massal dari CSV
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

### 2.4 Berita, sasaran orang tua, agenda bersasaran, push saat terbit
Admin sekarang bisa buat **Berita** dari aplikasi (menu Buat Berita);
berita adalah kategori pengumuman, bukan endpoint terpisah:
```json
{"title":"...","body":"...","audience":"semua","category":"berita","expires_at":null}
```
- `POST /admin/announcements` terima `category: pengumuman|berita`
  (default pengumuman, 422 bila lain) dan simpan; `GET /announcements`,
  daftar admin, dan `GET /parent/announcements` mengeluarkan `category`
  agar aplikasi memberi label Berita/Pengumuman.
- Audience baru `orang_tua` (selain semua|guru|siswa|kelas):
  hanya tampil untuk akun orang tua/wali murid.
- Penyaringan sasaran di server untuk semua pembaca: siswa, guru,
  wali kelas, kepala sekolah membaca `GET /announcements` +
  `GET /agenda`; orang tua membaca `GET /parent/announcements`
  (termasuk berita + agenda sekolah yang sasarannya semua/orang_tua).
- `POST /admin/agenda` terima `audience: semua|guru|siswa|orang_tua`
  (default semua); `GET /agenda` hanya mengembalikan agenda sesuai
  peran pembaca. Agenda tampil di dashboard, kalender, notifikasi.
- Saat pengumuman/berita/agenda diterbitkan, server kirim push FCM
  (channel `syafiiyah_default_v10`) hanya ke perangkat sasaran yang
  tokennya terdaftar di `POST /devices`; judul push = judul isi,
  data berisi jenis + id agar aplikasi bisa membuka notifikasi.
- Tes aman: POST kosong/invalid 422, peran bukan admin 403,
  tanpa token 401. Jangan terbitkan data tes ke pengguna nyata.


> **Channel push berubah ke `syafiiyah_default_v10`** (jingle vokal orisinal 'Syafiiyah Mobile' gaya aplikasi bank,
> karakter/energi ceria seperti versi vokal paling awal yang dipilih Sandi, diperlambat sedikit ±8% dari versi awal (2,60→2,83 dtk)
> dan vokal sinkron tepat ketukan (±0,49 dtk, grid ±0,24 dtk), baru di aplikasi; Android mengunci bunyi channel lama di HP yang
> sudah terpasang). Server WAJIB mengirim `channel_id:
> syafiiyah_default_v10` pada semua push FCM (pengumuman/berita/
> agenda/tes per pengguna), menggantikan `syafiiyah_default_v9`.

### 2.5 Endpoint tes push per pengguna + status token perangkat
Diminta 2026-12-18 setelah HP Sandi login build FCM: belum ada
jalur aman mengirim SATU notifikasi tes hanya ke satu akun
(tanpa menerbitkan pengumuman ke semua/guru/siswa/kelas).
Dicek nyata 2026-12-18: kandidat rute tes
(`/admin/notifications/test`, `/admin/push/test`,
`/admin/test-notification`, `/devices/test`, `/notifications/test`,
`/admin/users/{id}/test-notification`, dsb.) semuanya membalas
HTML portal (rute tidak ada), sedangkan rute asli
`GET /devices` + `GET /admin/system` membalas 401 JSON tanpa
token. `GET /devices` akun wali kelas juga TIDAK mengeluarkan
status token FCM (tidak ada field token/`has_fcm_token`), jadi
dari API belum bisa dipastikan token HP-nya sudah tersimpan,
walaupun perangkat Android-nya tercatat aktif hari itu.

Yang diminta:
- `POST /admin/notifications/test` khusus admin:
  ```json
  {"user_id":123,"title":"Tes Notifikasi","body":"Notifikasi tes Syafiiyah Mobile berhasil masuk."}
  ```
  Boleh juga menerima `username` sebagai pengganti `user_id`
  (salah satu wajib, 422 bila kosong/tidak ditemukan).
  Server kirim push FCM (channel `syafiiyah_default_v10`) HANYA ke
  perangkat aktif milik pengguna itu yang `fcm_token`-nya
  terdaftar; TIDAK membuat pengumuman/agenda, TIDAK tampil ke
  pengguna lain. Balas JSON ringkas tanpa token, mis.
  `{"sent":1,"failed":0,"devices":1,"username":"..."}`.
  Bila pengguna belum punya token, balas jujur
  `{"sent":0,"devices":0,...}` (bukan pura-pura berhasil).
  Catat audit log (admin pengirim, pengguna sasaran, waktu,
  jumlah terkirim/gagal). Tanpa token 401, bukan admin 403,
  isi kosong 422. Token UNREGISTERED dari FCM dihapus/dinonaktifkan.
- `GET /devices` (milik sendiri) dan daftar perangkat admin bila
  ada: tambah `has_fcm_token` (boolean) + `fcm_token_updated_at`
  per perangkat, TANPA mengeluarkan nilai tokennya, agar status
  push HP bisa dicek dari aplikasi/API dengan aman.
- `GET /admin/system`: pastikan mengeluarkan
  `firebase_configured` + jumlah `device_tokens` aktif (angka
  saja, tanpa nilai token), agar tes push bisa diverifikasi.

---

## 3. Peran Orang Tua / Wali Murid — API /parent/* belum ada (diminta 2026-12-18)

Dashboard Orang Tua di aplikasi SUDAH jadi dan tersambung ke
endpoint di bawah. Selama API ini belum dibuat, aplikasi
menampilkan jujur "menunggu server" + pratinjau contoh berlabel.
Admin sudah bisa membuat akun peran Orang Tua + memilih anak
terhubung dari form Tambah Akun (mengirim `role:"orang_tua"` +
`child_ids:[...]` ke `POST/PUT /admin/users`).

### 3.1 Akun & hubungan anak
- Peran baru `orang_tua` (alias `wali_murid`/`parent` diterima
  aplikasi, tapi pakai `orang_tua` sebagai nama resmi).
- Satu akun orang tua terhubung ke **1+ siswa** (kakak-adik satu
  akun). Tabel penghubung mis. `parent_students(parent_user_id,
  student_id, relation)`; `relation` ayah/ibu/wali.
- `POST/PUT /admin/users` menerima `role:"orang_tua"` +
  `child_ids` (array id siswa valid, 422 bila ada id tidak ada);
  daftar/detail pengguna admin mengeluarkan `children`/`child_ids`
  untuk akun orang tua. No. HP orang tua wajib (validasi 9–15
  digit, format 08xx/+62) — dipakai wali kelas menghubungi.
- Login orang tua sama seperti peran lain; `GET /auth/me`
  membalas `role:"orang_tua"` + nama + no. HP (+ `children`
  ringkas bila mudah).
- Kata sandi awal dari admin, orang tua wajib ganti saat pertama
  masuk (bila mekanisme itu ada); reset lewat admin seperti biasa.

### 3.2 Endpoint orang tua (khusus peran orang_tua)
Semua endpoint anak WAJIB memeriksa anak itu terhubung ke akun
login: bukan anaknya = **403**, anak tidak ada = 404, tanpa
token = 401, peran lain = 403. Orang tua hanya membaca data
anaknya + mengajukan izin; tidak bisa mengubah nilai/kehadiran/
data resmi apa pun.

- `GET /parent/children` — daftar anak terhubung:
  `[{id,name,nis,class_id,class_name,photo_url,relation,
  homeroom_teacher_name,homeroom_teacher_phone}]`
- `GET /parent/children/{id}/summary` —
  `{attendance_today:"hadir|izin|sakit|alpa|belum",
  attendance_percent, average_grade, pending_tasks,
  pending_permissions, homeroom_teacher_name,
  homeroom_teacher_phone}`
- `GET /parent/children/{id}/attendance?start_date&end_date` —
  riwayat kehadiran anak (tanggal, status, jam masuk).
- `GET /parent/children/{id}/schedule?date=YYYY-MM-DD` — jadwal
  kelas anak hari itu (mapel, jam, guru), bawaan hari ini.
- `GET /parent/children/{id}/grades` — nilai per mata pelajaran
  anak (final_grade + komponen bila ada).
- `GET /parent/children/{id}/tasks` — tugas anak (judul, mapel,
  deadline, status kumpul, nilai/catatan guru bila sudah dinilai).
- `GET /parent/children/{id}/permissions` — riwayat izin anak.
- `POST /parent/children/{id}/permissions`
  `{"type":"izin|sakit","date":"YYYY-MM-DD","reason":"..."}`
  (boleh tambah `end_date` + foto surat keterangan opsional).
  Validasi 422 type/date/reason; status awal `menunggu`; masuk
  antrean persetujuan wali kelas/guru yang sama dengan izin siswa
  (`/teacher/permissions`); catat audit log (orang tua, anak,
  tanggal). Push FCM ke wali kelas.
- `GET /parent/announcements` — pengumuman untuk orang tua
  (audience semua/orang_tua/kelas anaknya) + agenda sekolah.

### 3.3 Push FCM ke orang tua
- Anak tidak hadir/alpa hari ini → push ke orang tua anak itu.
- Izin disetujui/ditolak wali kelas → push ke orang tua pengaju.
- Pengumuman audience orang_tua/kelas → push ke orang tua sasaran.
- Ringkasan mingguan (kehadiran + tugas belum) opsional.
- Isi push jangan memuat nilai rinci/alasan izin lengkap; cukup
  pemberitahuan umum + `data` (`type`,`child_id`,`route`).

### 3.4 Tes yang diminta
- Buat 1 akun orang tua contoh terhubung 1 anak (data uji, bukan
  data nyata diubah-ubah), kabari Icol username-nya saja lewat
  Sandi (kata sandi jangan ditulis di laporan/file).
- Tes: orang tua membuka anaknya 200; membuka anak orang lain
  403; siswa/guru/admin membuka /parent/* 403; tanpa token 401;
  POST izin kosong 422. Jangan ubah data nyata untuk tes selain
  akun contoh + izin contoh yang bisa dihapus.
