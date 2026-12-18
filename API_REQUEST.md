# API yang Masih Belum Ada — Syafiiyah-mobil

Dokumen ini hanya berisi API yang **belum ada / belum terverifikasi**
di server. Yang sudah jadi sudah dihapus dari daftar ini supaya enak
dibaca. Terakhir dicek: **2026-12-18**.

Sudah hidup dan tersambung ke aplikasi (tidak perlu dibuat lagi):
dokumen siswa, perizinan siswa + persetujuan guru, SPP siswa,
kelas/nilai/kehadiran guru, submit tugas, daftar perangkat
(`POST /devices`), penanda `homeroom_class_id`/`homeroom_class_name`
di `/auth/me`.

## Dasar (sama seperti API yang sudah ada)

- Base URL: `https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1`
- Header: `Authorization: Bearer <token_login>`,
  `Accept: application/json`, `Content-Type: application/json`
  (upload file: `multipart/form-data`).
- Identitas + peran diambil server **dari token**, bukan dari id
  yang dikirim aplikasi.
- Balasan sukses: `{ "success": true, "message": "...", "data": ... }`
- Balasan gagal: `{ "success": false, "message": "...", "errors": {} }`
- Kode: 200 berhasil, 201 data baru dibuat, 401 token tidak ada/
  kedaluwarsa, 403 peran tidak boleh, 404 tidak ditemukan,
  422 data tidak valid.
- Tanggal `2026-12-18`, tanggal+jam `2026-12-18T08:00:00+07:00` (WIB).
- Uang angka bulat rupiah, contoh `150000`.
- Data kosong balas `data: []` / angka 0, **bukan error**, dan
  balasannya harus JSON (bukan HTML portal).
- Jangan catat token/password di log. Cek peran di setiap endpoint.

---

## 1. Kepala Sekolah (`/principal/*`) — belum ada

Dicek 2026-12-18: keempat endpoint di bawah masih membalas
**HTML portal (200)**, bukan JSON. Hanya boleh dibuka akun
`teacher.school_role = "kepala_sekolah"` atau admin; selain itu 403.

Menu aplikasi yang menunggu API ini: Pantau Jurnal Semua Guru,
Kehadiran Semua Kelas + Guru, Buat Pengumuman, grafik mingguan
jurnal/kehadiran sekolah. (Dashboard kepala sekolah sekarang
sudah memakai data yang ada: jadwal semua kelas, piket, agenda,
pengumuman yang sudah terbit, kehadiran kelas yang terhubung
ke akun kepala sekolah, jurnal pribadi.)

### 1.1 `GET /principal/summary?date=YYYY-MM-DD`

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {
    "date": "2026-12-18",
    "students_total": 48,
    "teachers_total": 11,
    "classes_total": 3,
    "attendance_students": {"hadir": 45, "izin": 1, "sakit": 1, "alpa": 1, "belum": 0},
    "attendance_teachers": {"hadir": 10, "izin": 1, "sakit": 0, "alpa": 0, "belum": 0},
    "journals": {"total_sessions": 8, "filled": 6, "pending": 2},
    "exams_today": 0,
    "announcements_active": 2,
    "permissions_pending": 1
  }
}
```

### 1.2 `GET /principal/journals?date=YYYY-MM-DD`

Jurnal **semua guru** pada tanggal itu (siapa belum mengisi).
Boleh juga rentang untuk grafik mingguan:
`?start_date=2026-12-14&end_date=2026-12-18`.

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "date": "2026-12-18",
      "teacher_name": "Guru Contoh",
      "teacher_code": "E",
      "class_name": "TKJ XI",
      "subject_name": "PPJ",
      "start_time": "07:30",
      "end_time": "08:40",
      "journal_filled": false,
      "journal_note": null
    }
  ]
}
```

### 1.3 `GET /principal/attendance?date=YYYY-MM-DD`

