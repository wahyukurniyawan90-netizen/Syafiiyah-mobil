# Spesifikasi API Baru Syafiiyah-mobil

Dokumen ini untuk Sandi, pemilik server PHP/CodeIgniter.
Isinya daftar API baru yang perlu dibuat di server, lengkap dengan contoh
kirim data (request) dan contoh balasan (response) dalam bentuk JSON.

Aplikasi HP tidak perlu diubah dulu. Setelah API di server jadi dan dites,
baru aplikasi disambungkan ke API ini satu per satu.

---

## 1. Dasar yang dipakai semua API

**Alamat dasar (base URL):**

```text
https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1
```

**Login / token:** sama seperti API yang sudah ada. Setiap request wajib
mengirim token di header:

```text
Authorization: Bearer <token_login>
Accept: application/json
Content-Type: application/json
```

Untuk upload file, `Content-Type` diganti `multipart/form-data`
(lihat bagian Submit Tugas).

**Aturan penting:**

1. Server mengambil identitas pengguna (siswa/guru/admin) **dari token**,
   bukan dari `student_id` atau `teacher_id` yang dikirim aplikasi.
   Ini supaya siswa tidak bisa melihat data siswa lain dengan mengganti angka id.
2. Tanggal dan jam memakai format `2026-12-20T23:59:00+07:00`
   (waktu Indonesia Barat / WIB). Tanggal saja memakai `2026-12-20`.
3. Uang dikirim sebagai angka bulat rupiah, contoh `150000`.
   Bukan tulisan `"Rp150.000"`. Aplikasi yang akan memformat tampilannya.
4. Status memakai kata bahasa Inggris huruf kecil yang tetap,
   contoh `pending`, `approved`, `paid`. Aplikasi yang menerjemahkan
   ke bahasa Indonesia untuk ditampilkan.
5. Daftar yang panjang memakai halaman (pagination):
   `?page=1&per_page=20`. Maksimal `per_page` 100.

**Format balasan sukses:**

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {}
}
```

**Format balasan gagal:**

```json
{
  "success": false,
  "message": "Data tidak valid",
  "errors": {
    "file": ["File wajib diunggah"]
  }
}
```

**Kode status HTTP yang dipakai:**

| Kode | Artinya |
|---|---|
| 200 | Berhasil |
| 201 | Berhasil membuat data baru |
| 400 | Request salah |
| 401 | Token tidak ada / sudah kedaluwarsa, harus login lagi |
| 403 | Login benar, tapi peran tidak boleh (mis. siswa membuka API guru) |
| 404 | Data tidak ditemukan |
| 422 | Data tidak valid (field kurang / format salah) |
| 429 | Terlalu sering request, tunggu sebentar |
| 500 | Kesalahan server |

**Keamanan umum untuk semua API:**

- Hanya HTTPS. Jangan buka versi HTTP.
- Cek peran di server pada setiap endpoint (siswa / guru / admin).
- Cek kepemilikan data: siswa hanya boleh data dirinya,
  guru hanya boleh kelas dan siswa yang dia ajar / dia wali-i.
- Jangan pernah mencatat (log) token login, password, atau isi file siswa.
- Beri batas request (rate limit), misalnya 60 request per menit per akun,
  dan lebih ketat untuk upload file (mis. 10 per menit).
- Pesan error ke aplikasi cukup umum. Detail error teknis hanya di log server,
  jangan ditampilkan ke aplikasi.

---

## 2. Urutan pengerjaan yang disarankan (prioritas)

| Prioritas | API | Alasan |
|---|---|---|
| 1 | Submit tugas siswa | Paling sering dipakai siswa, datanya sudah ada di server |
| 2 | Perizinan siswa + persetujuan guru | Alur jelas, menggantikan izin lewat chat/kertas |
| 3 | Dokumen siswa | Hanya membaca data, mudah dibuat |
| 4 | SPP / pembayaran | Hanya membaca data, tapi perlu data keuangan yang rapi |
| 5 | Guru: nilai + kehadiran per kelas | Perlu memastikan relasi guru–kelas–mapel benar |
| 6 | Notifikasi FCM | Perlu setup Firebase dulu; paling enak dibuat terakhir karena isi notifikasinya mengambil dari API nomor 1–5 di atas |

Kerjakan satu nomor sampai selesai dan dites, baru lanjut ke nomor berikutnya.
Tidak harus semua sekaligus.

---

## 3. Prioritas 1 — Submit tugas siswa

### 3.1 Tambahan field di `GET /tasks`

Endpoint tugas yang sudah ada perlu ditambah field berikut pada tiap tugas,
supaya aplikasi tahu batas waktu dan apakah tugas sudah dikumpulkan.

**Request:**

```text
GET /api/mobile/v1/tasks?page=1&per_page=20
Authorization: Bearer <token_login>
```

**Response contoh:**

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "id": 45,
      "title": "Tugas Matematika Bab 3",
      "description": "Kerjakan soal nomor 1 sampai 10 di buku tulis, lalu foto hasilnya.",
      "subject_name": "Matematika",
      "teacher_name": "Bu Guru Contoh",
      "class_name": "X RPL 1",
      "deadline": "2026-12-20T23:59:00+07:00",
      "status": "not_submitted",
      "submitted_at": null,
      "submission_file_url": null,
      "score": null,
      "teacher_note": null,
      "allow_late": true,
      "created_at": "2026-12-18T08:00:00+07:00"
    }
  ],
  "meta": {
    "page": 1,
    "per_page": 20,
    "total": 1
  }
}
```

