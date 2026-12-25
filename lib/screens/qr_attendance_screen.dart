import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/api_client.dart';
import '../core/app_sizes.dart';
import '../core/app_theme.dart';
import '../core/text_clean.dart';
import '../widgets/premium_form.dart';

class QrAttendanceScreen extends StatefulWidget {
  const QrAttendanceScreen({super.key});

  @override
  State<QrAttendanceScreen> createState() => _QrAttendanceScreenState();
}

class _QrAttendanceScreenState extends State<QrAttendanceScreen> {
  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _processing = false;
  bool _torchOn = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null || raw.trim().isEmpty) return;
    await _submit(raw);
  }

  Future<void> _manualCode() async {
    final c = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => PremiumDialog(
        icon: Icons.keyboard_rounded,
        title: 'Masukkan Kode QR',
        subtitle: 'Pakai bila kamera tidak bisa membaca QR.',
        primaryLabel: 'Kirim Presensi',
        primaryIcon: Icons.send_rounded,
        onPrimary: () => Navigator.pop(ctx, c.text.trim()),
        child: TextField(
          controller: c,
          autofocus: true,
          decoration: premiumFieldDecoration(
              label: 'Kode presensi',
              hint: 'Tempel / ketik kode dari guru',
              icon: Icons.qr_code_2_rounded),
        ),
      ),
    );
    c.dispose();
    if (code != null && code.isNotEmpty) {
      await _submit(code);
    } else if (code != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Kode presensi masih kosong.')));
    }
  }

  Future<void> _submit(String raw) async {
    if (_processing) return;

    setState(() => _processing = true);
    try {
      await _scanner.stop();
    } catch (_) {
      // Kamera ditolak/tidak jalan: kode manual tetap dikirim.
    }

    try {
      final result = await ApiClient.instance.scanQrAttendance(raw.trim());
      if (!mounted) return;
      final msg = stripHtmlInline(result['message'] ??
          result['status'] ??
          'Presensi kehadiran KBM berhasil tercatat!');
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PremiumDialog(
          icon: Icons.check_circle_rounded,
          title: 'Presensi Berhasil',
          subtitle: 'Kehadiran KBM tercatat di server sekolah.',
          primaryLabel: 'Selesai',
          primaryIcon: Icons.check_rounded,
          showCancel: false,
          onPrimary: () {
            Navigator.pop(ctx);
            Navigator.pop(context, true);
          },
          child: Text(msg, style: const TextStyle(fontSize: 12.5, height: 1.45)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PremiumDialog(
          icon: Icons.error_outline_rounded,
          title: 'Presensi Gagal',
          subtitle: 'Periksa QR dan koneksi, lalu coba lagi.',
          primaryLabel: 'Scan Ulang',
          primaryIcon: Icons.qr_code_scanner_rounded,
          showCancel: false,
          danger: true,
          onPrimary: () => Navigator.pop(ctx),
          child: Text(e.toString(),
              style: const TextStyle(fontSize: 12.5, height: 1.45)),
        ),
      );
      if (mounted) {
        setState(() => _processing = false);
        try {
          await _scanner.start();
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: premiumAppBar(
        title: 'Scan QR Presensi KBM',
        actions: [
          IconButton(
            tooltip: 'Lampu Kilat',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await _scanner.toggleTorch();
                if (mounted) setState(() => _torchOn = !_torchOn);
              } catch (_) {
                messenger.showSnackBar(const SnackBar(
                    content: Text('Lampu kilat tidak bisa dinyalakan.')));
              }
            },
            icon: Icon(
                _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded),
          ),
          IconButton(
            tooltip: 'Ganti Kamera',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await _scanner.switchCamera();
              } catch (_) {
                messenger.showSnackBar(const SnackBar(
                    content: Text('Kamera tidak bisa diganti.')));
              }
            },
            icon: const Icon(Icons.cameraswitch_rounded),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _scanner,
            onDetect: _onDetect,
            errorBuilder: (ctx, error, child) => Container(
              color: AppColors.emeraldDark,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
              child: Center(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.no_photography_rounded,
                            size: 48, color: AppColors.goldLight),
                        const SizedBox(height: 10),
                        const Text(
                          'Kamera tidak bisa dibuka. Izinkan kamera di pengaturan HP, atau masukkan kode presensi manual.',
                          textAlign: TextAlign.center,
                          softWrap: true,
                          style: TextStyle(
                              color: Colors.white, fontSize: 12, height: 1.4),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: PremiumPrimaryButton(
                              label: 'Kode Manual',
                              icon: Icons.keyboard_rounded,
                              onPressed:
                                  _processing ? null : _manualCode),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: Container(
              // Bingkai menyesuaikan layar kecil/besar.
              width: (MediaQuery.sizeOf(context).shortestSide * 0.72)
                  .clamp(180.0, 300.0),
              height: (MediaQuery.sizeOf(context).shortestSide * 0.72)
                  .clamp(180.0, 300.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.goldLight, width: 3),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: AppSizes.cardPadding),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldDark.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: AppColors.goldLight.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _processing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: AppColors.goldLight))
                              : const Icon(Icons.qr_code_scanner_rounded,
                                  color: AppColors.goldLight),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _processing
                                  ? 'Memverifikasi QR Presensi ke server sekolah...'
                                  : 'Arahkan kamera ke QR Code Presensi yang ditampilkan guru di kelas.',
                              softWrap: true,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.1,
                                  height: 1.35),
                            ),
                          ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _processing ? null : _manualCode,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.goldLight,
                            minimumSize: const Size(0, 48),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          icon: const Icon(Icons.keyboard_rounded, size: 18),
                          label: const Text('Kode Manual',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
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
    );
  }
}