Kehadiran siswa **semua kelas** + guru. Boleh rentang tanggal
(`start_date`/`end_date`) untuk grafik mingguan; kalau rentang,
tambah field `date` di tiap item kelas.

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {
    "date": "2026-12-18",
    "classes": [
      {"class_name": "TKJ X", "hadir": 15, "izin": 0, "sakit": 1, "alpa": 0, "total": 16},
      {"class_name": "TKJ XI", "hadir": 16, "izin": 1, "sakit": 0, "alpa": 0, "total": 17}
    ],
    "teachers": {"hadir": 10, "izin": 1, "sakit": 0, "alpa": 0, "total": 11}
  }
}
```

### 1.4 `POST /principal/announcements`

Kepala sekolah membuat pengumuman dari aplikasi.

Request:

```json
{
  "title": "Libur semester",
  "body": "Libur mulai 22 Desember 2026.",
  "audience": "semua",
  "expires_at": "2027-01-05"
}
```

`audience`: `semua` / `guru` / `siswa`. `expires_at` boleh `null`.

Response 201:

```json
{
  "success": true,
  "message": "Pengumuman dibuat",
  "data": {
    "id": 9,
    "title": "Libur semester",
    "body": "Libur mulai 22 Desember 2026.",
    "audience": "semua",
    "created_at": "2026-12-18T09:00:00+07:00",
    "expires_at": "2027-01-05"
  }
}
```

Catat siapa membuat pengumuman + kapan (audit). Sesudah dibuat,
kirim notifikasi push ke sasaran (lihat bagian 4).

---

## 2. Wali Kelas — menu + API yang belum ada

Wali kelas terdeteksi aplikasi dari `homeroom_class_name` di
`/auth/me` (sudah ada). Menu yang direncanakan: **Kelas Saya,
Kehadiran Kelas Saya, Nilai Kelas Saya, Izin Kelas Saya,
Catatan Siswa, Hubungi Orang Tua**.

Yang sudah bisa dari API hidup: kehadiran + nilai kelas yang
diajar (`/teacher/classes/...`), izin siswa (`/teacher/permissions`).
Yang masih perlu API baru di bawah ini. Hanya boleh dibuka guru
yang menjadi wali kelas tersebut; wali kelas lain 403.

### 2.1 `GET /homeroom/class`

Ringkasan kelas wali: jumlah siswa, kehadiran hari ini, izin
menunggu, rata-rata nilai kelas.

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {
    "class_id": 2,
    "class_name": "TKJ XI",
    "student_count": 17,
    "attendance_today": {"hadir": 16, "izin": 1, "sakit": 0, "alpa": 0},
    "permissions_pending": 1,
    "average_final_grade": 82.5
  }
}
```

### 2.2 `GET /homeroom/students`

Daftar siswa kelas wali + kontak orang tua (untuk menu
Hubungi Orang Tua: aplikasi membuka WhatsApp/telepon).

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "student_id": 101,
      "student_name": "Siswa Contoh",
      "nis": "2026001",
      "photo_url": null,
      "parent_name": "Orang Tua Contoh",
      "parent_phone": "081234567890",
      "attendance_percent": 96.5,
      "average_final_grade": 85
    }
  ]
}
```

Nomor HP orang tua sensitif: hanya wali kelasnya + admin yang
boleh melihat, jangan tampilkan di API lain.

### 2.3 `GET /homeroom/students/{id}/notes` + `POST /homeroom/students/{id}/notes`

Catatan wali kelas tentang siswa (prestasi, pelanggaran, bimbingan).

POST request:

```json
{
  "type": "prestasi",
  "note": "Juara 2 lomba jaringan tingkat kabupaten."
}
```

`type`: `prestasi` / `pelanggaran` / `bimbingan` / `lainnya`.

Response 201 / item GET:

```json
{
  "success": true,
  "message": "Catatan disimpan",
  "data": {
    "id": 5,
    "student_id": 101,
    "type": "prestasi",
    "note": "Juara 2 lomba jaringan tingkat kabupaten.",
    "created_by": "Wali Kelas Contoh",
    "created_at": "2026-12-18T10:00:00+07:00"
  }
}
```

Catatan hanya untuk wali kelas + kepala sekolah + admin;
siswa/orang tua tidak melihat catatan pelanggaran mentah
kecuali sekolah menghendaki lain.

### 2.4 `GET /homeroom/attendance?start_date=...&end_date=...`

Rekap kehadiran kelas wali per siswa dalam rentang tanggal
(untuk grafik + siswa yang sering alpa).

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "student_id": 101,
      "student_name": "Siswa Contoh",
      "hadir": 40, "izin": 1, "sakit": 1, "alpa": 0,
      "attendance_percent": 95.2
    }
  ]
}
```

---

## 3. Admin — menu + API yang belum ada

Dashboard admin sekarang baru ada strip Semangat Mengelola;
menu penuhnya menunggu API di bawah ini. Hanya akun admin;
selain itu 403. Menu yang direncanakan: **Ringkasan Sekolah,
Pengguna, Pengumuman, Agenda, Dokumen, SPP, Versi Aplikasi,
Log Error**.