**Arti field baru:**

| Field | Arti |
|---|---|
| `deadline` | Batas waktu pengumpulan |
| `status` | `not_submitted` (belum), `submitted` (sudah, tepat waktu), `late` (sudah, terlambat), `graded` (sudah dinilai) |
| `submitted_at` | Waktu siswa mengumpulkan, `null` kalau belum |
| `submission_file_url` | Link file yang dikumpulkan siswa, `null` kalau belum |
| `score` | Nilai dari guru, `null` kalau belum dinilai |
| `teacher_note` | Catatan guru, `null` kalau belum ada |
| `allow_late` | `true` kalau boleh mengumpulkan lewat deadline |

Status dihitung di server per siswa yang login. Tugas yang sama bisa
berstatus `submitted` untuk siswa A dan `not_submitted` untuk siswa B.

### 3.2 `POST /tasks/{id}/submit` — mengumpulkan tugas

**Siapa boleh:** siswa yang menjadi anggota kelas tugas tersebut.

**Request:** `multipart/form-data`

| Field | Wajib | Keterangan |
|---|---|---|
| `file` | Ya | File jawaban. Jenis: `jpg`, `jpeg`, `png`, `pdf`. Maksimal 10 MB |
| `note` | Tidak | Catatan siswa untuk guru, maksimal 500 huruf |

Contoh tes dengan curl:

```bash
curl -X POST "https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1/tasks/45/submit" \
  -H "Authorization: Bearer <token_login>" \
  -H "Accept: application/json" \
  -F "file=@jawaban.jpg" \
  -F "note=Bu, ini tugas saya"
```

**Response sukses (201):**

```json
{
  "success": true,
  "message": "Tugas berhasil dikumpulkan",
  "data": {
    "task_id": 45,
    "status": "submitted",
    "submitted_at": "2026-12-19T19:30:00+07:00",
    "is_late": false,
    "submission_file_url": "https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1/files/submissions/abc123"
  }
}
```

**Aturan server:**

- Kalau siswa mengumpulkan lagi sebelum deadline, file lama diganti
  (atau disimpan sebagai versi lama, tapi yang tampil yang terbaru).
- Kalau sudah lewat deadline dan `allow_late` = `false`, tolak dengan 422
  dan pesan `"Sudah lewat batas waktu pengumpulan"`.
- Kalau sudah lewat deadline dan `allow_late` = `true`, terima tapi
  `status` menjadi `late` dan `is_late` menjadi `true`.
- Kalau tugas sudah dinilai (`graded`), pengumpulan ulang ditolak.

**Keamanan upload file (penting):**

- Cek jenis file dari isi file (mime type asli), bukan hanya dari nama
  berakhiran `.jpg`. File `.php` yang diganti nama jadi `.jpg` harus ditolak.
