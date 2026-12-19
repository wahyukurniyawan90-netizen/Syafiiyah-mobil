# Prompt Antigravity Lanjutan — Syafiiyah Mobile

Cara utama sekarang: kotak surat GitHub. Sandi cukup bilang ke
Antigravity: "Antigravity, pull repo Syafiiyah-mobil, baca
KOMUNIKASI_ICOL_ANTIGRAVITY.md dan ANTIGRAVITY_INBOX.md,
kerjakan tugas berstatus BARU, tulis laporanmu di
ANTIGRAVITY_OUTBOX.md, lalu commit dan push laporanmu."
Teks di kotak ini hanya cadangan bila kotak surat belum ter-push.
Detail lengkap: `API_REQUEST.md`. Yang sudah terbukti selesai
sudah dihapus dari daftar ini; hanya yang belum yang tinggal.

```text
Kita berkomunikasi lewat API_REQUEST.md di repo Syafiiyah-mobil.
Aturan main:
1. Kerjakan HANYA tugas BARU di ANTIGRAVITY_INBOX.md / butir
   BELUM di API_REQUEST.md. Yang sudah terbukti selesai sudah
   dihapus dari daftar; jangan buat ulang.
2. Selesai mengerjakan, tulis laporan di ANTIGRAVITY_OUTBOX.md
   (format di file itu): tanggal, nomor tugas/butir, endpoint
   yang dibuat/diubah, contoh respons JSON, bukti tes.
   Ubah status tugas di INBOX jadi Laporan, commit + push.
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

STATUS SEKARANG (laporan Antigravity head `4818758` +
Icol Bridge 2026-12-19 14:42 WIB; cek live Icol tanpa
kredensial 14:47 WIB semua rute terkait 401 JSON,
`GET /osis` 200 JSON; positif + 403 BELUM dibuktikan
Icol sendiri — tidak ada butir dihapus):
- T-03 pengumuman/agenda bersasaran, T-04 promote
  dry_run, T-05 impor CSV dry_run, T-07 keamanan
  /parent/*, T-09 ganti username: dilaporkan teruji,
  status Laporan, menunggu tes positif Icol. Jangan
  kerjakan ulang; sediakan akun uji per peran bila Icol
  minta (kata sandi jangan di file).
- T-06 tes push: SEBAGIAN terbukti — notifikasi masuk
  HP Sandi, tetapi HP belum install aplikasi terbaru,
  jadi channel syafiiyah_default_v11 + bunyi vokal
  terbaru BELUM terbukti. Jangan hapus butir 6; tes
  ulang hanya ke akun wali kelas Sandi sesudah ia
  install versi terbaru, jangan ke semua orang.
- Dilaporkan jadi sebelumnya, buktikan positif + 403:
  1 data orang tua (rute ada, HP 0/58 menunggu guru),
  2 photo_url admin, 8 Titip KBM + push, 10 PPL lengkap
  + sertifikat/delegasi/validasi QR, 11 OSIS penanda +
  modul, 12 sertifikat jarak aman + nama pondok emas
  (kartu pelajar web v12 + screenshot berdampingan belum).

PRIORITAS PPL (butir 10) — PPL harus benar-benar berfungsi,
sinkron dashboard PPL website yang sudah ada, JANGAN buat
data PPL terpisah. Aplikasi sudah siap hub per peran + menu
otomatis Guru Pamong + sertifikat terkunci persetujuan.
Rute ADA belum terbukti (cek live Icol 2026-12-19 tanpa
kredensial, 401 JSON): GET /ppl/dashboard,
GET /ppl/participants, GET /osis/members,
GET /teacher/kbm-delegations, GET /admin/students.
GET /homeroom/parent-contacts 401 JSON (rute ADA,
positif + 403 belum terbukti). Halaman validasi token VALID belum terbukti.
Rute BELUM ADA/belum positif, buat/buktikan:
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
  verifikasi).
  JARAK AMAN WAJIB: logo tetap BESAR tapi tidak menyentuh
  garis bingkai oranye/hijau; isi di area aman dalam
  bingkai (kanvas 842x595: bingkai luar 14, dalam 22, isi
  padding 64/36/64/34); tulisan pojok bawah (kode
  verifikasi, delegasi) di dalam area aman, tidak
  menyentuh garis/tidak terpotong. Nama pondok di kop BESAR gradasi emas premium (tegak kapital, seimbang nama SMK, tetap terbaca; perintah Sandi 2026-12-19), web/PDF sama persis. Berlaku PDF web +
  Android sama persis.
  PDF/certificate_url hanya sesudah gerbang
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
  siapa/delegasi. Tanpa login, rate-limit, noindex, token
  bisa dicabut.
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
1. Data orang tua/wali (butir 1 API_REQUEST.md): isi HP dari
   data sah per kelas + buat endpoint wali kelas mengisi
   sendiri: GET /homeroom/parent-contacts,
   PUT /homeroom/students/{id}/parent-contact (wali kelasnya
   saja, kelas lain 403, validasi WA 08->628 baku, audit siapa
   mengubah), POST .../parent-contact/contacted (terakhir
   dihubungi+catatan), POST /parent/children/{id}/
   parent-contact-proposal (orang tua usul ubah, anak lain
   403), GET /homeroom/parent-contact-proposals + POST
   .../{id}/decision approved|rejected (approved baru data
   resmi berubah). Nomor WA jangan bocor ke siswa/orang tua
   lain/guru bukan wali. ATURAN SANDI: data kosong 0/58
   karena guru belum upload, bukan error, jangan karang nomor;
   siswa jangan bisa hapus/edit data orang tua (WAJIB 403
   semua endpoint data orang tua + DELETE); orang tua tidak
   bisa hapus/ubah langsung, hanya usul anaknya; wali kelas
   lain/guru biasa 403; admin isi/edit semua; hapus hanya
   admin + konfirmasi + audit; audit siapa mengubah wajib. Aplikasi menu Lengkapi Data Orang
   Tua + Usul Ubah Data sudah siap menunggu endpoint ini.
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
    documentation, siswa bukan OSIS 403.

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
  JARAK AMAN WAJIB: logo tetap BESAR tapi tidak menyentuh
  garis bingkai oranye/hijau; isi di area aman dalam
  bingkai (kanvas 842x595: bingkai luar 14, dalam 22, isi
  padding 64/36/64/34); tulisan pojok bawah (kode
  verifikasi, delegasi) di dalam area aman, tidak
  menyentuh garis/tidak terpotong. Nama pondok di kop BESAR gradasi emas premium (tegak kapital, seimbang nama SMK, tetap terbaca; perintah Sandi 2026-12-19), web/PDF sama persis. Berlaku PDF web +
  Android sama persis.
    BUKTI WAJIB: lapor screenshot web vs aplikasi
    berdampingan (sertifikat, kartu depan, kartu belakang,
    validasi) di LAPORAN ANTIGRAVITY; Icol cek kesamaan
    sebelum butir dihapus. Belum sama = tetap dicatat.

ATURAN: tidak ada SPP. Backup sebelum ubah skema. Jangan
ubah data nyata untuk tes (POST invalid/dry_run/akun contoh).
JSON bersih, 401/403/404/422 benar.

LAPORAN AKHIR: tulis di ANTIGRAVITY_OUTBOX.md, nomor tugas/
butir sama, status + bukti tesnya, lalu commit + push.
```
