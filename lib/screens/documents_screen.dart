import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/digital_card_modal.dart';

/// Halaman Dokumen siswa.
///
/// Endpoint dokumen dari server belum ada (perlu API baru dari Sandi,
/// mis. GET /student/documents). Sementara itu halaman ini jujur
/// menampilkan keadaan kosong dan dokumen yang sudah tersedia:
/// Kartu Pelajar Digital yang bisa dibuka dan diunduh.
class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dokumen',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: ResponsiveContent(
        child: ListView(
          padding: AppResponsive.pagePadding(context, bottom: 24),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.folder_open_rounded,
                          color: AppColors.emeraldMain, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Dokumen dari sekolah',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Belum ada dokumen dari server. '
                    'Bila sekolah sudah mengunggah dokumen untukmu, '
                    'dokumen itu akan tampil di sini.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => DigitalCardModal.show(context),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.emeraldDark, AppColors.emeraldMain],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.goldLight.withValues(alpha: 0.6),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.badge_rounded,
                        color: AppColors.goldLight, size: 26),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kartu Pelajar Digital',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Dokumen yang sudah tersedia • buka & unduh PNG HD',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: Colors.white),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