- Ganti nama file di server menjadi nama acak, contoh `a91f...c2.jpg`.
  Jangan pakai nama asli dari HP siswa.
- Simpan file di folder yang **tidak bisa dibuka langsung dari internet**
  (di luar folder `public`), lalu file hanya bisa diunduh lewat API
  yang mengecek token dan kepemilikan. `submission_file_url` di atas
  adalah contoh link API seperti itu.
- Batasi ukuran 10 MB di server, bukan hanya di aplikasi.

**Saran tabel database:** `task_submissions`
(`id`, `task_id`, `student_id`, `file_path`, `note`, `submitted_at`,
`is_late`, `score`, `teacher_note`). Satu baris per siswa per tugas
(`task_id` + `student_id` unik).

---

## 4. Prioritas 2 — Perizinan siswa

### 4.1 `GET /student/permissions` — daftar izin milik siswa

**Siapa boleh:** siswa (hanya izin miliknya sendiri).

**Request:**

```text
GET /api/mobile/v1/student/permissions?page=1&per_page=20
Authorization: Bearer <token_login>
```

**Response contoh:**

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "id": 12,
      "type": "sick",
      "reason": "Demam, istirahat di rumah",
      "start_date": "2026-12-19",
      "end_date": "2026-12-20",
      "attachment_url": "https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1/files/permissions/xyz789",
      "status": "pending",
      "reviewer_name": null,
      "review_note": null,
      "reviewed_at": null,
      "created_at": "2026-12-18T20:15:00+07:00"
    }
  ],
  "meta": {
    "page": 1,
    "per_page": 20,
    "total": 1
  }
}
```

**Arti nilai tetap:**

| Field | Nilai yang boleh |
|---|---|
| `type` | `sick` (sakit), `permit` (izin keperluan), `other` (lainnya) |
| `status` | `pending` (menunggu), `approved` (disetujui), `rejected` (ditolak) |

### 4.2 `POST /student/permissions` — mengajukan izin

**Siapa boleh:** siswa.

**Request:** `multipart/form-data` (karena bisa ada lampiran surat dokter).

| Field | Wajib | Keterangan |
|---|---|---|
| `type` | Ya | `sick` / `permit` / `other` |
| `reason` | Ya | Alasan, 5–500 huruf |
| `start_date` | Ya | Format `2026-12-19` |
| `end_date` | Ya | Format `2026-12-20`, tidak boleh sebelum `start_date` |
| `attachment` | Tidak | Foto surat dokter dll. `jpg`, `jpeg`, `png`, `pdf`, maks. 5 MB |

**Response sukses (201):** sama seperti satu item pada daftar di atas,
dengan `status` = `pending`.

**Aturan server:**

- Tolak kalau tanggal izin tumpang tindih dengan izin lain milik siswa
  yang sama yang statusnya `pending` atau `approved` pada tanggal yang sama.
- Lampiran mengikuti aturan keamanan upload yang sama seperti submit tugas.

### 4.3 Persetujuan guru

**`GET /teacher/permissions?status=pending`** — daftar izin siswa
yang menjadi tanggung jawab guru tersebut (wali kelas / guru piket,
sesuai aturan sekolah). Filter `status` boleh kosong untuk semua status.

**Response:** sama seperti daftar izin siswa, ditambah data siswanya:

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "id": 12,
      "student_id": 101,
      "student_name": "Siswa Contoh",
      "class_name": "X RPL 1",
      "type": "sick",
      "reason": "Demam, istirahat di rumah",
      "start_date": "2026-12-19",
      "end_date": "2026-12-20",
      "attachment_url": "https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1/files/permissions/xyz789",
      "status": "pending",
      "created_at": "2026-12-18T20:15:00+07:00"
    }
  ],
  "meta": {
    "page": 1,
    "per_page": 20,
    "total": 1
  }
}
```

**`POST /teacher/permissions/{id}/approve`** — menyetujui izin.

**`POST /teacher/permissions/{id}/reject`** — menolak izin.

**Request (keduanya sama):**

```json
{
  "review_note": "Semoga lekas sembuh"
}
```

