# Prompt Antigravity Lanjutan — Syafiiyah Mobile

Salin semua teks di dalam kotak ini, tempel ke Antigravity.

```text
Lanjutkan API Syafiiyah Mobile. Yang sudah sukses sudah dihapus
dari daftar. Kerjakan/verifikasi HANYA yang BELUM ini, jangan
buat ulang yang lain. Detail lengkap: API_REQUEST.md.

Cek Icol 2026-12-18 17.22 WIB: rute /parent/*,
POST /admin/notifications/test, POST /admin/classes/promote,
POST /admin/users/import sudah terdeteksi ada (401 JSON tanpa
token), tetapi jalur positifnya belum terverifikasi. Buktikan
semuanya, perbaiki bila belum sesuai.

1. BELUM — Isi data HP orang tua/wali dari data sekolah sah
   (sekarang kosong semua TKJ X 0/12, XI 0/16, XII 0/10;
   jangan mengarang nomor). Laporkan terisi per kelas.
2. BELUM — Keluarkan photo_url absolut di GET /admin/students
   + detail siswa admin (kartu cetak masih ikon orang).
3. BELUM terverifikasi — Pengumuman audience
   semua|guru|siswa|kelas(+class_id)|orang_tua, category
   pengumuman|berita, agenda audience, penyaringan per peran,
   push saat terbit hanya ke sasaran.
4. BELUM terverifikasi — POST /admin/classes/promote:
   transaksi + audit + dry_run tanpa mengubah data.
5. BELUM terverifikasi — POST /admin/users/import:
   validasi per baris + transaksi + dry_run + kata sandi acak.
6. BELUM terverifikasi — POST /admin/notifications/test
   khusus admin, push hanya ke pengguna sasaran, balas
   {sent,failed,devices} tanpa token. GET /devices tambah
   has_fcm_token + fcm_token_updated_at. GET /admin/system
   firebase_configured + jumlah device_tokens.
   SEMUA push server WAJIB channel_id syafiiyah_default_v11.
7. BELUM terverifikasi — /parent/* lengkap + keamanan:
   anak sendiri 200, anak orang lain 403, peran lain 403,
   tanpa token 401, izin kosong 422. Akun orang tua contoh 1,
   laporkan username saja (kata sandi jangan ditulis).

ATURAN: tidak ada SPP. Backup sebelum ubah skema. Tes hanya
POST invalid/dry_run, jangan ubah data nyata. JSON bersih,
401/403/422 benar. Jangan tampilkan kata sandi/token/kunci.

LAPORAN AKHIR (nomor sama 1-7): status tiap nomor
SELESAI/BELUM + bukti tesnya. Yang SELESAI akan dihapus Icol
dari API_REQUEST.md.
```
