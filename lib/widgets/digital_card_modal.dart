import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';

class DigitalCardModal extends StatefulWidget {
  const DigitalCardModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DigitalCardModal(),
    );
  }

  @override
  State<DigitalCardModal> createState() => _DigitalCardModalState();
}

class _DigitalCardModalState extends State<DigitalCardModal> {
  final GlobalKey _cardKey = GlobalKey();
  bool _loading = true;
  bool _exporting = false;
  bool _showBack = false;
  String? _error;
  Map<String, dynamic>? _card;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ApiClient.instance.getStudentDigitalCard();
      if (!mounted) return;
      setState(() {
        _card = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _exportPng() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      // CR80 @300dpi = 1011 x 638 px; rasio kartu sudah 85,60:53,98.
      final pixelRatio = 1011 / boundary.size.width;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final name = (_card?['nis'] ?? 'santri')
          .toString()
          .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
      final file = File('${dir.path}/kartu_pelajar_$name.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Kartu Pelajar Digital CR80 - SMK Salafiyah Syafi\'iyah',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengekspor kartu: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = AppResponsive.isCompact(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          margin:
              EdgeInsets.fromLTRB(compact ? 8 : 12, 48, compact ? 8 : 12, 16),
          padding: EdgeInsets.all(compact ? 12 : 16),
          decoration: BoxDecoration(
            color: AppColors.emeraldDark,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
                color: AppColors.goldLight.withValues(alpha: 0.7), width: 1.4),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.badge_rounded,
                          color: AppColors.goldLight, size: 20),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'KARTU PELAJAR DIGITAL (CR80)',
                        style: TextStyle(
                          color: AppColors.goldLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child:
                        CircularProgressIndicator(color: AppColors.goldLight),
                  )
                else if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                            onPressed: _load, child: const Text('Coba Lagi')),
                      ],
                    ),
                  )
                else ...[
                  RepaintBoundary(
                    key: _cardKey,
                    child: _showBack ? _buildBackCard() : _buildFrontCard(),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ukuran standar KTP/ATM (CR80): 85,60 \u00d7 53,98 mm',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.goldLight,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _sideButton('Sisi Depan', !_showBack, () {
                            setState(() => _showBack = false);
                          }),
                        ),
                        Expanded(
                          child: _sideButton('Sisi Belakang', _showBack, () {
                            setState(() => _showBack = true);
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emeraldMain,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                              color: AppColors.emeraldLight
                                  .withValues(alpha: 0.5)),
                        ),
                      ),
                      onPressed: _exporting ? null : _exportPng,
                      icon: _exporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.download_rounded,
                              color: AppColors.goldLight),
                      label: Text(
                        _exporting
                            ? 'Menyiapkan PNG HD...'
                            : 'Unduh Kartu Pelajar (PNG HD)',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sideButton(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.emeraldLight : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _logoBadge(String asset) {
    return Container(
      width: 33,
      height: 33,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.goldLight, AppColors.goldMain],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.goldMain.withValues(alpha: 0.45),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: CircleAvatar(
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(2.5),
          child: Image.asset(asset),
        ),
      ),
    );
  }

  Widget _goldLine() {
    return Container(
      height: 2.5,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.goldMain,
            AppColors.goldLight,
            AppColors.goldMain,
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardShell() {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.goldMain, width: 1.4),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.30),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    );
  }

  /// Kartu selalu rasio CR80 persis (85,60 x 53,98 mm = 1,586) di layar
  /// berapa pun lebar HP: isi dirancang pada kanvas tetap 380 x 239,63
  /// lalu diskalakan utuh oleh FittedBox.
  Widget _cr80(Widget card) {
    return AspectRatio(
      aspectRatio: 85.60 / 53.98,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(width: 380, height: 380 * 53.98 / 85.60, child: card),
      ),
    );
  }

  Widget _buildFrontCard() {
    final c = _card!;
    final photoUrl = ApiClient.resolveMediaUrl((c['photo'] ?? '').toString());
    final verifyUrl =
        (c['verification_url'] ?? c['barcode_payload'] ?? 'SMKSS').toString();

    return _cr80(Container(
      decoration: _cardShell(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kepala kartu: hijau gradasi + lengkung emas + pola Islami halus.
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.emeraldDark,
                  AppColors.emeraldDeep,
                  AppColors.emeraldMain,
                ],
              ),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _CardOrnamentPainter(onDark: true),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Row(
                    children: [
                      _logoBadge('assets/images/logo-pondok-al-fadly.png'),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          children: [
                            const Text(
                              "PONDOK PESANTREN SALAFIYAH SYAFI'IYAH AL-FADLY",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 7.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              (c['school_name'] ?? "SMK SALAFIYAH SYAFI'IYAH")
                                  .toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              (c['school_address'] ?? 'Rubaru, Sumenep')
                                  .toString(),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 6.8),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 9),
                      _logoBadge('assets/images/logo-smk-salafiyah.png'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _goldLine(),
          // Badan kartu: krem kehijauan lembut + lengkung emas + watermark.
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFFBEB), Color(0xFFF0FDF4)],
                ),
              ),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _CardOrnamentPainter(onDark: false),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -18,
                    top: 18,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.07,
                        child: Image.asset(
                          'assets/images/logo-smk-salafiyah.png',
                          width: 150,
                          height: 150,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            // Foto berbingkai emas gradasi.
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.goldLight,
                                    AppColors.goldMain,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(11),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.goldMain
                                        .withValues(alpha: 0.40),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Container(
                                width: 66,
                                height: 82,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDC2626),
                                  borderRadius: BorderRadius.circular(8.5),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: photoUrl.isNotEmpty
                                    ? Image.network(
                                        photoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(
                                          Icons.person,
                                          color: Colors.white,
                                          size: 42,
                                        ),
                                      )
                                    : const Icon(Icons.person,
                                        color: Colors.white, size: 42),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldSoft,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppColors.goldMain
                                      .withValues(alpha: 0.55),
                                ),
                              ),
                              child: Text(
                                (c['validity'] ?? 'Berlaku selama siswa')
                                    .toString(),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 6.3,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.emeraldDeep,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _row('NAMA', (c['name'] ?? '-').toString(),
                                  bold: true, big: true),
                              _row('NIS / NISN',
                                  '${c['nis'] ?? '-'} / ${c['nisn'] ?? '-'}'),
                              _row('TTL', (c['birth_info'] ?? '-').toString()),
                              _row('ALAMAT', (c['address'] ?? '-').toString()),
                              _row('KEAHLIAN',
                                  (c['major_name'] ?? 'TKJ').toString(),
                                  color: AppColors.emeraldMain, bold: true),
                              const Spacer(),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  // Area tanda tangan kepala sekolah.
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          (c['issue_date'] ?? 'Sumenep')
                                              .toString(),
                                          style: const TextStyle(
                                              fontSize: 7.2,
                                              color: AppColors.textPrimary),
                                        ),
                                        const Text(
                                          'Kepala Sekolah',
                                          style: TextStyle(
                                              fontSize: 7.2,
                                              color: AppColors.textSecondary),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          (c['principal_name'] ??
                                                  'NUR JAMIK, S.Pd')
                                              .toString(),
                                          style: const TextStyle(
                                            fontSize: 8,
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.emeraldDark,
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor: AppColors.goldMain,
                                            decorationThickness: 1.6,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        const Text(
                                          'Ditandatangani secara elektronik',
                                          style: TextStyle(
                                            fontSize: 6,
                                            fontStyle: FontStyle.italic,
                                            color: AppColors.emeraldMain,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // QR verifikasi besar berbingkai emas.
                                  Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: AppColors.goldMain,
                                            width: 1.4,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.goldMain
                                                  .withValues(alpha: 0.30),
                                              blurRadius: 7,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: QrImageView(
                                          data: verifyUrl,
                                          size: 50,
                                          padding: EdgeInsets.zero,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      const Text(
                                        'Scan untuk verifikasi',
                                        style: TextStyle(
                                          fontSize: 6.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.emeraldDeep,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _goldLine(),
        ],
      ),
    ));
  }

  Widget _buildBackCard() {
    final c = _card!;
    const rules = [
      'Kartu ini adalah identitas resmi santri/siswa SMK Salafiyah Syafi\'iyah.',
      'Berlaku selama tercatat aktif sebagai peserta didik.',
      'Keaslian kartu dapat diverifikasi melalui pemindaian QR Code resmi.',
      'Apabila menemukan kartu ini, mohon kembalikan ke sekretariat sekolah.',
    ];
    return _cr80(Container(
      decoration: _cardShell(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.emeraldDark,
                  AppColors.emeraldDeep,
                  AppColors.emeraldMain,
                ],
              ),
            ),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _CardOrnamentPainter(onDark: true),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Row(
                    children: [
                      _logoBadge('assets/images/logo-smk-salafiyah.png'),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'KETENTUAN KARTU PELAJAR',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 11.5,
                                letterSpacing: 0.4,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              "SMK Salafiyah Syafi'iyah • Kartu Digital CR80",
                              style: TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _goldLine(),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFFFBEB), Color(0xFFF0FDF4)],
                ),
              ),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _CardOrnamentPainter(onDark: false),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -18,
                    bottom: 6,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: 0.07,
                        child: Image.asset(
                          'assets/images/logo-pondok-al-fadly.png',
                          width: 140,
                          height: 140,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < rules.length; i++) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 18,
                                height: 18,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [
                                      AppColors.goldLight,
                                      AppColors.goldMain,
                                    ],
                                  ),
                                ),
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.emeraldDark,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    rules[i],
                                    style: const TextStyle(
                                      fontSize: 10,
                                      height: 1.45,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (i < rules.length - 1) const SizedBox(height: 6),
                        ],
                        const Spacer(),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color:
                                AppColors.emeraldSoft.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.goldMain.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kode Verifikasi: ${c['verification_code'] ?? '-'}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 10.5,
                                  color: AppColors.emeraldDeep,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Status: ${c['status'] ?? 'SANTRI AKTIF'} • TA ${c['academic_year'] ?? ''}',
                                style: const TextStyle(
                                    fontSize: 9.5,
                                    color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _goldLine(),
        ],
      ),
    ));
  }

  Widget _row(String label, String value,
      {bool bold = false, bool big = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 62,
            child: Padding(
              padding: const EdgeInsets.only(top: 1.5),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 7.2,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: AppColors.goldDark,
                ),
              ),
            ),
          ),
          const Text(': ',
              style: TextStyle(fontSize: 8.5, color: AppColors.goldDark)),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: big ? 10.5 : 8.8,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                color: color ?? AppColors.textPrimary,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ornamen kartu pelajar: garis lengkung emas berlapis + pola belah ketupat