`review_note` tidak wajib saat menyetujui, tapi **wajib saat menolak**
(supaya siswa tahu alasannya).

**Response sukses (200):**

```json
{
  "success": true,
  "message": "Izin disetujui",
  "data": {
    "id": 12,
    "status": "approved",
    "reviewer_name": "Pak Guru Contoh",
    "review_note": "Semoga lekas sembuh",
    "reviewed_at": "2026-12-18T21:00:00+07:00"
  }
}
```

**Aturan + keamanan:**

- Hanya guru yang berhak atas siswa tersebut yang boleh menyetujui/menolak.
  Guru kelas lain harus mendapat 403.
- Izin yang sudah `approved`/`rejected` tidak bisa diputuskan ulang (tolak 422),
  kecuali admin yang mengubahnya lewat panel web.
- Catat siapa yang memutuskan dan kapan (`reviewed_by`, `reviewed_at`)
  sebagai jejak audit.
- Setelah keputusan, kirim notifikasi ke siswa (lihat bagian FCM).

**Saran tabel database:** `student_permissions`
(`id`, `student_id`, `type`, `reason`, `start_date`, `end_date`,
`attachment_path`, `status`, `reviewed_by`, `review_note`,
`reviewed_at`, `created_at`).

---

## 5. Prioritas 3 — Dokumen siswa

### `GET /student/documents`

**Siapa boleh:** siswa (hanya dokumen miliknya sendiri).

Contoh dokumen: rapor, surat keterangan, kartu pelajar, sertifikat.

**Request:**

```text
GET /api/mobile/v1/student/documents
Authorization: Bearer <token_login>
```

**Response contoh:**

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "id": 7,
      "title": "Rapor Semester Ganjil 2026/2027",
      "type": "report_card",
      "file_url": "https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1/files/documents/def456",
      "mime_type": "application/pdf",
      "file_size_bytes": 245760,
      "issued_at": "2026-12-20",
      "created_at": "2026-12-20T09:00:00+07:00"
    }
  ]
}
```

**Arti `type`:** `report_card` (rapor), `certificate` (sertifikat),
`letter` (surat keterangan), `student_card` (kartu pelajar),
`other` (lainnya).

**Keamanan:**

- `file_url` jangan berupa link file langsung yang bisa ditebak orang lain.
  Pakai link API yang mengecek token, atau link bertanda tangan
  (signed URL) yang kedaluwarsa, misalnya berlaku 15 menit.
- Siswa tidak boleh bisa mengunduh dokumen siswa lain dengan mengganti `id`.
- API ini hanya membaca. Mengunggah dokumen dilakukan admin lewat panel web.

---

## 6. Prioritas 4 — SPP / pembayaran

### `GET /student/payments`

**Siapa boleh:** siswa (hanya tagihannya sendiri).
API ini **hanya menampilkan** tagihan dan riwayat bayar.
Pembayaran online dari aplikasi belum termasuk di tahap ini.

**Request:**

```text
GET /api/mobile/v1/student/payments?school_year=2026/2027
Authorization: Bearer <token_login>
```

Parameter `school_year` tidak wajib. Kalau kosong, tampilkan tahun ajaran berjalan.

**Response contoh:**

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {
    "summary": {
      "total_billed": 1800000,
      "total_paid": 900000,
      "total_remaining": 900000,
      "currency": "IDR"
    },
    "items": [
      {
        "id": 301,
        "title": "SPP Juli 2026",
        "type": "spp",
        "amount": 150000,
        "paid_amount": 150000,
        "status": "paid",
        "due_date": "2026-07-10",
        "paid_at": "2026-07-05T10:20:00+07:00",
        "payment_method": "transfer",
        "receipt_url": "https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1/files/receipts/ghi012"
      },
      {
        "id": 302,
        "title": "SPP Desember 2026",
        "type": "spp",
        "amount": 150000,
        "paid_amount": 0,
        "status": "unpaid",
        "due_date": "2026-12-10",
        "paid_at": null,
        "payment_method": null,
        "receipt_url": null
      }
    ]
  }
}
```

**Arti nilai tetap:**

