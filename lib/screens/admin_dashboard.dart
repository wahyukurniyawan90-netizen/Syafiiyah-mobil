part of 'home_dashboard_screen.dart';

/// Dashboard Admin — fokus PENGELOLAAN (perintah Sandi 2026-12-18):
/// tidak ada Live Jadwal/jadwal menonjol; isinya ringkasan
/// pengelolaan, perlu perhatian, dan menu berkelompok (pengguna &
/// data induk, informasi & keuangan, pantau & sistem). Semua tombol
/// membuka layar asli /admin/* di role_api_screen.dart. Jalur
/// positif teruji data asli 2026-12-18: /admin/summary memuat
/// users/students/teachers/classes_total, announcements_active,
/// agenda_upcoming, crash_reports_today (tanpa jumlah dokumen +
/// pengguna nonaktif, dihitung dari daftar aslinya).
extension _AdminView on _HomeDashboardScreenState {
  num? _adminNum(List<String> keys) {
    for (final k in keys) {
      final v = _adminSummary[k];
      if (v is num) return v;
      final parsed = num.tryParse('${v ?? ''}');
      if (parsed != null) return parsed;
    }
    return null;
  }

  Widget _adminAttentionRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.30)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          fontWeight: FontWeight.w900,
                          color: context.premium.onSurface)),
                  Text(subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: AppSizes.fontCaption,
                          color: context.premium.muted,
                          height: 1.25)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded,
                size: 20, color: context.premium.muted),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminDashboard() {
    final counts = _dashboard['counts'] is Map
        ? Map<String, dynamic>.from(_dashboard['counts'])
        : <String, dynamic>{};
    final summary = _adminSummary;
    dynamic pick(String summaryKey, String countsKey) =>
        summary[summaryKey] ?? counts[countsKey] ?? '-';
    final name = (_user['name'] ?? 'Administrator').toString();
    final username = (_user['username'] ?? '').toString();
    final photoUrl = (_user['photo_url'] ?? '').toString();
    final todayStr =
        DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now());
    final crashToday =
        _adminNum(['crash_reports_today', 'crash_today', 'errors_today']);
    final crashOpen = _adminNum(
        ['crash_reports_open', 'crash_open', 'unresolved_crash_reports']);
    final docsTotal =
        _adminNum(['documents_total', 'documents']) ?? _adminDocumentsCount;
    final usersInactive =
        _adminNum(['users_inactive', 'inactive_users', 'users_disabled']) ??
            _adminUsersInactive;

    final pal = context.premium;
    // Warna KPI adaptif: di gelap warna pekat terang dilunakkan
    // agar angka terbaca di permukaan gelap (dulu bg putih +
    // teks terkunci terang).
    Color kpiFg(Color c) =>
        pal.dark ? Color.lerp(c, Colors.white, 0.45)! : c;

    void open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen))
        .then((_) => _loadAll());

    // Perlu perhatian: hanya dari angka ringkasan yang benar-benar
    // ada; tidak mengarang masalah bila datanya belum termuat.
    final attention = <Widget>[
      if ((crashOpen ?? crashToday ?? 0) > 0)
        _adminAttentionRow(
          icon: Icons.bug_report_rounded,
          color: const Color(0xFFDC2626),
          title:
              '${(crashOpen ?? crashToday)!.round()} log error perlu ditangani',
          subtitle: 'Ketuk untuk membuka Log Error dan menandai ditangani.',
          onTap: () => open(const AdminCrashReportsScreen()),
        ),
      if ((usersInactive ?? 0) > 0)
        _adminAttentionRow(
          icon: Icons.person_off_rounded,
          color: const Color(0xFF7C3AED),
          title: '${usersInactive!.round()} pengguna tidak aktif',
          subtitle: 'Ketuk untuk memeriksa dan mengaktifkan kembali.',
          onTap: () => open(const AdminUsersScreen()),
        ),
    ];

    Widget group(String title, IconData icon, List<Widget> tiles) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _tSection(title, icon),
          _tCard(_menuGrid(tiles),
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
        ],
      );
    }

    return ResponsiveContent(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          // Header admin varian E Tab Pill Aksi (sama seperti
          // guru/wali/kepala sekolah, pilihan Khalisa 2026-12-23):
          // header ramping emerald-emas sudut bawah membulat,
          // identitas + chip peran + lonceng + KPI pengelolaan,
          // pill aksi admin menempel tumpang tindih tepi bawah.
          // Tanpa jadwal (fokus pengelolaan).
          Column(
            children: [
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(26)),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF042E22),
                        AppColors.emeraldDark,
                        AppColors.emeraldDeep,
                        Color(0xFF0A6B4F),
                      ],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -34,
                        top: -44,
                        child: Container(
                          width: 130,
                          height: 130,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color:
                                    AppColors.goldMain.withValues(alpha: 0.35),
                                width: 1.4),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 26,
                        top: 34,
                        child: Transform.rotate(
                          angle: 0.785398,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: AppColors.goldMain.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                            16, MediaQuery.of(context).padding.top + 8, 16, 30),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                _avatarWidget(photoUrl, name: name, size: 48),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                  colors: [
                                                    AppColors.goldLight,
                                                    AppColors.goldMain
                                                  ]),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Text(
                                              'ADMINISTRATOR',
                                              style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 0.6,
                                                  color: AppColors.emeraldDark),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.30)),
                                            ),
                                            child: const Text(
                                              'Pengelolaan Sekolah',
                                              style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
                                                  color: Colors.white),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: AppSizes.fontTitle,
                                          fontWeight: FontWeight.w900,
                                          height: 1.15,
                                        ),
                                      ),
                                      Text(
                                        [
                                          if (username.isNotEmpty) '@$username',
                                          todayStr,
                                        ].join(' • '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.82),
                                          fontSize: AppSizes.fontCaption,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: widget.onOpenNotificationsTab,
                                  borderRadius: BorderRadius.circular(14),
                                  // Area sentuh 48, wadah visual 38.
                                  child: SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Center(
                                      child: Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(13),
                                          border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.30)),
                                        ),
                                        child: const Icon(
                                            Icons.notifications_rounded,
                                            color: AppColors.goldLight,
                                            size: 19),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Row(
                              children: [
                                _kpiBox(
                                  icon: Icons.people_rounded,
                                  value: '${summary['users_total'] ?? '-'}',
                                  label: 'Pengguna',
                                  bg: pal.surface,
                                  fg: kpiFg(const Color(0xFF7C3AED)),
                                  onTap: () => open(const AdminUsersScreen()),
                                ),
                                const SizedBox(width: 8),
                                _kpiBox(
                                  icon: Icons.groups_rounded,
                                  value:
                                      '${pick('students_total', 'students')}',
                                  label: 'Siswa',
                                  bg: pal.surface,
                                  fg: kpiFg(AppColors.emeraldDeep),
                                  onTap: () => open(const AdminListScreen(
                                      title: 'Data Siswa',
                                      path: '/admin/students',
                                      icon: Icons.groups_rounded)),
                                ),
                                const SizedBox(width: 8),
                                _kpiBox(
                                  icon: Icons.badge_rounded,
                                  value:
                                      '${pick('teachers_total', 'teachers')}',
                                  label: 'Guru',
                                  bg: pal.surface,
                                  fg: kpiFg(const Color(0xFF2563EB)),
                                  onTap: () => open(const AdminListScreen(
                                      title: 'Data Guru',
                                      path: '/admin/teachers',
                                      icon: Icons.badge_rounded)),
                                ),
                                const SizedBox(width: 8),
                                _kpiBox(
                                  icon: Icons.meeting_room_rounded,
                                  value: '${pick('classes_total', 'classes')}',
                                  label: 'Kelas',
                                  bg: pal.surface,
                                  fg: kpiFg(const Color(0xFFD97706)),
                                  onTap: () => open(const AdminListScreen(
                                      title: 'Data Kelas',
                                      path: '/admin/classes',
                                      icon: Icons.meeting_room_rounded)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: pal.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: pal.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _teacherHeaderPill(
                          Icons.people_rounded,
                          'Pengguna',
                          true,
                          () => open(const AdminUsersScreen()),
                        ),
                        _teacherHeaderPill(
                          Icons.campaign_rounded,
                          'Pengumuman',
                          false,
                          () =>
                              open(const CreateAnnouncementScreen(admin: true)),
                        ),
                        _teacherHeaderPill(
                          Icons.bug_report_rounded,
                          'Log Error',
                          false,
                          () => open(const AdminCrashReportsScreen()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_error != null) _errorBanner(_error!),
          if (_loading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: PremiumCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(
                      color: AppColors.emeraldMain),
                  const SizedBox(height: 9),
                  Text('Memuat ringkasan pengelolaan…',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          fontWeight: FontWeight.w800,
                          color: pal.onSurface)),
                ]),
              ),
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
          // Menu OSIS admin: hanya admin berpenanda OSIS /
          // osis_role=admin_sistem; admin tanpa penanda tidak
          // melihatnya (audit hak per jabatan 2026-12-20).
          if (ApiClient.instance.canAccessOsis) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OsisCard(
                user: _user,
                role: ApiClient.instance.currentRole,
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OsisScreen())),
              ),
            ),
          ],

          _tSection('Perlu Perhatian', Icons.priority_high_rounded),
          _tCard(
            attention.isEmpty
                ? Row(
                    children: [
                      const Icon(Icons.verified_rounded,
                          size: 20, color: AppColors.emeraldMain),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          summary.isEmpty ||
                                  (crashOpen == null && crashToday == null) ||
                                  usersInactive == null
                              ? 'Ringkasan pengelolaan belum termuat lengkap, belum bisa dipastikan aman. Tarik ke bawah untuk memuat ulang.'
                              : 'Semua aman. Tidak ada log error atau pengguna nonaktif yang perlu ditangani.',
                          style: TextStyle(
                              fontSize: AppSizes.chipFont,
                              color: pal.muted,
                              height: 1.3),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      for (var i = 0; i < attention.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        attention[i],
                      ],
                    ],
                  ),
          ),

          _tSection('Ringkasan Pengelolaan', Icons.insights_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _kpiBox(
                    icon: Icons.campaign_rounded,
                    value: '${summary['announcements_active'] ?? '-'}',
                    label: 'Pengumuman Aktif',
                    bg: pal.surfaceAlt,
                    fg: kpiFg(AppColors.goldDark),
                    onTap: () =>
                        open(const CreateAnnouncementScreen(admin: true))),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.event_rounded,
                    value: '${summary['agenda_upcoming'] ?? '-'}',
                    label: 'Agenda Depan',
                    bg: pal.surfaceAlt,
                    fg: kpiFg(const Color(0xFF7C3AED)),
                    onTap: () => open(const AdminAgendaScreen())),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.folder_rounded,
                    value: docsTotal == null ? '-' : '${docsTotal.round()}',
                    label: 'Dokumen',
                    bg: pal.surfaceAlt,
                    fg: kpiFg(const Color(0xFF0F766E)),
                    onTap: () => open(const AdminDocumentsScreen())),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.bug_report_rounded,
                    value: crashToday == null ? '-' : '${crashToday.round()}',
                    label: 'Error Hari Ini',
                    bg: pal.surfaceAlt,
                    fg: kpiFg(const Color(0xFFDC2626)),
                    onTap: () => open(const AdminCrashReportsScreen())),
              ],
            ),
          ),

          group('Pengguna & Data Induk', Icons.admin_panel_settings_rounded, [
            _quickMenuTile('Pengguna', Icons.people_rounded,
                const Color(0xFF2563EB), () => open(const AdminUsersScreen())),
            _quickMenuTile(
                'Data Siswa',
                Icons.groups_rounded,
                const Color(0xFF0B5D47),
                () => open(const AdminListScreen(
                    title: 'Data Siswa',
                    path: '/admin/students',
                    icon: Icons.groups_rounded))),
            _quickMenuTile(
                'Data Guru',
                Icons.badge_rounded,
                const Color(0xFF0F766E),
                () => open(const AdminListScreen(
                    title: 'Data Guru',
                    path: '/admin/teachers',
                    icon: Icons.badge_rounded))),
            _quickMenuTile(
                'Data Kelas',
                Icons.meeting_room_rounded,
                const Color(0xFFD97706),
                () => open(const AdminListScreen(
                    title: 'Data Kelas',
                    path: '/admin/classes',
                    icon: Icons.meeting_room_rounded))),
            _quickMenuTile(
                'Mata Pelajaran',
                Icons.menu_book_rounded,
                const Color(0xFF7C3AED),
                () => open(const AdminListScreen(
                    title: 'Mata Pelajaran',
                    path: '/admin/subjects',
                    icon: Icons.menu_book_rounded))),
            _quickMenuTile(
                'Jadwal Pelajaran',
                Icons.calendar_month_rounded,
                const Color(0xFF0891B2),
                () => open(const AdminListScreen(
                    title: 'Jadwal Pelajaran',
                    path: '/admin/schedules',
                    icon: Icons.calendar_month_rounded))),
          ]),

          group('Informasi Sekolah', Icons.campaign_rounded, [
            _quickMenuTile(
                'Buat Pengumuman',
                Icons.campaign_rounded,
                const Color(0xFFD97706),
                () => open(const CreateAnnouncementScreen(admin: true))),
            _quickMenuTile(
                'Buat Berita',
                Icons.newspaper_rounded,
                const Color(0xFF0F766E),
                () => open(const CreateAnnouncementScreen(
                    admin: true, initialCategory: 'berita'))),
            _quickMenuTile('Buat Agenda', Icons.event_rounded,
                const Color(0xFF4F46E5), () => open(const AdminAgendaScreen())),
            _quickMenuTile(
                'Dokumen',
                Icons.folder_rounded,
                const Color(0xFF0F766E),
                () => open(const AdminDocumentsScreen())),
          ]),

          group('Alat Pengelolaan', Icons.construction_rounded, [
            _quickMenuTile(
                'Data Belum Lengkap',
                Icons.fact_check_rounded,
                const Color(0xFFD97706),
                () => open(const AdminDataIncompleteScreen())),
            _quickMenuTile('Unduh Laporan', Icons.download_rounded,
                const Color(0xFF059669), () => open(const AdminReportScreen())),
            _quickMenuTile(
                'Kartu Massal',
                Icons.badge_rounded,
                const Color(0xFF7C3AED),
                () => open(const AdminBulkCardsScreen())),
            _quickMenuTile(
                'Kenaikan Kelas',
                Icons.trending_up_rounded,
                const Color(0xFF2563EB),
                () => open(const AdminPromotionScreen())),
            _quickMenuTile('Impor Excel/CSV', Icons.upload_file_rounded,
                const Color(0xFF0F766E), () => open(const AdminImportScreen())),
          ]),

          group('Pantau & Sistem', Icons.monitor_heart_rounded, [
            _quickMenuTile(
                'Kehadiran Semua',
                Icons.fact_check_rounded,
                const Color(0xFF059669),
                () => open(const AdminListScreen(
                    title: 'Kehadiran Semua Kelas',
                    path: '/admin/attendance',
                    icon: Icons.fact_check_rounded))),
            _quickMenuTile(
                'Jurnal Semua',
                Icons.book_rounded,
                const Color(0xFF4F46E5),
                () => open(const AdminListScreen(
                    title: 'Jurnal Semua Guru',
                    path: '/admin/journals',
                    icon: Icons.book_rounded))),
            _quickMenuTile(
                'Audit Log',
                Icons.history_rounded,
                const Color(0xFF475569),
                () => open(const AdminListScreen(
                    title: 'Audit Log',
                    path: '/admin/audit-log',
                    icon: Icons.history_rounded))),
            _quickMenuTile('Status Sistem', Icons.monitor_heart_rounded,
                const Color(0xFF0B5D47), () => open(const AdminSystemScreen())),
            _quickMenuTile(
                'Versi Aplikasi',
                Icons.system_update_rounded,
                const Color(0xFF0891B2),
                () => open(const AdminAppVersionScreen())),
            _quickMenuTile(
                'Log Error',
                Icons.bug_report_rounded,
                const Color(0xFFDC2626),
                () => open(const AdminCrashReportsScreen())),
            _quickMenuTile(
                'Modul Ajar',
                Icons.auto_stories_rounded,
                const Color(0xFFB45309),
                () => open(const ModulAjarScreen()),
                badge: 'AI'),
            _quickMenuTile('AI Admin', Icons.auto_awesome,
                const Color(0xFF0B5D47), () => AiAssistantSheet.show(context),
                badge: 'PRO'),
          ]),

          _tSection('Pengumuman & Agenda Mendatang', Icons.campaign_rounded),
          _tCard(
            _announcements.isEmpty && upcomingAgenda(_agenda).isEmpty
                ? Text(
                    _error != null
                        ? 'Pengumuman & agenda gagal dimuat. Tarik ke bawah untuk mencoba lagi.'
                        : 'Belum ada pengumuman atau agenda mendatang.',
                    style: TextStyle(
                        fontSize: AppSizes.chipFont, color: pal.muted))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final a in _announcements.map(_tMap).take(3)) ...[
                        Row(children: [
                          Icon(Icons.campaign_rounded,
                              size: 16,
                              color: pal.dark
                                  ? AppColors.goldLight
                                  : AppColors.goldDark),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(
                                  cleanField(
                                      a, ['title', 'judul'], 'Pengumuman'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: AppSizes.chipFont,
                                      fontWeight: FontWeight.w800))),
                        ]),
                        const SizedBox(height: 7),
                      ],
                      for (final a in upcomingAgenda(_agenda).take(3)) ...[
                        Row(children: [
                          const Icon(Icons.event_rounded,
                              size: 16, color: AppColors.emeraldMain),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(
                                  [
                                    cleanField(a, ['title', 'judul'], '-'),
                                    formatDateId(
                                        dateOfFields(a, agendaDateKeys))
                                  ].where((e) => e.isNotEmpty).join(' • '),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: AppSizes.chipFont,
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
