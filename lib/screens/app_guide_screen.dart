import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../core/app_tour.dart';
import '../core/role_markers.dart';
import '../widgets/digital_card_modal.dart';
import '../widgets/genz_premium.dart';
import '../widgets/mascot_guide.dart';
import '../widgets/premium_form.dart';
import '../widgets/premium_motion.dart';
import 'academic_module_screen.dart';
import 'admin_tools_screen.dart';
import 'api_features_screen.dart';
import 'bk_records_screen.dart';
import 'homeroom_parent_contacts_screen.dart';
import 'learning_report_screen.dart';
import 'insights_screen.dart';
import 'osis_expansion_screen.dart';
import 'osis_screen.dart';
import 'principal_recap_screen.dart';
import 'teacher_work_screen.dart';
import 'parent_dashboard_screen.dart';
import 'ppl_screen.dart';
import 'qr_attendance_screen.dart';
import 'role_api_screen.dart';
import 'schedule_screen.dart';

/// Panduan Aplikasi (Profil > Panduan Aplikasi): cara kerja
/// menu penting per peran, langkah singkat bernomor, tombol
/// Coba Sekarang membuka menu aslinya. Tour utama tetap
/// singkat; panduan rinci tinggal di sini (Sandi 2026-12-20).
/// Maskot final B hantu berpeci memandu, ungu khusus OSIS.
class AppGuideScreen extends StatefulWidget {
  /// Profil peran; kosong = dari akun yang sedang login.
  final TourProfile? profile;

  /// Mengulang tour singkat (dari MainShell).
  final VoidCallback? onReplayTour;

  /// Pengganti aksi Coba Sekarang untuk tes/pratinjau.
  final ValueChanged<GuideTopic>? onTryTopic;
  const AppGuideScreen({
    super.key,
    this.profile,
    this.onReplayTour,
    this.onTryTopic,
  });

  @override
  State<AppGuideScreen> createState() => _AppGuideScreenState();
}

TourProfile guideProfileFromAccount() {
  final api = ApiClient.instance;
  return TourProfile(
    role: api.currentRole,
    isHomeroom: RoleMarkers.isHomeroom(api.currentUser),
    isPrincipal: RoleMarkers.isPrincipal(api.currentUser),
    isPplMentor: api.isPplMentor,
    canBk: api.canAccessBk,
    canOsis: api.canAccessOsis,
    osisLabel: api.osisAccess.label,
    osisRightsSummary: api.osisAccess.rightsSummary,
    osisCreateModules: api.osisAccess.createModules,
  );
}

/// Padding halaman panduan: isi dibatasi 720dp di tengah
/// pada layar besar/tablet. ListView langsung jadi body agar
/// mengembang penuh (Align/ResponsiveContent membuat
/// viewport ListView tinggi 0 di layar ini).
EdgeInsets _guidePadding(BuildContext context, {double bottom = 32}) {
  final base = AppResponsive.pagePadding(context, bottom: bottom);
  final width = MediaQuery.sizeOf(context).width;
  final extra = width > 720 ? (width - 720) / 2 : 0.0;
  return EdgeInsets.fromLTRB(
      base.left + extra, base.top, base.right + extra, base.bottom);
}

