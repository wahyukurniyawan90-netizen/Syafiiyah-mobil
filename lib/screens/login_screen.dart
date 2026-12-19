import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/biometric_service.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';
import 'main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.previewBiometricKind,
    this.previewUsername = '',
  });

  /// Hanya untuk pratinjau/screenshot: paksa tombol biometrik tampil.
  final BiometricKind? previewBiometricKind;
  final String previewUsername;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _buttonPressed = false;
  String? _error;
  BiometricKind _bioKind = BiometricKind.none;
  String _bioUsername = '';
  bool _bioBusy = false;

  bool get _showBiometric =>
      widget.previewBiometricKind != null ||
      BiometricService.shouldShowLoginButton(
        kind: _bioKind,
        enabled: _bioUsername.isNotEmpty,
        hasLockedSession:
            ApiClient.instance.isLoggedIn && ApiClient.instance.biometricLocked,
      );

  BiometricKind get _shownKind => widget.previewBiometricKind ?? _bioKind;

  IconData get _bioIcon => _shownKind == BiometricKind.face
      ? Icons.face_retouching_natural_rounded
      : Icons.fingerprint_rounded;

  @override
  void initState() {
    super.initState();
    _loadBiometric();
  }

  Future<void> _loadBiometric() async {
    if (widget.previewBiometricKind != null) return;
    final kind = await BiometricService.availableKind();
    var username = await BiometricService.lastEnabledUsername();
    final current =
        (ApiClient.instance.currentUser?['username'] ?? '').toString();
    if (username.isEmpty) username = current;
    // Tombol hanya untuk akun sesi terkunci yang sama.
    if (current.isNotEmpty && username != current) username = '';
    if (username.isNotEmpty && !await BiometricService.isEnabledFor(username)) {
      username = '';
    }
    if (!mounted) return;
    setState(() {
      _bioKind = kind;
      _bioUsername = username;
      if (username.isNotEmpty && _usernameCtrl.text.isEmpty) {
        _usernameCtrl.text = username;
      }
    });
  }

  Future<void> _biometricLogin() async {
    if (_bioBusy || _loading) return;
    if (widget.previewBiometricKind != null) return;
    setState(() {
      _bioBusy = true;
      _error = null;
    });
    final ok = await BiometricService.authenticate(
        '${_shownKind.prompt} untuk masuk Syafiiyah Mobile');
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _bioBusy = false;
        _error =
            '${_shownKind.label} belum cocok. Coba lagi, atau masuk dengan kata sandi di atas.';
      });
      return;
    }
    try {
      await ApiClient.instance.fetchMe();
    } on ApiException catch (e) {
      if (!mounted) return;
      // Hanya offline (status 0) yang boleh memakai sesi
      // tersimpan. 401/403/5xx = jangan masuk aplikasi.
      if (e.statusCode != 0) {
        setState(() {
          _bioBusy = false;
          if (e.statusCode == 401 || e.statusCode == 403) {
            _bioUsername = '';
          }
          _error = (e.statusCode == 401 || e.statusCode == 403)
              ? 'Sesi sudah berakhir. Masuk dengan kata sandi dulu, lalu aktifkan lagi ${_shownKind.label} bila mau.'
              : 'Server sedang bermasalah (${e.statusCode}). Coba lagi nanti, atau masuk dengan kata sandi.';
        });
        return;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _bioBusy = false;
        _error = 'Belum bisa memeriksa sesi. Periksa koneksi, lalu coba lagi.';
      });
      return;
    }
    await ApiClient.instance.unlockBiometric();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  /// Tawarkan aktifkan biometrik sekali sesudah login kata sandi.
  Future<void> _offerBiometric(String username) async {
    if (username.isEmpty || widget.previewBiometricKind != null) return;
    final kind = await BiometricService.availableKind();
    if (kind == BiometricKind.none) return;
    if (await BiometricService.isEnabledFor(username)) {
      await BiometricService.setEnabledFor(username, true);
      return;
    }
    if (await BiometricService.wasOffered(username)) return;
    await BiometricService.markOffered(username);
    if (!mounted) return;
    final icon = kind == BiometricKind.face
        ? Icons.face_retouching_natural_rounded
        : Icons.fingerprint_rounded;
    await showDialog<void>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: icon,
        title: 'Masuk Pakai ${kind.label}?',
        subtitle:
            'HP ini punya ${kind.label}. Aktifkan agar lain kali masuk tanpa ketik kata sandi. Kata sandi tetap bisa dipakai.',
        primaryLabel: 'Aktifkan ${kind.label}',
        primaryIcon: icon,
        cancelLabel: 'Nanti Saja',
        onPrimary: () async {
          Navigator.pop(ctx);
          final ok = await BiometricService.authenticate(
              '${kind.prompt} untuk mengaktifkan masuk ${kind.label}');
          if (ok) {
            await BiometricService.setEnabledFor(username, true);
          }
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(ok
                ? '${kind.label} aktif. Aplikasi dibuka lagi tinggal ${kind.label}.'
                : '${kind.label} belum cocok, belum diaktifkan. Bisa diaktifkan di Profil.'),
          ));
        },
        child: Text(
          'Hanya akun @$username di HP ini. Bisa dimatikan kapan saja di Profil > Akun & Keamanan.',
          style: const TextStyle(
              fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ApiClient.instance.login(_usernameCtrl.text, _passwordCtrl.text);
      try {
        await ApiClient.instance.fetchMe();
      } on ApiException catch (e) {
        // 401/403/5xx sesudah login: jangan masuk aplikasi.
        // Offline (0) saja yang boleh memakai sesi tersimpan.
        if (e.statusCode != 0) rethrow;
      }
      if (!mounted) return;
      final username =
          (ApiClient.instance.currentUser?['username'] ?? _usernameCtrl.text)
              .toString()
              .trim();
      await _offerBiometric(username);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final year = DateTime.now().year;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF03291F),
              AppColors.emeraldDark,
              AppColors.emeraldMain,
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -90,
              right: -70,
              child:
                  _glowCircle(230, AppColors.goldMain.withValues(alpha: 0.16)),
            ),
            Positioned(
              bottom: -120,
              left: -80,
              child: _glowCircle(
                  260, AppColors.emeraldLight.withValues(alpha: 0.14)),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _LoginOrnamentPainter()),
              ),
            ),
            // Watermark logo pondok besar & samar, terpusat di area bawah.
            Positioned(
              left: 0,
              right: 0,
              bottom: 96,
              child: IgnorePointer(
                child: Center(
                  child: Opacity(
                    opacity: 0.09,
                    child: Image.asset(
                      'assets/images/logo-pondok-al-fadly.png',
                      width: 320,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(22, 38, 22, 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 460,
                        minHeight: constraints.maxHeight - 54,
                      ),
                      child: IntrinsicHeight(
                        child: MotionEntrance(
                          fromScale: 0.97,
                          fromOffset: const Offset(0, 18),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _logoCircle(
                                      'assets/images/logo-pondok-al-fadly.png'),
                                  const SizedBox(width: 14),
                                  _logoCircle(
                                      'assets/images/logo-smk-salafiyah.png'),
                                ],
                              ),
                              const SizedBox(height: 11),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.goldLight
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: AppColors.goldLight
                                          .withValues(alpha: 0.5)),
                                ),
                                child: Text(
                                  'GOLDEN EDITION • VERSI 2.5.0 • $year',
                                  style: const TextStyle(
                                    color: AppColors.goldLight,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 9),
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                  colors: [
                                    AppColors.goldLight,
                                    AppColors.goldMain
                                  ],
                                ).createShader(bounds),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    'Syafiiyah Mobile',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'serif',
                                      fontSize: 30,
                                      fontStyle: FontStyle.italic,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                      width: 54,
                                      height: 1.4,
                                      color: AppColors.goldLight
                                          .withValues(alpha: 0.7)),
                                  const SizedBox(width: 10),
                                  Transform.rotate(
                                    angle: 0.785,
                                    child: Container(
                                        width: 8,
                                        height: 8,
                                        color: AppColors.goldMain),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                      width: 54,
                                      height: 1.4,
                                      color: AppColors.goldLight
                                          .withValues(alpha: 0.7)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Selamat datang kembali',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Masuk untuk melanjutkan aktivitasmu di pesantren dan sekolah.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.68),
                                    fontSize: 12),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding:
                                    const EdgeInsets.fromLTRB(18, 16, 18, 18),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.90),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                      color: AppColors.goldLight, width: 1.4),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.goldMain
                                          .withValues(alpha: 0.35),
                                      blurRadius: 34,
                                      spreadRadius: 2,
                                      offset: const Offset(0, 6),
                                    ),
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.25),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: Container(
                                          width: 44,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [
                                                AppColors.goldMain,
                                                AppColors.goldLight
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      const Text(
                                        'Masuk Akun Sekolah',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Gunakan akun Siswa, Guru, Admin, Orang Tua, atau Peserta PPL.',
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textSecondary),
                                      ),
                                      const SizedBox(height: 14),
                                      if (_error != null) ...[
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFEF2F2),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                                color: const Color(0xFFFECACA)),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.error_outline,
                                                  color: Color(0xFFDC2626),
                                                  size: 18),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  _error!,
                                                  style: const TextStyle(
                                                    color: Color(0xFF991B1B),
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                      TextFormField(
                                        controller: _usernameCtrl,
                                        textInputAction: TextInputAction.next,
                                        decoration: _loginField(
                                            'Username / NIS / NUPTK',
                                            Icons.person_outline_rounded),
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                                ? 'Username wajib diisi'
                                                : null,
                                      ),
                                      const SizedBox(height: 14),
                                      TextFormField(
                                        controller: _passwordCtrl,
                                        obscureText: _obscure,
                                        textInputAction: TextInputAction.done,
                                        onFieldSubmitted: (_) => _submit(),
                                        decoration: _loginField(
                                          'Kata Sandi',
                                          Icons.lock_outline_rounded,
                                          suffixIcon: IconButton(
                                            onPressed: () => setState(
                                                () => _obscure = !_obscure),
                                            icon: Icon(
                                              _obscure
                                                  ? Icons.visibility_outlined
                                                  : Icons
                                                      .visibility_off_outlined,
                                            ),
                                          ),
                                        ),
                                        validator: (v) =>
                                            (v == null || v.isEmpty)
                                                ? 'Kata sandi wajib diisi'
                                                : null,
                                      ),
                                      const SizedBox(height: 16),
                                      Listener(
                                        onPointerDown: (_) => setState(
                                            () => _buttonPressed = true),
                                        onPointerUp: (_) => setState(
                                            () => _buttonPressed = false),
                                        onPointerCancel: (_) => setState(
                                            () => _buttonPressed = false),
                                        child: AnimatedScale(
                                          scale: (_buttonPressed &&
                                                  !AppMotion.reduced(context))
                                              ? 0.95
                                              : 1.0,
                                          duration: AppMotion.duration(
                                              context, AppMotion.fast),
                                          curve: Curves.easeOutBack,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  AppColors.emeraldDeep,
                                                  AppColors.emeraldLight
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: AppColors.emeraldDeep
                                                      .withValues(alpha: 0.35),
                                                  blurRadius: 14,
                                                  offset: const Offset(0, 7),
                                                ),
                                              ],
                                            ),
                                            child: ElevatedButton(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    Colors.transparent,
                                                shadowColor: Colors.transparent,
                                                foregroundColor: Colors.white,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 15),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                              ),
                                              onPressed:
                                                  _loading ? null : _submit,
                                              child: _loading
                                                  ? const SizedBox(
                                                      width: 20,
                                                      height: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2.2,
                                                        color:
                                                            AppColors.goldLight,
                                                      ),
                                                    )
                                                  : const Text(
                                                      'Masuk Sekarang  →',
                                                      style: TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w800),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_showBiometric) ...[
                                        const SizedBox(height: 10),
                                        Row(children: [
                                          Expanded(
                                              child: Container(
                                                  height: 1,
                                                  color:
                                                      AppColors.emeraldSoft)),
                                          const Padding(
                                            padding: EdgeInsets.symmetric(
                                                horizontal: 10),
                                            child: Text('atau',
                                                style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors
                                                        .textSecondary)),
                                          ),
                                          Expanded(
                                              child: Container(
                                                  height: 1,
                                                  color:
                                                      AppColors.emeraldSoft)),
                                        ]),
                                        const SizedBox(height: 10),
                                        PressableScale(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFFFFF8E1),
                                                  Color(0xFFFFECB3)
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              border: Border.all(
                                                  color: AppColors.goldMain,
                                                  width: 1.2),
                                            ),
                                            child: OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    AppColors.emeraldDeep,
                                                side: BorderSide.none,
                                                minimumSize:
                                                    const Size.fromHeight(48),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 14,
                                                        vertical: 10),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                              ),
                                              onPressed: _bioBusy || _loading
                                                  ? null
                                                  : _biometricLogin,
                                              icon: _bioBusy
                                                  ? const SizedBox(
                                                      width: 18,
                                                      height: 18,
                                                      child:
                                                          CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: AppColors
                                                            .emeraldDeep,
                                                      ),
                                                    )
                                                  : Icon(_bioIcon, size: 20),
                                              label: Text(
                                                _bioBusy
                                                    ? 'Menunggu ${_shownKind.label}...'
                                                    : 'Masuk dengan ${_shownKind.label}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight:
                                                        FontWeight.w800),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'untuk akun @${widget.previewBiometricKind != null ? widget.previewUsername : _bioUsername} di HP ini',
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              // Motto usulan (belum ada motto resmi di aplikasi).
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                      width: 36,
                                      height: 1.2,
                                      color: AppColors.goldLight
                                          .withValues(alpha: 0.55)),
                                  const SizedBox(width: 10),
                                  Transform.rotate(
                                    angle: 0.785,
                                    child: Container(
                                        width: 7,
                                        height: 7,
                                        color: AppColors.goldMain),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                      width: 36,
                                      height: 1.2,
                                      color: AppColors.goldLight
                                          .withValues(alpha: 0.55)),
                                ],
                              ),
                              const SizedBox(height: 9),
                              const Text(
                                'Berilmu  •  Berakhlak  •  Berprestasi',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.goldLight,
                                  fontFamily: 'serif',
                                  fontSize: 16.5,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 18),
                              Text(
                                'Aplikasi resmi SMK Salafiyah Syafi\'iyah\n'
                                'PP Salafiyah Syafi\'iyah Al-Fadly Sumenep\n'
                                'Untuk santri, siswa, guru, dan tenaga kependidikan.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Syafiiyah Mobile versi 2.5.0 • $year',
                                style: TextStyle(
                                  color: AppColors.goldLight
                                      .withValues(alpha: 0.85),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _loginField(String label, IconData icon,
      {Widget? suffixIcon}) {
    OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.emeraldMain),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF2F7F4),
      border: border(AppColors.emeraldSoft, 1),
      enabledBorder: border(AppColors.emeraldSoft, 1),
      focusedBorder: border(AppColors.goldMain, 1.6),
      errorBorder: border(const Color(0xFFFECACA), 1),
      focusedErrorBorder: border(const Color(0xFFDC2626), 1.4),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _glowCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _logoCircle(String assetPath) {
    const d = 60.0;
    return Container(
      width: d,
      height: d,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.goldLight, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Image.asset(assetPath, fit: BoxFit.contain),
    );
  }
}

