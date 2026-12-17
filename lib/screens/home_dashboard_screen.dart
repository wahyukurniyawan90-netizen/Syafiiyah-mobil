import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/digital_card_modal.dart';
import 'academic_module_screen.dart';
import 'cbt_webview_screen.dart';
import 'qr_attendance_screen.dart';

part 'student_dashboard.dart';
part 'teacher_dashboard.dart';
part 'admin_dashboard.dart';

class HomeDashboardScreen extends StatefulWidget {
  final VoidCallback onOpenScheduleTab;
  final VoidCallback onOpenNotificationsTab;

  const HomeDashboardScreen({
    super.key,
    required this.onOpenScheduleTab,
    required this.onOpenNotificationsTab,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _dashboard = {};
  List<dynamic> _exams = [];
  List<dynamic> _tasks = [];
  List<dynamic> _materials = [];

  String get _role => ApiClient.instance.currentRole;
  Map<String, dynamic> get _user => ApiClient.instance.currentUser ?? {};

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final failed = <String>[];
      Future<List<dynamic>> section(String name, Future<List<dynamic>> request,
          List<dynamic> previous) async {
        try {
          return await request;
        } catch (_) {
          failed.add(name);
          return previous;
        }
      }

      final results = await Future.wait<dynamic>([
        ApiClient.instance.getDashboard(),
        if (_role != 'guru' && _role != 'admin')
          section('Ujian', ApiClient.instance.getExams(), _exams),
        if (_role != 'guru' && _role != 'admin')
          section('Tugas', ApiClient.instance.getTasks(), _tasks),
        if (_role != 'guru' && _role != 'admin')
          section('Materi', ApiClient.instance.getMaterials(), _materials),
      ]);
      if (!mounted) return;
      setState(() {
        if (failed.isNotEmpty)
          _error =
              'Gagal memperbarui ${failed.join(", ")}. Data mungkin belum terkini. Tarik untuk mencoba lagi.';
        _dashboard = Map<String, dynamic>.from(results[0] as Map);
        if (results.length == 4) {
          _exams = results[1] as List<dynamic>;
          _tasks = results[2] as List<dynamic>;
          _materials = results[3] as List<dynamic>;
        }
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

  void _openModule(AcademicModuleType type, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AcademicModuleScreen(type: type, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      color: AppColors.emeraldDeep,
      child: _role == 'guru'
          ? _buildTeacherDashboard()
          : _role == 'admin'
              ? _buildAdminDashboard()
              : _buildStudentDashboard(),
    );
  }

  // ==================== SANTRI / SISWA DASHBOARD ====================
  Widget _avatarWidget(String photoUrl) {
    return Stack(
      children: [
        Container(
          width: 58,
          height: 58,
          padding: const EdgeInsets.all(2.5),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                colors: [AppColors.goldLight, AppColors.goldMain]),
          ),
          child: CircleAvatar(
            backgroundColor: Colors.white,
            backgroundImage: photoUrl.isNotEmpty
                ? CachedNetworkImageProvider(photoUrl)
                : null,
            child: photoUrl.isEmpty
                ? const Icon(Icons.person_rounded,
                    color: AppColors.emeraldDeep, size: 30)
                : null,
          ),
        ),
        Positioned(
          right: 1,
          bottom: 1,
          child: Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: AppColors.emeraldLight,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _glassIconButton(IconData icon, Color iconColor, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
    );
  }

  Widget _kpiBox({
    required IconData icon,
    required String value,
    required String label,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: fg.withValues(alpha: 0.18)),
          ),
          child: Column(
            children: [
              Icon(icon, color: fg, size: 20),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                    fontSize: 19, fontWeight: FontWeight.w900, color: fg),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _aiMiniChip(String text) {
    return InkWell(
      onTap: () => AiAssistantSheet.show(context, initialPrompt: text),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _activityTile({
    required String tag,
    required String title,
    required String subtitle,
    required String badge,
    required Color accent,
    required Color bg,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tag,
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: accent),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Text(
                badge,
                style: TextStyle(
                    fontSize: 10, fontWeight: FontWeight.w800, color: accent),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kbmActionBtn(
      String label, IconData icon, Color color, VoidCallback onTap) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 15),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _quickMenuTile(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    String? badge,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              if (badge != null)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.goldLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.emeraldDark,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBanner(String msg) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Text(
          msg,
          style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12),
        ),
      ),
    );
  }
}