/// Islami halus. [onDark] untuk kepala hijau, selainnya untuk badan krem.
class _CardOrnamentPainter extends CustomPainter {
  const _CardOrnamentPainter({required this.onDark});

  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final base = onDark ? AppColors.goldLight : AppColors.goldMain;
    // Lengkung emas menyapu diagonal.
    final curves = <(double, double, double)>[
      (0.0, onDark ? 0.50 : 0.28, 1.6),
      (13.0, onDark ? 0.34 : 0.19, 1.3),
      (26.0, onDark ? 0.22 : 0.12, 1.1),
    ];
    for (final (dy, alpha, width) in curves) {
      final path = Path()
        ..moveTo(size.width * 0.34, -8 + dy * 0.4)
        ..quadraticBezierTo(
          size.width * 0.74,
          size.height * 0.22 + dy,
          size.width + 10,
          size.height * 0.58 + dy,
        );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = base.withValues(alpha: alpha),
      );
    }
    // Lengkung pendamping kiri bawah.
    final path2 = Path()
      ..moveTo(-10, size.height * 0.52)
      ..quadraticBezierTo(
        size.width * 0.24,
        size.height * 0.98,
        size.width * 0.62,
        size.height + 8,
      );
    canvas.drawPath(
      path2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = base.withValues(alpha: onDark ? 0.20 : 0.14),
    );
    // Pola belah ketupat saling kunci di sudut kanan atas.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = base.withValues(alpha: onDark ? 0.16 : 0.13);
    const step = 26.0;
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 4; c++) {
        final cx = size.width - 14 - c * step - (r.isOdd ? step / 2 : 0);
        final cy = 4.0 + r * step * 0.72;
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
    // Titik emas teratur kecil.
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 4; c++) {
        canvas.drawCircle(
          Offset(18.0 + c * 14, size.height - 16 - r * 14),
          1.4,
          Paint()
            ..color =
                base.withValues(alpha: (onDark ? 0.34 : 0.22) - 0.04 * (c + r)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CardOrnamentPainter oldDelegate) =>
      oldDelegate.onDark != onDark;
}
