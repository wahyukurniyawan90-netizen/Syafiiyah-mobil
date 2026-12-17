part of 'home_dashboard_screen.dart';

extension _StudentView on _HomeDashboardScreenState {
  Widget _buildStudentDashboard() {
    final period = _dashboard['period'] is Map
        ? Map<String, dynamic>.from(_dashboard['period'])
        : <String, dynamic>{};
    final counts = _dashboard['counts'] is Map
        ? Map<String, dynamic>.from(_dashboard['counts'])
        : <String, dynamic>{};
    final name = (_dashboard['student_name'] ?? _user['name'] ?? 'SANTRI')
        .toString()
        .toUpperCase();
    final className = (_dashboard['class_name'] ?? 'SMK').toString();
    final nisn =
        (_dashboard['nisn'] ?? _dashboard['nis'] ?? _user['username'] ?? '-')
            .toString();
    final photoUrl = (_user['photo_url'] ?? '').toString();
    final tp = (period['tp'] ?? '2026/2027').toString();
    final smt = (period['smt'] ?? '1').toString();

    return ListView(
      padding: const EdgeInsets.only(bottom: 120),
      children: [
        Stack(
          children: [
            ClipPath(
              clipper: IslamicHeaderClipper(),
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  18,
                  MediaQuery.of(context).padding.top + 16,
                  18,
                  42,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.emeraldDark, AppColors.emeraldMain],
                  ),
                ),
                child: Row(
                  children: [
                    _avatarWidget(photoUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Assalamu'alaikum,",
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12.5,
                            ),
                          ),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.goldMain,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'SANTRI • $className',
                                  style: const TextStyle(
                                    color: AppColors.emeraldDark,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'ID: $nisn',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 10.5),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 2.5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              'T.A. $tp • Smt $smt',
                              style: const TextStyle(
                                  color: AppColors.goldLight, fontSize: 10.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Row(
                          children: [
                            _glassIconButton(
                              Icons.qr_code_scanner_rounded,
                              AppColors.goldLight,
                              () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => const QrAttendanceScreen()),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _glassIconButton(
                              Icons.badge_rounded,
                              AppColors.goldLight,
                              () => DigitalCardModal.show(context),
                            ),
                            const SizedBox(width: 6),
                            _glassIconButton(
                              Icons.notifications_none_rounded,
                              Colors.white,
                              widget.onOpenNotificationsTab,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (_error != null) _errorBanner(_error!),
        // Motivational quote card
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child:
                      const Icon(Icons.auto_awesome, color: AppColors.goldDark),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SEMANGAT BELAJAR',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.goldDark,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Keberanian bertanya adalah awal dari pemahaman yang lebih dalam.',
                        style: TextStyle(
                          fontSize: 13,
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
        // Aktivitas Belajar Siswa (4-column KPI grid)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.grid_view_rounded,
                        color: AppColors.emeraldMain, size: 18),
                    SizedBox(width: 8),
                    Text(
                      'AKTIVITAS BELAJAR SISWA',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: AppColors.emeraldDark,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Row(
                    children: [
                      Expanded(
                          child: ShimmerBox(
                              width: double.infinity, height: 84, radius: 16)),
                      SizedBox(width: 8),
                      Expanded(
                          child: ShimmerBox(
                              width: double.infinity, height: 84, radius: 16)),
                      SizedBox(width: 8),
                      Expanded(
                          child: ShimmerBox(
                              width: double.infinity, height: 84, radius: 16)),
                      SizedBox(width: 8),
                      Expanded(
                          child: ShimmerBox(
                              width: double.infinity, height: 84, radius: 16)),
                    ],
                  )
                else
                  Row(
                    children: [
                      _kpiBox(
                        icon: Icons.menu_book_rounded,
                        value: '${counts['schedule'] ?? 0}',
                        label: 'Jadwal\nHari Ini',
                        bg: const Color(0xFFF0FDFA),
                        fg: const Color(0xFF0F766E),
                        onTap: widget.onOpenScheduleTab,
                      ),
                      const SizedBox(width: 8),
                      _kpiBox(
                        icon: Icons.assignment_rounded,
                        value: '${counts['tasks'] ?? 0}',
                        label: 'Tugas\nCBT',
                        bg: const Color(0xFFFFFBEB),
                        fg: const Color(0xFFD97706),
                        onTap: () =>
                            _openModule(AcademicModuleType.tasks, 'Tugas & PR'),
                      ),
                      const SizedBox(width: 8),
                      _kpiBox(
                        icon: Icons.auto_stories_rounded,
                        value: '${counts['materials'] ?? 0}',
                        label: 'Materi\nAjar',
                        bg: const Color(0xFFEEF2FF),
                        fg: const Color(0xFF4F46E5),
                        onTap: () => _openModule(
                            AcademicModuleType.materials, 'Materi Ajar'),
                      ),
                      const SizedBox(width: 8),
                      _kpiBox(
                        icon: Icons.stars_rounded,
                        value: '${counts['grades'] ?? 0}',
                        label: 'Nilai\nRaport',
                        bg: const Color(0xFFECFDF5),
                        fg: const Color(0xFF059669),
                        onTap: () => _openModule(
                            AcademicModuleType.grades, 'Nilai Raport'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // AI Tutor Santri 24/7 Emerald Card
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.emeraldDark, AppColors.emeraldMain],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppColors.emeraldDark.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.goldMain,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome,
                              size: 13, color: AppColors.emeraldDark),
                          SizedBox(width: 4),
                          Text(
                            'AI TUTOR SANTRI 24/7',
                            style: TextStyle(
                              color: AppColors.emeraldDark,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Powered by Gemini AI',
                        style: TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Asisten Belajar Cerdas Santri',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Bimbingan konsep pelajaran TKJ & umum, strategi tugas PR, persiapan ujian CBT, dan materi belajar.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _aiMiniChip('Bantu Konsep PR'),
                      const SizedBox(width: 8),
                      _aiMiniChip('Rangkum Materi'),
                      const SizedBox(width: 8),
                      _aiMiniChip('Latihan Soal CBT'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.goldLight,
                      foregroundColor: AppColors.emeraldDark,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => AiAssistantSheet.show(context),
                    icon: const Icon(Icons.chat_bubble_rounded, size: 18),
                    label: const Text(
                      'Tanya AI Belajar Sekarang',
                      style:
                          TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Aktivitas Belajar & CBT Section
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2563EB),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.trending_up_rounded,
                          color: Colors.white, size: 18),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AKTIVITAS BELAJAR & CBT',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                          Text(
                            'Target Belajar, Ujian & Tugas',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const CbtWebViewScreen()),
                      ),
                      child: const Text('Buka CBT →'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_exams.isEmpty && _tasks.isEmpty && _materials.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Aktivitas belajar dan ujian tersinkronisasi otomatis dari server web.',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondary),
                    ),
                  )
                else ...[
                  if (_exams.isNotEmpty)
                    _activityTile(
                      tag: 'UJIAN CBT',
                      title: (_exams.first['title'] ??
                              _exams.first['nama_mapel'] ??
                              'Ujian CBT')
                          .toString(),
                      subtitle: 'Mapel: ${_exams.first['nama_mapel'] ?? '-'}',
                      badge: (_exams.first['status_ujian'] ?? 'Siap Dikerjakan')
                          .toString(),
                      accent: const Color(0xFF2563EB),
                      bg: const Color(0xFFEFF6FF),
                      icon: Icons.computer_rounded,
                      onTap: () =>
                          _openModule(AcademicModuleType.exams, 'Ujian CBT'),
                    ),
                  if (_tasks.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _activityTile(
                      tag: 'TUGAS & PR',
                      title: (_tasks.first['title'] ??
                              _tasks.first['judul_materi'] ??
                              'Tugas Mandiri')
                          .toString(),
                      subtitle: 'Mapel: ${_tasks.first['nama_mapel'] ?? '-'}',
                      badge: 'Tenggat Waktu',
                      accent: const Color(0xFFD97706),
                      bg: const Color(0xFFFFFBEB),
                      icon: Icons.assignment_rounded,
                      onTap: () =>
                          _openModule(AcademicModuleType.tasks, 'Tugas & PR'),
                    ),
                  ],
                  if (_materials.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _activityTile(
                      tag: 'MATERI AJAR TERBARU',
                      title: (_materials.first['title'] ??
                              _materials.first['judul_materi'] ??
                              'Materi Ajar')
                          .toString(),
                      subtitle:
                          'Mapel: ${_materials.first['nama_mapel'] ?? '-'}',
                      badge: 'Baru',
                      accent: const Color(0xFF059669),
                      bg: const Color(0xFFECFDF5),
                      icon: Icons.menu_book_rounded,
                      onTap: () => _openModule(
                          AcademicModuleType.materials, 'Materi Ajar'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==================== GURU / PENDIDIK DASHBOARD ====================
}
