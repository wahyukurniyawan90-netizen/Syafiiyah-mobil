# Prompt Gravi — Sambungkan Icol–Laptop–Vivo

Salin semua di bawah ini ke Gravi:

```text
Gravi, sambungkan Icol–laptop DESKTOP-3918IGM–Vivo lewat Tailscale saja, hemat token.

1. Pastikan Tailscale laptop online.
2. Aktifkan OpenSSH Server Windows + sshd Automatic. Firewall SSH port 22 hanya RemoteAddress 100.64.0.0/10; nonaktifkan aturan SSH terbuka untuk semua.
3. Pasang kunci publik Icol ini di authorized_keys yang benar (akun Administrator: C:\ProgramData\ssh\administrators_authorized_keys, izin hanya SYSTEM + Administrators):
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJf/Nwn4/LIB7KxqywYA3VVdFBolLdwQ2p9bsyYkhSrR icol-laptop-bridge-syafiiyah
4. Cek adb devices: Vivo harus status device. Bila belum, Sandi sendiri pairing wireless debugging di laptop.
5. Batas keras: password/token/kode pairing tidak lewat chat/log/file. Jangan ubah kode aplikasi. Error catat dan rangkum dulu, jangan perbaiki sebelum semua menu/fitur selesai dites.
6. Laporan maksimal 5 baris: Tailscale online?, sshd jalan?, firewall Tailscale saja?, kunci terpasang?, adb devices status?, username Windows untuk SSH Icol.
```
