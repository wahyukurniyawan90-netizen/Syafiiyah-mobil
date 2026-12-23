part of 'home_dashboard_screen.dart';

/// Angka dari server bisa teks; jangan cast paksa (layar merah).
double _principalNumDari(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}'.trim()) ?? 0;

/// Dashboard Kepala Sekolah: terdeteksi dari teacher.school_role ==
/// 'kepala_sekolah' pada /auth/me. Pantau jurnal semua guru +
/// kehadiran semua kelas dari /principal/* (hidup 2026-12-18),
/// buat pengumuman POST /principal/announcements, ditambah
/// /school-schedule, /teacher/duty, /agenda, /announcements.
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

    final agendaSorted = upcomingAgenda(_agenda);
    final principalUpcoming = agendaSorted;
    // Tile/KPI kepsek: sesudah kembali dari layar tujuan, data
    // dimuat ulang agar angka tidak basi.
    void open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => screen))
        .then((_) => _loadAll());
    final summaryLoaded = _principalSummary.isNotEmpty;
    final monitorFailed = (_error ?? '').contains('pantau sekolah');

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
            roleLabel:
                code.isEmpty ? 'Kepala Sekolah' : 'Kepala Sekolah • Kode $code',
            // Kepala sekolah memakai header E yang sama dengan
            // guru/wali, pill-nya khas kepsek (aksi asli).
            pills: [
              (
                icon: Icons.monitor_heart_rounded,
                label: 'Pantau Sekolah',
                onTap: () => open(const PrincipalMonitorScreen()),
              ),
              (
                icon: Icons.summarize_rounded,
                label: 'Rekap Hari Ini',
                onTap: () => open(const PrincipalRecapScreen()),
              ),
              (
                icon: Icons.campaign_rounded,
                label: 'Pengumuman',
                onTap: () => open(const CreateAnnouncementScreen(admin: false)),
              ),
            ],
          ),
          if (_error != null) _errorBanner(_error!),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 16),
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
                    icon: Icons.groups_rounded,
                    value: '${_principalSummary['students_total'] ?? '-'}',
                    label: 'Siswa',
                    bg: AppColors.emeraldSoft,
                    fg: AppColors.emeraldDeep,
                    onTap: () => open(const PrincipalMonitorScreen())),
                const SizedBox(width: 8),
                // Hitungan dari jadwal hari ini TIDAK dilabeli total:
                // labelnya jujur "Guru Hari Ini" bila total server
                // belum termuat.
                _kpiBox(
                    icon: Icons.badge_rounded,
                    value:
                        '${_principalSummary['teachers_total'] ?? (lessons.isEmpty ? '-' : teachersToday.length)}',
                    label: _principalSummary['teachers_total'] == null
                        ? 'Guru Hari Ini'
                        : 'Guru',
                    bg: const Color(0xFFEFF6FF),
                    fg: const Color(0xFF2563EB),
                    onTap: () => open(const PrincipalMonitorScreen())),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.meeting_room_rounded,
                    value:
                        '${_principalSummary['classes_total'] ?? (lessons.isEmpty ? '-' : classEntries.length)}',
                    label: _principalSummary['classes_total'] == null
                        ? 'Kelas Hari Ini'
                        : 'Kelas',
                    bg: const Color(0xFFFFFBEB),
                    fg: AppColors.goldDark,
                    onTap: widget.onOpenScheduleTab),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.event_busy_rounded,
                    value: '${_principalSummary['permissions_pending'] ?? '-'}',
                    label: 'Izin Menunggu',
                    bg: const Color(0xFFF5F3FF),
                    fg: const Color(0xFF7C3AED),
                    onTap: () => open(const TeacherPermissionsScreen())),
              ],
            ),
          ),
          if (!summaryLoaded && !_loading)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.goldLight),
                ),
                child: const Row(children: [
                  Icon(Icons.cloud_off_rounded,
                      size: 16, color: AppColors.goldDark),
                  SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Ringkasan pantau sekolah belum termuat, angka bertanda - belum tentu kosong. Tarik ke bawah untuk memuat ulang.',
                      style: TextStyle(
                          fontSize: 10.8, color: AppColors.textSecondary),
                    ),
                  ),
                ]),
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
          // Pantau jurnal semua guru + kehadiran semua kelas +
          // grafik mingguan dari /principal/*.
          _tSection('Pantau Jurnal & Kehadiran', Icons.fact_check_rounded),
          _tCard(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                children: [
                  const Icon(Icons.edit_note_rounded,
                      size: 18, color: AppColors.emeraldMain),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _principalSummary['journals'] is Map
                          ? 'Jurnal semua guru hari ini: ${(_principalSummary['journals'] as Map)['filled'] ?? '-'} dari ${(_principalSummary['journals'] as Map)['total_sessions'] ?? '-'} sesi terisi'
                          : 'Jurnal Anda hari ini: ${sessions.length - journalPending} dari ${sessions.length} sesi terisi',
                      style: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _principalSummary['journals'] is Map &&
                          ((_principalSummary['journals']
                                      as Map)['total_sessions'] ??
                                  0) !=
                              0
                      ? _principalNumDari(
                              (_principalSummary['journals'] as Map)['filled']) /
                          _principalNumDari((_principalSummary['journals']
                              as Map)['total_sessions'])
                      : (sessions.isEmpty
                          ? 0
                          : (sessions.length - journalPending) /
                              sessions.length),
                  minHeight: 9,
                  backgroundColor: AppColors.emeraldSoft,
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.emeraldMain),
                ),
              ),
              const Divider(height: 20),
              if (!_principalAttendanceLoaded)
                const Text('Memuat kehadiran kelas…',
                    style:
                        TextStyle(fontSize: 11, color: AppColors.textSecondary))
              else if (_principalAttendanceToday.isEmpty)
                Text(
                    monitorFailed
                        ? 'Kehadiran kelas gagal dimuat dari server. Tarik ke bawah untuk mencoba lagi.'
                        : 'Kehadiran kelas belum ada data dari server hari ini.',
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textSecondary))
              else
                for (var i = 0; i < _principalAttendanceToday.length; i++) ...[
                  if (i > 0) const SizedBox(height: 9),
                  InkWell(
                    onTap: () => open(const PrincipalMonitorScreen()),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 62,
                          child: Text(
                              '${_principalAttendanceToday[i]['class_name']}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w900)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: (_principalAttendanceToday[i]['total'] ??
                                          0) ==
                                      0
                                  ? 0
                                  : (_principalAttendanceToday[i]['present'] ??
                                          0) /
                                      (_principalAttendanceToday[i]['total']),
                              minHeight: 10,
                              backgroundColor: AppColors.emeraldSoft,
                              valueColor: AlwaysStoppedAnimation(i.isEven
                                  ? AppColors.emeraldMain
                                  : AppColors.goldMain),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                            '${_principalAttendanceToday[i]['present']}/${_principalAttendanceToday[i]['total']} hadir',
                            style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.emeraldDeep)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 62, top: 2),
                    child: Text(
                      'Sakit ${_principalAttendanceToday[i]['sick']} • Izin ${_principalAttendanceToday[i]['permit']} • Alpa ${_principalAttendanceToday[i]['absent']}',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              if (_principalWeekAttendance.isNotEmpty) ...[
                const Divider(height: 20),
                const Text('Grafik kehadiran minggu ini',
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final d in _principalWeekAttendance)
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              _principalNumDari(d['total']) == 0
                                  ? '—'
                                  : '${((_principalNumDari(d['present']) / _principalNumDari(d['total'])) * 100).round()}%',
                              style: const TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.emeraldDeep),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 8 +
                                  44.0 *
                                      (_principalNumDari(d['total']) == 0
                                          ? 0.0
                                          : _principalNumDari(d['present']) /
                                              _principalNumDari(d['total'])),
                              margin: const EdgeInsets.symmetric(horizontal: 7),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    AppColors.emeraldMain,
                                    AppColors.goldMain
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('EEE', 'id_ID')
                                  .format(d['date'] as DateTime),
                              style: const TextStyle(
                                  fontSize: 9.5,
                                  color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ]),
          ),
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
                principalUpcoming.isEmpty
                    ? 'Belum ada agenda mendatang'
                    : 'Agenda terdekat: ${cleanField(principalUpcoming.first, [
                          'title',
                          'judul'
                        ], '-')}',
                principalUpcoming.isEmpty
                    ? 'Agenda terakhir sudah lewat, ketuk untuk melihat'
                    : [
                        formatDateId(dateOfFields(
                            principalUpcoming.first, agendaDateKeys)),
                        cleanField(
                            principalUpcoming.first, ['location', 'tempat'])
                      ].where((e) => e.isNotEmpty).join(' • '),
                () => _openModule(AcademicModuleType.agenda, 'Agenda Sekolah'),
              ),
              const Divider(height: 18),
              _attentionRow(
                Icons.edit_note_rounded,
                sessions.isEmpty
                    ? (_error != null
                        ? 'Jadwal mengajar hari ini belum termuat'
                        : 'Hari ini Anda tidak ada jadwal mengajar')
                    : journalPending > 0
                        ? '$journalPending jurnal mengajar Anda belum diisi'
                        : 'Jurnal mengajar Anda hari ini lengkap',
                'Total jurnal Anda: ${counts['journals'] ?? '-'} • ketuk Ruang Mengajar',
                () => _openModule(
                    AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
              ),
            ],
          )),
          // Layanan kepala sekolah: semua membuka halaman asli.
          _tSection('Layanan Kepala Sekolah', Icons.apps_rounded),
          _tCard(
              _menuGrid([
                _quickMenuTile(
                    'Pantau Sekolah',
                    Icons.monitor_heart_rounded,
                    const Color(0xFF0B5D47),
                    () => open(const PrincipalMonitorScreen())),
                _quickMenuTile(
                    'Rekap Hari Ini',
                    Icons.summarize_rounded,
                    const Color(0xFF0F766E),
                    () => open(const PrincipalRecapScreen())),
                _quickMenuTile(
                    'Buat Pengumuman',
                    Icons.campaign_rounded,
                    const Color(0xFFD97706),
                    () => open(const CreateAnnouncementScreen(admin: false))),
                _quickMenuTile('Jadwal Sekolah', Icons.schedule_rounded,
                    const Color(0xFF059669), widget.onOpenScheduleTab,
                    badge: lessons.isEmpty ? null : '${lessons.length}'),
                _quickMenuTile(
                    'Piket Guru',
                    Icons.shield_rounded,
                    const Color(0xFF2563EB),
                    () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru'),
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
                    () => _openModule(
                        AcademicModuleType.agenda, 'Agenda Sekolah'),
                    badge: principalUpcoming.isEmpty
                        ? null
                        : '${principalUpcoming.length}'),
                _quickMenuTile(
                    'Bank Soal CBT',
                    Icons.quiz_rounded,
                    const Color(0xFF0F766E),
                    () =>
                        _openModule(AcademicModuleType.exams, 'Bank Soal CBT'),
                    badge: _exams.isEmpty ? null : '${_exams.length}'),
                _quickMenuTile(
                    'Materi Ajar',
                    Icons.menu_book_rounded,
                    const Color(0xFF7C3AED),
                    () => _openModule(
                        AcademicModuleType.materials, 'Materi Ajar'),
                    badge: _materials.isEmpty ? null : '${_materials.length}'),
                _quickMenuTile(
                    'Modul Ajar',
                    Icons.auto_stories_rounded,
                    const Color(0xFFB45309),
                    () => open(const ModulAjarScreen()),
                    badge: 'AI'),
                _quickMenuTile(
                    'Izin Siswa',
                    Icons.event_busy_rounded,
                    const Color(0xFF0891B2),
                    () => open(const TeacherPermissionsScreen())),
                _quickMenuTile(
                    'Laporan Kelas',
                    Icons.groups_rounded,
                    const Color(0xFFBE185D),
                    () => open(const TeacherClassReportScreen())),
                _quickMenuTile(
                    'AI Kepala Sekolah',
                    Icons.auto_awesome,
                    const Color(0xFF0B5D47),
                    () => AiAssistantSheet.show(context),
                    badge: 'PRO'),
              ]),
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
          // Data guru & piket (dari /teacher/duty).
          _tSection('Guru & Piket', Icons.groups_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _kpiBox(
                    icon: Icons.groups_rounded,
                    value: _teacherDuty.isEmpty ? '-' : '$allTeachers',
                    label: 'Guru Terdaftar',
                    bg: const Color(0xFFEFF6FF),
                    fg: const Color(0xFF2563EB),
                    onTap: () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.calendar_view_week_rounded,
                    value: '${dutyStats['total_roster'] ?? '-'}',
                    label: 'Jadwal Piket',
                    bg: AppColors.emeraldSoft,
                    fg: AppColors.emeraldDeep,
                    onTap: () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.campaign_rounded,
                    value: _error != null && _announcements.isEmpty
                        ? '-'
                        : '${_announcements.length}',
                    label: 'Pengumuman',
                    bg: const Color(0xFFFFFBEB),
                    fg: AppColors.goldDark,
                    onTap: widget.onOpenNotificationsTab),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.event_rounded,
                    value: _error != null && _agenda.isEmpty
                        ? '-'
                        : '${principalUpcoming.length}',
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
                ? Text(
                    _error != null
                        ? 'Pengumuman & agenda gagal dimuat. Tarik ke bawah untuk mencoba lagi.'
                        : 'Belum ada pengumuman atau agenda mendatang.',
                    style: const TextStyle(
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
                                  cleanField(
                                      a, ['title', 'judul'], 'Pengumuman'),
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
                                    Text(cleanField(a, ['title', 'judul'], '-'),
                                        style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary)),
                                    Text(
                                      [
                                        formatDateId(
                                            dateOfFields(a, agendaDateKeys)),
                                        cleanField(a, ['location', 'tempat']),
                                      ].where((e) => e.isNotEmpty).join(' • '),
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
