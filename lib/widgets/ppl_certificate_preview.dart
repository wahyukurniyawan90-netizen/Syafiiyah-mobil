import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/ppl_certificate.dart';

/// Pratinjau sertifikat PPL premium modern hijau-emas
/// (perintah Sandi 2026-12-19): landscape A4, background
/// gradasi + ornamen geometri Islami halus + gelombang emas +
/// watermark logo + bingkai ganda, kop sekolah + pondok,
/// tanda tangan basah kepala sekolah (gambar resmi unggahan
/// server — TIDAK dipalsukan; bila belum ada tampil area
/// resmi menunggu unggahan) DAN QR code validasi ke halaman
/// website. Desain server-side PDF di Antigravity wajib
/// memakai background yang sama (API_REQUEST.md butir 10).
///
/// Kanvas tetap 842x595 (A4 landscape) diskalakan FittedBox,
/// jadi tidak overflow di lebar HP berapa pun / font besar.
class PplCertificatePreview extends StatelessWidget {
  final Map<String, dynamic> participant;
  final PplCertificateGate? gate;

  /// true = data contoh, pita PRATINJAU tampil jelas.
  final bool preview;
  const PplCertificatePreview({
    super.key,
    required this.participant,
    this.gate,
    this.preview = false,
  });

  String _s(List<String> keys, [String fallback = '']) {
    for (final k in keys) {
      final v = (participant[k] ?? '').toString().trim();
      if (v.isNotEmpty && v != 'null') return v;
    }
    return fallback;
  }

