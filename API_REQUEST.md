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

Catatan tes: jalur positif wali kelas dan admin belum bisa dites
dari aplikasi karena akun contoh wali kelas aktif dan akun admin
belum diberikan ke Icol; endpoint-nya terverifikasi menolak peran
yang salah dengan benar.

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
