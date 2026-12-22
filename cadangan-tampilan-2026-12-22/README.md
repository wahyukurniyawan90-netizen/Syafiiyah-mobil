# Cadangan Tampilan 2026-12-22

Keputusan Sandi 2026-12-22: versi di laptopnya yang seperti tadi pagi
dijadikan master. Perubahan tampilan pagi ini tidak masuk master,
disimpan di folder ini saja sebagai cadangan.

## Isi paket

- `lib/screens/teacher_dashboard.dart` — dashboard guru diperkaya:
  header lengkung cekung halus, kartu LIVE soft kecil, background
  gradasi mint-krem bercorak khatam samar, ikon gradasi satu keluarga.
- `lib/screens/principal_dashboard.dart` — dashboard kepala sekolah
  memakai header yang sama.
- `lib/screens/home_dashboard_screen.dart` — tile Layanan gradasi.
- `lib/screens/main_shell.dart` — menu bawah 5 tab sama rata
  (Beranda, Jadwal, Mengajar, Notifikasi, Profil), ikon aktif
  melayang dalam lingkaran putih-emas di cekungan bar, transisi cair.
- `lib/widgets/premium_form.dart` — pembaca foto profil guru
  (`PersonAvatar` membaca foto bersarang di `teacher`).
- `lib/core/app_tour.dart` — teks tour disesuaikan menu bawah 5 tab.

## Cara mengembalikan

Salin file dari folder ini ke path aslinya, contoh:

```
cp cadangan-tampilan-2026-12-22/lib/screens/teacher_dashboard.dart lib/screens/
cp cadangan-tampilan-2026-12-22/lib/screens/main_shell.dart lib/screens/
```

Lalu build dan install seperti biasa. Master aplikasi tidak berubah
selama file di folder ini tidak disalin keluar.
