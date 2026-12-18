# Prompt Antigravity Lanjutan — Syafiiyah Mobile

Salin semua teks di dalam kotak ini, tempel ke Antigravity.

```text
Lanjutkan pekerjaan API Syafiiyah Mobile. API wali kelas dan admin sebelumnya sudah dicek Icol dan hampir semua sesuai/hidup. Jangan buat ulang endpoint yang sudah ada. Kerjakan hanya hal yang masih kurang ini:

1. DATA HP ORANG TUA / WALI + FOTO SISWA (tinggal isi data)
- Field parent_phone/guardian_phone/guardian_relation sudah keluar di API dan validasi nomor HP sudah ada; datanya masih kosong semua (TKJ X 0/12, XI 0/16, XII 0/10). Bantu operator/admin mengisinya dari data sekolah yang sah, jangan mengarang nomor. Laporkan berapa terisi per kelas.
- Foto siswa belum keluar di /admin/students (tanpa photo_url) sehingga kartu cetak massal masih ikon orang. Keluarkan photo_url absolut di /admin/students + detail siswa admin seperti di /homeroom/students.

2. PERAN ORANG TUA / WALI MURID (detail lengkap di API_REQUEST.md bagian 2)
- Dashboard Orang Tua di aplikasi sudah jadi dan tersambung API /parent/*; tinggal servernya. Admin juga sudah bisa membuat akun Orang Tua + memilih anak terhubung (role orang_tua + child_ids) dari aplikasi.
- Buat peran orang_tua, tabel penghubung parent_students (satu akun bisa 1+ anak, ada relation ayah/ibu/wali), POST/PUT /admin/users menerima role orang_tua + child_ids valid (422 bila id siswa tidak ada), no. HP orang tua wajib 9-15 digit.
- Endpoint khusus orang tua: GET /parent/children, /parent/children/{id}/summary, /attendance, /schedule, /grades, /tasks, /permissions (GET+POST ajukan izin type izin|sakit + date + reason, status menunggu, masuk antrean persetujuan wali kelas), GET /parent/announcements.
- KEAMANAN PALING PENTING: orang tua hanya boleh membuka data anak yang terhubung ke akunnya. Anak orang lain harus 403, tanpa token 401, peran lain 403, POST izin kosong 422. Orang tua tidak bisa mengubah nilai/kehadiran/data resmi.
- Buat 1 akun orang tua contoh terhubung 1 anak untuk tes Icol; laporkan username-nya saja, kata sandi jangan ditulis di laporan/file/chat (Sandi yang menyampaikan ke Icol).
- Push FCM ke orang tua (anak alpa, izin disetujui/ditolak, pengumuman orang tua/kelas) isi push jangan memuat nilai rinci/alasan izin lengkap.

3. API ALAT ADMIN BARU (detail lengkap di API_REQUEST.md bagian 2)
- Pengumuman per kelas: POST /admin/announcements audience=kelas + class_id wajib valid, hanya tampil/push ke kelas itu.
- Kenaikan kelas: POST /admin/classes/promote {from_class_id,to_class_id,academic_year} transaksi + audit log + dry_run untuk pratinjau tanpa mengubah data.
- Impor akun CSV: POST /admin/users/import {role,rows[]} validasi per baris, transaksi (ada error = tidak ada akun dibuat), kata sandi awal acak dari server + wajib ganti, dry_run untuk cek.
- Tes push per pengguna: POST /admin/notifications/test {user_id atau username,title,body} khusus admin, kirim FCM channel syafiiyah_default_v10 HANYA ke perangkat pengguna itu (tanpa membuat pengumuman), balas {sent,failed,devices} tanpa nilai token, audit log. GET /devices tambah has_fcm_token + fcm_token_updated_at (tanpa nilai token); GET /admin/system keluarkan firebase_configured + jumlah device_tokens aktif.
- Tes aman hanya POST kosong/invalid (harus 422) dan dry_run; jangan ubah data nyata untuk tes.

ATURAN UMUM
- Sekolah kami tidak ada SPP. Jangan tampilkan/aktifkan fitur SPP di mana pun.
- Jangan mengubah data nyata selain yang diminta di atas. Backup dulu sebelum mengubah skema database.
- Semua respons API JSON bersih, tanpa peringatan PHP di depan JSON.
- Keamanan: tanpa token 401, peran salah 403, data invalid 422.
- Jangan menampilkan kata sandi, token, nomor HP pribadi, atau isi kunci Firebase di laporan.

LAPORAN AKHIR (format ini saja)
1. HP orang tua/wali: berapa siswa terisi per kelas. Foto siswa: photo_url sudah keluar di /admin/students atau belum.
2. Orang tua: endpoint /parent/* hasil tes (anak sendiri 200, anak orang lain 403, peran lain 403, izin kosong 422) + username akun contoh.
3. API alat admin: pengumuman kelas/kenaikan/impor hasil tes 422 + dry_run.
4. Endpoint yang diubah/ditambah, bila ada.
```
