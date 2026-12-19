# Papan Komunikasi Icol ⇄ Antigravity — API Syafiiyah-mobil

Terakhir dicek live Icol: **2026-12-19 12.15 WIB** (tanpa token,
tanpa mengubah data). File ini HANYA berisi pekerjaan yang
BELUM selesai. Yang sudah terbukti sukses sudah DIHAPUS dari
daftar kerja, supaya Sandi tidak bingung.

## Cara komunikasi Icol ⇄ Antigravity (aturan main)

1. **Antigravity** mengerjakan butir berstatus BELUM di bawah,
   satu per satu, urutan disarankan di tiap butir.
2. Selesai mengerjakan, Antigravity menulis laporan di bagian
   **LAPORAN ANTIGRAVITY** di file ini: tanggal, nomor butir,
   endpoint yang dibuat/diubah, dan contoh respons JSON
   (tanpa kata sandi/token/kunci apa pun).
3. **Icol** mengecek live hasil laporan itu: login akun berhak
   harus berhasil + field yang dibutuhkan aplikasi keluar +
   peran/relasi yang tidak berhak ditolak 403 + tanpa token 401.
4. Yang **terbukti** oleh Icol langsung **dihapus** dari daftar
   BELUM. Yang baru rutenya ada tetapi belum terbukti tetap
   tinggal, ditandai **BELUM TERBUKTI**.
5. Agar Icol bisa tes positif, Antigravity/Sandi menyediakan
   **1 akun uji per peran** yang dibutuhkan butir itu (admin,
   guru pamong, peserta PPL, kepala sekolah, orang tua, siswa
   OSIS + siswa bukan OSIS). Kata sandi akun uji JANGAN ditulis
   di file ini/laporan; Sandi menyerahkannya terpisah ke Icol.
6. Jangan buat ulang yang tidak ada di daftar ini. Sekolah
   tidak ada SPP. Backup sebelum ubah skema. Jangan ubah data
   nyata untuk tes (POST invalid/dry_run/akun contoh saja).
   Respons JSON bersih; 401 tanpa token, 403 peran salah,
   404 tidak ada, 422 data invalid.

## Aturan sinergi Icol ⇄ Antigravity (wajib, perintah Sandi)

- **Satu sumber data:** server/website sekolah. Aplikasi TIDAK
  membuat data dobel; semua modul (PPL, OSIS, orang tua, dll)
  membaca-menulis API yang sama dengan website.
- **Pembagian kerja:** Antigravity = server/API/data akurat
  sesuai server + laporan hasil di MD ini. Icol = aplikasi/
  fitur + solusi kebutuhan aplikasi + cek live + menghapus
  butir yang terbukti. Saling sinergi, tidak tumpang tindih.
- **Alur tiap putaran:** Icol tulis kebutuhan bernomor →
  Antigravity kerjakan → Antigravity tulis LAPORAN (tanggal,
  butir, endpoint, field, contoh respons tanpa kredensial,
  akun uji peran yang disediakan) → Icol tes positif + 403 →
  terbukti dihapus, belum terbukti ditulis persis kurangnya
  apa. Ulangi sampai daftar BELUM kosong.
- **Larangan:** jangan buat endpoint/data duplikat dengan nama
  lain tanpa lapor di MD; jangan ubah field yang aplikasi
  pakai tanpa catat di MD; jangan hapus butir sendiri sebelum
  Icol membuktikan; jangan tulis kata sandi/token di MD.
- **Target akhir NIHIL:** MD ini hanya berisi status
  NIHIL/SELESAI bila semua API + fitur terbukti berfungsi.
  Selama belum, hanya butir belum yang tinggal di daftar.

## Tabel status (ringkas untuk Sandi)

