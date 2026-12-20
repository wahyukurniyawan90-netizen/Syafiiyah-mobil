import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/osis_policy.dart';
import '../core/role_markers.dart';
import 'genz_premium.dart';
import 'premium_motion.dart';

/// Kartu menu otomatis per penanda peran (perintah Sandi
/// 2026-12-19): menu Guru Pamong hanya muncul untuk guru yang
/// ditunjuk pamong PPL, menu OSIS untuk siswa berpenanda OSIS,
/// guru pembina berpenanda, dan admin berpenanda/admin_sistem
/// (audit hak per jabatan 2026-12-20, OsisPolicy).
/// Bukan pemilik penanda = tidak tampil sama sekali.

class GuruPamongCard extends StatelessWidget {
  final Map<String, dynamic>? user;
  final VoidCallback onTap;
  const GuruPamongCard({super.key, required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (!RoleMarkers.isPplMentor(user)) return const SizedBox.shrink();
    final count = RoleMarkers.pplMenteeCount(user);
    final pending = RoleMarkers.pplPendingCount(user);
    final isNew = RoleMarkers.isNewPplMentor(user);
    return GenZEntrance(
      index: 1,
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              constraints: const BoxConstraints(minHeight: 78),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.emeraldDark,
                    Color(0xFF0F766E),
                    Color(0xFF0369A1),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: AppColors.goldLight.withValues(alpha: 0.7),
                    width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.emeraldMain.withValues(alpha: 0.42),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [
                      AppColors.goldLight,
                      AppColors.goldMain,
                    ]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.goldMain.withValues(alpha: 0.55),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.support_agent_rounded,
                      color: AppColors.emeraldDark, size: 26),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Flexible(
                            child: Text('Guru Pamong PPL',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900)),
                          ),
                          const SizedBox(width: 7),
                          const GenZPulseDot(color: AppColors.goldLight),
                        ]),
                        const SizedBox(height: 2),
                        Text(
                          isNew
                              ? 'Anda ditunjuk sebagai Guru Pamong. '
                                  'Ketuk untuk melihat peserta bimbingan.'
                              : count > 0
                                  ? '$count peserta PPL bimbingan Anda'
                                      '${pending > 0 ? ' • $pending menunggu bimbingan/penilaian' : ''}'
                                  : 'Peserta PPL bimbingan Anda: jurnal, '
                                      'RPP, bimbingan & penilaian.',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11, height: 1.4),
                        ),
                      ]),
                ),
                const SizedBox(width: 6),
                if (pending > 0)
                  Container(
                    constraints: const BoxConstraints(minWidth: 24),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: Colors.white, width: 1.4),
                    ),
                    child: Text(pending > 99 ? '99+' : '$pending',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w900)),
                  )
                else
                  const Icon(Icons.arrow_forward_rounded,
                      color: AppColors.goldLight, size: 22),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class OsisCard extends StatelessWidget {
  final Map<String, dynamic>? user;
  final String role;
  final VoidCallback onTap;
  const OsisCard({
    super.key,
    required this.user,
    required this.role,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Pintu menu per jabatan (audit 2026-12-20): siswa
    // berpenanda, guru pembina berpenanda, admin berpenanda/
    // admin_sistem. Bukan OSIS tidak melihat kartu ini.
    final access = OsisPolicy.access(user, role);
    if (!access.canView) {
      return const SizedBox.shrink();
    }
    final jabatan = access.label;
    return GenZEntrance(
      index: 1,
      child: PressableScale(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              constraints: const BoxConstraints(minHeight: 78),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF7C3AED),
                    Color(0xFFBE185D),
                    AppColors.goldMain,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFBE185D).withValues(alpha: 0.40),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.65)),
                  ),
                  child: const Icon(Icons.flag_rounded,
                      color: Colors.white, size: 26),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Flexible(
                            child: Text('Menu OSIS',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900)),
                          ),
                          const SizedBox(width: 7),
                          const GenZPulseDot(color: Colors.white),
                        ]),
                        const SizedBox(height: 2),
                        Text(
                          '$jabatan • ${access.rightsSummary}.',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 11, height: 1.4),
                        ),
                      ]),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.arrow_forward_rounded,
                    color: Colors.white, size: 22),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
