# Prompt Antigravity Lanjutan — Syafiiyah Mobile

Salin semua teks di dalam kotak ini, tempel ke Antigravity.

```text
Lanjutkan pekerjaan API Syafiiyah Mobile. API wali kelas dan admin sebelumnya sudah dicek Icol dan hampir semua sesuai/hidup. Jangan buat ulang endpoint yang sudah ada. Kerjakan hanya hal yang masih kurang ini:

1. DATA HP ORANG TUA / WALI
- Nomor HP orang tua dan HP wali santri masih kosong semua (16/16 di kelas TKJ XI), hubungan wali juga kosong.
- Cek apakah data nomor HP itu sebenarnya ada di database/portal sekolah tetapi belum dikeluarkan API, atau memang belum diisi.
- Kalau ada di database: keluarkan lewat field parent_phone, guardian_phone, guardian_relation pada endpoint wali kelas yang sudah ada. Hanya boleh dilihat wali kelas terkait dan admin, catat audit log.
- Kalau memang belum diisi: jangan mengarang nomor. Laporkan berapa siswa yang kosong per kelas, dan siapkan cara admin mengisinya (lewat portal/API admin yang sudah ada). Format nomor Indonesia 08xx atau +62, validasi 9-15 digit.
- Tes: login wali kelas, GET data siswa kelasnya, pastikan field HP keluar (atau kosong jujur bila memang belum diisi). Peran lain harus 403.

2. PERAN ORANG TUA / WALI MURID (detail lengkap di API_REQUEST.md bagian 4)
- Dashboard Orang Tua di aplikasi sudah jadi dan tersambung API /parent/*; tinggal servernya. Admin juga sudah bisa membuat akun Orang Tua + memilih anak terhubung (role orang_tua + child_ids) dari aplikasi.
- Buat peran orang_tua, tabel penghubung parent_students (satu akun bisa 1+ anak, ada relation ayah/ibu/wali), POST/PUT /admin/users menerima role orang_tua + child_ids valid (422 bila id siswa tidak ada), no. HP orang tua wajib 9-15 digit.
- Endpoint khusus orang tua: GET /parent/children, /parent/children/{id}/summary, /attendance, /schedule, /grades, /tasks, /permissions (GET+POST ajukan izin type izin|sakit + date + reason, status menunggu, masuk antrean persetujuan wali kelas), GET /parent/announcements.
- KEAMANAN PALING PENTING: orang tua hanya boleh membuka data anak yang terhubung ke akunnya. Anak orang lain harus 403, tanpa token 401, peran lain 403, POST izin kosong 422. Orang tua tidak bisa mengubah nilai/kehadiran/data resmi.
- Buat 1 akun orang tua contoh terhubung 1 anak untuk tes Icol; laporkan username-nya saja, kata sandi jangan ditulis di laporan/file/chat (Sandi yang menyampaikan ke Icol).
- Push FCM ke orang tua (anak alpa, izin disetujui/ditolak, pengumuman orang tua/kelas) menyusul setelah kunci Firebase terpasang; isi push jangan memuat nilai rinci/alasan izin lengkap.

3. API ALAT ADMIN BARU (detail lengkap di API_REQUEST.md bagian 3)
- Pengumuman per kelas: POST /admin/announcements audience=kelas + class_id wajib valid, hanya tampil/push ke kelas itu.
- Kenaikan kelas: POST /admin/classes/promote {from_class_id,to_class_id,academic_year} transaksi + audit log + dry_run untuk pratinjau tanpa mengubah data.
- Impor akun CSV: POST /admin/users/import {role,rows[]} validasi per baris, transaksi (ada error = tidak ada akun dibuat), kata sandi awal acak dari server + wajib ganti, dry_run untuk cek.
- Tes aman hanya POST kosong/invalid (harus 422) dan dry_run; jangan ubah data nyata untuk tes.

4. KUNCI FIREBASE UNTUK PUSH NOTIFIKASI (FCM)
- Helper push FCM di server sudah ada, tetapi belum bisa mengirim karena file Firebase Service Account JSON belum dipasang.
- Pandu saya menaruh file itu di server di luar folder publik pada path yang sudah disiapkan, permission 640, owner yang benar. File itu jangan dimasukkan ke GitHub dan jangan dikirim lewat chat.
- Setelah terpasang, tes kirim satu push percobaan ke satu perangkat uji saja, laporkan berhasil/gagalnya tanpa menampilkan isi kunci atau token.
- Kalau file belum saya sediakan, cukup laporkan langkah persis yang harus saya lakukan dan berhenti di situ, jangan mengarang kunci.

ATURAN UMUM
- Sekolah kami tidak ada SPP. Jangan tampilkan/aktifkan fitur SPP di mana pun.
- Jangan mengubah data nyata selain yang diminta di atas. Backup dulu sebelum mengubah skema database.
- Semua respons API JSON bersih, tanpa peringatan PHP di depan JSON.
- Keamanan: tanpa token 401, peran salah 403, data invalid 422.
- Jangan menampilkan kata sandi, token, nomor HP pribadi, atau isi kunci Firebase di laporan.

LAPORAN AKHIR (format ini saja)
1. HP orang tua/wali: sudah keluar di API atau masih kosong, berapa siswa terisi per kelas.
2. Orang tua: endpoint /parent/* hasil tes (anak sendiri 200, anak orang lain 403, peran lain 403, izin kosong 422) + username akun contoh.
3. API alat admin: pengumuman kelas/kenaikan/impor hasil tes 422 + dry_run.
4. Firebase: sudah terpasang dan tes push berhasil/gagal, atau langkah yang masih harus saya lakukan.
5. Endpoint yang diubah/ditambah, bila ada.
```
