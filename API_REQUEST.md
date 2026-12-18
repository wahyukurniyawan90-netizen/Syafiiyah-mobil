# API yang Masih Belum Ada — Syafiiyah-mobil

Dokumen ini hanya berisi yang **belum ada / belum aktif** di server.
Yang sudah jadi sudah dihapus dari daftar ini supaya enak dibaca.
Terakhir dicek: **2026-12-18**.

Sudah hidup dan tersambung ke aplikasi (tidak perlu dibuat lagi):
dokumen siswa, perizinan siswa + persetujuan guru, SPP siswa,
kelas/nilai/kehadiran guru, submit tugas + field `GET /tasks`,
daftar perangkat (`POST /devices`), penanda `is_homeroom` +
`homeroom_class_id`/`homeroom_class_name` di `/auth/me`,
kepala sekolah `/principal/*` (summary, journals, attendance,
buat pengumuman), wali kelas `/homeroom/*` (kelas, siswa + kontak
orang tua, catatan siswa, kehadiran), admin `/admin/*` (summary,
users, pengumuman, agenda, dokumen, payments, app-version,
crash-reports), edit data diri `POST /profile` (email + no. HP),
dan helper push FCM HTTP v1 di server. Keamanan terverifikasi:
tanpa token 401, peran salah 403, data tidak valid 422 — semua JSON,
tidak ada lagi peringatan PHP di depan JSON.

Catatan tes: jalur positif wali kelas SUDAH terverifikasi nyata
2026-12-18 dengan akun wali kelas aktif (TKJ XI, 16 siswa).
Jalur positif admin belum bisa dites karena akun contoh admin
belum diberikan ke Icol.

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

Sesudah kunci terpasang, kabari Icol: pengiriman push dites dari
pengumuman kepala sekolah/admin ke HP, lalu bagian ini dihapus
dari dokumen.

---

## 2. Wali kelas — yang masih kurang (dicek nyata 2026-12-18)

Sudah hidup dan tersambung (tidak perlu dibuat lagi):
`GET /homeroom/class`, `GET /homeroom/students` (nama, NIS, foto,
nama orang tua, persen kehadiran), `GET /homeroom/attendance`
(rentang tanggal), `GET/POST /homeroom/students/{id}/notes`
(jenis prestasi/pelanggaran/bimbingan/lainnya, POST kosong 422).
Dashboard wali kelas + halaman Kelas Saya sudah memakai data itu.

Yang masih belum ada / belum benar, tolong dibuatkan di Antigravity:

1. **Data orang tua/wali santri belum lengkap** di
   `GET /homeroom/students`: `parent_phone` null untuk 16/16 siswa
   TKJ XI, nama orang tua terisi 14/16. Tolong lengkapi datanya
   dari database dan keluarkan field berikut (null bila memang
   belum ada, jangan dikarang): `father_name`, `mother_name`,
   `guardian_name` (wali santri bila bukan orang tua kandung),
   `guardian_relation` (hubungan wali), `parent_phone` (nomor
   WhatsApp aktif orang tua), `guardian_phone`, `parent_address`,
   `father_job`, `mother_job`. Keamanan: field ini HANYA untuk
   wali kelas terkait + admin (selain itu 403), jangan pernah
   dikeluarkan ke siswa/guru biasa, dan aksesnya dicatat audit
   log. Setelah nomor terisi, tombol WhatsApp/telepon + template
   pesan orang tua di aplikasi langsung aktif (sekarang template
   hanya bisa disalin karena nomor kosong).
2. **`attendance_today` di `GET /homeroom/class` tidak cocok**:
   membalas hadir/izin/sakit/alpa = 0 semua, padahal
   `GET /teacher/classes/{id}/attendance` hari yang sama
   menunjukkan 16 hadir. Tolong samakan sumber datanya.
3. **Rata-rata nilai kelas masih null**:
   `average_final_grade` di `/homeroom/class` dan per siswa di
   `/homeroom/students` masih null, dan nilai di
   `/teacher/classes/{id}/grades` (assignment_avg/midterm/final/
   final_grade) juga null semua. Bila nilai memang belum diinput
   guru, aplikasi menampilkannya jujur kosong; bila sudah ada di
   database, tolong dikeluarkan. Idealnya tambah
   `GET /homeroom/grades` = nilai semua mata pelajaran siswa
   kelas wali (per siswa per mapel + rata-rata), khusus wali
   kelas terkait/admin, selain itu 403.