| No | Pekerjaan | Status |
|----|-----------|--------|
| 1 | Data HP orang tua/wali | ❌ Belum ada (database kosong) |
| 2 | `photo_url` siswa di API admin | ❌ Belum ada (field belum keluar) |
| 3 | Pengumuman/agenda bersasaran + Berita | ⚠️ Rute ada, BELUM TERBUKTI |
| 4 | Kenaikan kelas `promote` | ⚠️ Rute ada, BELUM TERBUKTI |
| 5 | Impor akun CSV | ⚠️ Rute ada, BELUM TERBUKTI |
| 6 | Tes push per pengguna + channel v11 | ⚠️ Rute ada, BELUM TERBUKTI |
| 7 | Orang tua `/parent/*` | ⚠️ Rute ada, BELUM TERBUKTI |
| 8 | Titip KBM + notifikasi pengganti | ⚠️ Rute ada, BELUM TERBUKTI |
| 9 | Ganti username semua akun | ⚠️ Rute ada, BELUM TERBUKTI |
| 10 | PPL sinkron dashboard website | ❌ Sebagian belum ada (rincian di butir 10) |
| 11 | Modul OSIS + penanda OSIS | ❌ Belum ada (GET /osis sudah selesai, dihapus) |
| 12 | Kesatuan web⇄Android sertifikat + kartu pelajar sama persis | ❌ Belum ada (template web samakan aplikasi) |

Selesai terbukti dan sudah dihapus dari daftar kerja:
`GET /osis` (portal_url, 9 divisions, announcements, events —
data asli, aplikasi sudah memakainya). Jangan dikerjakan ulang.

## Daftar BELUM (kerjakan/verifikasi hanya ini)

1. **❌ BELUM ADA — Data HP orang tua/wali masih kosong.**
   Field + validasi sudah ada; database kosong semua
   (TKJ X 0/12, XI 0/16, XII 0/10). Isi dari data sekolah yang
   sah (jangan mengarang nomor), laporkan terisi per kelas.
   Tombol WA/telepon wali aktif otomatis begitu terisi.
   Bukti selesai: Icol cek `/homeroom/students` HP terisi.

2. **❌ BELUM ADA — Foto siswa di API admin.**
   `GET /admin/students` belum mengeluarkan `photo_url`,
   kartu cetak masih ikon orang. Keluarkan `photo_url`
   absolut seperti `/homeroom/students` (+ detail siswa admin).
   Bukti selesai: akun admin Icol melihat `photo_url` terisi.

3. **⚠️ BELUM TERBUKTI — Pengumuman per kelas + Berita +
   sasaran orang tua + agenda bersasaran.**
   Rute ada (401 JSON tanpa token), jalur positif belum
   terbukti. Yang harus dibuktikan Antigravity (akun uji admin
   + 1 akun tiap sasaran): `POST /admin/announcements`
   menerima `audience: semua|guru|siswa|kelas|orang_tua`
   (`kelas` wajib `class_id` valid, 422 bila tidak) dan
   `category: pengumuman|berita`; daftar mengeluarkan
   `audience`+`class_id`+`class_name`+`category`.
   `POST /admin/agenda` menerima `audience`. Pembaca hanya
   menerima sasaran perannya. Saat terbit, push FCM channel
   `syafiiyah_default_v11` hanya ke sasaran.

4. **⚠️ BELUM TERBUKTI — Kenaikan kelas.**
   Rute `POST /admin/classes/promote` ada. Buktikan dengan
   akun admin: khusus admin, transaksi, audit log,
   `dry_run:true` membalas jumlah tanpa mengubah data,
   401/403/422 benar. Jangan ubah data nyata untuk tes.

5. **⚠️ BELUM TERBUKTI — Impor akun CSV.**
   Rute `POST /admin/users/import` ada. Buktikan akun admin:
   validasi per baris, transaksi (error = tidak ada akun
   dibuat), kata sandi awal acak server + wajib ganti,
   `dry_run:true`, 401/403/422 benar, maks 500 baris.

6. **⚠️ BELUM TERBUKTI — Tes push per pengguna + channel v11.**
   Rute `POST /admin/notifications/test` ada. Buktikan akun
   admin: `{user_id|username,title,body}`, push FCM channel
   **`syafiiyah_default_v11`** hanya ke perangkat pengguna
   itu, tanpa membuat pengumuman, balas `{sent,failed,devices}`
   tanpa nilai token, audit log, token UNREGISTERED
   dibersihkan. `GET /devices` tambah `has_fcm_token`+
   `fcm_token_updated_at` (tanpa nilai token).
   `GET /admin/system` keluarkan `firebase_configured` +
   jumlah `device_tokens` aktif. SEMUA push server wajib
   `channel_id: syafiiyah_default_v11`. Tes hanya ke akun
   wali kelas Sandi, jangan ke semua orang.