  static const _months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String _date(dynamic raw) {
    final d = DateTime.tryParse((raw ?? '').toString());
    if (d == null) return (raw ?? '').toString();
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  String get _predicate {
    final raw = participant['final_score'] ?? participant['assessment_score'];
    final score = raw is num ? raw : num.tryParse('${raw ?? ''}');
    final given = _s(['predicate', 'predikat']);
    if (given.isNotEmpty) return given;
    if (score == null) return preview ? 'Sangat Baik' : '';
    if (score >= 90) return 'Sangat Baik';
    if (score >= 80) return 'Baik';
    if (score >= 70) return 'Cukup';
    return 'Perlu Pembinaan';
  }

  String get _scoreText {
    final raw = participant['final_score'] ?? participant['assessment_score'];
    if (raw != null && '$raw'.trim().isNotEmpty) return '$raw';
    return preview ? '92' : '-';
  }

  @override
  Widget build(BuildContext context) {
    final g = gate ?? PplCertificateGate.from(participant);
    // Terkunci (bukan pratinjau contoh): watermark TERKUNCI dan
    // TANPA QR/kode/nomor/tanda tangan/stempel tervalidasi.
    // QR contoh hanya di mode pratinjau, berlabel jelas.
    final locked = !g.unlocked && !preview;
    final name = _s(['name', 'participant_name'], 'Nama Peserta PPL')
        .replaceFirst(RegExp(r'^Contoh:\s*'), '');
    final university = _s(['university', 'campus'], 'Universitas');
    final major = _s(['major', 'program_study'], 'Program Studi');
    final mentor = _s(['mentor_teacher_name', 'mentor_name'], 'Guru Pamong');
    final subject = _s(['subject_name', 'subject'], 'Mata Pelajaran');
    final className = _s(['class_name', 'class'], '-');
    final period =
        '${_date(participant['start_date'])} – ${_date(participant['end_date'])}';
    final number = g.certificateNumber.isNotEmpty
        ? g.certificateNumber
        : _s(
            ['certificate_number'],
            preview
                ? 'SERT/PPL/2027/CONTOH-001'
                : 'Nomor menyusul dari server');
    final verifyCode = _s(['verification_code', 'certificate_code'],
        preview ? 'CONTOH-PRATINJAU' : '');
    final qrData = g.qrPayload.isNotEmpty
        ? g.qrPayload
        : g.verificationUrl.isNotEmpty
            ? g.verificationUrl
            : _s(
                ['verification_url', 'qr_payload'],
                'https://smksalafiyahsyafiiyah.sch.id/'
                'validasi-sertifikat/${verifyCode.isEmpty ? 'contoh-pratinjau' : verifyCode}');
    final signatureUrl = g.signatureUrl.isNotEmpty
        ? ApiClient.resolveMediaUrl(g.signatureUrl)
        : ApiClient.resolveMediaUrl(
            _s(['signature_url', 'principal_signature_url']));
    final principalName = g.principalName.isNotEmpty
        ? g.principalName
        : _s(['principal_name', 'headmaster_name'],
            preview ? 'Nama Kepala Sekolah' : 'Kepala Sekolah');
    final issued = _date(participant['certificate_issued_at'] ??
        participant['principal_approved_at'] ??
        participant['delegated_approved_at']);

    // Desain cetak tetap: skala font HP tidak menggelembungkan
    // isi sertifikat; keseluruhan diskalakan FittedBox.
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: const TextScaler.linear(1)),
      child: AspectRatio(
        aspectRatio: 842 / 595,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 842,
            height: 595,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(children: [
                // Background gradasi krem -> hijau lembut.
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFDF5),
                          Color(0xFFF7F3E2),
                          Color(0xFFE6F4EF),
                        ],
                      ),
                    ),
                  ),
                ),
                // Ornamen geometri Islami halus + gelombang emas.
                const Positioned.fill(child: CustomPaint(painter: _CertBg())),
                // Watermark logo tengah.
                Center(
                  child: Opacity(
                    opacity: 0.07,
                    child: Image.asset(
                      'assets/images/logo-smk-salafiyah.png',
                      width: 330,
                      height: 330,
                      cacheWidth: 660,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                // Bingkai ganda hijau-emas.
                Positioned.fill(
                  child: Container(
                    margin: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      border:
                          Border.all(color: AppColors.emeraldDeep, width: 3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    margin: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.goldMain, width: 1.4),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                // Sudut ornamen.
                for (final a in const [
                  Alignment.topLeft,
                  Alignment.topRight,
                  Alignment.bottomLeft,
                  Alignment.bottomRight,
                ])
                  Align(
                    alignment: a,
                    child: Padding(
                      padding: const EdgeInsets.all(30),
                      child: Transform.rotate(
                        angle: math.pi / 4,
                        child: Container(
                          width: 15,
                          height: 15,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [
                              AppColors.goldMain,
                              AppColors.emeraldMain,
                            ]),
                            border: Border.all(color: Colors.white, width: 1.6),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (preview)
                  Positioned(
                    top: 34,
                    right: -34,
                    child: Transform.rotate(
                      angle: 0.6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 44, vertical: 5),
                        color: AppColors.goldDark,
                        child: const Text(
                          'PRATINJAU CONTOH',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.6),
                        ),
                      ),
                    ),
                  ),
                // Area aman isi: jauh di dalam bingkai dalam
                // (22) agar logo besar & teks pojok bawah tidak
                // menyentuh garis oranye/hijau (perintah Sandi).
                Padding(
                  padding: const EdgeInsets.fromLTRB(64, 36, 64, 34),
                  child: Column(children: [
                    // Kop sekolah + pondok.
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      _logo('assets/images/logo-pondok-al-fadly.png',
                          wide: true),
                      const SizedBox(width: 14),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(children: [
                            // Nama pondok BESAR gradasi emas
                            // premium (perintah Sandi
                            // 2026-12-19), tegak kapital,
                            // seimbang dengan nama SMK di
                            // bawahnya, tetap terbaca di
                            // background krem. Bayangan emas
                            // tua tipis memberi kesan timbul.
                            Stack(children: [
                              Transform.translate(
                                offset: const Offset(0, 1.4),
                                child: const Text(
                                  'PONDOK PESANTREN SALAFIYAH SYAFI\'IYAH AL-FADLY',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                      color: Color(0x558A5A00)),
                                ),
                              ),
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF8A5A00),
                                    Color(0xFFD97706),
                                    Color(0xFFF59E0B),
                                    Color(0xFF92400E),
                                  ],
                                  stops: [0, 0.38, 0.62, 1],
                                ).createShader(bounds),
                                blendMode: BlendMode.srcIn,
                                child: const Text(
                                  'PONDOK PESANTREN SALAFIYAH SYAFI\'IYAH AL-FADLY',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                      color: Colors.white),
                                ),
                              ),
                            ]),
                            const SizedBox(height: 3),
                            const Text(
                              'SMK SALAFIYAH SYAFI\'IYAH',
                              style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.2,
                                  color: AppColors.emeraldDark),
                            ),
                            const SizedBox(height: 3),
                            Container(
                              height: 2.4,
                              width: 400,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(colors: [
                                  Colors.transparent,
                                  AppColors.goldMain,
                                  AppColors.emeraldMain,
                                  AppColors.goldMain,
                                  Colors.transparent,
                                ]),
                              ),
                            ),
                          ]),
                        ),
                      ),
                      const SizedBox(width: 14),
                      _logo('assets/images/logo-smk-salafiyah.png'),
                    ]),
                    const SizedBox(height: 2),
                    const Text(
                      'SERTIFIKAT',
                      style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 9,
                          color: AppColors.emeraldDark),
                    ),
                    const Text(
                      'PRAKTIK PENGALAMAN LAPANGAN (PPL)',
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3.4,
                          color: AppColors.goldDark),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      locked ? 'Nomor: — (terkunci)' : 'Nomor: $number',
                      style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 5),
                    const Text('Diberikan kepada',
                        style: TextStyle(
                            fontSize: 13.5,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textSecondary)),
                    const SizedBox(height: 3),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: AppColors.emeraldDark),
                    ),
                    Container(
                      height: 2,
                      width: 380,
                      margin: const EdgeInsets.only(top: 5),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [
                          Colors.transparent,
                          AppColors.goldMain,
                          Colors.transparent,
                        ]),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$university  •  $major',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Telah menyelesaikan Praktik Pengalaman Lapangan (PPL) '
                      'mata pelajaran $subject di kelas $className\n'
                      'pada $period, dibimbing oleh guru pamong $mentor, '
                      'dengan hasil sebagai berikut:',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 11.5,
                          height: 1.4,
                          color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 5),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      _chip('Nilai Akhir', _scoreText),
                      const SizedBox(width: 12),
                      _chip('Predikat', _predicate.isEmpty ? '-' : _predicate),
                    ]),
                    const Spacer(),
                    // QR validasi | stempel | tanda tangan kepsek.
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      SizedBox(
                        width: 210,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (locked)
                                Container(
                                  width: 78,
                                  height: 78,
                                  decoration: BoxDecoration(
                                    color: AppColors.goldSoft,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: AppColors.goldMain, width: 1.6),
                                  ),
                                  child: const Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.lock_rounded,
                                            size: 30,
                                            color: AppColors.goldDark),
                                        SizedBox(height: 3),
                                        Text('TERKUNCI',
                                            style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 1,
                                                color: AppColors.goldDark)),
                                      ]),
                                )
                              else
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: AppColors.goldMain, width: 1.6),
                                  ),
                                  child: QrImageView(
                                    data: qrData,
                                    size: 64,
                                    padding: EdgeInsets.zero,
                                    eyeStyle: const QrEyeStyle(
                                        eyeShape: QrEyeShape.square,
                                        color: AppColors.emeraldDark),
                                    dataModuleStyle: const QrDataModuleStyle(
                                        dataModuleShape:
                                            QrDataModuleShape.square,
                                        color: AppColors.emeraldDark),
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Text(
                                locked
                                    ? 'QR validasi muncul setelah\nsertifikat disahkan'
                                    : preview
                                        ? 'Pindai QR untuk validasi\n(contoh pratinjau, bukan asli)'
                                        : 'Pindai QR untuk validasi\nsertifikat di website sekolah',
                                style: const TextStyle(
                                    fontSize: 10,
                                    height: 1.35,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary),
                              ),
                              if (!locked && verifyCode.isNotEmpty)
                                Text(
                                  preview
                                      ? 'Kode contoh: $verifyCode'
                                      : 'Kode: $verifyCode',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.emeraldDeep),
                                ),
                            ]),
                      ),
                      const Spacer(),
                      _seal(locked: locked),
                      const Spacer(),
                      SizedBox(
                        width: 250,
                        child: Column(children: [
                          Text(
                            !locked && issued.isNotEmpty
                                ? 'Sumenep, $issued'
                                : 'Sumenep, ....................',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Kepala Sekolah',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          // Area tanda tangan basah resmi. Gambar
                          // hanya dari unggahan server; tidak
                          // pernah dipalsukan aplikasi.
                          SizedBox(
                            height: 36,
                            child: locked
                                ? _signatureLocked()
                                : signatureUrl.isNotEmpty
                                    ? Image.network(
                                        signatureUrl,
                                        cacheWidth: 600,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            _signatureWaiting(),
                                      )
                                    : _signatureWaiting(),
                          ),
                          Container(
                              height: 1.6,
                              width: 220,
                              color: AppColors.emeraldDeep),
                          const SizedBox(height: 5),
                          Text(
                            locked ? '........................' : principalName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.emeraldDark),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            locked
                                ? 'Belum disahkan — menunggu pamong + kepsek'
                                : g.endorsementLabel,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.goldDark),
                          ),
                        ]),
                      ),
                    ]),
                  ]),
                ),
                if (locked)
                  Center(
                    child: Transform.rotate(
                      angle: -0.42,
                      child: Text(
                        'TERKUNCI',
                        style: TextStyle(
                          fontSize: 92,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 14,
                          color: AppColors.goldDark.withValues(alpha: 0.16),
                        ),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _logo(String asset, {bool wide = false}) => Container(
        width: wide ? 132 : 80,
        height: 80,
        padding: EdgeInsets.all(wide ? 8 : 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: AppColors.goldMain, width: 1.8),
        ),
        child: Image.asset(asset,
            fit: BoxFit.contain,
            cacheWidth: 360,
            errorBuilder: (_, __, ___) => const Icon(Icons.school_rounded,
                color: AppColors.emeraldDeep, size: 44)),
      );

  Widget _chip(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [AppColors.emeraldDeep, AppColors.emeraldMain]),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.goldMain, width: 1.3),
        ),
        child: Text(
          '$label: $value',
          style: const TextStyle(
              color: Colors.white, fontSize: 13, fontWeight: FontWeight.w900),
        ),
      );

  Widget _seal({bool locked = false}) => Container(
        width: 70,
        height: 70,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(colors: [
            Color(0xFFFDE68A),
            AppColors.goldMain,
            AppColors.goldDark,
          ]),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: [
            BoxShadow(
                color: AppColors.goldDark.withValues(alpha: 0.35),
                blurRadius: 14,
                offset: const Offset(0, 5)),
          ],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(locked ? Icons.lock_rounded : Icons.workspace_premium_rounded,
              color: Colors.white, size: 34),
          const SizedBox(height: 2),
          Text(
            locked
                ? 'TERKUNCI'
                : preview
                    ? 'CONTOH'
                    : 'TERVALIDASI',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 9.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2),
          ),
        ]),
      );

  Widget _signatureLocked() => Container(
        width: 220,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.goldSoft.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.goldMain),
        ),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_rounded, size: 16, color: AppColors.goldDark),
          SizedBox(width: 6),
          Text(
            'Tanda tangan terkunci',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: AppColors.goldDark),
          ),
        ]),
      );

  Widget _signatureWaiting() => Container(
        width: 220,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.goldMain),
        ),
        child: const Text(
          'Tanda tangan basah resmi\n(menunggu unggahan server)',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              fontStyle: FontStyle.italic,
              color: AppColors.textSecondary),
        ),
      );
}