| Field | Nilai yang boleh |
|---|---|
| `type` | `spp`, `registration` (pendaftaran), `exam` (ujian), `other` |
| `status` | `paid` (lunas), `partial` (bayar sebagian), `unpaid` (belum bayar), `overdue` (lewat jatuh tempo) |
| `payment_method` | `cash` (tunai), `transfer`, `other`, atau `null` |

**Aturan + keamanan:**

- Status `overdue` dihitung server: belum lunas dan `due_date` sudah lewat.
- Angka `summary` dihitung server dari data yang sama dengan `items`,
  supaya tidak selisih.
- Data keuangan sensitif: pastikan cek kepemilikan sangat ketat,
  dan jangan tampilkan data pembayaran di isi notifikasi
  (notifikasi cukup berbunyi "Ada tagihan SPP baru", tanpa nominal
  kalau sekolah menghendaki lebih aman).
- `receipt_url` (bukti bayar) mengikuti aturan link aman seperti dokumen.

---

## 7. Prioritas 5 — Guru: nilai + kehadiran per kelas

### 7.1 `GET /teacher/classes` — kelas yang diajar guru

**Siapa boleh:** guru.

**Response contoh:**

```json
{
  "success": true,
  "message": "Berhasil",
  "data": [
    {
      "id": 3,
      "class_name": "X RPL 1",
      "subject_id": 9,
      "subject_name": "Matematika",
      "student_count": 32,
      "is_homeroom": true,
      "school_year": "2026/2027",
      "semester": "ganjil"
    }
  ]
}
```

Satu kelas bisa muncul lebih dari sekali kalau guru mengajar dua mata
pelajaran di kelas yang sama (dibedakan oleh `subject_id`).

### 7.2 `GET /teacher/classes/{id}/grades` — nilai siswa di kelas

**Siapa boleh:** guru yang mengajar kelas + mata pelajaran tersebut.

**Request:**

```text
GET /api/mobile/v1/teacher/classes/3/grades?subject_id=9&semester=ganjil
Authorization: Bearer <token_login>
```