4. **Pengumuman khusus kelas wali belum ada**:
   `POST /homeroom/announcements` (judul, isi, kadaluarsa) agar
   wali kelas bisa mengumumkan ke siswa kelasnya saja + push FCM
   bila kunci Firebase sudah terpasang. Khusus wali kelas/admin,
   selain itu 403, audit log dicatat.
5. **Catatan siswa belum bisa diubah/dihapus dan belum ada daftar
   semua catatan kelas**: tambah
   `PUT/DELETE /homeroom/students/{id}/notes/{noteId}` dan
   `GET /homeroom/notes` (semua catatan kelas wali, terbaru dulu,
   filter jenis/tanggal). Khusus wali kelas terkait/admin.
6. **Rekap SPP kelas wali belum ada** (opsional, berguna):
   `GET /homeroom/payments` = status SPP siswa kelas wali
   (lunas/belum per bulan, tanpa nominal sensitif bila perlu),
   khusus wali kelas terkait/admin, selain itu 403.
7. **Push ke wali kelas belum ada** (setelah kunci Firebase
   terpasang): notifikasi ke wali kelas saat siswa kelasnya
   mengajukan izin, dan ringkasan mingguan siswa kehadiran
   <90%. Isi push cukup umum (tanpa alasan izin/nilai), `data`
   berisi `type` + `route` ke halaman Kelas Saya/Izin Siswa.

---

## 3. Admin — kontrol penuh lewat aplikasi (belum teruji)

Menu admin di aplikasi SUDAH disiapkan dan tersambung ke
`/admin/*` (dashboard ringkasan + Pengguna, Buat Agenda, Dokumen,
SPP, Versi Aplikasi, Log Error), tetapi jalur positifnya BELUM
pernah teruji karena **akun admin contoh belum ada**. Sandi ingin
admin leluasa mengontrol lewat aplikasi. Yang diminta:

1. **Akun admin contoh aman**: buat/cek satu akun admin untuk
   pengujian. Kata sandinya ditentukan Sandi sendiri dan
   **jangan ditulis di file, GitHub, atau chat**; cukup kabari
   Icol username-nya dan Sandi yang menyampaikan kata sandinya
   langsung. Pastikan login aplikasi mengembalikan penanda admin
   yang jelas di `/auth/me` (mis. `role=admin`).
2. **Pengguna**: `POST /admin/users` (buat), `PUT /admin/users/{id}`
   (ubah nama/peran/kelas), `POST /admin/users/{id}/reset-password`,
   `POST /admin/users/{id}/activate|deactivate`. Validasi 422,
   audit log, admin tidak bisa menonaktifkan dirinya sendiri.
3. **Data induk**: CRUD siswa, guru, kelas, mata pelajaran, dan
   jadwal pelajaran (`/admin/students`, `/admin/teachers`,
   `/admin/classes`, `/admin/subjects`, `/admin/schedules`),
   termasuk menetapkan wali kelas per kelas dan mengisi data
   orang tua/wali santri (field di bagian 2 nomor 1).
4. **Pengumuman/agenda/dokumen**: daftar + ubah + hapus
   (`GET/PUT/DELETE /admin/announcements`, `/admin/agenda`,
   `/admin/documents/{id}`), bukan hanya buat/unggah.
5. **SPP**: catat/ubah pembayaran (`POST/PUT /admin/payments`),
   rekap per kelas/bulan, status lunas/belum per siswa.
6. **Kehadiran & jurnal**: rekap semua kelas
   (`GET /admin/attendance`, `GET /admin/journals`, rentang
   tanggal) untuk kontrol tanpa harus jadi kepala sekolah.
7. **Versi aplikasi & log**: `GET /admin/app-version` sudah ada;
   tambah riwayat `GET /admin/audit-log` (siapa mengubah apa,
   kapan) dan tandai crash-report sudah ditangani
   (`POST /admin/crash-reports/{id}/resolve`).
8. **Status server/backup** (hanya bila aman): `GET /admin/system`
   = versi PHP/database, ruang disk, backup terakhir, status
   kunci Firebase terpasang atau belum (tanpa isi kuncinya).
   Jangan ada endpoint yang bisa menjalankan perintah server.

Semua `/admin/*`: khusus admin (selain itu 403), tanpa token 401,
data tidak valid 422 JSON, audit log untuk setiap perubahan, dan
jangan pernah mengembalikan field password/hash.
