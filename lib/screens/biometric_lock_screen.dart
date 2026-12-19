import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/biometric_service.dart';
import '../widgets/biometric_premium.dart';
import '../widgets/genz_premium.dart';
import '../widgets/premium_form.dart';
import 'login_screen.dart';
import 'main_shell.dart';

/// Layar kunci sidik jari / Face ID saat aplikasi dibuka lagi.
/// Hanya tampil bila pengguna mengaktifkannya di halaman Profil.
class BiometricLockScreen extends StatefulWidget {
  const BiometricLockScreen({super.key, this.previewKind, this.previewName});

  /// Hanya pratinjau/screenshot: tidak membuka prompt biometrik asli.
  final BiometricKind? previewKind;
  final String? previewName;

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
    if (widget.previewKind != null) {
      _kind = widget.previewKind!;
      return;
    }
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
    final name = widget.previewName ?? (user['name'] ?? 'Pengguna').toString();
    return Scaffold(
      body: LivingGradient(
        colors: const [
          Color(0xFF03291F),
          AppColors.emeraldDark,
          Color(0xFF0F766E),
        ],
        borderRadius: BorderRadius.zero,
        borderColor: Colors.transparent,
        shadowColor: Colors.transparent,
        goldBottomLine: true,
        builder: (context, wave) => SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GenZEntrance(
                      index: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _logo('assets/images/logo-pondok-al-fadly.png'),
                          const SizedBox(width: 12),
                          _logo('assets/images/logo-smk-salafiyah.png'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    GenZEntrance(
                      index: 1,
                      child: ShaderMask(
                        shaderCallback: (b) => const LinearGradient(
                          colors: [AppColors.goldLight, AppColors.goldMain],
                        ).createShader(b),
                        child: const Text(
                          'Syafiiyah Mobile',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'serif',
                            fontSize: 26,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    GenZEntrance(
                      index: 2,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                              color:
                                  AppColors.goldLight.withValues(alpha: 0.55),
                              width: 1.3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 26,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Stack(
                              alignment: Alignment.bottomRight,
                              children: [
                                PersonAvatar(
                                  name: name,
                                  photo: PersonAvatar.photoOf(
                                      ApiClient.instance.currentUser),
                                  size: 64,
                                  fallbackIcon: _icon,
                                ),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.emeraldDark,
                                    border: Border.all(
                                        color: AppColors.goldMain, width: 1.5),
                                  ),
                                  child: Icon(_icon,
                                      size: 16, color: AppColors.goldLight),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "Assalamu'alaikum, $name",
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Aplikasi terkunci. Buka dengan ${_kind.label}.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            BiometricOrb(
                              icon: _icon,
                              busy: _busy,
                              size: 148,
                              onTap: _busy ? null : _unlock,
                            ),
                            if (_message != null) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.goldLight
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: AppColors.goldLight
                                          .withValues(alpha: 0.5)),
                                ),
                                child: Text(
                                  _message!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: AppColors.goldLight,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: BiometricGoldButton(
                                icon: _icon,
                                busy: _busy,
                                label: _busy
                                    ? 'Menunggu ${_kind.label}...'
                                    : 'Buka dengan ${_kind.label}',
                                onPressed: _busy ? null : _unlock,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.55)),
                                  minimumSize: const Size(0, 50),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16)),
                                ),
                                onPressed: _busy ? null : _loginWithPassword,
                                icon: const Icon(Icons.lock_outline_rounded,
                                    size: 19),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Masuk dengan kata sandi',
                                    maxLines: 1,
                                    style:
                                        TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Berilmu  •  Berakhlak  •  Berprestasi',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.goldLight,
                        fontFamily: 'serif',
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _logo(String asset) => Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.goldLight, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Image.asset(asset, fit: BoxFit.contain),
      );
}