7. **⚠️ BELUM TERBUKTI — Peran Orang Tua `/parent/*`.**
   Rute ada: `GET /parent/children`,
   `.../{id}/summary|attendance|schedule|grades|tasks|
   permissions` (GET+POST izin), `GET /parent/announcements`.
   Buktikan (akun uji orang tua 1 + akun peran lain):
   peran `orang_tua`, tabel `parent_students` (1 akun 1+ anak
   + relation), `POST/PUT /admin/users` menerima
   `role:"orang_tua"`+`child_ids` valid, HP wajib, anak
   sendiri 200, **anak orang lain 403**, peran lain 403,
   tanpa token 401, POST izin kosong 422, izin masuk antrean
   wali kelas, push ke orang tua (alpa/izin/pengumuman, tanpa
   nilai rinci). Laporkan username akun contoh saja.

8. **⚠️ BELUM TERBUKTI — Titip KBM + notifikasi guru pengganti.**
   Aplikasi sudah ada tombol + form Titip KBM. Rute
   GET+POST `/teacher/kbm-delegations` ada (401 JSON), isi/
   bentuknya belum terbukti. Buktikan/perbaiki (akun uji
   2 guru):
   - `GET` membalas titip saya DAN titip masuk ke saya:
     `id, subject_name, class_name, date, start_time, end_time,
     substitute_teacher_name, reason, task_for_students, status`
     (`pending|approved|rejected|completed`), plus
     `teachers: [{id, name}]` untuk dropdown pengganti.
   - `POST` menerima `{schedule_id|session_id, date,
     start_time, end_time, subject_name, class_name, class_id,
     subject_id, substitute_teacher_id|substitute_teacher_name,
     reason, task_for_students}`; validasi jadwal milik
     pengirim, pengganti valid bukan diri sendiri, alasan +
     tugas wajib (422), 401/403 benar.
   - **Notifikasi pengganti WAJIB saat titip dibuat:** push
     FCM channel `syafiiyah_default_v11` hanya ke guru
     pengganti (judul "Titip KBM", isi pengirim/mapel/kelas/
     tanggal/jam/tugas) + notifikasi di dalam aplikasi.
     Balasan POST sertakan `notification_sent` + jumlah
     perangkat.
   - Tes nyata disetujui Sandi: Wahyu menitip ke Reni.
     Buktikan Reni menerima push + titip tampil di daftarnya.

9. **⚠️ BELUM TERBUKTI — Ganti username semua akun.**
   Aplikasi sudah ada menu Profil > Akun & Keamanan >
   Ganti Username mengirim `POST /auth/credentials
   {username, new_username, current_password}`. Rute ada
   (dipakai ganti kata sandi), dukungan username belum
   terbukti. Buktikan/perbaiki: kata sandi saat ini wajib
   benar (422/403 bila salah), username unik (422 bila
   dipakai), format 3-30 huruf/angka/titik/garis bawah/strip,
   semua peran, login lama gagal + baru berhasil, sesi jalan
   tetap sah, audit log, balasan memuat `username` baru.