/// Ornamen login: garis lengkung emas halus + pola belah ketupat samar,
/// senada header dashboard & kartu pelajar.
class _LoginOrnamentPainter extends CustomPainter {
  const _LoginOrnamentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final curves = <(double, double, double)>[
      (0.0, 0.38, 1.7),
      (16.0, 0.26, 1.4),
      (32.0, 0.17, 1.2),
    ];
    for (final (dy, alpha, width) in curves) {
      final path = Path()
        ..moveTo(size.width * 0.30, -10 + dy * 0.4)
        ..quadraticBezierTo(
          size.width * 0.72,
          size.height * 0.16 + dy,
          size.width + 12,
          size.height * 0.34 + dy,
        );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = AppColors.goldLight.withValues(alpha: alpha),
      );
      final path2 = Path()
        ..moveTo(-12, size.height * 0.62 + dy)
        ..quadraticBezierTo(
          size.width * 0.28,
          size.height * 0.92 + dy * 0.5,
          size.width * 0.66,
          size.height + 10,
        );
      canvas.drawPath(
        path2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = AppColors.goldLight.withValues(alpha: alpha * 0.7),
      );
    }
    // Gelombang besar hijau-emas di bagian bawah layar.
    final wave = Path()
      ..moveTo(0, size.height * 0.86)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.78,
        size.width * 0.55,
        size.height * 0.94,
        size.width,
        size.height * 0.84,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = AppColors.emeraldLight.withValues(alpha: 0.13),
    );
    for (final (dy, alpha, width) in <(double, double, double)>[
      (0.0, 0.55, 1.8),
      (-14.0, 0.32, 1.4),
      (-28.0, 0.18, 1.2),
    ]) {
      final crest = Path()
        ..moveTo(0, size.height * 0.86 + dy)
        ..cubicTo(
          size.width * 0.30,
          size.height * 0.78 + dy,
          size.width * 0.55,
          size.height * 0.94 + dy,
          size.width,
          size.height * 0.84 + dy,
        );
      canvas.drawPath(
        crest,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = AppColors.goldLight.withValues(alpha: alpha),
      );
    }
    // Titik emas teratur mengikuti gelombang bawah.
    final dot = Paint()..color = AppColors.goldLight.withValues(alpha: 0.35);
    for (var i = 0; i < 9; i++) {
      final x = size.width * (0.08 + i * 0.105);
      final y = size.height * 0.90 + (i.isEven ? -6.0 : 6.0);
      canvas.drawCircle(Offset(x, y), 2.2, dot);
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.goldLight.withValues(alpha: 0.13);
    const step = 30.0;
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 4; c++) {
        final cx = size.width - 16 - c * step - (r.isOdd ? step / 2 : 0);
        final cy = 10.0 + r * step * 0.72;
        final d = step * 0.52;
        final path = Path()
          ..moveTo(cx, cy - d)
          ..lineTo(cx + d, cy)
          ..lineTo(cx, cy + d)
          ..lineTo(cx - d, cy)
          ..close();
        canvas.drawPath(path, stroke);
      }
    }
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 4; c++) {
        final cx = 16.0 + c * step + (r.isOdd ? step / 2 : 0);
        final cy = size.height - 14 - r * step * 0.72;
        final d = step * 0.52;
        final path = Path()
          ..moveTo(cx, cy - d)
          ..lineTo(cx + d, cy)
          ..lineTo(cx, cy + d)
          ..lineTo(cx - d, cy)
          ..close();
        canvas.drawPath(path, stroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LoginOrnamentPainter oldDelegate) => false;
}
