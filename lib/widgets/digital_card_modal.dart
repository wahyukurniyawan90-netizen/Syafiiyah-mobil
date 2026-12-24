import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/offline_cache.dart';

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
  bool _offline = false;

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
      // Simpan untuk mode offline: kartu tetap bisa dibuka tanpa internet.
      await OfflineCache.save('digital_card', data);
      if (!mounted) return;
      setState(() {
        _card = data;
        _offline = false;
        _loading = false;
      });
    } catch (e) {
      final cached = await OfflineCache.loadMap('digital_card');
      if (!mounted) return;
      setState(() {
        if (cached.isNotEmpty) {
          _card = cached;
          _offline = true;
          _error = null;
        } else {
          _error = e.toString();
        }
        _loading = false;
      });
    }
  }

  Future<void> _exportPng() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final photoRaw = (_card?['photo'] ??
              _card?['photo_url'] ??
              _card?['avatar'] ??
              _card?['foto'] ??
              '')
          .toString();
      final photoUrl = ApiClient.resolveMediaUrl(photoRaw);
      if (photoUrl.isNotEmpty && mounted) {
        try {
          await precacheImage(NetworkImage(photoUrl), context);
        } catch (_) {}
      }
      final boundary =
          _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('kartu belum siap diekspor, coba lagi');
      }
      // CR80 @300dpi = 1011 x 638 px; rasio kartu sudah 85,60:53,98.
      final pixelRatio = 1011 / boundary.size.width;
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('gambar kartu gagal dibuat');
      final dir = await getTemporaryDirectory();
      final name = (_card?['nis'] ?? 'santri')
          .toString()
          .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
      final file = File('${dir.path}/kartu_pelajar_$name.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Kartu Pelajar Digital - SMK Salafiyah Syafi\'iyah',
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
                        'Kartu Pelajar',
                        style: TextStyle(
                          color: AppColors.goldLight,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    if ((_card?['academic_year'] ?? '').toString().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.goldMain.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color:
                                  AppColors.goldLight.withValues(alpha: 0.55)),
                        ),
                        child: Text(
                          'TA ${_card!['academic_year']}',
                          style: const TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                else if ((_card?['name'] ?? '').toString().trim().isEmpty &&
                    (_card?['nis'] ?? '').toString().trim().isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Data kartu pelajar belum tersedia dari server. Minta admin sekolah memeriksa data siswa Anda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                else ...[
                  RepaintBoundary(
                    key: _cardKey,
                    child: _showBack ? _buildBackCard() : _buildFrontCard(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _offline
                        ? 'Offline • kartu terakhir tersimpan • Ukuran standar KTP/ATM'
                        : 'Ukuran standar KTP/ATM',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.goldLight,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(3),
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
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.emeraldMain,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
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
        padding: const EdgeInsets.symmetric(vertical: 8),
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

  Widget _buildFrontCard() => StudentCardFace(data: _card!, back: false);

  Widget _buildBackCard() => StudentCardFace(data: _card!, back: true);
}

/// Wajah kartu pelajar v12 (depan/belakang) yang sama persis dengan
/// kartu siswa. Dipakai juga ekspor massal admin (PDF + PNG CR80)
/// agar hasil cetak percetakan identik dengan kartu di aplikasi.
/// [data] memakai kunci yang sama dengan /student/digital-card;
/// kunci kosong tampil jujur sebagai '-' / ikon orang (foto kosong).
class StudentCardFace extends StatelessWidget {
  const StudentCardFace({super.key, required this.data, required this.back});

  final Map<String, dynamic> data;
  final bool back;

  @override
  Widget build(BuildContext context) => back ? _back(context) : _front(context);

  /// Alamat dari API kadang kapital semua (mis. RUBARU) — rapikan jadi
  /// huruf awal saja yang besar (Rubaru), RT/RW tetap kapital.
  String _prettyAddress(String raw) {
    return raw.split(' ').map((w) {
      final core = w.replaceAll(RegExp(r'[^A-Za-z]'), '');
      if (core.length > 3 &&
          core == core.toUpperCase() &&
          core != 'RT' &&
          core != 'RW') {
        final lower = w.toLowerCase();
        return lower[0].toUpperCase() + lower.substring(1);
      }
      return w;
    }).join(' ');
  }

  Widget _logoBadge(String asset, {double size = 36}) {
    return Container(
      width: size,
      height: size,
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
          padding: const EdgeInsets.all(1),
          child: Image.asset(asset, fit: BoxFit.contain, cacheWidth: 240),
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
  Widget _cr80(BuildContext context, Widget card) {
    // Kartu dirancang pada kanvas tetap: skala huruf HP TIDAK boleh masuk
    // ke dalam kartu, kalau tidak teks membesar dan overflow (kuning-hitam).
    // Ukuran akhir tetap mengikuti lebar layar lewat FittedBox.
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: const TextScaler.linear(1.0)),
      child: AspectRatio(
        aspectRatio: 85.60 / 53.98,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(width: 380, height: 380 * 53.98 / 85.60, child: card),
        ),
      ),
    );
  }

  Widget _front(BuildContext context) {
    final c = data;
    final nestedStudent = c['student'];
    final photoUrl = ApiClient.resolveMediaUrl((c['photo'] ??
            c['photo_url'] ??
            c['avatar'] ??
            c['foto'] ??
            (nestedStudent is Map ? nestedStudent['photo_url'] : null) ??
            '')
        .toString());
    final verifyUrl =
        (c['verification_url'] ?? c['barcode_payload'] ?? c['nis'] ?? '-')
            .toString();

    return _cr80(
        context,
        Container(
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 1.5),
                      child: Row(
                        children: [
                          _logoBadge('assets/images/logo-pondok-al-fadly.png',
                              size: 42),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              children: [
                                ShaderMask(
                                  shaderCallback: (bounds) =>
                                      const LinearGradient(
                                    colors: [
                                      AppColors.goldLight,
                                      AppColors.goldMain
                                    ],
                                  ).createShader(bounds),
                                  child: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        "PONDOK PESANTREN SALAFIYAH SYAFI'IYAH AL-FADLY",
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontFamily: 'serif',
                                          fontSize: 9.4,
                                          height: 1.15,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.3,
                                        ),
                                      )),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  (c['school_name'] ??
                                          "SMK SALAFIYAH SYAFI'IYAH")
                                      .toString(),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.2,
                                    height: 1.15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  _prettyAddress((c['school_address'] ??
                                          'Jl. Raya Rubaru RT 8 RW 2 Desa Tambaksari Kec. Rubaru Kab. Sumenep 69456')
                                      .toString()),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 5.9,
                                      height: 1.15),
                                ),
                                const SizedBox(height: 0.5),
                                Text(
                                  'NPSN ${c['npsn'] ?? '69955105'} \u2022 '
                                  '${c['website'] ?? 'smksalafiyahsyafiiyah.sch.id'}',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.goldLight
                                        .withValues(alpha: 0.85),
                                    fontSize: 5.7,
                                    height: 1.15,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _logoBadge('assets/images/logo-smk-salafiyah.png',
                              size: 42),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _goldLine(),
              // Judul kartu di bawah kop, sebelum nama siswa (permintaan
              // Sandi): KARTU PELAJAR kapital semua, pita emas premium
              // dengan berlian kecil di kedua sisi.
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.goldMain,
                      AppColors.goldLight,
                      AppColors.goldMain,
                    ],
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 2.5),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Transform.rotate(
                      angle: 0.785,
                      child: Container(
                          width: 5, height: 5, color: AppColors.emeraldDeep),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'KARTU PELAJAR',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3.2,
                        color: AppColors.emeraldDark,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Transform.rotate(
                      angle: 0.785,
                      child: Container(
                          width: 5, height: 5, color: AppColors.emeraldDeep),
                    ),
                  ],
                ),
              ),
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
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Center(
                            child: Opacity(
                              opacity: 0.075,
                              child: Image.asset(
                                'assets/images/logo-smk-salafiyah.png',
                                width: 136,
                                height: 136,
                                cacheWidth: 408,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // FittedBox scaleDown: kolom kiri tidak akan pernah
                            // overflow walau metrik font HP lebih tinggi.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topCenter,
                              child: Column(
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
                                      width: 63,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDC2626),
                                        borderRadius:
                                            BorderRadius.circular(8.5),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: photoUrl.isNotEmpty
                                          ? Image.network(
                                              photoUrl,
                                              cacheWidth: 400,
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
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 73,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 3),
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
                                        fontSize: 6.5,
                                        height: 1.15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.emeraldDeep,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 73,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          AppColors.emeraldMain,
                                          AppColors.emeraldLight,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppColors.goldMain
                                            .withValues(alpha: 0.65),
                                      ),
                                    ),
                                    child: Text(
                                      (c['status'] ?? '-').toString(),
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 6.3,
                                        height: 1.15,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.4,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                          width: 22,
                                          height: 1.1,
                                          color: AppColors.goldMain
                                              .withValues(alpha: 0.55)),
                                      const SizedBox(width: 5),
                                      Transform.rotate(
                                        angle: 0.785,
                                        child: Container(
                                            width: 5,
                                            height: 5,
                                            color: AppColors.goldMain),
                                      ),
                                      const SizedBox(width: 5),
                                      Container(
                                          width: 22,
                                          height: 1.1,
                                          color: AppColors.goldMain
                                              .withValues(alpha: 0.55)),
                                    ],
                                  ),
                                ],
                              ),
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
                                  _row('TTL',
                                      (c['birth_info'] ?? '-').toString()),
                                  _row('ALAMAT',
                                      (c['address'] ?? '-').toString()),
                                  _row(
                                      'KEAHLIAN',
                                      (c['major_name'] ?? c['major'] ?? '-')
                                          .toString(),
                                      color: AppColors.emeraldMain,
                                      bold: true),
                                  const SizedBox(height: 2),
                                  // Blok tanda tangan di pojok kanan bawah,
                                  // isinya RATA TENGAH satu sumbu (permintaan
                                  // Sandi): tanggal, Kepala Sekolah, QR, nama
                                  // kepala sekolah di bawah QR, keterangan.
                                  // Flexible+FittedBox: blok QR/TTD menyusut
                                  // halus bila ruang kurang (metrik font
                                  // Android lebih tinggi) — tidak overflow.
                                  Flexible(
                                    child: Align(
                                      alignment: Alignment.bottomRight,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.bottomCenter,
                                        child: SizedBox(
                                          // Lebar dipersempit agar sumbu tengah
                                          // blok (QR + tanda tangan) bergeser
                                          // sedikit ke kanan, tepi kanan tetap
                                          // aman dari pinggir kartu.
                                          width: 136,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              Text(
                                                (c['issue_date'] ??
                                                        'Sumenep, 14 Juli 2026')
                                                    .toString(),
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontSize: 7.2,
                                                    height: 1.1,
                                                    color: AppColors
                                                        .textSecondary),
                                              ),
                                              const Text(
                                                'Kepala Sekolah',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                    fontSize: 7.2,
                                                    height: 1.1,
                                                    color: AppColors
                                                        .textSecondary),
                                              ),
                                              const SizedBox(height: 1),
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(4),
                                                decoration: BoxDecoration(
                                                  color: Colors.white,
                                                  borderRadius:
                                                      BorderRadius.circular(9),
                                                  border: Border.all(
                                                    color: AppColors.goldMain,
                                                    width: 1.4,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: AppColors.goldMain
                                                          .withValues(
                                                              alpha: 0.30),
                                                      blurRadius: 7,
                                                      offset:
                                                          const Offset(0, 3),
                                                    ),
                                                  ],
                                                ),
                                                child: QrImageView(
                                                  data: verifyUrl,
                                                  size: 45,
                                                  padding: EdgeInsets.zero,
                                                ),
                                              ),
                                              const SizedBox(height: 0.5),
                                              const Text(
                                                'Scan untuk verifikasi',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 6.2,
                                                  height: 1.1,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.emeraldDeep,
                                                ),
                                              ),
                                              const SizedBox(height: 0.5),
                                              Text(
                                                (c['principal_name'] ??
                                                        'NUR JAMIK, S.Pd')
                                                    .toString(),
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 8.2,
                                                  height: 1.15,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors.emeraldDark,
                                                  decoration:
                                                      TextDecoration.underline,
                                                  decorationColor:
                                                      AppColors.goldMain,
                                                  decorationThickness: 1.6,
                                                ),
                                              ),
                                              const SizedBox(height: 0.5),
                                              const Text(
                                                'Ditandatangani secara elektronik',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 5.8,
                                                  height: 1.15,
                                                  fontStyle: FontStyle.italic,
                                                  color: AppColors.emeraldMain,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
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
              ),
              _goldLine(),
            ],
          ),
        ));
  }

  Widget _back(BuildContext context) {
    final c = data;
    const rules = [
      'Kartu ini adalah identitas resmi santri/siswa SMK Salafiyah Syafi\'iyah.',
      'Berlaku selama tercatat aktif sebagai peserta didik.',
      'Keaslian kartu dapat diverifikasi melalui pemindaian QR Code resmi.',
      'Apabila menemukan kartu ini, mohon kembalikan ke sekretariat sekolah.',
    ];
    return _cr80(
        context,
        Container(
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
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
                                  "SMK Salafiyah Syafi'iyah",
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
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Center(
                            child: Opacity(
                              opacity: 0.10,
                              child: Image.asset(
                                'assets/images/logo-pondok-al-fadly.png',
                                width: 148,
                                height: 148,
                                cacheWidth: 444,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < rules.length; i++) ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 16,
                                    height: 16,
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
                                        fontSize: 7.4,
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
                                          fontSize: 9.2,
                                          height: 1.3,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (i < rules.length - 1)
                                const SizedBox(height: 3.5),
                            ],
                            const Spacer(),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldSoft
                                    .withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      AppColors.goldMain.withValues(alpha: 0.6),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Kode Verifikasi: ${c['verification_code'] ?? '-'}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 9.8,
                                      color: AppColors.emeraldDeep,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Status: ${c['status'] ?? '-'} • TA ${c['academic_year'] ?? ''}',
                                    style: const TextStyle(
                                        fontSize: 7.4,
                                        color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${c['school_email'] ?? 'info@smksalafiyahsyafiiyah.sch.id'}'
                                    ' \u2022 WA ${c['school_whatsapp'] ?? '081703372221'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 7.8,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.emeraldMain,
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
              ),
              _goldLine(),
            ],
          ),
        ));
  }

  Widget _row(String label, String value,
      {bool bold = false, bool big = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 0.6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Padding(
              padding: const EdgeInsets.only(top: 1.5),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 7.0,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: AppColors.goldDark,
                ),
              ),
            ),
          ),
          const Text(': ',
              style: TextStyle(
                  fontSize: 8.5, height: 1.15, color: AppColors.goldDark)),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: big ? 9.6 : 8.1,
                fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                color: color ?? AppColors.textPrimary,
                height: 1.15,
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