### 3.1 `GET /admin/summary`

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {
    "students_total": 48,
    "teachers_total": 11,
    "classes_total": 3,
    "users_total": 60,
    "announcements_active": 2,
    "agenda_upcoming": 1,
    "spp": {"total_billed": 7200000, "total_paid": 5400000, "total_remaining": 1800000},
    "app_version": "2.5.0",
    "crash_reports_today": 0
  }
}
```

### 3.2 `GET /admin/users?role=siswa&page=1&per_page=20`

Daftar pengguna (cari + saring peran). `role`: `siswa`/`guru`/`admin`,
boleh kosong untuk semua. Tambah `?search=nama` untuk pencarian.

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "id": 101,
      "name": "Siswa Contoh",
      "username": "siswa.contoh",
      "role": "siswa",
      "class_name": "TKJ XI",
      "is_active": true,
      "last_login_at": "2026-12-18T07:15:00+07:00"
    }
  ],
  "meta": {"page": 1, "per_page": 20, "total": 1}
}
```

Jangan pernah kirim password/hash password di API mana pun.

### 3.3 `POST /admin/announcements` + `POST /admin/agenda`

Sama bentuknya dengan pengumuman kepala sekolah (1.4).
Agenda:

```json
{
  "title": "Rapat guru",
  "location": "Ruang guru",
  "start_at": "2026-12-20T13:00:00+07:00",
  "end_at": "2026-12-20T15:00:00+07:00",
  "description": "Persiapan semester genap."
}
```

Response 201: data agenda yang dibuat (`id` + field di atas).

### 3.4 `GET /admin/documents` + `POST /admin/documents`

Admin mengunggah dokumen untuk siswa (rapor, surat, sertifikat)
supaya muncul di menu Dokumen siswa. POST `multipart/form-data`:
`student_id`, `title`, `type` (`report_card`/`certificate`/
`letter`/`student_card`/`other`), `file` (pdf/jpg/png, maks 10 MB).
Aturan keamanan upload sama seperti submit tugas: cek mime asli,
nama file acak, simpan di luar folder public, unduh lewat API
bertoken.

```json
{
  "success": true,
  "message": "Dokumen diunggah",
  "data": {
    "id": 7,
    "student_id": 101,
    "title": "Rapor Semester Ganjil 2026/2027",
    "type": "report_card",
    "issued_at": "2026-12-20"
  }
}
```

### 3.5 `GET /admin/payments?class_id=2&status=unpaid`

Rekap SPP semua siswa / per kelas untuk admin.

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {
    "summary": {"total_billed": 2550000, "total_paid": 1700000, "total_remaining": 850000},
    "items": [
      {
        "student_id": 101,
        "student_name": "Siswa Contoh",
        "class_name": "TKJ XI",
        "title": "SPP Desember 2026",
        "amount": 150000,
        "paid_amount": 0,
        "status": "unpaid",
        "due_date": "2026-12-10"
      }
    ]
  }
}
```

### 3.6 `GET /admin/app-version` + `POST /admin/app-version`

Admin mengatur versi aplikasi minimum/terbaru (aplikasi sudah
membaca `GET /app-version` publik; ini pintu mengubahnya).

POST request:

```json
{
  "latest_version": "2.6.0",
  "min_version": "2.5.0",
  "update_message": "Ada pembaruan aplikasi, silakan perbarui.",
  "force_update": false
}
```

### 3.7 `GET /admin/crash-reports?page=1&per_page=20`

Log error aplikasi dari HP pengguna (aplikasi sudah mengirim
`POST /crash-report`; admin perlu melihat daftarnya).

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "id": 31,
      "user_name": "Guru Contoh",
      "app_version": "2.5.0+250",
      "page": "Flutter framework",
      "error_type": "FlutterError",
      "message": "Contoh pesan error",
      "created_at": "2026-12-18T09:26:00+07:00"
    }
  ],
  "meta": {"page": 1, "per_page": 20, "total": 1}
}
```

Jangan tampilkan stack trace mentah ke selain admin.

---

## 4. Notifikasi push dari server (FCM) — belum dibuat

`POST /devices` sudah hidup (aplikasi bisa mendaftarkan HP).
Yang belum: **server mengirim** notifikasi Firebase saat ada
pengumuman baru, tugas baru/deadline dekat, jadwal ujian,
izin disetujui/ditolak, izin baru masuk ke wali kelas.

- Kunci Firebase (service account JSON) rahasia server: simpan
  di luar folder public, jangan unggah ke GitHub, jangan kirim
  ke aplikasi.
- Isi notifikasi jangan memuat data sensitif (nilai, nominal
  SPP, alasan izin lengkap). Cukup pemberitahuan umum.