10. **❌ BELUM SEBAGIAN — PPL harus benar-benar berfungsi,
    sinkron dashboard PPL website.**
    Dashboard PPL website SUDAH ada (jadwal, absensi, jurnal
    mingguan, RPP, tugas, materi, laporan, dokumentasi,
    bimbingan, penilaian, sertifikat). Aplikasi sudah ada hub
    Peserta PPL per peran + menu otomatis Guru Pamong +
    sertifikat terkunci persetujuan. Yang kurang hanya
    sambungan servernya. **Jangan buat data PPL terpisah** —
    aplikasi wajib memakai data website yang sama.

    **Rute ADA tetapi BELUM TERBUKTI** (401 JSON tanpa token,
    cek 2026-12-19; buktikan jalur positif + fieldnya):
    - `GET /ppl/dashboard`
    - `GET /ppl/attendance`
    - `POST /ppl/attendance/check-in {note}` (1x/hari, 422
      bila sudah check-in)

    **Rute BELUM ADA** (masih HTML portal; buat baru):
    - `GET /ppl/participants?status=&q=`
    - `GET /ppl/schedule`, `GET/POST /ppl/journals
      {week_label,activities,reflection,obstacles}`
    - `GET /ppl/documents`, `GET /ppl/reports`,
      `POST /ppl/documents` multipart
      `{type:rpp|tugas|materi|laporan|dokumentasi,title,
      description,file}` (validasi tipe/ukuran file)
    - `GET /ppl/guidance`, `GET /ppl/assessment`,
      `GET /ppl/certificate`
    - **Tugas PPL dari guru pamong (WAJIB):** pamong mengatur
      tugas untuk peserta bimbingannya saja.
      `GET /ppl/tasks` (peserta: tugas untuknya + status
      pengumpulan + nilai), `GET /ppl/participants/{id}/tasks`
      (pamong/kepsek/admin), `POST /ppl/participants/{id}/tasks
      {title,description,deadline}` hanya pamong peserta itu
      (403 pamong lain), `PUT/DELETE /ppl/tasks/{id}` hanya
      pamong pembuat, `POST /ppl/tasks/{id}/submit` multipart
      `{note,file}` hanya peserta sasaran,
      `POST /ppl/participants/{id}/tasks/{taskId}/grade
      {score 0-100,note}` hanya pamong peserta itu.
      Item tugas: `id,participant_id,title,description,
      deadline,status(belum|terkumpul|dinilai),submitted_at,
      submission_note,submission_file_url,score,grade_note,
      mentor_teacher_name`. Notifikasi dua arah WAJIB channel
      `syafiiyah_default_v11`: tugas baru → peserta;
      pengumpulan → pamong; nilai tugas → peserta; plus
      notifikasi di dalam aplikasi. Balas `notification_sent`.
    - Modul peserta tertentu:
      `GET /ppl/participants/{id}/schedule|attendance|
      journals|documents|reports|guidance|assessment|
      certificate` (pembimbing peserta lain WAJIB 403)
    - `POST /ppl/participants/{id}/guidance {topic,note}`
      hanya pamong peserta itu/kepala sekolah; push channel
      `syafiiyah_default_v11` ke peserta + notifikasi in-app.
    - `POST /ppl/participants/{id}/assessment
      {aspect,score 0-100,note}` hanya pamong/kepala sekolah,
      audit log, push ke peserta.
    - Admin: `POST /admin/ppl/participants`,
      `PUT/DELETE /admin/ppl/participants/{id}`,
      `POST /admin/ppl/participants/{id}/mentor
      {mentor_teacher_id}` (guru valid, 422 bila tidak),
      khusus admin (403 peran lain), audit log.
    - **Persetujuan sertifikat (WAJIB, perintah Sandi):**
      sertifikat TIDAK boleh keluar begitu saja. Alur:
      masa PPL selesai + jurnal lengkap + laporan lengkap →
      guru pamong menilai + menyetujui kelulusan → kepala
      sekolah mengesahkan → baru peserta bisa
      melihat/mencetak/mengunduh.
      `POST /ppl/participants/{id}/certificate/mentor-approval
      {note}` hanya pamong peserta itu; server WAJIB menolak
      422 bila masa belum selesai / jurnal / laporan /
      penilaian belum lengkap. Push ke kepala sekolah +
      peserta.
      `POST /ppl/participants/{id}/certificate/
      principal-approval {note}` hanya kepala sekolah;
      WAJIB 422 bila pamong belum menyetujui. Push ke peserta
      ("Sertifikat PPL Anda siap dicetak").
      `GET /ppl/certificate` (+ modul peserta tertentu)
      membalas status jujur + checklist, `certificate_url`
      HANYA sesudah pengesahan kepsek (sebelum itu null).
    - **Bypass resmi pengesahan (kepsek sibuk — perintah
      Sandi 2026-12-19):** pengesahan kepsek tetap perlu agar
      sertifikat sah; bypass TIDAK boleh diam-diam. Dua jalan
      resmi, semua tercatat audit log + notifikasi:
      (a) **Delegasi:** kepsek mendelegasikan pengesahan ke
      guru pamong/admin: `POST /ppl/participants/{id}/
      certificate/delegate {delegate_user_id,note}` (per
      peserta) dan/atau `POST /ppl/certificate/delegation
      {delegate_user_id,note}` (global), cabut `DELETE`
      endpoint yang sama; hanya kepsek (403 lain). Penerima
      delegasi mengesahkan atas nama kepsek:
      `POST /ppl/participants/{id}/certificate/
      delegated-approval {note}` — WAJIB 403 bila pemanggil
      tidak punya delegasi aktif, 422 bila pamong belum
      menyetujui; push channel `syafiiyah_default_v11` ke
      peserta + kepsek, balas `notification_sent`.
      (b) **Pengajuan bypass pamong:** `POST /ppl/
      participants/{id}/certificate/bypass-request {reason}`
      alasan WAJIB (422 kosong), hanya pamong peserta itu;
      audit log + push ke kepsek. Kepsek memutuskan
      `POST .../certificate/bypass-approval
      {decision:approve|reject,note}`: approve = memberi
      delegasi ke pamong pemohon, reject = tetap menunggu
      pengesahan kepsek langsung; push ke pamong + peserta.
      Pengajuan bypass saja (pending/approved) TIDAK membuka
      sertifikat — tetap perlu pengesahan kepsek langsung
      atau pengesahan penerima delegasi.
      Field delegasi/bypass di peserta + `GET /ppl/
      certificate`: `certificate_approval_delegated` (bool),
      `principal_delegated_to` (id), `principal_delegated_to_name`,
      `delegated_approved_at`, `endorsed_via_delegation`
      (bool), `endorsed_by_name`, `certificate_bypass_status`
      (pending|approved|rejected|null),
      `certificate_bypass_reason`,
      `certificate_bypass_requested_at/by`,
      `certificate_bypass_decided_at/by`. Aplikasi menampilkan
      jelas "Disahkan atas delegasi Kepala Sekolah oleh …".
    - **Sertifikat PDF + QR validasi + tanda tangan basah
      (WAJIB, perintah Sandi):** sertifikat memakai
      DUA-DUANYA: tanda tangan kepala sekolah + QR code.
      Server membuat PDF sertifikat A4 landscape premium
      modern hijau-emas dengan background SAMA seperti
      pratinjau aplikasi (`lib/widgets/
      ppl_certificate_preview.dart`): gradasi krem-hijau,
      ornamen geometri Islami halus, gelombang emas,
      watermark logo, bingkai ganda hijau-emas, kop pondok +
      SMK + dua logo BESAR jelas (seimbang kiri-kanan, ±80/842 lebar sertifikat, jangan kecil), judul SERTIFIKAT PPL, nama peserta
      besar, kampus/jurusan, masa PPL, mapel/kelas, guru
      pamong, nilai akhir + predikat, nomor sertifikat unik
      (mis. `SERT/PPL/<tahun>/<urut>`), blok tanda tangan
      kepala sekolah, dan QR validasi + kode verifikasi.
      PDF hanya dibuat/diakses sesudah gerbang persetujuan
      terbuka; `certificate_url` null sebelumnya.
      **Tanda tangan basah resmi:** unggah gambar tanda
      tangan kepala sekolah (PNG transparan) hanya
      admin/kepsek, mis. `POST /admin/principal-signature`
      multipart `{file,principal_name}`; file disimpan aman
      di luar folder publik mentah, hanya disajikan sebagai
      bagian sertifikat terbit / `signature_url` untuk akun
      berhak. JANGAN membuat/memalsukan tanda tangan.
      **Halaman validasi website publik keren:**
      `GET https://smksalafiyahsyafiiyah.sch.id/
      validasi-sertifikat/{token}` — QR di sertifikat
      mengarah ke sini. Token acak panjang tak bisa ditebak
      (bukan nomor urut saja), bisa dicabut (revoked).
      Halaman premium hijau-emas senada sertifikat
      (background sama, logo, animasi halus): status
      **VALID** besar + nama peserta, kampus/jurusan, masa
      PPL, mapel/kelas, guru pamong, nilai/predikat, nomor
      sertifikat, tanggal terbit, disahkan oleh siapa
      (kepsek langsung / atas delegasi oleh …). Kode
      salah/dicabut/belum terbit: halaman **TIDAK VALID**
      jelas, tanpa membocorkan data peserta lain. Tanpa
      login, rate-limit anti-tebak, meta noindex.
      Endpoint data validasi (bila halaman SPA):
      `GET /api/mobile/v1/certificates/verify/{token}`
      membalas field di atas / 404 tidak valid.
      Field sertifikat terbit: `certificate_number`,
      `verification_code`, `verification_url` (URL halaman
      validasi), `qr_payload` (= verification_url),
      `signature_url`, `principal_name`,
      `certificate_issued_at`, `certificate_url`.
    - **Penanda akun di `/auth/me`:** peserta `role:"ppl"` +
      `ppl_participant_id`, `mentor_teacher_id/name`; guru
      pamong `is_ppl_mentor:true` + `ppl_mentee_count` +
      `ppl_pending_count`, saat baru ditunjuk
      `is_new_ppl_mentor:true` + `ppl_mentor_appointed_at`
      (menu Guru Pamong muncul otomatis hanya untuknya).
    - **Notifikasi penunjukan pamong WAJIB:** saat admin
      menunjuk/mengganti pembimbing, push FCM channel
      `syafiiyah_default_v11` hanya ke pamong baru (judul
      "Anda ditunjuk sebagai Guru Pamong", isi peserta/
      mapel/kelas/masa PPL) + notifikasi in-app; balas
      `notification_sent`.

    **Field yang aplikasi butuhkan:**
    - Item peserta: `id,name,university,major,
      mentor_teacher_id,mentor_teacher_name,subject_name,
      class_name,schedule_text,start_date,end_date,
      status(aktif|selesai),progress_percent,photo_url` +
      syarat sertifikat: `period_completed,
      journals_completed` (atau `journal_count`+
      `journal_required`), `report_completed` (atau
      `report_submitted_at`), `assessment_completed` (atau
      `final_score`), `certificate_status`
      (locked|waiting_mentor|waiting_principal|approved|
      issued), `mentor_approved_at`, `principal_approved_at`,
      `certificate_url` (null sebelum disahkan).
    - `GET /ppl/dashboard`: peserta `{participant,progress}`;
      pamong `{participants:[bimbingannya]}`; kepala
      sekolah/admin `{participants:[semua]}`; siswa/orang tua
      peserta aktif saja TANPA HP/email.
    - Keamanan: peserta hanya datanya (403 peserta lain),
      pamong hanya bimbingannya, kepala sekolah semua,
      siswa/orang tua tanpa modul pribadi.

    **Urutan kerja disarankan Antigravity:**
    1. Penanda `/auth/me` (ppl + is_ppl_mentor) + buktikan
       dashboard/attendance/check-in yang rutenya sudah ada.
    2. `GET /ppl/participants` + admin CRUD + penunjukan
       pamong + notifikasi penunjukan.
    3. Modul peserta: schedule, journals, documents/reports
       upload, tugas pamong (beri/kumpul/nilai), guidance,
       assessment.
    4. Persetujuan sertifikat pamong → kepsek/delegasi/
       bypass resmi + PDF sertifikat background sama +
       tanda tangan basah resmi + QR + halaman validasi
       website publik + field syarat/metadata.
    5. Tes positif tiap peran + 403 relasi salah dengan akun
       contoh (peserta, pamong, kepsek, admin); tulis laporan
       di bawah. Jangan ubah data PPL nyata untuk tes.

