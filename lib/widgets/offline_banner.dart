import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/app_theme.dart';

/// Banner jujur mode offline: data yang tampil adalah data terakhir
/// yang tersimpan di HP, bukan data segar dari server.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, this.savedAt, this.onRetry, this.label});

  final DateTime? savedAt;
  final VoidCallback? onRetry;
  final String? label;

  String get _text {
    if (label != null && label!.isNotEmpty) return label!;
    if (savedAt == null) return 'Offline • menampilkan data terakhir';
    final t = DateFormat('d MMM yyyy • HH.mm', 'id_ID').format(savedAt!);
    return 'Offline • data terakhir $t';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7E6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldLight),
      ),
      child: Row(children: [
        const Icon(Icons.cloud_off_rounded,
            size: 18, color: Color(0xFFB45309)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(_text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w700)),
        ),
        if (onRetry != null)
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              foregroundColor: AppColors.emeraldDeep,
            ),
            child: const Text('Coba lagi',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
          ),
      ]),
    );
  }
}
