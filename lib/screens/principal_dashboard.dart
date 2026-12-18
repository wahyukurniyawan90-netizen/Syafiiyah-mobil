part of 'home_dashboard_screen.dart';

/// Dashboard Kepala Sekolah: terdeteksi dari teacher.school_role ==
/// 'kepala_sekolah' pada /auth/me. Semua angka dari data asli yang
/// sudah tersedia: /school-schedule (KBM semua kelas), /teacher/duty
/// (piket + daftar guru), /agenda, /announcements, /dashboard counts,
/// sesi/jurnal pribadi. Ringkasan sekolah yang lebih dalam (kehadiran
/// siswa/guru, jurnal semua guru, keuangan) menunggu API di
/// API_REQUEST.md — tidak dibuat tombol pajangan.
extension _PrincipalView on _HomeDashboardScreenState {
  bool get _isPrincipal {
    final teacher = _user['teacher'];
    return teacher is Map &&
        (teacher['school_role'] ?? '').toString() == 'kepala_sekolah';
  }

  Widget _buildPrincipalDashboard() {
    final period = _tMap(_dashboard['period']);
    final counts = _tMap(_dashboard['counts']);
    final teacher = _tMap(_user['teacher']);
    final name = (_user['name'] ?? 'KEPALA SEKOLAH').toString().toUpperCase();
    final code = (teacher['code'] ?? '').toString();
    final photoUrl = (_user['photo_url'] ?? '').toString();
    final tp = (period['tp'] ?? '2026/2027').toString();
    final smt = (period['semester'] ?? 'I').toString().split(' ').first;
    final todayStr =
        DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now());
    final sessions = _teacherSessions.map(_tMap).toList();
    final journalPending = sessions.where((s) => s['journal'] == null).length;

    // KBM sekolah hari ini dari /school-schedule (semua kelas).
    final lessons = _liveTodayItems
        .map(_tMap)
        .where((m) => m['is_break'] != true && m['subject_name'] != null)
        .toList();
    final classesToday = <String, int>{};
    final teachersToday = <String>{};
    for (final m in lessons) {
      final cls = (m['class_name'] ?? '-').toString();
      classesToday[cls] = (classesToday[cls] ?? 0) + 1;
      final t = (m['teacher_name'] ?? '').toString().trim();
      if (t.isNotEmpty) teachersToday.add(t.toUpperCase());
    }
    final classEntries = classesToday.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final maxLessons =
        classEntries.fold<int>(1, (mx, e) => e.value > mx ? e.value : mx);

    final dutyTeam = (_teacherDuty['today_team'] is List)
        ? (_teacherDuty['today_team'] as List).map(_tMap).toList()
        : <Map<String, dynamic>>[];
    final dutyStats = _tMap(_teacherDuty['stats']);
    final allTeachers = (_teacherDuty['teachers'] is List)
        ? (_teacherDuty['teachers'] as List).length
        : 0;
    final requests = (_delegations['requests'] is List)
        ? (_delegations['requests'] as List)
        : const [];

    final now = DateTime.now();
    final agendaSorted = [..._agenda.map(_tMap)]..sort((a, b) {
        DateTime? parse(Map<String, dynamic> m) =>
            DateTime.tryParse((m['start_at'] ?? '').toString());
        final da = parse(a);
        final db = parse(b);
        final aPast = da != null && da.isBefore(now);
        final bPast = db != null && db.isBefore(now);
        if (aPast != bPast) return aPast ? 1 : -1;
        return aPast
            ? (b['start_at'] ?? '')
                .toString()
                .compareTo((a['start_at'] ?? '').toString())
            : (a['start_at'] ?? '')
                .toString()
                .compareTo((b['start_at'] ?? '').toString());
      });
    final upcomingAgenda = agendaSorted.where((a) {
      final d = DateTime.tryParse((a['start_at'] ?? '').toString());
      return d != null && !d.isBefore(now);
    }).toList();