11. **❌ BELUM ADA — Modul OSIS + penanda OSIS.**
    `GET /osis` sudah selesai terbukti dan dihapus dari
    daftar kerja (aplikasi memakainya: seksi bidang,
    pengumuman, agenda, tombol Portal OSIS). Yang belum:
    - **Penanda OSIS resmi di `/auth/me`** siswa pengurus:
      `is_osis:true` + `osis_role` (mis. "Ketua OSIS"),
      idealnya di `student{}`. Menu OSIS di aplikasi hanya
      muncul otomatis untuk siswa itu; bukan OSIS tidak
      melihatnya. Penunjukan pengurus oleh admin/pembina
      (CRUD + jabatan + periode), audit log; saat ditunjuk
      push channel `syafiiyah_default_v11` ke siswa itu.
    - `GET /osis/members` `{id,name,osis_role,class_name,
      division,photo_url}` (tanpa HP/email pribadi).
    - `GET/POST /osis/programs {title,description,status,
      progress_percent,start_date,end_date}`.
    - `GET/POST /osis/agenda {title,description,date,
      location}` (atau samakan `events` GET /osis).
    - `GET/POST /osis/announcements {title,content}` khusus
      OSIS; push hanya pengurus OSIS.
    - `GET/POST /osis/documentation` multipart
      `{title,description,file}` (validasi tipe/ukuran).
    - Keamanan: modul internal/tulis hanya `is_osis` +
      admin/pembina; siswa bukan OSIS 403, tanpa token 401,
      invalid 422. Buktikan akun siswa OSIS + 403 bukan OSIS.

