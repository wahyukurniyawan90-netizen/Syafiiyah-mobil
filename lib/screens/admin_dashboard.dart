part of 'home_dashboard_screen.dart';

/// Dashboard Admin dari /admin/* (terverifikasi hidup 2026-12-18:
/// peran selain admin 403). Menu: Pengguna, Buat Pengumuman,
/// Buat Agenda, Dokumen, SPP, Versi Aplikasi, Log Error — semua
/// membuka layar asli di role_api_screen.dart. Akun admin contoh
/// belum ada, jadi jalur positifnya belum bisa dites di sini;
/// angka ringkasan tampil jujur dari /admin/summary bila ada,
/// cadangan counts /dashboard.
extension _AdminView on _HomeDashboardScreenState {
  Widget _buildAdminDashboard() {
    final counts = _dashboard['counts'] is Map
        ? Map<String, dynamic>.from(_dashboard['counts'])
        : <String, dynamic>{};
    final summary = _adminSummary;
    final spp = summary['spp'] is Map
        ? Map<String, dynamic>.from(summary['spp'] as Map)
        : <String, dynamic>{};
    dynamic pick(String summaryKey, String countsKey) =>
        summary[summaryKey] ?? counts[countsKey] ?? '-';

    void open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen))
        .then((_) => _loadAll());

    return ResponsiveContent(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          Container(
            margin: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 12, 16, 0),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.emeraldDark, AppColors.emeraldMain],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DASHBOARD ADMIN',
                  style: TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 10.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  (_user['name'] ?? 'Administrator').toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _kpiBox(
                      icon: Icons.groups_rounded,
                      value: '${pick('students_total', 'students')}',
                      label: 'Siswa',
                      bg: Colors.white,
                      fg: AppColors.emeraldDeep,
                      onTap: () => open(const AdminUsersScreen()),
                    ),
                    const SizedBox(width: 8),
                    _kpiBox(
                      icon: Icons.badge_rounded,
                      value: '${pick('teachers_total', 'teachers')}',
                      label: 'Guru',
                      bg: Colors.white,
                      fg: const Color(0xFF2563EB),
                      onTap: () => open(const AdminUsersScreen()),
                    ),
                    const SizedBox(width: 8),
                    _kpiBox(
                      icon: Icons.meeting_room_rounded,
                      value: '${pick('classes_total', 'classes')}',
                      label: 'Kelas',
                      bg: Colors.white,
                      fg: const Color(0xFFD97706),
                      onTap: widget.onOpenScheduleTab,
                    ),
                    const SizedBox(width: 8),
                    _kpiBox(
                      icon: Icons.people_rounded,
                      value: '${summary['users_total'] ?? '-'}',
                      label: 'Pengguna',
                      bg: Colors.white,
                      fg: const Color(0xFF7C3AED),
                      onTap: () => open(const AdminUsersScreen()),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_error != null) _errorBanner(_error!),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldMain)),
            ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // Semangat Mengelola: kalimat khas admin, beda peran lain.
            child: _semangatStripForRole(),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _smartToolsRow(),
          ),
          _tSection('Ringkasan Sekolah', Icons.insights_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _kpiBox(
                    icon: Icons.campaign_rounded,
                    value:
                        '${summary['announcements_active'] ?? _announcements.length}',
                    label: 'Pengumuman Aktif',
                    bg: const Color(0xFFFFFBEB),
                    fg: AppColors.goldDark,
                    onTap: () =>
                        open(const CreateAnnouncementScreen(admin: true))),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.event_rounded,
                    value: '${summary['agenda_upcoming'] ?? _agenda.length}',
                    label: 'Agenda Depan',
                    bg: const Color(0xFFF5F3FF),
                    fg: const Color(0xFF7C3AED),
                    onTap: () => open(const AdminAgendaScreen())),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.bug_report_rounded,
                    value: '${summary['crash_reports_today'] ?? 0}',
                    label: 'Error Hari Ini',
                    bg: const Color(0xFFFEF2F2),
                    fg: const Color(0xFFDC2626),
                    onTap: () => open(const AdminCrashReportsScreen())),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.system_update_rounded,
                    value: '${summary['app_version'] ?? '-'}',
                    label: 'Versi Aplikasi',
                    bg: AppColors.emeraldSoft,
                    fg: AppColors.emeraldDeep,
                    onTap: () => open(const AdminAppVersionScreen())),
              ],
            ),
          ),
          if (spp.isNotEmpty) ...[
            _tSection('SPP Sekolah', Icons.payments_rounded),
            _tCard(InkWell(
              onTap: () => open(const AdminPaymentsScreen()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'Dibayar ${fmtRupiah(spp['total_paid'])} dari ${fmtRupiah(spp['total_billed'])}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: (spp['total_billed'] ?? 0) == 0
                          ? 0
                          : ((spp['total_paid'] ?? 0) as num).toDouble() /
                              ((spp['total_billed']) as num).toDouble(),
                      minHeight: 9,
                      backgroundColor: AppColors.emeraldSoft,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.emeraldMain),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                      'Sisa tagihan ${fmtRupiah(spp['total_remaining'])} • ketuk untuk rincian per siswa',
                      style: const TextStyle(
                          fontSize: 10.5, color: AppColors.textSecondary)),
                ],
              ),
            )),
          ],
          _tSection('Layanan Admin', Icons.apps_rounded),
          _tCard(GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width < 360 ? 3 : 5,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9,
            crossAxisSpacing: 8,
            // Anti-overflow label 2 baris (foto HP Sandi: 0.652px):
            // rasio lebih tinggi = ruang aman, bukan pas-pasan.
            childAspectRatio: 0.72,
            children: [
              _quickMenuTile(
                  'Pengguna',
                  Icons.people_rounded,
                  const Color(0xFF2563EB),
                  () => open(const AdminUsersScreen())),
              _quickMenuTile(
                  'Buat Pengumuman',
                  Icons.campaign_rounded,
                  const Color(0xFFD97706),
                  () => open(const CreateAnnouncementScreen(admin: true))),
              _quickMenuTile(
                  'Buat Agenda',
                  Icons.event_rounded,
                  const Color(0xFF4F46E5),
                  () => open(const AdminAgendaScreen())),
              _quickMenuTile(
                  'Dokumen',
                  Icons.folder_rounded,
                  const Color(0xFF0F766E),
                  () => open(const AdminDocumentsScreen())),
              _quickMenuTile(
                  'SPP',
                  Icons.payments_rounded,
                  const Color(0xFF059669),
                  () => open(const AdminPaymentsScreen())),
              _quickMenuTile(
                  'Versi Aplikasi',
                  Icons.system_update_rounded,
                  const Color(0xFF0B5D47),
                  () => open(const AdminAppVersionScreen())),
              _quickMenuTile(
                  'Log Error',
                  Icons.bug_report_rounded,
                  const Color(0xFFDC2626),
                  () => open(const AdminCrashReportsScreen())),
              _quickMenuTile('Jadwal Sekolah', Icons.schedule_rounded,
                  const Color(0xFF0891B2), widget.onOpenScheduleTab),
              _quickMenuTile(
                  'Agenda Sekolah',
                  Icons.event_note_rounded,
                  const Color(0xFF7C3AED),
                  () =>
                      _openModule(AcademicModuleType.agenda, 'Agenda Sekolah')),
              _quickMenuTile('AI Admin', Icons.auto_awesome,
                  const Color(0xFF0B5D47), () => AiAssistantSheet.show(context),
                  badge: 'PRO'),
            ],
          )),
          _tSection('Pengumuman & Agenda', Icons.campaign_rounded),
          _tCard(
            _announcements.isEmpty && _agenda.isEmpty
                ? const Text('Belum ada pengumuman atau agenda.',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final a in _announcements.map(_tMap).take(3)) ...[
                        Row(children: [
                          const Icon(Icons.campaign_rounded,
                              size: 16, color: AppColors.goldDark),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(
                                  (a['title'] ?? 'Pengumuman').toString(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800))),
                        ]),
                        const SizedBox(height: 7),
                      ],
                      for (final a in _agenda.map(_tMap).take(3)) ...[
                        Row(children: [
                          const Icon(Icons.event_rounded,
                              size: 16, color: AppColors.emeraldMain),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(
                                  '${a['title'] ?? '-'} • ${(a['start_at'] ?? '').toString().split(' ').first}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800))),
                        ]),
                        const SizedBox(height: 7),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