    return ResponsiveContent(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          _teacherHeader(
            name: name,
            code: code,
            photoUrl: photoUrl,
            todayStr: todayStr,
            tp: tp,
            smt: smt,
            journals: '${counts['journals'] ?? 0}',
            roleLabel:
                code.isEmpty ? 'Kepala Sekolah' : 'Kepala Sekolah • Kode $code',
          ),
          if (_error != null) _errorBanner(_error!),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldMain)),
            ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // Semangat Memimpin: kalimat khas kepala sekolah,
            // beda dari guru/siswa, berganti tiap 3 jam.
            child: _semangatStripForRole(),
          ),
          const SizedBox(height: 8),
          _liveScheduleCard(sessions),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _smartToolsRow(),
          ),
          // Ringkasan sekolah hari ini (data asli KBM + piket).
          _tSection('Ringkasan Sekolah Hari Ini', Icons.school_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _kpiBox(
                    icon: Icons.meeting_room_rounded,
                    value: '${classEntries.length}',
                    label: 'Kelas KBM',
                    bg: AppColors.emeraldSoft,
                    fg: AppColors.emeraldDeep,
                    onTap: widget.onOpenScheduleTab),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.book_rounded,
                    value: '${lessons.length}',
                    label: 'Pelajaran',
                    bg: const Color(0xFFFFFBEB),
                    fg: AppColors.goldDark,
                    onTap: widget.onOpenScheduleTab),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.badge_rounded,
                    value: '${teachersToday.length}',
                    label: 'Guru Mengajar',
                    bg: const Color(0xFFEFF6FF),
                    fg: const Color(0xFF2563EB),
                    onTap: widget.onOpenScheduleTab),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.shield_rounded,
                    value: '${dutyTeam.length}',
                    label: 'Piket Hari Ini',
                    bg: const Color(0xFFF5F3FF),
                    fg: const Color(0xFF7C3AED),
                    onTap: () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
              ],
            ),
          ),
          // Grafik pelajaran per kelas hari ini.
          if (classEntries.isNotEmpty) ...[
            _tSection('Pelajaran per Kelas', Icons.bar_chart_rounded,
                trailing: Text('${lessons.length} pelajaran',
                    style: const TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldMain))),
            _tCard(InkWell(
              onTap: widget.onOpenScheduleTab,
              child: Column(
                children: [
                  for (var i = 0; i < classEntries.length; i++) ...[
                    if (i > 0) const SizedBox(height: 9),
                    Row(
                      children: [
                        SizedBox(
                          width: 62,
                          child: Text(classEntries[i].key,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: classEntries[i].value / maxLessons,
                              minHeight: 10,
                              backgroundColor: AppColors.emeraldSoft,
                              valueColor: AlwaysStoppedAnimation(i.isEven
                                  ? AppColors.emeraldMain
                                  : AppColors.goldMain),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${classEntries[i].value}',
                            style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.emeraldDeep)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Ketuk untuk membuka Jadwal Sekolah lengkap.',
                      style: TextStyle(
                          fontSize: 10.3, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            )),
          ],
          // Perlu perhatian pimpinan.
          _tSection('Perlu Perhatian', Icons.priority_high_rounded),
          _tCard(Column(
            children: [
              _attentionRow(
                Icons.shield_rounded,
                dutyTeam.isEmpty
                    ? 'Tim piket hari ini belum ada data'
                    : 'Piket hari ini: ${dutyTeam.length} guru',
                dutyTeam.isEmpty
                    ? 'Ketuk untuk melihat jadwal piket'
                    : dutyTeam
                        .map((d) => (d['teacher_name'] ?? '').toString())
                        .join(', '),
                () => _openModule(AcademicModuleType.teacherDuty, 'Piket Guru'),
              ),
              const Divider(height: 18),
              _attentionRow(
                Icons.forward_to_inbox_rounded,
                requests.isEmpty
                    ? 'Tidak ada titip KBM'
                    : '${requests.length} data titip KBM tercatat',
                'Kelola delegasi mengajar guru',
                () =>
                    _openModule(AcademicModuleType.kbmDelegations, 'Titip KBM'),
              ),
              const Divider(height: 18),
              _attentionRow(
                Icons.event_note_rounded,
                upcomingAgenda.isEmpty
                    ? 'Belum ada agenda mendatang'
                    : 'Agenda terdekat: ${upcomingAgenda.first['title'] ?? '-'}',
                upcomingAgenda.isEmpty
                    ? 'Agenda terakhir sudah lewat, ketuk untuk melihat'
                    : '${(upcomingAgenda.first['start_at'] ?? '').toString().split(' ').first} • ${upcomingAgenda.first['location'] ?? ''}',
                () => _openModule(AcademicModuleType.agenda, 'Agenda Sekolah'),
              ),
              const Divider(height: 18),
              _attentionRow(
                Icons.edit_note_rounded,
                sessions.isEmpty
                    ? 'Hari ini Anda tidak ada jadwal mengajar'
                    : journalPending > 0
                        ? '$journalPending jurnal mengajar Anda belum diisi'
                        : 'Jurnal mengajar Anda hari ini lengkap',
                'Total jurnal Anda: ${counts['journals'] ?? 0} • ketuk Ruang Mengajar',
                () => _openModule(
                    AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
              ),
            ],
          )),
          // Layanan kepala sekolah: semua membuka halaman asli.
          _tSection('Layanan Kepala Sekolah', Icons.apps_rounded),
          _tCard(GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width < 360 ? 3 : 5,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 9,
            crossAxisSpacing: 8,
            childAspectRatio: 0.82,
            children: [
              _quickMenuTile('Jadwal Sekolah', Icons.schedule_rounded,
                  const Color(0xFF059669), widget.onOpenScheduleTab,
                  badge: lessons.isEmpty ? null : '${lessons.length}'),
              _quickMenuTile(
                  'Piket Guru',
                  Icons.shield_rounded,
                  const Color(0xFF2563EB),
                  () =>
                      _openModule(AcademicModuleType.teacherDuty, 'Piket Guru'),
                  badge: dutyTeam.isEmpty ? null : '${dutyTeam.length}'),
              _quickMenuTile(
                  'Ruang Mengajar',
                  Icons.cast_for_education_rounded,
                  const Color(0xFF0B5D47),
                  () => _openModule(
                      AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                  badge: sessions.isEmpty ? null : '${sessions.length}'),
              _quickMenuTile(
                  'Titip KBM',
                  Icons.forward_to_inbox_rounded,
                  const Color(0xFFD97706),
                  () => _openModule(
                      AcademicModuleType.kbmDelegations, 'Titip KBM')),
              _quickMenuTile(
                  'Agenda',
                  Icons.event_note_rounded,
                  const Color(0xFF4F46E5),
                  () =>
                      _openModule(AcademicModuleType.agenda, 'Agenda Sekolah'),
                  badge: upcomingAgenda.isEmpty
                      ? null
                      : '${upcomingAgenda.length}'),
              _quickMenuTile(
                  'Bank Soal CBT',
                  Icons.quiz_rounded,
                  const Color(0xFF0F766E),
                  () => _openModule(AcademicModuleType.exams, 'Bank Soal CBT'),
                  badge: _exams.isEmpty ? null : '${_exams.length}'),
              _quickMenuTile(
                  'Materi Ajar',
                  Icons.menu_book_rounded,
                  const Color(0xFF7C3AED),
                  () =>
                      _openModule(AcademicModuleType.materials, 'Materi Ajar'),
                  badge: _materials.isEmpty ? null : '${_materials.length}'),
              _quickMenuTile(
                  'Izin Siswa',
                  Icons.event_busy_rounded,
                  const Color(0xFF0891B2),
                  () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const TeacherPermissionsScreen()))),
              _quickMenuTile(
                  'Laporan Kelas',
                  Icons.groups_rounded,
                  const Color(0xFFBE185D),
                  () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const TeacherClassReportScreen()))),
              _quickMenuTile('AI Kepala Sekolah', Icons.auto_awesome,
                  const Color(0xFF0B5D47), () => AiAssistantSheet.show(context),
                  badge: 'PRO'),
            ],
          )),
          // Data guru & piket (dari /teacher/duty).
          _tSection('Guru & Piket', Icons.groups_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _kpiBox(
                    icon: Icons.groups_rounded,
                    value: '$allTeachers',
                    label: 'Guru Terdaftar',
                    bg: const Color(0xFFEFF6FF),
                    fg: const Color(0xFF2563EB),
                    onTap: () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.calendar_view_week_rounded,
                    value: '${dutyStats['total_roster'] ?? 0}',
                    label: 'Jadwal Piket',
                    bg: AppColors.emeraldSoft,
                    fg: AppColors.emeraldDeep,
                    onTap: () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.campaign_rounded,
                    value: '${_announcements.length}',
                    label: 'Pengumuman',
                    bg: const Color(0xFFFFFBEB),
                    fg: AppColors.goldDark,
                    onTap: widget.onOpenNotificationsTab),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.event_rounded,
                    value: '${upcomingAgenda.length}',
                    label: 'Agenda Depan',
                    bg: const Color(0xFFF5F3FF),
                    fg: const Color(0xFF7C3AED),
                    onTap: () => _openModule(
                        AcademicModuleType.agenda, 'Agenda Sekolah')),
              ],
            ),
          ),
          // Pengumuman & agenda.
          _tSection('Pengumuman & Agenda', Icons.campaign_rounded),
          _tCard(
            _announcements.isEmpty && agendaSorted.isEmpty
                ? const Text('Belum ada pengumuman atau agenda.',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_announcements.isEmpty)
                        const Text('Pengumuman: belum ada dari server.',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textSecondary)),
                      for (final a in _announcements.map(_tMap).take(2)) ...[
                        const SizedBox(height: 7),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.campaign_rounded,
                                size: 16, color: AppColors.goldDark),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                  (a['title'] ?? a['judul'] ?? 'Pengumuman')
                                      .toString(),
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary)),
                            ),
                          ],
                        ),
                      ],
                      for (final a in agendaSorted.take(3)) ...[
                        const SizedBox(height: 7),
                        InkWell(
                          onTap: () => _openModule(
                              AcademicModuleType.agenda, 'Agenda Sekolah'),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.event_rounded,
                                  size: 16, color: AppColors.emeraldMain),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text((a['title'] ?? '-').toString(),
                                        style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary)),
                                    Text(
                                      '${(a['start_at'] ?? '').toString().split(' ').first} • ${a['location'] ?? ''}'
                                      '${(DateTime.tryParse((a['start_at'] ?? '').toString())?.isBefore(now) ?? false) ? ' • sudah lewat' : ''}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 10.3,
                                          color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
