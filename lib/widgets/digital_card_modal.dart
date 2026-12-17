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
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final name = (_card?['nis'] ?? 'santri').toString().replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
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
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 48, 12, 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.emeraldDark,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.goldLight.withValues(alpha: 0.7), width: 1.4),
      ),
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
                child: const Icon(Icons.badge_rounded, color: AppColors.goldLight, size: 20),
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
              child: CircularProgressIndicator(color: AppColors.goldLight),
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
                  ElevatedButton(onPressed: _load, child: const Text('Coba Lagi')),
                ],
              ),
            )
          else ...[
            RepaintBoundary(
              key: _cardKey,
              child: _showBack ? _buildBackCard() : _buildFrontCard(),
            ),
            const SizedBox(height: 14),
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
                    side: BorderSide(color: AppColors.emeraldLight.withValues(alpha: 0.5)),
                  ),
                ),
                onPressed: _exporting ? null : _exportPng,
                icon: _exporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.download_rounded, color: AppColors.goldLight),
                label: Text(
                  _exporting ? 'Menyiapkan PNG HD...' : 'Unduh Kartu Pelajar (PNG HD)',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sideButton(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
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

  Widget _buildFrontCard() {
    final c = _card!;
    final photoUrl = (c['photo'] ?? '').toString();
    final verifyUrl = (c['verification_url'] ?? c['barcode_payload'] ?? 'SMKSS').toString();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF046C4E), Color(0xFF0F766E)],
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Image.asset('assets/images/logo-pondok-al-fadly.png'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        "PONDOK PESANTREN SALAFIYAH SYAFI'IYAH AL-FADLY",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.goldLight,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        (c['school_name'] ?? "SMK SALAFIYAH SYAFI'IYAH").toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        (c['school_address'] ?? 'Rubaru, Sumenep').toString(),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 6.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 17,
                  backgroundColor: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Image.asset('assets/images/logo-smk-salafiyah.png'),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 72,
                      height: 90,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: photoUrl.isNotEmpty
                          ? Image.network(
                              photoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 42,
                              ),
                            )
                          : const Icon(Icons.person, color: Colors.white, size: 42),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      (c['validity'] ?? 'Berlaku selama siswa').toString(),
                      style: const TextStyle(
                        fontSize: 6.5,
                        fontStyle: FontStyle.italic,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row('Nama', (c['name'] ?? '-').toString(), bold: true),
                      _row('NIS / NISN', '${c['nis'] ?? '-'} / ${c['nisn'] ?? '-'}'),
                      _row('TTL', (c['birth_info'] ?? '-').toString()),
                      _row('Alamat', (c['address'] ?? '-').toString()),
                      _row('Keahlian', (c['major_name'] ?? 'TKJ').toString(),
                          color: AppColors.emeraldMain, bold: true),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                (c['issue_date'] ?? 'Sumenep').toString(),
                                style: const TextStyle(fontSize: 7, color: AppColors.textPrimary),
                              ),
                              const Text(
                                'Kepala Sekolah',
                                style: TextStyle(fontSize: 7, color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              QrImageView(
                                data: verifyUrl,
                                size: 42,
                                padding: EdgeInsets.zero,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                (c['principal_name'] ?? 'NUR JAMIK, S.Pd').toString(),
                                style: const TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w800,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              const Text(
                                'Ditandatangani secara elektronik',
                                style: TextStyle(
                                  fontSize: 5.8,
                                  fontStyle: FontStyle.italic,
                                  color: AppColors.emeraldMain,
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
    );
  }

  Widget _buildBackCard() {
    final c = _card!;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Text(
              'KETENTUAN KARTU PELAJAR DIGITAL',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 11,
                color: AppColors.emeraldDeep,
              ),
            ),
          ),
          const Divider(height: 14),
          const Text(
            '1. Kartu ini adalah identitas resmi santri/siswa SMK Salafiyah Syafi\'iyah.\n'
            '2. Berlaku selama tercatat aktif sebagai peserta didik.\n'
            '3. Keaslian kartu dapat diverifikasi melalui pemindaian QR Code resmi.\n'
            '4. Apabila menemukan kartu ini, mohon kembalikan ke sekretariat sekolah.',
            style: TextStyle(fontSize: 10, height: 1.5, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kode Verifikasi: ${c['verification_code'] ?? '-'}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 10.5,
                    color: AppColors.emeraldDeep,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Status: ${c['status'] ?? 'SANTRI AKTIF'} • TA ${c['academic_year'] ?? ''}',
                  style: const TextStyle(fontSize: 9.5, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 58,
            child: Text(
              label,
              style: const TextStyle(fontSize: 8.5, color: AppColors.textSecondary),
            ),
          ),
          const Text(': ', style: TextStyle(fontSize: 8.5)),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 8.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: color ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
