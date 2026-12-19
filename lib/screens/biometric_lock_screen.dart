import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/biometric_service.dart';
import '../widgets/premium_form.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Layar kunci sidik jari / Face ID saat aplikasi dibuka lagi.
/// Hanya tampil bila pengguna mengaktifkannya di halaman Profil.
class BiometricLockScreen extends StatefulWidget {
  const BiometricLockScreen({super.key});

  @override
  State<BiometricLockScreen> createState() => _BiometricLockScreenState();
}

class _BiometricLockScreenState extends State<BiometricLockScreen> {
  bool _busy = false;
  String? _message;
  BiometricKind _kind = BiometricKind.both;

  IconData get _icon => _kind == BiometricKind.face
      ? Icons.face_retouching_natural_rounded
      : Icons.fingerprint_rounded;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final kind = await BiometricService.availableKind();
      if (mounted && kind != BiometricKind.none) {
        setState(() => _kind = kind);
      }
      await _unlock();
    });
  }

  Future<void> _unlock() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final ok = await BiometricService.authenticate(
        '${_kind.prompt} untuk membuka Syafiiyah Mobile');
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      // Lepas kunci sesi tersimpan agar tidak terkunci lagi.
      await ApiClient.instance.unlockBiometric();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } else {
      setState(() => _message =
          '${_kind.label} belum cocok. Coba lagi, atau masuk dengan kata sandi.');
    }
  }

  Future<void> _loginWithPassword() async {
    // Bukan logout penuh: sesi dikunci, halaman login tetap
    // menawarkan tombol biometrik + kata sandi.
    await ApiClient.instance.lockForBiometricLogin();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ApiClient.instance.currentUser ?? {};
    final name = (user['name'] ?? 'Pengguna').toString();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.emeraldDark, AppColors.emeraldMain],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      PersonAvatar(
                        name: name,
                        photo: PersonAvatar.photoOf(
                            ApiClient.instance.currentUser),
                        size: 84,
                        fallbackIcon: _icon,
                      ),
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.emeraldDark,
                          border:
                              Border.all(color: AppColors.goldMain, width: 1.5),
                        ),
                        child: Icon(_icon,
                            size: 18, color: AppColors.goldLight),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Assalamu\'alaikum, $name',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Aplikasi terkunci. Buka dengan ${_kind.label}.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.goldLight, fontSize: 11.5),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.goldMain,
                        foregroundColor: AppColors.emeraldDark,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _busy ? null : _unlock,
                      icon: Icon(_icon),
                      label: Text(
                        _busy
                            ? 'Menunggu ${_kind.label}...'
                            : 'Buka dengan ${_kind.label}',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy ? null : _loginWithPassword,
                    child: const Text(
                      'Masuk dengan kata sandi',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
