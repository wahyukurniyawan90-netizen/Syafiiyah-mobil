import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/digital_card_modal.dart';
import 'cbt_webview_screen.dart';
import 'login_screen.dart';
import 'qr_attendance_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _versionLabel = 'v2.5.0';
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    ApiClient.instance.getAppVersionString().then((v) {
      if (mounted) setState(() => _versionLabel = 'v$v');
    });
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      await ApiClient.instance.uploadProfilePhoto(picked.path);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto profil berhasil diperbarui!')),
      );
      setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _showPhotoSourceSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Ubah Foto Profil',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded,
                    color: AppColors.emeraldDeep),
                title: const Text('Ambil dari Kamera'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: AppColors.emeraldDeep),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadPhoto(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ganti Kata Sandi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata Sandi Lama'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata Sandi Baru'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ApiClient.instance.updateCredentials(
          currentPassword: currentCtrl.text,
          newPassword: newCtrl.text,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kata sandi berhasil diperbarui')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('$e')));
        }
      }
    }
    currentCtrl.dispose();
    newCtrl.dispose();
  }

  Future<void> _checkUpdate() async {
    final info = await ApiClient.instance.checkAppVersion();
    final currentBuild = await ApiClient.instance.getBuildNumber();
    if (!mounted) return;
    if (info == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengecek pembaruan ke server')),
      );
      return;
    }
    final latestBuild =
        int.tryParse((info['latest_build'] ?? '0').toString()) ?? 0;
    final latestVer = (info['latest_version'] ?? '2.5.0').toString();
    final apkUrl = (info['apk_url'] ?? '').toString();

    if (latestBuild > currentBuild && apkUrl.isNotEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Pembaruan Tersedia (v$latestVer)'),
          content: const Text(
              'Versi terbaru Syafiiyah Mobile sudah tersedia di server sekolah.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Nanti')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                launchUrl(Uri.parse(apkUrl),
                    mode: LaunchMode.externalApplication);
              },
              child: const Text('Unduh Sekarang'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Aplikasi sudah versi terbaru ($_versionLabel)')),
      );
    }
  }

  Future<void> _logout() async {
    await ApiClient.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  /// Fallback foto profil: inisial nama di lingkaran gradasi emas-hijau.
  Widget _profileInitials(String name) {
    final words =
        name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty
        ? ''
        : words.length == 1
            ? (words.first.length >= 2
                    ? words.first.substring(0, 2)
                    : words.first)
                .toUpperCase()
            : (words[0][0] + words[1][0]).toUpperCase();
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldMain, AppColors.emeraldMain],
        ),
      ),
      alignment: Alignment.center,
      child: initials.isEmpty
          ? const Icon(Icons.person_rounded, size: 34, color: Colors.white)
          : Text(
              initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiClient.instance.currentUser ?? {};
    final role = ApiClient.instance.currentRole;
    final name = (user['name'] ?? 'Pengguna').toString();
    final username = (user['username'] ?? '-').toString();
    final photoUrl = (user['photo_url'] ?? '').toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & Akun',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.emeraldDark, AppColors.emeraldMain],
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _uploadingPhoto ? null : _showPhotoSourceSheet,
                    child: Stack(
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          padding: const EdgeInsets.all(2.5),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [AppColors.goldLight, AppColors.goldMain],
                            ),
                          ),
                          child: ClipOval(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (ApiClient.resolveMediaUrl(photoUrl).isEmpty)
                                  _profileInitials(name)
                                else
                                  CachedNetworkImage(
                                    imageUrl:
                                        ApiClient.resolveMediaUrl(photoUrl),
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) =>
                                        _profileInitials(name),
                                    errorWidget: (_, __, ___) =>
                                        _profileInitials(name),
                                  ),
                                if (_uploadingPhoto)
                                  const ColoredBox(
                                    color: Color(0x66053D2E),
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: AppColors.goldLight,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.goldLight,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppColors.emeraldDark, width: 1.5),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 16,
                              color: AppColors.emeraldDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '@$username • ${role.toUpperCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.goldLight, fontSize: 11.8),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Ketuk foto untuk ganti foto profil',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 10.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (role == 'siswa') ...[
              _menuTile(
                icon: Icons.qr_code_scanner_rounded,
                title: 'Scan QR Presensi KBM',
                subtitle:
                    'Catat kehadiran kelas secara real-time dengan kamera',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const QrAttendanceScreen()),
                ),
              ),
              _menuTile(
                icon: Icons.badge_rounded,
                title: 'Kartu Pelajar Digital (CR80)',
                subtitle: 'Tampilkan & unduh PNG HD dengan verifikasi QR',
                onTap: () => DigitalCardModal.show(context),
              ),
            ],
            _menuTile(
              icon: Icons.camera_alt_outlined,
              title: 'Ubah Foto Profil',
              subtitle: 'Unggah foto baru dari kamera atau galeri',
              onTap: _showPhotoSourceSheet,
            ),
            _menuTile(
              icon: Icons.language_rounded,
              title: 'Portal Web SyafiiyahCBT (In-App)',
              subtitle:
                  'Buka ujian CBT & ruang belajar langsung di dalam aplikasi',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CbtWebViewScreen()),
              ),
            ),
            _menuTile(
              icon: Icons.lock_reset_rounded,
              title: 'Ganti Kata Sandi',
              subtitle: 'Perbarui keamanan akun Anda',
              onTap: _showChangePasswordDialog,
            ),
            _menuTile(
              icon: Icons.system_update_rounded,
              title: 'Cek Pembaruan Aplikasi',
              subtitle: 'Versi terpasang: $_versionLabel (Golden Edition)',
              onTap: _checkUpdate,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Keluar Akun',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: ListTile(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.emeraldDeep),
          ),
          title: Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.3)),
          trailing: const Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted),
          onTap: onTap,
        ),
      ),
    );
  }
}
