part of 'home_dashboard_screen.dart';

extension _TeacherView on _HomeDashboardScreenState {
  Widget _buildTeacherDashboard() {
    final period = _dashboard['period'] is Map
        ? Map<String, dynamic>.from(_dashboard['period'])
        : <String, dynamic>{};
    final counts = _dashboard['counts'] is Map
        ? Map<String, dynamic>.from(_dashboard['counts'])
        : <String, dynamic>{};
    final teacher = _user['teacher'] is Map
        ? Map<String, dynamic>.from(_user['teacher'])
        : <String, dynamic>{};
    final name = (_user['name'] ?? 'PENDIDIK').toString().toUpperCase();
    final code = (teacher['code'] ?? 'GURU').toString();
    final photoUrl = (_user['photo_url'] ?? '').toString();
    final tp = (period['tp'] ?? '2026/2027').toString();
    final smt = (period['smt'] ?? '1').toString();
    final todayStr =
        DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());

    return ResponsiveContent(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              18,
              MediaQuery.of(context).padding.top + 16,
              18,
              26,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.emeraldDark, AppColors.emeraldMain],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Row(
              children: [
                _avatarWidget(photoUrl, name: name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            "Assalamu'alaikum,",
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.verified,
                              color: AppColors.goldLight, size: 15),
                        ],
                      ),
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.goldLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Pendidik • $code',
                          style: const TextStyle(
                            color: AppColors.emeraldDark,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'TA $tp • Smt $smt  |  $todayStr',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: widget.onOpenNotificationsTab,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.emeraldDark,
                  ),
                  icon: const Icon(Icons.notifications_rounded),
                ),
              ],
            ),
          ),
          if (_error != null) _errorBanner(_error!),
          // Semangat Mengajar Gold Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.goldLight),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFB48A25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SEMANGAT MENGAJAR',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.goldDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Satu contoh yang relevan sering lebih bermakna daripada banyak teori tanpa konteks.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Pusat Komando KBM
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.radar_rounded,
                          color: AppColors.emeraldMain, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'PUSAT KOMANDO KBM',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: AppColors.emeraldDeep,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.emeraldSoft,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.emeraldLight),
                        ),
                        child: Text(
                          '• ${counts['journals'] ?? 0} Jurnal',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.emeraldDeep,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Kelola KBM & Administrasi',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Materi: ${counts['materials'] ?? 0} • Tugas: ${counts['tasks'] ?? 0} • Sinkron real-time dengan server sekolah.',
                    style: const TextStyle(
                        fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _kbmActionBtn(
                          'Isi Presensi',
                          Icons.how_to_reg_rounded,
                          const Color(0xFF059669),
                          () => _openModule(AcademicModuleType.teacherSessions,
                              'Sesi KBM & Presensi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _kbmActionBtn(
                          'Isi Jurnal',
                          Icons.edit_note_rounded,
                          const Color(0xFF0284C7),
                          () => _openModule(AcademicModuleType.teacherSessions,
                              'Jurnal Mengajar'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _kbmActionBtn(
                          'Isi Materi',
                          Icons.menu_book_rounded,
                          const Color(0xFF9333EA),
                          () => _openModule(
                              AcademicModuleType.materials, 'Materi Ajar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Layanan & Akses Cepat Guru (4x2 Grid)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.apps_rounded,
                          color: AppColors.emeraldMain, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Layanan & Akses Cepat Guru',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 8,
                    childAspectRatio: 0.80,
                    children: [
                      _quickMenuTile(
                        'Ruang Mengajar',
                        Icons.cast_for_education_rounded,
                        const Color(0xFF059669),
                        () => _openModule(AcademicModuleType.teacherSessions,
                            'Ruang Mengajar'),
                      ),
                      _quickMenuTile(
                        'AI Guru',
                        Icons.auto_awesome,
                        const Color(0xFF0B5D47),
                        () => AiAssistantSheet.show(context),
                        badge: 'PRO',
                      ),
                      _quickMenuTile(
                        'Piket Guru',
                        Icons.shield_rounded,
                        const Color(0xFF2563EB),
                        () => _openModule(
                            AcademicModuleType.teacherDuty, 'Piket Guru'),
                      ),
                      _quickMenuTile(
                        'Titip KBM',
                        Icons.forward_to_inbox_rounded,
                        const Color(0xFFD97706),
                        () => _openModule(
                            AcademicModuleType.kbmDelegations, 'Titip KBM'),
                      ),
                      _quickMenuTile(
                        'Materi',
                        Icons.menu_book_rounded,
                        const Color(0xFF7C3AED),
                        () => _openModule(
                            AcademicModuleType.materials, 'Materi Ajar'),
                      ),
                      _quickMenuTile(
                        'Tugas & CBT',
                        Icons.quiz_rounded,
                        const Color(0xFF0F766E),
                        () => _openModule(
                            AcademicModuleType.exams, 'Tugas & CBT'),
                      ),
                      _quickMenuTile(
                        'Penilaian',
                        Icons.fact_check_rounded,
                        const Color(0xFFDC2626),
                        () =>
                            _openModule(AcademicModuleType.tasks, 'Penilaian'),
                      ),
                      _quickMenuTile(
                        'Agenda',
                        Icons.event_note_rounded,
                        const Color(0xFF4F46E5),
                        () => _openModule(
                            AcademicModuleType.agenda, 'Agenda Sekolah'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== ADMIN EXECUTIVE DASHBOARD ====================
}