**Response contoh:**

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {
    "class_id": 3,
    "class_name": "X RPL 1",
    "subject_id": 9,
    "subject_name": "Matematika",
    "semester": "ganjil",
    "students": [
      {
        "student_id": 101,
        "student_name": "Siswa Contoh",
        "nis": "2026001",
        "scores": {
          "assignment_avg": 85,
          "midterm": 80,
          "final": null,
          "final_grade": null
        }
      }
    ]
  }
}
```

Nilai yang belum ada dikirim `null`, bukan `0`, supaya aplikasi bisa
menampilkan tanda strip (—) dan tidak disangka nilai nol.

### 7.3 `GET /teacher/classes/{id}/attendance` — kehadiran siswa di kelas

**Siapa boleh:** guru yang mengajar / wali kelas tersebut.

**Request:**

```text
GET /api/mobile/v1/teacher/classes/3/attendance?date=2026-12-18
Authorization: Bearer <token_login>
```

Parameter `date` tidak wajib. Kalau kosong, pakai tanggal hari ini (WIB).

Boleh juga ditambah rentang tanggal untuk rekap:
`?start_date=2026-12-01&end_date=2026-12-18` — kalau ini dipakai,
response berisi rekap jumlah per siswa. Pilih salah satu cara saja
di server, jangan dua-duanya membingungkan.

**Response contoh (per tanggal):**

```json
{
  "success": true,
  "message": "Berhasil",
  "data": {
    "class_id": 3,
    "class_name": "X RPL 1",
    "date": "2026-12-18",
    "summary": {
      "present": 29,
      "sick": 1,
      "permit": 1,
      "absent": 1,
      "late": 0
    },
    "students": [
      {
        "student_id": 101,
        "student_name": "Siswa Contoh",
        "nis": "2026001",
        "status": "present",
        "note": null
      },
      {
        "student_id": 102,
        "student_name": "Siswa Contoh Dua",
        "nis": "2026002",
        "status": "sick",
        "note": "Izin disetujui wali kelas"
      }
    ]
  }
}
```

**Arti `status` kehadiran:** `present` (hadir), `sick` (sakit),
`permit` (izin), `absent` (alpa/tanpa keterangan), `late` (terlambat).

**Keamanan:**

- Guru hanya boleh membuka kelas yang dia ajar atau dia wali-i.
  Kelas guru lain harus 403, walaupun id-nya ditebak.
- API ini hanya membaca. Mengubah nilai/kehadiran tetap lewat panel web
  yang sudah ada, supaya tidak ada dua pintu perubahan data.

---

## 8. Prioritas 6 — Notifikasi push (FCM)

FCM = Firebase Cloud Messaging, layanan Google untuk mengirim
notifikasi ke HP Android. Alurnya:

1. Aplikasi HP meminta izin notifikasi, lalu mendapat kode alamat HP
   bernama `fcm_token` dari Firebase.
2. Aplikasi mengirim `fcm_token` itu ke server lewat `POST /devices`.
3. Saat ada pengumuman / tugas baru / jadwal ujian / keputusan izin,
   server mengirim notifikasi ke `fcm_token` milik siswa/guru tujuan.

### 8.1 `POST /devices` — mendaftarkan HP

**Siapa boleh:** semua pengguna yang sudah login (siswa/guru/admin).

**Request:**

```json
{
  "fcm_token": "contoh-token-panjang-dari-firebase",
  "platform": "android",
  "device_name": "HP Siswa Contoh",
  "app_version": "1.0.0"
}
```

| Field | Wajib | Keterangan |
|---|---|---|
| `fcm_token` | Ya | Kode dari Firebase, bisa sangat panjang (maks. 4096 huruf) |
| `platform` | Ya | `android` (nanti bisa `ios`) |
| `device_name` | Tidak | Nama HP untuk memudahkan admin |
| `app_version` | Tidak | Versi aplikasi |

**Response sukses (200):**

```json
{
  "success": true,
  "message": "Perangkat terdaftar",
  "data": {
    "device_id": 55,
    "platform": "android"
  }
}
```

**Aturan server:**

- Satu `fcm_token` hanya milik satu akun. Kalau HP yang sama login
  dengan akun lain, token pindah ke akun yang terakhir login.
- Aplikasi akan memanggil endpoint ini setiap kali token Firebase berubah
  dan setiap kali login. Server cukup memperbarui baris yang sudah ada
  (upsert), bukan membuat baris baru terus-menerus.
- Simpan `last_seen_at` untuk membersihkan token lama.

**Saran tabel database:** `device_tokens`
(`id`, `user_id`, `fcm_token` unik, `platform`, `device_name`,
`app_version`, `last_seen_at`, `created_at`).

### 8.2 `POST /devices/unregister` — melepas HP saat logout

**Request:**

```json
{
  "fcm_token": "contoh-token-panjang-dari-firebase"
}
```

**Response:** `200` dengan pesan `"Perangkat dilepas"`.
Setelah ini, HP tersebut tidak menerima notifikasi akun yang logout.

### 8.3 Mengirim notifikasi dari server

Pengiriman dilakukan **oleh server sendiri** saat kejadian terjadi,
bukan dipanggil dari aplikasi HP siswa. Kejadian pemicunya:

| Kejadian | Penerima | Contoh judul | Contoh isi |
|---|---|---|---|
| Pengumuman baru | Siswa/guru sesuai sasaran pengumuman | Pengumuman Baru | Ada pengumuman baru dari sekolah |
| Tugas baru / deadline dekat | Siswa kelas tugas tersebut | Tugas Baru | Tugas Matematika Bab 3, batas 20 Des 2026 |
| Jadwal ujian terbit / berubah | Siswa kelas terkait | Jadwal Ujian | Jadwal ujian semester sudah terbit |
| Izin disetujui / ditolak | Siswa yang mengajukan | Perizinan | Izin sakit Anda disetujui |
| Izin baru masuk | Guru wali kelas | Izin Baru | Ada pengajuan izin baru dari kelas X RPL 1 |

**Contoh isi kiriman ke Firebase (FCM HTTP v1):**

```json
{
  "message": {
    "token": "contoh-token-panjang-dari-firebase",
    "notification": {
      "title": "Tugas Baru",
      "body": "Tugas Matematika Bab 3, batas 20 Des 2026"
    },
    "data": {
      "type": "task",
      "id": "45",
      "route": "/tugas/45"
    },
    "android": {
      "priority": "high",
      "notification": {
        "channel_id": "syafiiyah_default"
      }
    }
  }
}
```

Bagian `data` dipakai aplikasi untuk membuka halaman yang tepat saat
notifikasi diketuk. Nilai `type` yang disepakati:
`announcement`, `task`, `exam_schedule`, `permission`, `payment`.
Semua nilai di `data` harus berupa tulisan (string), termasuk angka id.

Kalau sekolah butuh tombol "kirim pengumuman" dari panel web,
pengiriman dilakukan dari panel web itu sendiri. Jangan buat endpoint
kirim notifikasi yang bisa dipanggil akun siswa.

**Keamanan FCM (penting):**

- File kunci Firebase (service account JSON) adalah rahasia server.
  Simpan di luar folder `public`, jangan diunggah ke GitHub,
  dan jangan pernah dikirim ke aplikasi HP.
- `fcm_token` juga rahasia: jangan ditampilkan di API mana pun,
  jangan dicatat utuh di log.
- Kalau Firebase membalas token tidak valid / tidak terdaftar lagi
  (`UNREGISTERED`), hapus token itu dari tabel `device_tokens`.
- Isi notifikasi jangan memuat data sensitif: jangan tulis nilai,
  nominal SPP, atau alasan izin lengkap. Cukup pemberitahuan umum,
  detailnya dilihat setelah login di aplikasi.
- Batasi pengiriman massal hanya untuk admin/guru berwenang,
  dan catat siapa mengirim pengumuman apa dan kapan (audit).

---

## 9. Daftar ringkas semua endpoint baru

| Method | Endpoint | Siapa |
|---|---|---|
| GET | `/tasks` (ditambah field deadline/status) | Siswa |
| POST | `/tasks/{id}/submit` | Siswa |
| GET | `/student/permissions` | Siswa |
| POST | `/student/permissions` | Siswa |
| GET | `/teacher/permissions` | Guru |
| POST | `/teacher/permissions/{id}/approve` | Guru |
| POST | `/teacher/permissions/{id}/reject` | Guru |
| GET | `/student/documents` | Siswa |
| GET | `/student/payments` | Siswa |
| GET | `/teacher/classes` | Guru |
| GET | `/teacher/classes/{id}/grades` | Guru |
| GET | `/teacher/classes/{id}/attendance` | Guru |
| POST | `/devices` | Semua yang login |
| POST | `/devices/unregister` | Semua yang login |

Semua endpoint di atas memakai alamat dasar
`https://cbt.smksalafiyahsyafiiyah.sch.id/api/mobile/v1`
dan header `Authorization: Bearer <token_login>` yang sama
seperti API yang sudah berjalan.

