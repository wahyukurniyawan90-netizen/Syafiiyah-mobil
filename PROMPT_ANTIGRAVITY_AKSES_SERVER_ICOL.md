# Prompt Antigravity — Beri Icol Akses Server

Kamu full akses ke server Ubuntu saya. Beri asisten saya Icol akses aman untuk mengubah menu website dan API sekolah/CBT.

1. Buatkan user khusus bernama `icol`.
2. Pasang kunci publik ini di `/home/icol/.ssh/authorized_keys` dengan izin yang benar:

```text
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICWaGvzfH+wqDBfL7sekIYy5VddIbmgmt+7/12pG1ORM hatch
```

3. Beri user `icol` akses baca-tulis ke folder website sekolah/CBT dan folder API mobile, supaya Icol bisa mengubah menu website dan API.
4. Backup dulu sebelum mengubah izin apa pun. Jangan hapus data.
5. Laporkan ke saya: alamat/IP server, port SSH, username `icol`, dan folder website yang boleh diakses Icol.
6. Jangan tampilkan password apa pun.