/// Membuka menu asli tujuan topik panduan.
void openGuideRoute(BuildContext context, GuideTopic topic) {
  void push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  switch (topic.route) {
    case GuideRoute.jadwal:
      push(const ScheduleScreen());
      break;
    case GuideRoute.ruangMengajar:
      push(const AcademicModuleScreen(
          type: AcademicModuleType.teacherSessions, title: 'Ruang Mengajar'));
      break;
    case GuideRoute.laporanKelas:
      push(const TeacherClassReportScreen());
      break;
    case GuideRoute.titipKbm:
      push(const AcademicModuleScreen(
          type: AcademicModuleType.kbmDelegations, title: 'Titip KBM'));
      break;
    case GuideRoute.tugas:
      push(const AcademicModuleScreen(
          type: AcademicModuleType.tasks, title: 'Tugas & PR'));
      break;
    case GuideRoute.materi:
      push(const AcademicModuleScreen(
          type: AcademicModuleType.materials, title: 'Materi Ajar'));
      break;
    case GuideRoute.izinSiswaGuru:
      push(const TeacherPermissionsScreen());
      break;
    case GuideRoute.kelasSaya:
      push(const HomeroomScreen());
      break;
    case GuideRoute.dataOrangTua:
      push(const HomeroomParentContactsScreen());
      break;
    case GuideRoute.catatanWali:
      push(const HomeroomAllNotesScreen());
      break;
    case GuideRoute.nilaiWali:
      push(const HomeroomGradesScreen());
      break;
    case GuideRoute.scanQr:
      push(const QrAttendanceScreen());
      break;
    case GuideRoute.izinSiswa:
      push(const StudentPermissionsScreen());
      break;
    case GuideRoute.kartuPelajar:
      DigitalCardModal.show(context);
      break;
    case GuideRoute.nilaiSiswa:
      push(const LearningReportScreen());
      break;
    case GuideRoute.anakSaya:
      push(const ParentDashboardScreen());
      break;
    case GuideRoute.pantauSekolah:
      push(const PrincipalMonitorScreen());
      break;
    case GuideRoute.pengumumanKepsek:
      push(const CreateAnnouncementScreen(admin: false));
      break;
    case GuideRoute.pengguna:
      push(const AdminUsersScreen());
      break;
    case GuideRoute.dataBelumLengkap:
      push(const AdminDataIncompleteScreen());
      break;
    case GuideRoute.ppl:
      push(const PplScreen());
      break;
    case GuideRoute.osis:
      push(const OsisScreen());
      break;
    case GuideRoute.bk:
      push(const BkRecordsScreen());
      break;
    case GuideRoute.jurnalPresensi:
      push(const TeacherWorkScreen());
      break;
    case GuideRoute.peringatanPintar:
      push(const InsightsScreen());
      break;
    case GuideRoute.rekapKepsek:
      push(const PrincipalRecapScreen());
      break;
    case GuideRoute.osisLanjutan:
      push(OsisExpansionScreen(
        onCreate: (m, b) => ApiClient.instance.createOsisExpansionItem(m, b),
        onAction: (m, id, b) =>
            ApiClient.instance.actOsisExpansionItem(m, id, b),
      ));
      break;
  }
}

class _AppGuideScreenState extends State<AppGuideScreen> {
  final _search = TextEditingController();
  String _query = '';

  TourProfile get _profile => widget.profile ?? guideProfileFromAccount();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final all = AppTour.guideTopicsFor(profile);
    final q = _query.trim().toLowerCase();
    final topics = q.isEmpty
        ? all
        : all
            .where((t) =>
                t.title.toLowerCase().contains(q) ||
                t.function.toLowerCase().contains(q) ||
                t.steps.any((s) => s.toLowerCase().contains(q)))
            .toList();
    final purple = profile.canOsis && profile.role == 'siswa';
    return Scaffold(
      appBar: premiumAppBar(
        title: 'Panduan Aplikasi',
        colors: purple
            ? const [Color(0xFF4C1D95), Color(0xFF7C3AED), Color(0xFF9333EA)]
            : null,
      ),
      // Latar premium adaptif gelap (bukan surfaceBg terang terkunci).
      body: PremiumPageBackground(
          child: ListView(
        padding: _guidePadding(context, bottom: 32),
        children: [
          _hero(profile, all.length, purple),
          const SizedBox(height: 10),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            decoration: premiumFieldDecoration(
              label: 'Cari panduan',
              hint: 'mis. jurnal, titip, izin, nilai',
              icon: Icons.search_rounded,
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          if (topics.isEmpty)
            _emptySearch(purple)
          else
            for (final topic in topics) ...[
              _topicCard(topic),
              const SizedBox(height: 8),
            ],
        ],
      )),
    );
  }