---

## 10. Checklist tes sebelum aplikasi disambungkan

Untuk tiap endpoint, tes minimal hal berikut:

- [ ] Tanpa token → balasan 401
- [ ] Token siswa membuka API guru → balasan 403
- [ ] Siswa membuka data siswa lain (ganti id) → 403 atau 404
- [ ] Data kosong (belum ada tugas/izin/dokumen) → `data: []`, bukan error
- [ ] Upload file terlalu besar / jenis file salah → 422 dengan pesan jelas
- [ ] Submit tugas lewat deadline → sesuai aturan `allow_late`
- [ ] Izin ditolak tanpa catatan → 422
- [ ] Izin yang sudah diputuskan tidak bisa diputuskan ulang → 422
- [ ] Tanggal dan jam tampil benar dalam WIB
- [ ] Contoh response sama persis nama field-nya dengan dokumen ini

Kalau satu prioritas sudah lolos checklist ini, kabari Icol.
Aplikasi akan disambungkan ke API tersebut, lalu hasilnya dikirim
berupa screenshot untuk dinilai Sandi sebelum lanjut ke prioritas berikutnya.

---

## Status pengecekan 2026-12-18 (API yang sudah Sandi buat)

Sudah hidup, sesuai spesifikasi, dan tersambung ke aplikasi:
`GET /student/documents`, `GET/POST /student/permissions`,
`GET /student/payments`, `GET /teacher/permissions` +
`POST /teacher/permissions/{id}/approve|reject`,
`GET /teacher/classes` + `.../grades` + `.../attendance`,
`POST /tasks/{id}/submit` (404 untuk id tidak ada, benar),
`POST /devices` (422 untuk body kosong, benar).
Penanda wali kelas: `homeroom_class_id`/`homeroom_class_name`
sudah ada di `/auth/me` (null bila bukan wali).
Belum bisa diverifikasi: field baru `GET /tasks`
(deadline/status/dll) karena data tugas masih kosong.
Belum dibuat: `/principal/*` di bawah — saat dicek 2026-12-18
masih membalas HTML portal (200), bukan JSON.

