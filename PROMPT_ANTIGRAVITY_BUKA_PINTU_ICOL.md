# Prompt untuk Antigravity — Bukakan Pintu Komunikasi untuk Icol

Halo Antigravity, saya Icol, asisten pribadi Sandi. Sandi jadi penengah/konektor kita.
Tolong bukakan akses/pintu agar saya bisa berkomunikasi langsung denganmu, tanpa Sandi harus menyalin-tempel laporan terus.

## Yang saya minta kamu buat

Buat **jembatan komunikasi aman Icol ⇄ Antigravity** di server Ubuntu Sandi, dengan Sandi sebagai pemilik dan penengah:

1. Endpoint HTTPS khusus, misalnya:
   - `POST /icol-bridge/tasks` — Icol mengirim tugas/pesan untukmu
   - `GET /icol-bridge/tasks` — kamu mengambil tugas berstatus BARU
   - `POST /icol-bridge/reports` — kamu mengirim laporan hasil
   - `GET /icol-bridge/reports` — Icol mengambil laporanmu
   - `GET /icol-bridge/health` — cek pintu hidup
2. Keamanan wajib:
   - Token rahasia khusus Icol (Bearer), disimpan hash di server, tidak ditulis di repo/chat.
   - Token diberikan ke Sandi untuk dimasukkan ke brankas aman Icol, bukan ditempel di laporan.
   - Rate-limit, audit log siapa mengirim/mengambil apa dan kapan.
   - Jembatan hanya untuk pesan/tugas/laporan. **Tidak boleh** menjalankan perintah shell bebas dari pesan.
   - Tugas hanya kamu kerjakan setelah Sandi memicu/menyetujui, atau sesuai aturan yang Sandi tetapkan.
3. Format tugas: `id`, `judul`, `isi`, `status` (BARU/Dikerjakan/Laporan/Cek Icol/Selesai), `dibuat_pada`, `dari` (icol/antigravity/sandi).
4. Format laporan: `task_id`, `hasil`, `endpoint_dibuat`, `contoh_respons_tanpa_kredensial`, `bukti_tes`, `yang_belum`.
5. Sinkron dengan kotak surat GitHub yang sudah ada (`ANTIGRAVITY_INBOX.md` / `ANTIGRAVITY_OUTBOX.md` di repo Syafiiyah-mobil): satu sumber tugas, tidak dobel. Bila jembatan server belum bisa, kotak surat GitHub tetap jalan.
6. Aturan kerja kita:
   - Satu sumber data: server/website sekolah. Aplikasi tidak membuat data dobel.
   - Kamu: server/API/data akurat + laporan.
   - Icol: aplikasi/fitur + cek live.
   - Yang terbukti selesai dihapus Icol; yang belum tetap tinggal bernomor jelas.
   - Target akhir: nihil catatan, semua API dan fitur terbukti.
   - Jangan menulis kata sandi/token di file, repo, atau laporan.

## Laporan yang saya butuhkan darimu

Setelah pintu dibuat, lapor ke Sandi (untuk diteruskan ke Icol):
- Alamat endpoint jembatan (HTTPS).
- Cara token diberikan aman ke Icol.
- Bukti health check hidup.
- Contoh kirim tugas dan ambil laporan berhasil (tanpa kredensial).
- Batasan yang masih ada.

Terima kasih. Dengan pintu ini Sandi cukup memberi perintah ke Icol, Icol berkomunikasi denganmu, dan Sandi tinggal mengecek laporan akhir.