/// Wajah Kartu Guru CR80 depan/belakang, pola sama persis Kartu
/// Pelajar (kop dua logo, pita emas, foto besar, ornamen Islami).
/// Jabatan Guru + bidang (mis. Guru TKJ/Guru Matematika), mapel
/// diampu, foto akun, QR verifikasi bertanda tangan server.
class TeacherCardFace extends StatelessWidget {
  const TeacherCardFace({
    super.key,
    required this.back,
    required this.name,
    required this.role,
    required this.code,
    required this.photoUrl,
    required this.tp,
    required this.smt,
    this.subjects = '',
    this.verificationUrl = '',
    this.verificationCode = '',
    this.principalName = 'NUR JAMIK, S.Pd',
  });

  final bool back;
  final String name;
  final String role;
  final String code;
  final String photoUrl;
  final String tp;
  final String smt;
  final String subjects;
  final String verificationUrl;
  final String verificationCode;
  final String principalName;

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    return parts.take(2).map((e) => e[0].toUpperCase()).join();
  }


  Widget _logoBadge(String asset, {double size = 42}) => Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
              colors: [AppColors.goldLight, AppColors.goldMain]),
          boxShadow: [
            BoxShadow(
                color: AppColors.goldMain.withValues(alpha: 0.45),
                blurRadius: 7,
                offset: const Offset(0, 2)),
          ],
        ),
        child: CircleAvatar(
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(1),
            child: Image.asset(asset, fit: BoxFit.contain, cacheWidth: 240),
          ),
        ),
      );

  Widget _goldLine() => Container(
        height: 2.5,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [
            AppColors.goldMain,
            AppColors.goldLight,
            AppColors.goldMain,
          ]),
        ),
      );

  Widget _cr80(BuildContext context, Widget card) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.0)),
        child: AspectRatio(
          aspectRatio: 85.60 / 53.98,
          child: FittedBox(
            fit: BoxFit.contain,
            child:
                SizedBox(width: 380, height: 380 * 53.98 / 85.60, child: card),
          ),
        ),
      );

  BoxDecoration _shell() => BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.goldMain, width: 1.4),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.30),
              blurRadius: 16,
              offset: const Offset(0, 7)),
        ],
      );

  Widget _kop({required String title, required String subtitle}) => Container(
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
        child: Stack(children: [
          const Positioned.fill(
            child: IgnorePointer(
                child:
                    CustomPaint(painter: _CardOrnamentPainter(onDark: true))),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(children: [
              _logoBadge('assets/images/logo-pondok-al-fadly.png'),
              const SizedBox(width: 8),
              Expanded(
                child: Column(children: [
                  ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                            colors: [AppColors.goldLight, AppColors.goldMain])
                        .createShader(bounds),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.4,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.3)),
                    ),
                  ),
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(subtitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.2,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.3)),
                  ),
                  const SizedBox(height: 1),
                  const Text(
                    'Jl. Raya Rubaru RT 8 RW 2 Desa Tambaksari Kec. Rubaru Kab. Sumenep 69456',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white70, fontSize: 5.9, height: 1.15),
                  ),
                  const SizedBox(height: 0.5),
                  Text(
                    'NPSN 69955105 \u2022 smksalafiyahsyafiiyah.sch.id',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                        color: AppColors.goldLight.withValues(alpha: 0.85),
                        fontSize: 5.7,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3),
                  ),
                ]),
              ),
              const SizedBox(width: 8),
              _logoBadge('assets/images/logo-smk-salafiyah.png'),
            ]),
          ),
        ]),
      );

  Widget _ribbon(String label) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [
            AppColors.goldMain,
            AppColors.goldLight,
            AppColors.goldMain,
          ]),
        ),
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Transform.rotate(
              angle: 0.785,
              child:
                  Container(width: 5, height: 5, color: AppColors.emeraldDeep)),
          const SizedBox(width: 10),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 10.5,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3.2,
                  color: AppColors.emeraldDark)),
          const SizedBox(width: 10),
          Transform.rotate(
              angle: 0.785,
              child:
                  Container(width: 5, height: 5, color: AppColors.emeraldDeep)),
        ]),
      );

  Widget _body(Widget child) => Expanded(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFBEB), Color(0xFFF0FDF4)],
            ),
          ),
          child: Stack(children: [
            const Positioned.fill(
              child: IgnorePointer(
                  child: CustomPaint(
                      painter: _CardOrnamentPainter(onDark: false))),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Opacity(
                    opacity: 0.075,
                    child: Image.asset('assets/images/logo-smk-salafiyah.png',
                        width: 136, height: 136, cacheWidth: 408),
                  ),
                ),
              ),
            ),
            child,
          ]),
        ),
      );

  Widget _row(String label, String value,
          {bool bold = false, bool big = false, Color? color}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 1.6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 86,
            child: Padding(
              padding: const EdgeInsets.only(top: 1.5),
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 7.0,
                      height: 1.15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: AppColors.goldDark)),
            ),
          ),
          const Text(': ',
              style: TextStyle(
                  fontSize: 8.5, height: 1.15, color: AppColors.goldDark)),
          Expanded(
            child: Text(value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: big ? 10.4 : 8.4,
                    fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                    color: color ?? AppColors.textPrimary,
                    height: 1.15)),
          ),
        ]),
      );

  Widget _pill(String label, {bool filled = false}) => Container(
        width: 82,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          gradient: filled
              ? const LinearGradient(
                  colors: [AppColors.emeraldMain, AppColors.emeraldLight])
              : null,
          color: filled ? null : AppColors.emeraldSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.6)),
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 6.5,
                height: 1.15,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
                color: filled ? Colors.white : AppColors.emeraldDeep)),
      );

  @override
  Widget build(BuildContext context) => back ? _back(context) : _front(context);

  Widget _front(BuildContext context) {
    final url = ApiClient.resolveMediaUrl(photoUrl);
    return _cr80(
      context,
      Container(
        decoration: _shell(),
        clipBehavior: Clip.antiAlias,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _kop(
              title: "PONDOK PESANTREN SALAFIYAH SYAFI'IYAH AL-FADLY",
              subtitle: "SMK SALAFIYAH SYAFI'IYAH"),
          _goldLine(),
          _ribbon('KARTU GURU'),
          _body(Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 5),
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topCenter,
                child: Column(children: [
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.goldLight, AppColors.goldMain],
                      ),
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.goldMain.withValues(alpha: 0.40),
                            blurRadius: 8,
                            offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Container(
                      width: 72,
                      height: 92,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        borderRadius: BorderRadius.circular(8.5),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: url.isNotEmpty
                          ? Image.network(url,
                              cacheWidth: 400,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _photoFallback())
                          : _photoFallback(),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _pill('Selama bertugas'),
                  const SizedBox(height: 4),
                  _pill('AKTIF', filled: true),
                ]),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row('NAMA', name, bold: true, big: true),
                      _row('JABATAN', role,
                          color: AppColors.emeraldMain, bold: true),
                      _row('MAPEL DIAMPU',
                          subjects.trim().isEmpty ? '-' : subjects),
                      _row('TAHUN / SEMESTER', '$tp • Semester $smt'),
                      _row('SEKOLAH', "SMK Salafiyah Syafi'iyah"),
                      const Spacer(),
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Kepala Sekolah',
                                    style: TextStyle(
                                        fontSize: 7.2,
                                        height: 1.1,
                                        color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    principalName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 8.2,
                                      height: 1.15,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.emeraldDark,
                                      decoration: TextDecoration.underline,
                                      decorationColor: AppColors.goldMain,
                                      decorationThickness: 1.6,
                                    ),
                                  ),
                                  const Text(
                                    'Ditandatangani secara elektronik',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 5.8,
                                        height: 1.15,
                                        fontStyle: FontStyle.italic,
                                        color: AppColors.emeraldMain),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                      color: AppColors.goldMain, width: 1.4),
                                  boxShadow: [
                                    BoxShadow(
                                        color: AppColors.goldMain
                                            .withValues(alpha: 0.30),
                                        blurRadius: 7,
                                        offset: const Offset(0, 3)),
                                  ],
                                ),
                                child: verificationUrl.trim().isEmpty
                                    ? const SizedBox(
                                        width: 45,
                                        height: 45,
                                        child: Icon(Icons.qr_code_2_rounded,
                                            size: 38,
                                            color: AppColors.emeraldDeep))
                                    : QrImageView(
                                        data: verificationUrl,
                                        size: 45,
                                        padding: EdgeInsets.zero),
                              ),
                              const SizedBox(height: 0.5),
                              const Text('Scan untuk verifikasi',
                                  style: TextStyle(
                                      fontSize: 6.2,
                                      height: 1.1,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.emeraldDeep)),
                            ]),
                          ]),
                      const SizedBox(height: 3),
                      Row(children: [
                        Container(
                            width: 26,
                            height: 1.1,
                            color: AppColors.goldMain.withValues(alpha: 0.55)),
                        const SizedBox(width: 5),
                        Transform.rotate(
                            angle: 0.785,
                            child: Container(
                                width: 5,
                                height: 5,
                                color: AppColors.goldMain)),
                        const SizedBox(width: 5),
                        const Expanded(
                          child: Text(
                            'Sekolah Islam • Kompeten • Berakhlak Mulia',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 7.4,
                                height: 1.15,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w800,
                                color: AppColors.emeraldDeep),
                          ),
                        ),
                      ]),
                    ]),
              ),
            ]),
          )),
          _goldLine(),
        ]),
      ),
    );
  }

  Widget _photoFallback() => Container(
        color: const Color(0xFFDC2626),
        alignment: Alignment.center,
        child: Text(_initials,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: 1)),
      );

  Widget _back(BuildContext context) {
    const rules = [
      "Kartu ini adalah identitas resmi guru SMK Salafiyah Syafi'iyah.",
      'Berlaku selama tercatat aktif sebagai guru.',
      'Keaslian kartu dapat diverifikasi melalui pemindaian QR Code resmi.',
      'Apabila menemukan kartu ini, mohon kembalikan ke sekretariat sekolah.',
    ];
    return _cr80(
      context,
      Container(
        decoration: _shell(),
        clipBehavior: Clip.antiAlias,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _kop(
              title: 'KETENTUAN KARTU GURU',
              subtitle: "SMK SALAFIYAH SYAFI'IYAH"),
          _goldLine(),
          _body(Padding(
            padding: const EdgeInsets.fromLTRB(14, 7, 14, 6),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < rules.length; i++) ...[
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 16,
                    height: 16,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                          colors: [AppColors.goldLight, AppColors.goldMain]),
                    ),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            fontSize: 7.4,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDark)),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(rules[i],
                          style: const TextStyle(
                              fontSize: 9.2,
                              height: 1.3,
                              color: AppColors.textPrimary)),
                    ),
                  ),
                ]),
                if (i < rules.length - 1) const SizedBox(height: 3.5),
              ],
              const Spacer(),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.goldMain.withValues(alpha: 0.6)),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$name • $role',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 9.8,
                              color: AppColors.emeraldDeep)),
                      const SizedBox(height: 3),
                      Text(
                          'Mapel diampu: ${subjects.trim().isEmpty ? '-' : subjects} • Status: Aktif • Tahun $tp • Semester $smt',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 7.4, color: AppColors.textSecondary)),
                      if (verificationCode.trim().isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text('Kode Verifikasi: $verificationCode',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 7.4,
                                fontWeight: FontWeight.w800,
                                color: AppColors.emeraldDeep)),
                      ],
                      const SizedBox(height: 3),
                      const Text(
                          'info@smksalafiyahsyafiiyah.sch.id \u2022 WA 081703372221',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 7.8,
                              fontWeight: FontWeight.w700,
                              color: AppColors.emeraldMain)),
                    ]),
              ),
            ]),
          )),
          _goldLine(),
        ]),
      ),
    );
  }
}

/// Ornamen kartu pelajar: garis lengkung emas berlapis + pola belah ketupat
/// Islami halus. [onDark] untuk kepala hijau, selainnya untuk badan krem.
