import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import 'premium_form.dart';

/// Penjelasan premium sebelum meminta izin notifikasi sistem.
/// Tampil sekali saja (FcmService.shouldShowExplanation).
class NotificationPermissionDialog extends StatelessWidget {
  const NotificationPermissionDialog({
    super.key,
    required this.onAllow,
    required this.onLater,
  });

  final VoidCallback onAllow;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    return PremiumDialog(
      icon: Icons.notifications_active_rounded,
      title: 'Izinkan Notifikasi?',
      subtitle: 'Agar info sekolah tidak terlewat.',
      cancelLabel: 'Nanti Saja',
      onCancel: onLater,
      primaryLabel: 'Izinkan',
      primaryIcon: Icons.notifications_rounded,
      onPrimary: onAllow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (icon, text) in const [
            (Icons.campaign_rounded, 'Pengumuman & info penting sekolah'),
            (Icons.schedule_rounded,
                'Pengingat mengajar, istirahat & jurnal'),
            (Icons.music_note_rounded,
                'Bunyi khas Syafiiyah Mobile, beda tiap jenis'),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.goldLight, AppColors.goldMain]),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 17, color: AppColors.emeraldDark),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(text,
                        style: const TextStyle(
                            fontSize: 12.5, height: 1.3)),
                  ),
                ],
              ),
            ),
          const Text(
            'Bisa dimatikan kapan saja di Profil > Notifikasi.',
            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