- Bagian `data` untuk membuka halaman tepat saat diketuk,
  semua nilai string:

```json
{
  "message": {
    "token": "<fcm_token_hp_tujuan>",
    "notification": {"title": "Pengumuman Baru", "body": "Ada pengumuman baru dari sekolah"},
    "data": {"type": "announcement", "id": "9", "route": "/pengumuman/9"},
    "android": {"priority": "high", "notification": {"channel_id": "syafiiyah_default"}}
  }
}
```

`type`: `announcement` / `task` / `exam_schedule` / `permission` /
`payment`. Token yang dibalas Firebase `UNREGISTERED` hapus dari
tabel perangkat.

---

## 5. Kecil, belum terverifikasi

1. **Field baru `GET /tasks`** (`deadline`, `status`,
   `submitted_at`, `submission_file_url`, `score`, `teacher_note`,
   `allow_late`): belum terverifikasi karena data tugas akun uji
   masih kosong. Aplikasi sudah siap menampilkannya. Kalau field
   ini belum ada di server, mohon ditambahkan:

```json
{
  "id": 45,
  "title": "Tugas Contoh",
  "deadline": "2026-12-20T23:59:00+07:00",
  "status": "not_submitted",
  "submitted_at": null,
  "submission_file_url": null,
  "score": null,
  "teacher_note": null,
  "allow_late": true
}
```

`status`: `not_submitted` / `submitted` / `late` / `graded`,
dihitung server per siswa yang login.

2. **`is_homeroom` di `/auth/me`**: `homeroom_class_name` sudah
   ada (terima kasih), aplikasi sudah membacanya. Tambahan
   `"is_homeroom": true/false` di objek `teacher` akan membuat
   deteksi wali kelas lebih pasti, tapi tidak wajib.

3. **Peringatan PHP di depan JSON** (contoh di `/ai/chat`):
   aplikasi sudah tahan, tapi JSON server sebaiknya murni:
   tambahkan kunci konfigurasi yang hilang dan matikan
   `display_errors` di produksi.

---

## 6. Edit data diri sendiri (`POST /profile`) — belum ada

Dicek 2026-12-18: aplikasi baru punya ganti foto
(`POST /profile/photo`) dan ganti kata sandi
(`POST /auth/credentials`); edit data diri lain belum ada API-nya.
Form **Edit Data Diri** di halaman Profil sudah siap dan langsung
memanggil endpoint ini; sebelum API-nya dibuat, aplikasi
menampilkan pesan jujur bahwa perubahan belum tersimpan.

Hanya field yang boleh diubah pengguna sendiri:

### `POST /profile`

Request (identitas dari token, bukan id kiriman):

```json
{
  "email": "guru.contoh@email.com",
  "phone": "081234567890"
}
```

Aturan:

- `email`: boleh kosong/`null`, kalau diisi format email valid,
  unik antar pengguna (kalau dipakai akun lain → 422).
- `phone`: boleh kosong/`null`, 9–15 angka (boleh diawali `+62`).
- Field resmi sekolah **tidak boleh** bisa diubah lewat endpoint
  ini walaupun dikirim: nama, username, peran, kode guru, NIP,
  status kepegawaian, wali kelas, kelas, NIS/NISN. Abaikan atau
  balas 422; mengubahnya hanya lewat admin.
- Berlaku semua peran login (siswa, guru, kepala sekolah, admin);
  simpan ke tabel yang sama dengan yang dibaca `/auth/me`
  (`teacher.email`/`teacher.phone` atau `user.email`/`user.phone`)
  supaya sesudah simpan, `/auth/me` langsung menampilkan nilai baru.
- Catat audit siapa mengubah + kapan (tanpa mencatat kata sandi).

Response 200: objek user lengkap sama bentuknya dengan
`GET /auth/me` (aplikasi langsung memakainya), atau minimal
`data: {"email": "...", "phone": "..."}` — aplikasi akan
mengambil ulang `/auth/me` sesudahnya.

---

## Checklist tes tiap API baru

- [ ] Tanpa token → 401 JSON
- [ ] Peran salah (siswa/guru biasa membuka API kepala sekolah/
      wali kelas lain/admin) → 403 JSON
- [ ] Data kosong → `data: []` / angka 0, bukan error, bukan HTML
- [ ] Nama field sama persis dengan dokumen ini
- [ ] Tanggal/jam benar dalam WIB
- [ ] Upload file jenis salah / terlalu besar → 422 pesan jelas

Kalau satu bagian selesai, kabari Icol. Aplikasi disambungkan,
screenshot hasil dikirim ke Sandi untuk dinilai sebelum push.