/// Background sertifikat: pola belah ketupat geometri Islami
/// sangat halus + gelombang emas-hijau di bawah + lengkung
/// cahaya di sudut. Ringan, tanpa aset gambar besar.
class _CertBg extends CustomPainter {
  const _CertBg();

  @override
  void paint(Canvas canvas, Size size) {
    final diamond = Paint()
      ..color = AppColors.emeraldMain.withValues(alpha: 0.045)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const step = 54.0;
    for (var x = -step; x < size.width + step; x += step) {
      for (var y = -step; y < size.height + step; y += step) {
        final path = Path()
          ..moveTo(x, y - 17)
          ..lineTo(x + 17, y)
          ..lineTo(x, y + 17)
          ..lineTo(x - 17, y)
          ..close();
        canvas.drawPath(path, diamond);
      }
    }

    // Lengkung cahaya sudut kiri atas + kanan bawah.
    final glow = Paint()
      ..shader = RadialGradient(colors: [
        AppColors.goldMain.withValues(alpha: 0.20),
        Colors.transparent,
      ]).createShader(
          Rect.fromCircle(center: const Offset(40, 30), radius: 300));
    canvas.drawCircle(const Offset(40, 30), 300, glow);
    final glow2 = Paint()
      ..shader = RadialGradient(colors: [
        AppColors.emeraldLight.withValues(alpha: 0.16),
        Colors.transparent,
      ]).createShader(Rect.fromCircle(
          center: Offset(size.width - 30, size.height - 20), radius: 320));
    canvas.drawCircle(Offset(size.width - 30, size.height - 20), 320, glow2);

    // Gelombang emas + hijau di dasar sertifikat.
    Path wave(double base, double amp) {
      final p = Path()..moveTo(0, size.height);
      p.lineTo(0, base);
      p.cubicTo(size.width * 0.25, base - amp, size.width * 0.38, base + amp,
          size.width * 0.55, base);
      p.cubicTo(size.width * 0.72, base - amp, size.width * 0.86,
          base + amp * 0.7, size.width, base - amp * 0.4);
      p.lineTo(size.width, size.height);
      p.close();
      return p;
    }

    canvas.drawPath(wave(size.height - 58, 26),
        Paint()..color = AppColors.goldMain.withValues(alpha: 0.20));
    canvas.drawPath(wave(size.height - 40, 22),
        Paint()..color = AppColors.emeraldMain.withValues(alpha: 0.16));
    canvas.drawPath(wave(size.height - 24, 16),
        Paint()..color = AppColors.emeraldDeep.withValues(alpha: 0.13));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