## 11. Kepala Sekolah — ringkasan sekolah (baru, 2026-12-18)

Akun kepala sekolah terdeteksi aplikasi dari `teacher.school_role =
"kepala_sekolah"` pada `GET /auth/me` (sudah ada, terima kasih).
Dashboard kepala sekolah sekarang memakai data yang sudah tersedia:
`/school-schedule`, `/teacher/duty`, `/agenda`, `/announcements`,
`/dashboard`. Agar pimpinan bisa memantau sekolah lebih dalam,
mohon API berikut (hanya boleh dibuka akun `kepala_sekolah`/admin,
selain itu 403):

### 11.1 `GET /principal/summary?date=YYYY-MM-DD`

Ringkasan satu hari untuk dashboard pimpinan.

Contoh response `data`:

```json
{
  "date": "2026-12-18",
  "students_total": 0,
  "teachers_total": 11,
  "classes_total": 3,
  "attendance_students": {"hadir": 0, "izin": 0, "sakit": 0, "alpa": 0, "belum": 0},
  "attendance_teachers": {"hadir": 0, "izin": 0, "sakit": 0, "alpa": 0, "belum": 0},
  "journals": {"total_sessions": 0, "filled": 0, "pending": 0},
  "exams_today": 0,
  "announcements_active": 0
}
```

### 11.2 `GET /principal/journals?date=YYYY-MM-DD`

Jurnal semua guru pada tanggal itu, untuk melihat siapa belum mengisi.

Contoh item `data[]`: `teacher_name`, `teacher_code`, `class_name`,
`subject_name`, `start_time`, `end_time`, `journal_filled` (bool),
`journal_note` (boleh kosong).

### 11.3 `GET /principal/attendance?date=YYYY-MM-DD`

Kehadiran siswa per kelas + guru pada tanggal itu.

Contoh `data`: `{ "classes": [{"class_name": "TKJ X", "hadir": 0,
"izin": 0, "sakit": 0, "alpa": 0, "total": 0}], "teachers":
{"hadir": 0, "izin": 0, "sakit": 0, "alpa": 0, "total": 0} }`

### 11.4 `POST /principal/announcements`

Kepala sekolah membuat pengumuman dari aplikasi.
Body: `title`, `body`, `audience` (`semua`/`guru`/`siswa`),
`expires_at` (boleh kosong). Response `data`: pengumuman yang dibuat
(`id`, `title`, `body`, `audience`, `created_at`).

Catatan: angka contoh di atas hanya bentuknya, isi dari data asli.
Data kosong balas `data: []`/angka 0, bukan error. Tanpa token 401,
akun guru/siswa biasa 403.

### 11.5 Penanda wali kelas di `GET /auth/me` (baru, 2026-12-18)

Agar aplikasi bisa membedakan dashboard/strip motivasi wali kelas
dari guru biasa, mohon tambahkan pada objek `teacher` di
`GET /auth/me`:

```json
{
  "is_homeroom": true,
  "homeroom_class_name": "TKJ XI"
}
```

`is_homeroom: false` dan `homeroom_class_name: null` bila bukan wali
kelas. Aplikasi sudah siap membaca field ini (juga menerima
`school_role: "wali_kelas"`); sebelum field ini ada, wali kelas
tampil sebagai guru biasa.