12. **KESATUAN WEB ⇄ ANDROID — sertifikat PPL & kartu pelajar
    SAMA PERSIS (perintah Sandi 2026-12-19, wajib).**
    Website dan aplikasi Android satu kesatuan terpadu,
    mengikuti desain yang dibuat Icol di aplikasi. DILARANG
    template web beda sendiri.
    - Satu sumber data server yang sama untuk web + aplikasi
      (nama, foto, nomor, QR, tanda tangan, nilai, status);
      tidak ada data dobel/beda antara web dan Android.
    - **Sertifikat PPL web** (tampil + cetak PDF/PNG) sama
      persis pratinjau aplikasi
      (`lib/widgets/ppl_certificate_preview.dart`):
      background gradasi krem-hijau + geometri Islami halus
      + gelombang emas + watermark + bingkai ganda
      hijau-emas, kop pondok+SMK, dua logo BESAR jelas
      seimbang (logo SMK ±80/842 lebar sertifikat; logo
      pondok lebar ±132x80), judul, nama besar,
      kampus/jurusan, masa PPL, pamong, nilai/predikat,
      nomor sertifikat, stempel, blok tanda tangan basah
      kepala sekolah, QR validasi + kode verifikasi,
      tulisan delegasi bila disahkan atas delegasi.
      Halaman validasi QR website premium senada (butir 10).
    - **Kartu pelajar web** depan+belakang sama persis
      desain v12 aplikasi: ukuran KTP CR80, pita
      KARTU PELAJAR, kop pondok kapital + NPSN + website,
      dua logo, foto siswa, data siswa, QR verifikasi,
      blok tanda tangan kepala sekolah (Sumenep/tanggal,
      Kepala Sekolah, QR, nama kepsek), belakang sama
      aplikasi. Ekspor web: PDF siap cetak + PNG ukuran
      KTP (1011x638) sama seperti aplikasi.
    - Warna hijau-emas, huruf, susunan, jarak, ukuran logo
      mengikuti aplikasi; bila desain aplikasi berubah,
      web ikut berubah (dan sebaliknya lapor dulu ke Icol
      lewat MD, jangan ubah sepihak).
    - **Bukti wajib sebelum butir ini dihapus:**
      Antigravity melapor di LAPORAN ANTIGRAVITY dengan
      screenshot web vs aplikasi berdampingan (sertifikat
      + kartu depan + kartu belakang + halaman validasi),
      Icol mengecek kesamaannya; belum sama = butir tetap
      tinggal, ditulis persis bedanya di mana.

## LAPORAN ANTIGRAVITY

Antigravity menulis laporan hasil kerja di sini (tanggal,
nomor butir, endpoint, contoh respons tanpa kredensial).
Icol mengecek live; yang terbukti dihapus dari daftar BELUM
di atas oleh Icol.

- _(belum ada laporan baru — tulis di sini)_
