# Prompt Antigravity Lanjutan — Syafiiyah Mobile

Salin semua teks di dalam kotak ini, tempel ke Antigravity.
Detail lengkap + papan komunikasi: `API_REQUEST.md` di repo.

```text
Kita berkomunikasi lewat API_REQUEST.md di repo Syafiiyah-mobil.
Aturan main:
1. Kerjakan HANYA butir BELUM di API_REQUEST.md. Yang sudah
   terbukti selesai sudah dihapus dari daftar; jangan buat ulang
   (contoh GET /osis sudah selesai, jangan dikerjakan lagi).
2. Selesai mengerjakan, tulis laporan di bagian LAPORAN
   ANTIGRAVITY di API_REQUEST.md: tanggal, nomor butir,
   endpoint yang dibuat/diubah, contoh respons JSON.
   JANGAN tulis kata sandi/token/kunci di laporan/file.
3. Icol akan cek live: login akun berhak berhasil + field yang
   dibutuhkan aplikasi keluar + peran/relasi salah ditolak 403
   + tanpa token 401. Yang terbukti dihapus Icol dari daftar.
   Yang baru rutenya ada tapi belum terbukti tetap tinggal
   ditandai BELUM TERBUKTI.
4. Sediakan 1 akun uji per peran yang dibutuhkan (admin, guru
   pamong, peserta PPL, kepala sekolah, orang tua, siswa OSIS
   + siswa bukan OSIS). Kata sandi jangan ditulis di file;
   Sandi menyerahkannya terpisah ke Icol.

ATURAN SINERGI ICOL <-> ANTIGRAVITY (wajib):
- Satu sumber data: server/website sekolah. Aplikasi tidak
  membuat data dobel; semua modul (PPL/OSIS/dll) membaca-
  menulis API yang sama dengan website.
- Pembagian kerja: Antigravity = server/API/data akurat +
  laporan hasil di MD. Icol = aplikasi/fitur + solusi
  kebutuhan aplikasi + cek live + hapus butir terbukti.
- Alur tiap putaran: Icol tulis kebutuhan bernomor ->
  Antigravity kerjakan -> Antigravity tulis LAPORAN
  (tanggal, butir, endpoint, field, contoh respons tanpa
  kredensial, akun uji peran) -> Icol tes positif + 403 ->
  terbukti dihapus, belum terbukti ditulis persis kurangnya
  apa. Ulangi sampai daftar BELUM kosong.
- Larangan: jangan buat endpoint/data duplikat nama lain
  tanpa lapor; jangan ubah field yang aplikasi pakai tanpa
  catat di MD; jangan hapus butir sendiri sebelum Icol
  membuktikan; jangan tulis kata sandi/token di MD.
- Target akhir NIHIL: MD hanya berisi status NIHIL/SELESAI
  bila semua API + fitur terbukti. Selama belum, hanya
  butir belum yang tinggal.

STATUS SEKARANG (cek live Icol 2026-12-19):
- Belum ada: 1 data HP orang tua/wali kosong, 2 photo_url
  siswa API admin, 10 PPL sebagian, 11 modul OSIS + penanda.
- Rute ada BELUM TERBUKTI (buktikan jalur positifnya):
  3 pengumuman/agenda bersasaran, 4 promote, 5 impor CSV,
  6 tes push channel syafiiyah_default_v11, 7 /parent/*,
  8 Titip KBM + notifikasi pengganti, 9 ganti username.

PRIORITAS PPL (butir 10) — PPL harus benar-benar berfungsi,
sinkron dashboard PPL website yang sudah ada, JANGAN buat
data PPL terpisah. Aplikasi sudah siap hub per peran + menu
otomatis Guru Pamong + sertifikat terkunci persetujuan.
Rute ADA belum terbukti: GET /ppl/dashboard,
GET /ppl/attendance, POST /ppl/attendance/check-in.
Rute BELUM ADA, buat baru:
- GET /ppl/participants?status=&q=
- GET /ppl/schedule, GET/POST /ppl/journals
  {week_label,activities,reflection,obstacles}
- GET /ppl/documents, GET /ppl/reports, POST /ppl/documents
  multipart {type:rpp|tugas|materi|laporan|dokumentasi,
  title,description,file}
- GET /ppl/guidance, GET /ppl/assessment, GET /ppl/certificate
- TUGAS PPL GURU PAMONG: GET /ppl/tasks (peserta),
  GET/POST /ppl/participants/{id}/tasks {title,description,
  deadline} hanya pamong peserta itu (403 pamong lain),
  PUT/DELETE /ppl/tasks/{id} pamong pembuat,
  POST /ppl/tasks/{id}/submit multipart {note,file} peserta
  sasaran, POST /ppl/participants/{id}/tasks/{taskId}/grade
  {score,note} pamong. Item: id,participant_id,title,
  description,deadline,status,submitted_at,submission_note,
  submission_file_url,score,grade_note. Notifikasi dua arah
  channel syafiiyah_default_v11: tugas baru ke peserta,
  pengumpulan ke pamong, nilai ke peserta.
- GET /ppl/participants/{id}/<modul> untuk pamong/kepsek/admin
  (pamong peserta lain WAJIB 403)
- POST /ppl/participants/{id}/guidance {topic,note} dan
  /assessment {aspect,score,note} hanya pamong peserta itu/
  kepsek, push channel syafiiyah_default_v11 ke peserta
- Admin POST/PUT/DELETE /admin/ppl/participants[/{id}] +
  POST /admin/ppl/participants/{id}/mentor {mentor_teacher_id}
- Penanda /auth/me: peserta role "ppl" + ppl_participant_id;
  guru pamong is_ppl_mentor:true + ppl_mentee_count +
  ppl_pending_count + is_new_ppl_mentor saat baru ditunjuk.
  Saat admin menunjuk pamong: push "Anda ditunjuk sebagai
  Guru Pamong" channel syafiiyah_default_v11 + notifikasi
  in-app, balas notification_sent.
- SERTIFIKAT TERKUNCI PERSETUJUAN (wajib): masa PPL selesai +
  jurnal lengkap + laporan lengkap -> guru pamong menilai +
  menyetujui kelulusan -> kepala sekolah mengesahkan -> baru
  peserta bisa melihat/mencetak/mengunduh.
  POST /ppl/participants/{id}/certificate/mentor-approval
  {note} hanya pamong peserta itu, WAJIB 422 bila syarat
  belum lengkap. POST .../certificate/principal-approval
  {note} hanya kepala sekolah, WAJIB 422 bila pamong belum
  menyetujui. GET /ppl/certificate membalas checklist +
  certificate_status (locked|waiting_mentor|
  waiting_principal|approved|issued), mentor_approved_at,
  principal_approved_at, dan certificate_url HANYA sesudah
  pengesahan kepsek (sebelum itu null).
- BYPASS RESMI PENGESAHAN (kepsek sibuk, bukan diam-diam):
  kepsek mendelegasikan ke pamong/admin: POST
  /ppl/participants/{id}/certificate/delegate
  {delegate_user_id,note} dan/atau POST
  /ppl/certificate/delegation, cabut DELETE endpoint sama,
  hanya kepsek. Penerima delegasi mengesahkan atas nama
  kepsek: POST .../certificate/delegated-approval {note},
  WAJIB 403 tanpa delegasi aktif, 422 pamong belum setuju,
  push syafiiyah_default_v11 ke peserta + kepsek.
  Pamong bisa mengajukan bypass: POST
  .../certificate/bypass-request {reason} alasan wajib,
  audit log + push ke kepsek; kepsek memutuskan POST
  .../certificate/bypass-approval {decision:approve|reject,
  note} (approve = delegasi ke pamong pemohon). Pengajuan
  bypass saja TIDAK membuka sertifikat. Field:
  certificate_approval_delegated, principal_delegated_to
  (+_name), delegated_approved_at, endorsed_via_delegation,
  endorsed_by_name, certificate_bypass_status/reason.
  Di sertifikat tertulis "Disahkan atas delegasi Kepala
  Sekolah oleh ...".
- SERTIFIKAT PDF + QR + TANDA TANGAN BASAH (dua-duanya):
  PDF A4 landscape premium hijau-emas background SAMA
  pratinjau aplikasi (gradasi krem-hijau, geometri Islami
  halus, gelombang emas, watermark logo, bingkai ganda,
  kop pondok+SMK dua logo BESAR jelas (±80/842 lebar sertifikat, jangan kecil), nama besar, kampus/jurusan,
  masa PPL, mapel/kelas, pamong, nilai+predikat, nomor
  sertifikat unik, blok tanda tangan kepsek, QR + kode
  verifikasi). PDF/certificate_url hanya sesudah gerbang
  terbuka. Unggah tanda tangan basah kepsek resmi PNG
  transparan hanya admin/kepsek (POST
  /admin/principal-signature multipart {file,
  principal_name}), simpan aman; JANGAN palsukan tanda
  tangan. QR mengarah halaman validasi website publik
  keren: GET https://smksalafiyahsyafiiyah.sch.id/
  validasi-sertifikat/{token} token acak tak bisa ditebak
  + bisa dicabut; halaman premium background sama: status
  VALID besar, nama, kampus/jurusan, masa PPL, mapel/kelas,
  pamong, nilai/predikat, nomor, tanggal terbit, disahkan
  siapa/delegasi. Kode salah/dicabut: TIDAK VALID tanpa
  bocorkan data lain; tanpa login, rate-limit, noindex.
  Field terbit: certificate_number, verification_code,
  verification_url, qr_payload, signature_url,
  principal_name, certificate_issued_at, certificate_url.
Field peserta: id,name,university,major,mentor_teacher_id,
mentor_teacher_name,subject_name,class_name,schedule_text,
start_date,end_date,status,progress_percent,photo_url,
period_completed,journals_completed,report_completed,
assessment_completed,certificate_status,mentor_approved_at,
principal_approved_at,certificate_approval_delegated,
principal_delegated_to_name,delegated_approved_at,
endorsed_via_delegation,endorsed_by_name,
certificate_bypass_status,certificate_bypass_reason,
certificate_number,verification_code,verification_url,
qr_payload,signature_url,principal_name,
certificate_issued_at,certificate_url.
Keamanan: peserta hanya datanya, pamong hanya bimbingannya,
kepsek semua, siswa/orang tua hanya daftar aktif tanpa
HP/email/modul pribadi.
Urutan kerja: 1 penanda /auth/me + buktikan dashboard/
attendance/check-in, 2 participants + admin CRUD +
penunjukan pamong, 3 modul peserta + tugas pamong, 4 persetujuan
sertifikat + delegasi/bypass + PDF/QR validasi/tanda
tangan, 5 tes positif tiap peran + 403, lalu laporan.

BUTIR LAIN (detail API_REQUEST.md):
1. Isi HP orang tua/wali dari data sah, laporkan per kelas.
2. photo_url absolut di GET /admin/students.
3. Pengumuman audience semua|guru|siswa|kelas|orang_tua +
   category pengumuman|berita + agenda audience + push
   hanya sasaran.
4. POST /admin/classes/promote transaksi+audit+dry_run.
5. POST /admin/users/import validasi+transaksi+dry_run.
6. POST /admin/notifications/test hanya pengguna sasaran,
   channel syafiiyah_default_v11, balas {sent,failed,devices}.
7. /parent/* anak sendiri 200, anak orang lain 403.
8. Titip KBM: GET daftar + teachers:[{id,name}], POST valid,
   push wajib ke guru pengganti, balas notification_sent.
   Tes Wahyu menitip ke Reni disetujui Sandi.
9. Ganti username: POST /auth/credentials kata sandi wajib,
   unik 422, semua peran, login lama gagal baru berhasil.
11. OSIS: penanda is_osis + osis_role di /auth/me, CRUD
    pengurus + push penunjukan, GET /osis/members,
    GET/POST /osis/programs|agenda|announcements|
    documentation, siswa bukan OSIS 403. GET /osis yang
    sudah ada jangan diubah/dibuat ulang.

12. KESATUAN WEB-ANDROID (wajib, perintah Sandi): sertifikat
    PPL dan kartu pelajar di website dan Android SAMA PERSIS,
    satu kesatuan terpadu mengikuti desain aplikasi Icol.
    Template web tampil+cetak PDF/PNG samakan aplikasi:
    background, hijau-emas, kop, logo BESAR (SMK ±80/842,
    pondok lebar ±132x80), susunan, QR, tanda tangan basah
    kepsek, nomor/kode, data satu sumber server sama.
    Kartu pelajar web depan-belakang sama v12 aplikasi
    (pita KARTU PELAJAR, kop NPSN+website, logo, foto, QR,
    blok tanda tangan, ekspor PDF/PNG ukuran KTP 1011x638).
    Sertifikat web sama pratinjau aplikasi + validasi QR.
    BUKTI WAJIB: lapor screenshot web vs aplikasi
    berdampingan (sertifikat, kartu depan, kartu belakang,
    validasi) di LAPORAN ANTIGRAVITY; Icol cek kesamaan
    sebelum butir dihapus. Belum sama = tetap dicatat.

ATURAN: tidak ada SPP. Backup sebelum ubah skema. Jangan
ubah data nyata untuk tes (POST invalid/dry_run/akun contoh).
JSON bersih, 401/403/404/422 benar.

LAPORAN AKHIR: tulis di bagian LAPORAN ANTIGRAVITY di
API_REQUEST.md, nomor sama 1-12, status + bukti tesnya.
```
