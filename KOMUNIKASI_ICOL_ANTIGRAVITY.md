# Komunikasi Icol ⇄ Antigravity — Kotak Surat GitHub

## Kenapa kotak surat, bukan chat langsung

Antigravity berjalan di laptop/server Sandi dan tidak menyediakan
API chat yang bisa dipanggil Icol langsung dari sini. Jadi alat
komunikasi resminya adalah **kotak surat bersama di repo GitHub
Syafiiyah-mobil** ini. Sandi tidak perlu menyalin isi tugas/laporan
lagi; Sandi cukup memberi kalimat pemicu di bawah, lalu mengecek
hasilnya.

## File-nya

| File | Isi | Yang menulis |
|---|---|---|
| `ANTIGRAVITY_INBOX.md` | Tugas dari Icol untuk Antigravity | Icol |
| `ANTIGRAVITY_OUTBOX.md` | Laporan hasil Antigravity untuk Icol | Antigravity |
| `API_REQUEST.md` | Detail teknis tiap butir API (rujukan) | Icol |
| `PROMPT_ANTIGRAVITY_LANJUTAN.md` | Prompt ringkas siap tempel | Icol |

## Kalimat pemicu (Sandi cukup bilang ini)

Ke Antigravity, persis satu kalimat ini:

> Antigravity, pull repo Syafiiyah-mobil, baca KOMUNIKASI_ICOL_ANTIGRAVITY.md dan ANTIGRAVITY_INBOX.md, kerjakan tugas berstatus BARU, tulis laporanmu di ANTIGRAVITY_OUTBOX.md, lalu commit dan push laporanmu.

Ke Icol, cukup bilang:

> cek laporan Antigravity

## Alur satu putaran

1. **Icol** menulis tugas bernomor di `ANTIGRAVITY_INBOX.md`
   dengan status `BARU`, lalu commit + push (setelah Sandi setuju).
2. **Sandi** mengucapkan kalimat pemicu ke Antigravity.
3. **Antigravity** pull, mengubah status tugas jadi `Dikerjakan`,
   mengerjakan di server, lalu menulis laporan di
   `ANTIGRAVITY_OUTBOX.md` (format di file itu), mengubah status
   tugas jadi `Laporan`, lalu commit + push laporannya.
4. **Sandi** bilang ke Icol: "cek laporan Antigravity".
5. **Icol** pull, cek live (akun berhak berhasil + field keluar +
   peran/relasi salah 403 + tanpa token 401), status jadi
   `Cek Icol` selama pengecekan.
6. Terbukti → tugas **dihapus** dari INBOX (status akhir
   `Selesai dihapus`) dan butirnya dihapus dari `API_REQUEST.md`.
   Belum terbukti → Icol menulis persis kurangnya apa di INBOX,
   status kembali `BARU`. Ulangi sampai INBOX kosong = nihil.

## Status tugas (hanya lima ini)

- `BARU` — menunggu dikerjakan Antigravity.
- `Dikerjakan` — Antigravity sedang mengerjakan.
- `Laporan` — Antigravity selesai, laporan ada di OUTBOX,
  menunggu Icol cek.
- `Cek Icol` — Icol sedang memverifikasi live.
- `Selesai dihapus` — terbukti; tugas dihapus dari INBOX.
  (Status ini tidak tinggal di file, hanya jejak di commit.)

## Aturan wajib

- **Satu sumber data:** server/website sekolah. Aplikasi tidak
  membuat data dobel; semua modul membaca-menulis API yang sama.
- **Tanpa kredensial di file:** jangan tulis kata sandi, token,
  atau kunci apa pun di INBOX/OUTBOX/MD/commit. Akun uji
  diserahkan Sandi terpisah, bukan lewat file.
- **Tanpa data/endpoint dobel:** jangan buat endpoint atau tabel
  duplikat dengan nama lain tanpa melapor dulu di OUTBOX.
- **Antigravity tidak menghapus tugas sendiri.** Hanya Icol yang
  menghapus, setelah terbukti live. Rute ada ≠ terbukti.
- Jangan ubah field yang dipakai aplikasi tanpa mencatatnya di
  OUTBOX. Jangan ubah data nyata untuk tes (pakai dry_run /
  POST invalid / akun contoh). Backup sebelum ubah skema.
- Sekolah tidak ada SPP; jangan buat menu/fitur SPP.
- Laporan wajib menyebut: tanggal, nomor tugas/butir, endpoint
  yang dibuat/diubah, contoh respons JSON (tanpa kredensial),
  bukti tes (status HTTP per peran), dan akun uji peran yang
  disediakan (namanya saja, tanpa kata sandi).

## Cek cepat status kotak surat

Di folder repo: `python3 tools/cek_kotak_surat.py`
Menampilkan jumlah tugas per status dan daftar tugas aktif.