  Widget _hero(TourProfile profile, int count, bool purple) {
    return LivingGradient(
      colors: purple
          ? const [Color(0xFF4C1D95), Color(0xFF7C3AED), Color(0xFFDB2777)]
          : const [
              AppColors.emeraldDark,
              AppColors.emeraldDeep,
              AppColors.emeraldMain,
            ],
      borderRadius: BorderRadius.circular(22),
      shadowColor: (purple ? const Color(0xFF7C3AED) : AppColors.emeraldDeep)
          .withValues(alpha: 0.30),
      goldBottomLine: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Halo, ${profile.roleLabel}!',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: AppSizes.fontStepTitle,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$count panduan menu penting untuk peranmu. '
                    'Ketuk topiknya, baca langkahnya, lalu Coba Sekarang.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: AppSizes.chipFont,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 9),
                  FilledButton.icon(
                    onPressed: widget.onReplayTour == null
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            widget.onReplayTour!();
                          },
                    // Emas pekat + teks hijau tua: terbaca juga
                    // saat nonaktif (dulu outline putih pucat).
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.goldMain,
                      foregroundColor: AppColors.emeraldDark,
                      disabledBackgroundColor: AppColors.goldLight,
                      disabledForegroundColor: AppColors.emeraldDark,
                      side: const BorderSide(color: AppColors.goldLight),
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.explore_rounded, size: 17),
                    label: const Text(
                      'Ulang Tour Singkat',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: AppSizes.fontBody, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            SyafiiyahMascot(size: 84, purple: purple, animate: false),
          ],
        ),
      ),
    );
  }

  Widget _emptySearch(bool purple) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: context.premium.cardDecoration(radius: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SyafiiyahMascot(size: 72, purple: purple, animate: false),
          const SizedBox(height: 8),
          Text(
            'Panduan itu tidak ketemu untuk peranmu.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: AppSizes.fontCardTitle,
                fontWeight: FontWeight.w800,
                color: context.premium.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            'Coba kata lain, mis. jurnal, izin, nilai, atau kosongkan pencarian.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: AppSizes.chipFont,
                color: context.premium.muted,
                height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _topicCard(GuideTopic topic) {
    final main = topic.purple ? const Color(0xFF7C3AED) : AppColors.emeraldMain;
    final deep = topic.purple ? const Color(0xFF4C1D95) : AppColors.emeraldDeep;
    return PressableScale(
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => AppGuideDetailScreen(
              topic: topic,
              onTryTopic: widget.onTryTopic,
            ),
          )),
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.fromLTRB(11, 10, 10, 10),
            decoration: BoxDecoration(
              gradient: context.premium.cardGradient,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: topic.purple
                      ? const Color(0xFF7C3AED).withValues(alpha: 0.45)
                      : AppColors.goldLight),
              boxShadow: [
                BoxShadow(
                  color: deep.withValues(alpha: 0.07),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [deep, main],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: topic.purple
                            ? const Color(0xFFF9A8D4)
                            : AppColors.goldLight),
                  ),
                  child: Icon(topic.icon, color: Colors.white, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        topic.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: AppSizes.buttonFont,
                            fontWeight: FontWeight.w900,
                            color: context.premium.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        topic.function,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppSizes.fontCaption,
                          color: context.premium.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, color: main, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Detail satu topik: fungsi, langkah bernomor, catatan
/// jujur bila ada, dan tombol Coba Sekarang ke menu asli.
class AppGuideDetailScreen extends StatelessWidget {
  final GuideTopic topic;
  final ValueChanged<GuideTopic>? onTryTopic;
  const AppGuideDetailScreen({
    super.key,
    required this.topic,
    this.onTryTopic,
  });

  @override
  Widget build(BuildContext context) {
    final main = topic.purple ? const Color(0xFF7C3AED) : AppColors.emeraldMain;
    final deep = topic.purple ? const Color(0xFF4C1D95) : AppColors.emeraldDeep;
    return Scaffold(
      appBar: premiumAppBar(
        title: topic.title,
        colors: topic.purple
            ? const [Color(0xFF4C1D95), Color(0xFF7C3AED), Color(0xFF9333EA)]
            : null,
      ),
      body: PremiumPageBackground(
          child: ListView(
        padding: _guidePadding(context, bottom: 24),
        children: [
          LivingGradient(
            colors: topic.purple
                ? const [
                    Color(0xFF4C1D95),
                    Color(0xFF7C3AED),
                    Color(0xFFDB2777),
                  ]
                : const [
                    AppColors.emeraldDark,
                    AppColors.emeraldDeep,
                    AppColors.emeraldMain,
                  ],
            borderRadius: BorderRadius.circular(22),
            shadowColor: deep.withValues(alpha: 0.30),
            goldBottomLine: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(topic.icon,
                                color: AppColors.goldLight, size: 19),
                            const SizedBox(width: 7),
                            const Expanded(
                              child: Text(
                                'Fungsi menu ini',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.goldLight,
                                  fontSize: AppSizes.fontCaption,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          topic.function,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: AppSizes.buttonFont,
                            fontWeight: FontWeight.w700,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  SyafiiyahMascot(
                      size: 76, purple: topic.purple, animate: false),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Cara kerjanya',
            style: TextStyle(
                fontSize: AppSizes.fontTitle,
                fontWeight: FontWeight.w900,
                color: context.premium.onSurface),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < topic.steps.length; i++) ...[
            _stepRow(context, i + 1, topic.steps[i], main, deep),
            if (i != topic.steps.length - 1) const SizedBox(height: 7),
          ],
          if (topic.note.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
              decoration: BoxDecoration(
                color: topic.purple
                    ? const Color(0xFF7C3AED)
                        .withValues(alpha: context.isDark ? 0.22 : 0.08)
                    : context.premium.softGold,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: topic.purple
                        ? const Color(0xFF7C3AED).withValues(alpha: 0.45)
                        : AppColors.goldLight),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_rounded, size: 18, color: main),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      topic.note,
                      style: TextStyle(
                        fontSize: AppSizes.chipFont,
                        color: context.premium.muted,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      )),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: ResponsiveContent(
            child: topic.purple
                ? _purpleTryButton(context)
                : PremiumPrimaryButton(
                    label: topic.actionLabel,
                    icon: Icons.play_circle_fill_rounded,
                    onPressed: () => _try(context),
                  ),
          ),
        ),
      ),
    );
  }

  void _try(BuildContext context) {
    if (onTryTopic != null) {
      onTryTopic!(topic);
    } else {
      openGuideRoute(context, topic);
    }
  }

  Widget _purpleTryButton(BuildContext context) {
    return PressableScale(
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6D28D9), Color(0xFFDB2777)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF9A8D4)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.30),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _try(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.play_circle_fill_rounded,
                        color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        topic.actionLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: AppSizes.buttonFont,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepRow(
      BuildContext context, int number, String text, Color main, Color deep) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 10, 12, 10),
      decoration: BoxDecoration(
        gradient: context.premium.cardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: topic.purple
                ? const Color(0xFF7C3AED).withValues(alpha: 0.45)
                : AppColors.goldLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 27,
            height: 27,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [deep, main]),
              shape: BoxShape.circle,
              border: Border.all(
                  color: topic.purple
                      ? const Color(0xFFF9A8D4)
                      : AppColors.goldLight),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: AppSizes.fontBody,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                text,
                style: TextStyle(
                    fontSize: AppSizes.fontCardTitle,
                    height: 1.45,
                    color: context.premium.onSurface),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
