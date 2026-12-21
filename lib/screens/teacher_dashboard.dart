part of 'home_dashboard_screen.dart';

extension _TeacherView on _HomeDashboardScreenState {
  Map<String, dynamic> _tMap(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  Widget _tSection(String title, IconData icon, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 7),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.emeraldMain),
          const SizedBox(width: 7),
          Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary)),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _tCard(Widget child,
          {EdgeInsets padding = const EdgeInsets.all(13)}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0D053D2E),
                  blurRadius: 10,
                  offset: Offset(0, 3))
            ],
          ),
          child: child,
        ),
      );

  Widget _buildTeacherDashboard() {
    final period = _tMap(_dashboard['period']);
    final counts = _tMap(_dashboard['counts']);
    final teacher = _tMap(_user['teacher']);
    final name = (_user['name'] ?? 'PENDIDIK').toString().toUpperCase();
    final code = (teacher['code'] ?? 'GURU').toString();
    // Foto guru dari semua kunci umum (user + nested teacher).
    final photoUrl = PersonAvatar.photoOf(_user).isNotEmpty
        ? PersonAvatar.photoOf(_user)
        : PersonAvatar.photoOf(teacher);
    // TA/semester apa adanya dari server; tak ada = '-', bukan karangan.
    String periodText(List<String> keys) {
      for (final k in keys) {
        final v = (period[k] ?? '').toString().trim();
        if (v.isNotEmpty && v != 'null') return v;
      }
      return '-';
    }

    final tp = periodText(['tp', 'academic_year', 'tahun_ajaran', 'year']);
    final smt = periodText(['semester', 'smt']).split(' ').first;
    final todayStr =
        DateFormat('EEEE, d MMM yyyy', 'id_ID').format(DateTime.now());
    final sessions = _teacherSessions.map(_tMap).toList();
    final journalPending = sessions.where((s) => !_journalFilled(s)).length;
    final dutyTeam = (_teacherDuty['today_team'] is List)
        ? (_teacherDuty['today_team'] as List).map(_tMap).toList()
        : <Map<String, dynamic>>[];
    final onDuty = _teacherDuty['is_on_duty'] == true;
    // Titip KBM bisa datang sebagai requests/items/delegations.
    final requests = <dynamic>[
      for (final k in ['requests', 'items', 'delegations', 'data'])
        if (_delegations[k] is List) ...(_delegations[k] as List),
    ];
    final agendaSorted = upcomingAgenda(_agenda);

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
            roleLabel: _isWaliKelas
                ? 'Wali Kelas ${teacher['homeroom_class_name'] ?? _homeroomClass['class_name'] ?? ''} • Kode $code'
                : null,
          ),
          if (_error != null) _errorBanner(_error!),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(
                  child:
                      CircularProgressIndicator(color: AppColors.emeraldMain)),
            ),
          // Strip Semangat mengisi gap di bawah header (guru:
          // Semangat Mengajar, wali kelas: Semangat Mendampingi,
          // kalimatnya beda), lalu Live jadwal menempel di bawahnya.
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _semangatStripForRole(),
          ),
          const SizedBox(height: 8),
          if (_isWaliKelas) ...[
            _homeroomDashboardSection(),
            const SizedBox(height: 9),
          ],
          _liveScheduleCard(sessions),
          const SizedBox(height: 9),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Timer hanya bila ada sesi hari ini; tanpa sesi
                // kartu kosongnya mengulang info Live/Mengajar.
                if (sessions.isNotEmpty) ...[
                  TeachingTimerCard(
                    sessions: sessions,
                    onTap: () => _openModule(
                        AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                  ),
                  const SizedBox(height: 9),
                ],
                _smartToolsRow(),
              ],
            ),
          ),
          // Mengajar hari ini
          _tSection('Mengajar Hari Ini', Icons.cast_for_education_rounded,
              trailing: Text('${sessions.length} sesi',
                  style: const TextStyle(
                      fontSize: 10.8,
                      fontWeight: FontWeight.w800,
                      color: AppColors.emeraldMain))),
          _tCard(
            sessions.isEmpty
                ? const Text('Tidak ada jadwal mengajar hari ini.',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary))
                : Column(
                    children: [
                      for (var i = 0; i < sessions.length; i++) ...[
                        if (i > 0) const Divider(height: 18),
                        InkWell(
                          onTap: () => _openModule(
                              AcademicModuleType.teacherSessions,
                              'Ruang Mengajar'),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.emeraldSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${sessions[i]['start_time'] ?? ''}\n${sessions[i]['end_time'] ?? ''}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 9.8,
                                      height: 1.25,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.emeraldDeep),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        (sessions[i]['subject_name'] ??
                                                sessions[i]['nama_mapel'] ??
                                                '-')
                                            .toString(),
                                        style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${sessions[i]['class_name'] ?? sessions[i]['nama_kelas'] ?? ''} • Jam ke-${(sessions[i]['periods'] as List?)?.join('-') ?? ''}',
                                      style: const TextStyle(
                                          fontSize: 10.8,
                                          color: AppColors.textSecondary),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: !_journalFilled(sessions[i])
                                            ? const Color(0xFFFEF3C7)
                                            : AppColors.emeraldSoft,
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Text(
                                        !_journalFilled(sessions[i])
                                            ? 'Jurnal belum diisi'
                                            : 'Jurnal sudah diisi',
                                        style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            color: !_journalFilled(sessions[i])
                                                ? AppColors.goldDark
                                                : AppColors.emeraldDeep),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded,
                                  color: AppColors.textSecondary),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          // Perlu perhatian
          _tSection('Perlu Perhatian', Icons.priority_high_rounded),
          _tCard(
            Column(children: [
              _attentionRow(
                Icons.edit_note_rounded,
                sessions.isEmpty
                    ? (_teacherTomorrowSessions.isEmpty
                        ? 'Tidak ada sesi mengajar hari ini'
                        : 'Besok mengajar ${_teacherTomorrowSessions.length} sesi')
                    : journalPending > 0
                        ? '$journalPending jurnal sesi hari ini belum diisi'
                        : 'Jurnal sesi hari ini sudah lengkap',
                sessions.isEmpty
                    ? (_teacherTomorrowSessions.isEmpty
                        ? 'Jurnal tidak perlu diisi hari ini'
                        : 'Siapkan materi dan modul ajar untuk besok')
                    : 'Ketuk untuk membuka Ruang Mengajar',
                () => _openModule(
                    AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                colors: const [Color(0xFF10B981), AppColors.emeraldDeep],
                iconColor: Colors.white,
              ),
              const Divider(height: 18),
              _attentionRow(
                Icons.shield_rounded,
                onDuty
                    ? 'Hari ini Anda bertugas piket'
                    : 'Hari ini Anda tidak piket',
                dutyTeam.isEmpty
                    ? 'Tim piket hari ini belum ada data'
                    : 'Piket: ${dutyTeam.map((d) => d['teacher_name']).join(', ')}',
                () => _openModule(AcademicModuleType.teacherDuty, 'Piket Guru'),
                colors: const [Color(0xFF60A5FA), Color(0xFF2563EB)],
                iconColor: Colors.white,
              ),
              const Divider(height: 18),
              _attentionRow(
                Icons.forward_to_inbox_rounded,
                _delegationsFailed
                    ? 'Titip KBM gagal dimuat'
                    : requests.isEmpty
                        ? 'Tidak ada titip KBM'
                        : '${requests.length} data titip KBM tercatat',
                _delegationsFailed
                    ? 'Kosong di sini belum tentu data asli — tarik untuk mencoba lagi'
                    : 'Kelola delegasi mengajar',
                () =>
                    _openModule(AcademicModuleType.kbmDelegations, 'Titip KBM'),
              ),
            ]),
          ),
          // Menu otomatis Guru Pamong: hanya guru yang ditunjuk
          // pamong PPL yang melihat kartu ini.
          if (ApiClient.instance.isPplMentor) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GuruPamongCard(
                user: _user,
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const PplScreen())),
              ),
            ),
          ],
          // Menu OSIS guru: hanya pembina berpenanda
          // (osis_role=pembina/is_osis_pembina, lihat saja) atau
          // admin_sistem; guru biasa tidak melihatnya.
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
          // Layanan guru
          _tSection(_isWaliKelas ? 'Layanan Guru & Wali Kelas' : 'Layanan Guru',
              Icons.apps_rounded),
          _tCard(
              _menuGrid([
                if (_isWaliKelas)
                  _quickMenuTile(
                      'Kelas Saya',
                      Icons.groups_rounded,
                      const Color(0xFF0B5D47),
                      () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const HomeroomScreen())),
                      badge: _homeroomStudents.isEmpty
                          ? null
                          : '${_homeroomStudents.length}'),
                _quickMenuTile(
                    'Ruang Mengajar',
                    Icons.cast_for_education_rounded,
                    const Color(0xFF059669),
                    () => _openModule(
                        AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                    badge: sessions.isEmpty ? null : '${sessions.length}'),
                _quickMenuTile(
                    'Jurnal & Presensi',
                    Icons.edit_note_rounded,
                    const Color(0xFF0F766E),
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TeacherWorkScreen()))),
                _quickMenuTile(
                    'Piket Guru',
                    Icons.shield_rounded,
                    const Color(0xFF2563EB),
                    () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                _quickMenuTile(
                    'Titip KBM',
                    Icons.forward_to_inbox_rounded,
                    const Color(0xFFD97706),
                    () => _openModule(
                        AcademicModuleType.kbmDelegations, 'Titip KBM')),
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
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const ModulAjarScreen())),
                    badge: 'AI'),
                _quickMenuTile(
                    'Bank Soal CBT',
                    Icons.quiz_rounded,
                    const Color(0xFF0F766E),
                    () =>
                        _openModule(AcademicModuleType.exams, 'Bank Soal CBT'),
                    badge: _exams.isEmpty ? null : '${_exams.length}'),
                _quickMenuTile(
                    'Tugas',
                    Icons.assignment_rounded,
                    const Color(0xFFDC2626),
                    () => _openModule(AcademicModuleType.tasks, 'Tugas'),
                    badge: _tasks.isEmpty ? null : '${_tasks.length}'),
                _quickMenuTile(
                    'Agenda',
                    Icons.event_note_rounded,
                    const Color(0xFF4F46E5),
                    () => _openModule(
                        AcademicModuleType.agenda, 'Agenda Sekolah')),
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
                _quickMenuTile(
                    'AI Guru',
                    Icons.auto_awesome,
                    const Color(0xFF0B5D47),
                    () => AiAssistantSheet.show(context),
                    badge: 'PRO'),
              ]),
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
          // Ringkasan
          _tSection('Ringkasan', Icons.insights_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _kpiBox(
                    icon: Icons.edit_note_rounded,
                    value: '${counts['journals'] ?? 0}',
                    label: 'Jurnal Mengajar',
                    bg: AppColors.emeraldSoft,
                    fg: AppColors.emeraldDeep,
                    onTap: () => _openModule(
                        AcademicModuleType.teacherSessions, 'Ruang Mengajar')),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.menu_book_rounded,
                    value: '${_materials.length}',
                    label: 'Materi Ajar',
                    bg: const Color(0xFFF5F3FF),
                    fg: const Color(0xFF7C3AED),
                    onTap: () => _openModule(
                        AcademicModuleType.materials, 'Materi Ajar')),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.quiz_rounded,
                    value: '${_exams.length}',
                    label: 'Bank Soal',
                    bg: const Color(0xFFF0FDF9),
                    fg: const Color(0xFF0F766E),
                    onTap: () =>
                        _openModule(AcademicModuleType.exams, 'Bank Soal CBT')),
                const SizedBox(width: 8),
                _kpiBox(
                    icon: Icons.assignment_rounded,
                    value: '${_tasks.length}',
                    label: 'Tugas',
                    bg: const Color(0xFFFEF2F2),
                    fg: const Color(0xFFDC2626),
                    onTap: () =>
                        _openModule(AcademicModuleType.tasks, 'Tugas')),
              ],
            ),
          ),
          if (_weekJournalLoaded && _weekJournalTotal > 0) ...[
            _tSection('Jurnal Minggu Ini', Icons.fact_check_rounded),
            _tCard(InkWell(
              onTap: () => _openModule(
                  AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$_weekJournalFilled dari $_weekJournalTotal sesi minggu ini jurnalnya sudah diisi',
                          style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary),
                        ),
                      ),
                      Text(
                        '${(_weekJournalFilled / _weekJournalTotal * 100).round()}%',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldMain),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _weekJournalFilled / _weekJournalTotal,
                      minHeight: 8,
                      backgroundColor: AppColors.emeraldSoft,
                      valueColor:
                          const AlwaysStoppedAnimation(AppColors.emeraldMain),
                    ),
                  ),
                  if (_weekJournalFilled < _weekJournalTotal) ...[
                    const SizedBox(height: 7),
                    Text(
                      '${_weekJournalTotal - _weekJournalFilled} jurnal belum diisi. Ketuk untuk membuka Ruang Mengajar.',
                      style: const TextStyle(
                          fontSize: 10.8, color: AppColors.goldDark),
                    ),
                  ],
                ],
              ),
            )),
          ],
          if (_tomorrowLoaded) ...[
            _tSection('Jadwal Besok', Icons.calendar_month_rounded,
                trailing: Text('${_teacherTomorrowSessions.length} sesi',
                    style: const TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldMain))),
            _tCard(
              _teacherTomorrowSessions.isEmpty
                  ? const Text('Besok tidak ada jadwal mengajar.',
                      style: TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary))
                  : Column(
                      children: [
                        for (var i = 0;
                            i < _teacherTomorrowSessions.length;
                            i++) ...[
                          if (i > 0) const Divider(height: 16),
                          Builder(builder: (context) {
                            final ses = _tMap(_teacherTomorrowSessions[i]);
                            return Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.emeraldSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${ses['start_time'] ?? ''} - ${ses['end_time'] ?? ''}',
                                    style: const TextStyle(
                                        fontSize: 9.8,
                                        fontWeight: FontWeight.w900,
                                        color: AppColors.emeraldDeep),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          (ses['subject_name'] ??
                                                  ses['nama_mapel'] ??
                                                  '-')
                                              .toString(),
                                          style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textPrimary)),
                                      Text(
                                        '${ses['class_name'] ?? ses['nama_kelas'] ?? ''} • Jam ke-${(ses['periods'] as List?)?.join('-') ?? ''}',
                                        style: const TextStyle(
                                            fontSize: 10.3,
                                            color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ],
                    ),
            ),
          ],
          // Pengumuman & agenda
          _tSection('Pengumuman & Agenda', Icons.campaign_rounded),
          _tCard(
            _announcements.isEmpty && agendaSorted.isEmpty
                ? const Text('Belum ada pengumuman atau agenda mendatang.',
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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      cleanField(
                                          a, ['title', 'judul'], 'Pengumuman'),
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary)),
                                  if (cleanField(a, ['body', 'isi', 'excerpt'])
                                      .isNotEmpty)
                                    Text(
                                      cleanField(a, ['body', 'isi', 'excerpt']),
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
                      ],
                      for (final a in agendaSorted.take(3)) ...[
                        const SizedBox(height: 7),
                        Row(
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
                      ],
                    ],
                  ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              '“Satu contoh yang relevan sering lebih bermakna daripada banyak teori tanpa konteks.”',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10.8,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  /// Dashboard khusus wali kelas: ringkasan kelas wali dari
  /// /homeroom/* data asli (jumlah siswa, rata-rata kehadiran,
  /// siswa perlu perhatian <90%, izin menunggu, kontak orang tua).
  Widget _homeroomDashboardSection() {
    final cls = _homeroomClass;
    final students = _homeroomStudents.map(_tMap).toList();
    // Persen hilang BUKAN 0%: null = belum ada data, tidak ikut
    // rata-rata dan tidak masuk daftar di bawah 90%.
    double? pctOf(Map<String, dynamic> s) {
      for (final k in [
        'attendance_percent',
        'attendance_percentage',
        'persen_hadir',
        'percent',
      ]) {
        final v = s[k];
        if (v is num) return v.toDouble();
        final parsed = double.tryParse(
            '${v ?? ''}'.replaceAll('%', '').replaceAll(',', '.'));
        if (parsed != null) return parsed;
      }
      return null;
    }

    final pcts = students.map(pctOf).whereType<double>().toList();
    final double? avg =
        pcts.isEmpty ? null : pcts.reduce((a, b) => a + b) / pcts.length;
    final low = students.where((s) {
      final v = pctOf(s);
      return v != null && v < 90;
    }).toList()
      ..sort((a, b) => pctOf(a)!.compareTo(pctOf(b)!));
    // Nomor utama, cadangan, dan wali semuanya dihitung kontak ada.
    bool hasContact(Map<String, dynamic> s) => [
          'parent_phone',
          'parent_phone_alt',
          'guardian_phone',
          'guardian_phone_alt',
          'father_phone',
          'mother_phone',
          'whatsapp',
          'phone',
        ].any((k) {
          final v = (s[k] ?? '').toString().trim();
          return v.isNotEmpty && v != 'null' && v != '-';
        });
    final contacts = students.where(hasContact).length;
    final className =
        '${cls['class_name'] ?? _tMap(_user['teacher'])['homeroom_class_name'] ?? 'Kelas Saya'}';
    void openHomeroom() => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const HomeroomScreen()));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tSection('Wali Kelas — $className', Icons.groups_rounded,
            trailing: TextButton(
              onPressed: openHomeroom,
              child: const Text('Buka Kelas Saya',
                  style:
                      TextStyle(fontSize: 10.8, fontWeight: FontWeight.w900)),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            _kpiBox(
                icon: Icons.groups_rounded,
                value:
                    '${cls['student_count'] ?? (_homeroomStudentsFailed && students.isEmpty ? '-' : students.length)}',
                label: 'Siswa Kelas Saya',
                bg: AppColors.emeraldSoft,
                fg: AppColors.emeraldDeep,
                onTap: openHomeroom),
            const SizedBox(width: 8),
            _kpiBox(
                icon: Icons.fact_check_rounded,
                value: avg == null ? '-' : '${avg.toStringAsFixed(1)}%',
                label: 'Rata-rata Hadir',
                bg: const Color(0xFFEFF6FF),
                fg: const Color(0xFF2563EB),
                onTap: openHomeroom),
            const SizedBox(width: 8),
            _kpiBox(
                icon: Icons.event_busy_rounded,
                value:
                    '${cls['permissions_pending'] ?? (_homeroomClassFailed ? '-' : 0)}',
                label: 'Izin Menunggu',
                bg: const Color(0xFFECFEFF),
                fg: const Color(0xFF0891B2),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const TeacherPermissionsScreen()))),
            const SizedBox(width: 8),
            _kpiBox(
                icon: Icons.contact_phone_rounded,
                value: _homeroomStudentsFailed && students.isEmpty
                    ? '-'
                    : '$contacts/${students.length}',
                label: 'Kontak Ortu Ada',
                bg: const Color(0xFFFFFBEB),
                fg: AppColors.goldDark,
                onTap: openHomeroom),
          ]),
        ),
        const SizedBox(height: 8),
        _tCard(
          !_homeroomLoaded
              ? const Text('Memuat data kelas wali…',
                  style:
                      TextStyle(fontSize: 11.5, color: AppColors.textSecondary))
              : Column(children: [
                  if (_homeroomFailed) ...[
                    _attentionRow(
                      Icons.cloud_off_rounded,
                      'Data kelas wali gagal dimuat sebagian',
                      'Angka kosong di kartu ini belum tentu data asli — tarik untuk mencoba lagi',
                      openHomeroom,
                    ),
                    const Divider(height: 18),
                  ],
                  _attentionRow(
                    Icons.warning_amber_rounded,
                    _homeroomStudentsFailed
                        ? 'Kehadiran kelas belum bisa dipastikan'
                        : pcts.isEmpty
                            ? 'Kehadiran kelas belum ada data'
                            : low.isEmpty
                                ? 'Kehadiran kelas aman, tidak ada di bawah 90%'
                                : '${low.length} siswa kehadirannya di bawah 90%',
                    _homeroomStudentsFailed
                        ? 'Data siswa gagal dimuat, jangan simpulkan aman dulu'
                        : pcts.isEmpty
                            ? 'Server belum mengirim persen kehadiran siswa'
                            : low.isEmpty
                                ? 'Tetap pantau catatan dan izin siswa'
                                : 'Terendah: ${low.first['student_name'] ?? low.first['name'] ?? 'Siswa'} • ${pctOf(low.first)!.toStringAsFixed(1)}% — ketuk untuk bimbingan/catatan',
                    openHomeroom,
                  ),
                  const Divider(height: 18),
                  _attentionRow(
                    Icons.family_restroom_rounded,
                    _homeroomStudentsFailed
                        ? 'Kontak orang tua belum bisa dipastikan'
                        : students.isNotEmpty && contacts == students.length
                            ? 'Kontak orang tua lengkap'
                            : 'Kontak orang tua belum lengkap ($contacts dari ${students.length})',
                    _homeroomStudentsFailed
                        ? 'Data siswa gagal dimuat, kelengkapan kontak belum terbukti'
                        : students.isNotEmpty && contacts == students.length
                            ? 'WhatsApp/telepon orang tua siap dari Kelas Saya'
                            : 'Nomor HP orang tua masih kosong di server, tombol hubungi aktif setelah data diisi',
                    openHomeroom,
                  ),
                  const Divider(height: 18),
                  Row(children: [
                    Expanded(
                        child: _waliActionButton(
                            Icons.people_rounded,
                            'Siswa & Catatan',
                            const [
                              AppColors.emeraldMain,
                              AppColors.emeraldDeep
                            ],
                            openHomeroom)),
                    const SizedBox(width: 7),
                    Expanded(
                        child: _waliActionButton(
                            Icons.bar_chart_rounded,
                            'Nilai & Hadir',
                            const [Color(0xFF2563EB), Color(0xFF1E40AF)],
                            () => Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) =>
                                    const TeacherClassReportScreen())))),
                  ]),
                ]),
        ),
      ],
    );
  }

  /// Header guru sepremium header siswa: gradasi hijau, lengkung bawah
  /// bergaris emas, garis lengkung diagonal, pola geometri Islami halus,
  /// titik emas, cahaya radial, foto berbingkai emas, chip peran emas,
  /// panel info kaca bertepi emas. Ringkas, tidak memanjang.
  Widget _teacherHeader({
    required String name,
    required String code,
    required String photoUrl,
    required String todayStr,
    required String tp,
    required String smt,
    required String journals,
    String? roleLabel,
  }) {
    // Header guru hidup hijau-emas (LivingGradient), bukan gradasi diam.
    return LivingGradient(
      colors: const [
        AppColors.emeraldDark,
        AppColors.emeraldDeep,
        AppColors.emeraldMain,
      ],
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      shadowColor: AppColors.emeraldDeep.withValues(alpha: 0.35),
      animate: false,
      child: Stack(
        children: [
          // Ornamen premium senada header siswa: garis lengkung emas,
          // pola geometri Islami halus, titik emas.
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _TeacherHeaderOrnamentPainter()),
            ),
          ),
          Positioned(
            right: -40,
            top: -52,
            child: _headerGlow(140, AppColors.goldMain, 0.22),
          ),
          Positioned(
            left: -52,
            bottom: -64,
            child: _headerGlow(140, AppColors.emeraldLight, 0.16),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
                14, MediaQuery.of(context).padding.top + 10, 14, 6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, 8 * (1 - t)),
                  child: child,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      PersonAvatar(name: name, photo: photoUrl, size: 50),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Assalamu'alaikum,",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 10.6,
                                height: 1.1,
                              ),
                            ),
                            // Nama panjang selalu utuh, mengecil di HP
                            // sempit (320/360) bukan terpotong "...".
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                name,
                                maxLines: 1,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [
                                        AppColors.goldLight,
                                        AppColors.goldMain,
                                      ]),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.55),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.goldMain
                                              .withValues(alpha: 0.35),
                                          blurRadius: 7,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      roleLabel ?? 'Pendidik • Kode $code',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.emeraldDark,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        button: true,
                        label: 'Notifikasi',
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _glassIconButton(
                              Icons.notifications_none_rounded,
                              Colors.white,
                              widget.onOpenNotificationsTab,
                            ),
                            if (_announcements.isNotEmpty || _agenda.isNotEmpty)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.goldMain,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.emeraldDark,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.goldLight.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_rounded,
                            size: 15, color: AppColors.goldLight),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                todayStr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.3,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'TA $tp • Semester $smt',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 9.8,
                                    height: 1.15,
                                    fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.goldMain.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color:
                                    AppColors.goldLight.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            '$journals Jurnal',
                            style: const TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 10,
                                fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Kartu Live Jadwal simpel premium: SEKARANG untuk 3 kelas sekaligus
  /// (TKJ X/XI/XII) dari /school-schedule — tiap kelas mapel apa, guru
  /// siapa, jam ke berapa, jam mulai-selesai. Kelas yang diajar guru
  /// login diberi tanda emas "Anda". Di luar jam pelajaran tampil
  /// jujur: berikutnya / selesai + besok per kelas. Timer 30 detik.
  Widget _liveScheduleCard(List<Map<String, dynamic>> sessions) {
    final now = DateTime.now();
    final clock = DateFormat('HH:mm').format(now);
    final myName = (_user['name'] ?? '').toString().trim().toUpperCase();
    final myCode = (_tMap(_user['teacher'])['code'] ?? '').toString();

    String classOf(Map<String, dynamic> i) =>
        (i['class_name'] ?? i['nama_kelas'] ?? i['kelas'] ?? '')
            .toString()
            .trim();
    String subjectOf(Map<String, dynamic> i) =>
        (i['subject_name'] ?? i['nama_mapel'] ?? i['mapel'] ?? '')
            .toString()
            .trim();
    bool isLesson(Map<String, dynamic> i) =>
        i['is_break'] != true &&
        i['type'] != 'break' &&
        classOf(i).isNotEmpty &&
        subjectOf(i).isNotEmpty;
    final today = _liveTodayItems.map(_tMap).where(isLesson).toList();
    final tomorrow = _liveTomorrowItems.map(_tMap).where(isLesson).toList();
    final breakNow = _liveTodayItems.map(_tMap).any((i) {
      if (!(i['is_break'] == true || i['type'] == 'break')) return false;
      final st = _parseTimeToday(i['start_time']);
      final en = _parseTimeToday(i['end_time']);
      return st != null && en != null && !now.isBefore(st) && now.isBefore(en);
    });

    int level(String c) => c.endsWith('XII')
        ? 3
        : c.endsWith('XI')
            ? 2
            : c.endsWith('X')
                ? 1
                : 9;
    final classes = <String>{
      for (final i in [...today, ...tomorrow]) classOf(i)
    }.toList()
      ..sort((a, b) {
        final d = level(a).compareTo(level(b));
        return d != 0 ? d : a.compareTo(b);
      });

    // Baris per kelas: pelajaran sekarang / berikutnya / besok / terakhir.
    final rows = <({Map<String, dynamic> item, String status, Color color})>[];
    var anyCurrent = false;
    DateTime? earliestNext;
    for (final cls in classes) {
      final mine = today.where((i) => classOf(i) == cls).toList()
        ..sort((a, b) => (a['start_time'] ?? '')
            .toString()
            .compareTo((b['start_time'] ?? '').toString()));
      Map<String, dynamic>? current;
      Map<String, dynamic>? next;
      for (final i in mine) {
        final st = _parseTimeToday(i['start_time']);
        final en = _parseTimeToday(i['end_time']);
        if (st == null || en == null) continue;
        if (!now.isBefore(st) && now.isBefore(en)) {
          current = i;
        } else if (now.isBefore(st)) {
          next ??= i;
          if (earliestNext == null || st.isBefore(earliestNext)) {
            earliestNext = st;
          }
        }
      }
      final tomorrowFirst = tomorrow.where((i) => classOf(i) == cls).toList()
        ..sort((a, b) => (a['start_time'] ?? '')
            .toString()
            .compareTo((b['start_time'] ?? '').toString()));
      if (current != null) {
        anyCurrent = true;
        rows.add((
          item: current,
          status: 'Berlangsung',
          color: const Color(0xFFDC2626)
        ));
      } else if (next != null) {
        rows.add((
          item: next,
          status: breakNow ? 'Setelah istirahat' : 'Berikutnya',
          color: AppColors.goldDark
        ));
      } else if (tomorrowFirst.isNotEmpty) {
        rows.add((
          item: tomorrowFirst.first,
          status: 'Besok',
          color: AppColors.emeraldMain
        ));
      } else if (mine.isNotEmpty) {
        rows.add((
          item: mine.last,
          status: 'Selesai',
          color: AppColors.textSecondary
        ));
      }
    }

    final summary = !_liveLoaded
        ? 'Memuat jadwal kelas…'
        : _liveFailed && rows.isEmpty
            ? 'Live Jadwal gagal dimuat — tarik untuk mencoba lagi'
            : rows.isEmpty
                ? 'Jadwal kelas belum ada data dari server.'
                : anyCurrent
                    ? 'Sedang berlangsung — ${classes.length} kelas'
                    : breakNow
                        ? 'Sedang istirahat'
                        : earliestNext != null
                            ? 'Berikutnya mulai ${DateFormat('HH:mm').format(earliestNext)}'
                            : tomorrow.isNotEmpty
                                ? 'Hari ini selesai — jadwal besok'
                                : 'Hari ini selesai';

    bool isMine(Map<String, dynamic> i) =>
        (myCode.isNotEmpty && (i['teacher_code'] ?? '').toString() == myCode) ||
        (i['teacher_name'] ?? '').toString().trim().toUpperCase() == myName;

    String shortSubject(Map<String, dynamic> i) {
      final name = subjectOf(i).isEmpty ? '-' : subjectOf(i);
      final m = RegExp(r'\(([^)]+)\)\s*$').firstMatch(name);
      return m != null ? m.group(1)! : name;
    }

    String shortTeacher(Map<String, dynamic> i) {
      final name =
          (i['teacher_name'] ?? '-').toString().split(',').first.trim();
      final words = name.split(RegExp(r'\s+'));
      return words.take(2).join(' ');
    }

    const accents = [
      Color(0xFF2DD4BF),
      AppColors.goldMain,
      Color(0xFF60A5FA),
      Color(0xFFF472B6),
    ];
    Widget liveColumn(
        ({Map<String, dynamic> item, String status, Color color}) r,
        int index) {
      final mine = isMine(r.item);
      final accent = accents[index % accents.length];
      final periods = (r.item['periods'] as List?)?.join('-') ?? '';
      final st = _parseTimeToday(r.item['start_time']);
      final en = _parseTimeToday(r.item['end_time']);
      double? progress;
      if (r.status == 'Berlangsung' &&
          st != null &&
          en != null &&
          en.isAfter(st)) {
        progress = (now.difference(st).inSeconds / en.difference(st).inSeconds)
            .clamp(0.0, 1.0);
      }
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 450 + index * 130),
        curve: Curves.easeOutCubic,
        builder: (context, v, child) => Opacity(
          opacity: v,
          child: Transform.translate(
              offset: Offset(0, 12 * (1 - v)), child: child),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 7),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.16),
                accent.withValues(alpha: 0.20),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color:
                    mine ? AppColors.goldMain : accent.withValues(alpha: 0.55),
                width: mine ? 1.6 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    accent,
                    Color.alphaBlend(
                        Colors.black.withValues(alpha: 0.22), accent)
                  ]),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                        color: accent.withValues(alpha: 0.45),
                        blurRadius: 7,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    classOf(r.item),
                    maxLines: 1,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 24),
                child: Text(
                  shortSubject(r.item),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.3,
                      fontWeight: FontWeight.w900,
                      height: 1.15),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 20),
                child: Text(
                  shortTeacher(r.item),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 8.6,
                      fontWeight: FontWeight.w700,
                      height: 1.15),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Jam ke-$periods • ${r.item['start_time'] ?? ''}–${r.item['end_time'] ?? ''}',
                  maxLines: 1,
                  style: TextStyle(
                      color: accent == AppColors.goldMain
                          ? AppColors.goldLight
                          : accent,
                      fontSize: 8.4,
                      fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 6),
              if (progress != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 5,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                )
              else
                Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (r.status == 'Berlangsung')
                    const _PulseDot()
                  else
                    Icon(Icons.circle, size: 6, color: r.color),
                  const SizedBox(width: 4),
                  Text(
                    r.status,
                    maxLines: 1,
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontSize: 8.8,
                        fontWeight: FontWeight.w900),
                  ),
                  if (mine) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [AppColors.goldLight, AppColors.goldMain]),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text('Anda',
                          style: TextStyle(
                              color: AppColors.emeraldDark,
                              fontSize: 8,
                              fontWeight: FontWeight.w900)),
                    ),
                  ],
                ]),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // Live Jadwal hidup hijau-emas (LivingGradient).
      child: LivingGradient(
        colors: const [
          Color(0xFF022C22),
          AppColors.emeraldDeep,
          Color(0xFF0F766E),
          AppColors.emeraldMain,
        ],
        borderRadius: BorderRadius.circular(20),
        shadowColor: AppColors.emeraldDeep.withValues(alpha: 0.30),
        animate: false,
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _TeacherHeaderOrnamentPainter()),
              ),
            ),
            Positioned(
              right: -34,
              top: -46,
              child: _headerGlow(120, AppColors.goldMain, 0.28),
            ),
            Positioned(
              left: -44,
              bottom: -56,
              child: _headerGlow(120, const Color(0xFF2DD4BF), 0.22),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _PulseDot(),
                      const SizedBox(width: 5),
                      const Text(
                        'LIVE',
                        style: TextStyle(
                            color: Color(0xFFF87171),
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.8,
                              fontWeight: FontWeight.w900),
                        ),
                      ),
                      const Icon(Icons.schedule_rounded,
                          size: 12, color: AppColors.goldLight),
                      const SizedBox(width: 4),
                      Text(
                        clock,
                        style: const TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 10.3,
                            fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 1,
                    color: AppColors.goldLight.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 6),
                  if (!_liveLoaded)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: AppColors.goldLight),
                        ),
                      ),
                    )
                  else if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        _liveFailed
                            ? 'Live Jadwal gagal dimuat. Tarik untuk mencoba lagi.'
                            : 'Belum ada jadwal pelajaran dari server untuk hari ini dan besok.',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 10.8,
                            fontWeight: FontWeight.w700),
                      ),
                    )
                  else if (rows.length > 3)
                    // Lebih dari 3 kelas: gulir horizontal, kartu
                    // tetap lebar terbaca, tidak dipadatkan.
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var r = 0; r < rows.length; r++) ...[
                              if (r > 0) const SizedBox(width: 7),
                              SizedBox(
                                  width: 118, child: liveColumn(rows[r], r)),
                            ],
                          ],
                        ),
                      ),
                    )
                  else
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var r = 0; r < rows.length; r++) ...[
                            if (r > 0) const SizedBox(width: 7),
                            Expanded(child: liveColumn(rows[r], r)),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Tombol aksi wali kelas: gradasi hidup, label SELALU utuh
  /// (FittedBox mengecilkan huruf, tidak memotong teks).
  Widget _waliActionButton(
      IconData icon, String label, List<Color> colors, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                  color: colors.last.withValues(alpha: 0.32),
                  blurRadius: 9,
                  offset: const Offset(0, 4)),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 17, color: Colors.white),
              const SizedBox(width: 6),
              Text(label,
                  maxLines: 1,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _attentionRow(
      IconData icon, String title, String subtitle, VoidCallback onTap,
      {List<Color> colors = const [AppColors.goldLight, AppColors.goldMain],
      Color iconColor = AppColors.emeraldDark}) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                    color: colors.last.withValues(alpha: 0.30),
                    blurRadius: 7,
                    offset: const Offset(0, 3)),
              ],
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 10.3, color: AppColors.textSecondary)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _TeacherHeaderOrnamentPainter extends CustomPainter {
  const _TeacherHeaderOrnamentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 1) Tiga lengkung emas menyapu diagonal (kanan atas -> tengah).
    final curves = <(double, double, double)>[
      // (geserY, alpha, lebar garis)
      (0.0, 0.55, 1.9),
      (16.0, 0.38, 1.5),
      (32.0, 0.24, 1.2),
    ];
    for (final (dy, alpha, width) in curves) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = AppColors.goldLight.withValues(alpha: alpha);
      final path = Path()
        ..moveTo(size.width * 0.30, -8 + dy * 0.4)
        ..quadraticBezierTo(
          size.width * 0.72,
          size.height * 0.18 + dy,
          size.width + 10,
          size.height * 0.46 + dy,
        );
      canvas.drawPath(path, paint);
    }
    // Lengkung pendamping di kiri bawah, lebih samar.
    final paint2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = AppColors.goldLight.withValues(alpha: 0.22);
    final path2 = Path()
      ..moveTo(-10, size.height * 0.55)
      ..quadraticBezierTo(
        size.width * 0.26,
        size.height * 0.96,
        size.width * 0.66,
        size.height + 6,
      );
    canvas.drawPath(path2, paint2);

    // 1b) Pola geometri Islami sangat halus: belah ketupat saling kunci
    // di sudut kanan atas dan kiri bawah, transparan agar tidak ramai.
    void diamondLattice(Offset origin, int cols, int rows, double step) {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.goldLight.withValues(alpha: 0.13);
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          final cx = origin.dx + c * step + (r.isOdd ? step / 2 : 0);
          final cy = origin.dy + r * step * 0.72;
          final d = step * 0.52;
          final path = Path()
            ..moveTo(cx, cy - d)
            ..lineTo(cx + d, cy)
            ..lineTo(cx, cy + d)
            ..lineTo(cx - d, cy)
            ..close();
          canvas.drawPath(path, stroke);
          canvas.drawCircle(
            Offset(cx, cy),
            1.1,
            Paint()..color = AppColors.goldLight.withValues(alpha: 0.16),
          );
        }
      }
    }

    diamondLattice(Offset(size.width - 118, 6), 4, 3, 30);
    diamondLattice(Offset(-14, size.height - 64), 3, 2, 30);

    // 2) Pola titik emas teratur (grid miring) di kanan atas.
    const cols = 5;
    const rows = 3;
    const gap = 15.0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final x = size.width - 26 - c * gap - r * 5;
        final y = 20.0 + r * gap + c * 2.5;
        final fade = 1.0 - (c + r) / (cols + rows);
        canvas.drawCircle(
          Offset(x, y),
          1.7,
          Paint()
            ..color = AppColors.goldLight.withValues(alpha: 0.18 + 0.38 * fade),
        );
      }
    }
    // Titik teratur kecil di kiri bawah.
    for (var r = 0; r < 2; r++) {
      for (var c = 0; c < 4; c++) {
        canvas.drawCircle(
          Offset(22.0 + c * gap, size.height - 46 + r * gap),
          1.5,
          Paint()
            ..color =
                AppColors.goldLight.withValues(alpha: 0.30 - 0.05 * (c + r)),
        );
      }
    }

    // 3) Garis emas mengikuti lengkungan tepi bawah (IslamicHeaderClipper),
    // dua lapis: utama jelas + pendamping samar di atasnya.
    Path bottomEdge(double lift) {
      final baseH = size.height - 4 - lift;
      return Path()
        ..moveTo(0, baseH - 12)
        ..quadraticBezierTo(0, baseH, 24, baseH)
        ..lineTo(size.width * 0.36, baseH)
        ..quadraticBezierTo(
            size.width * 0.44, baseH, size.width * 0.50, baseH - 18)
        ..quadraticBezierTo(size.width * 0.56, baseH, size.width * 0.64, baseH)
        ..lineTo(size.width - 24, baseH)
        ..quadraticBezierTo(size.width, baseH, size.width, baseH - 12);
    }

    canvas.drawPath(
      bottomEdge(7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = AppColors.goldLight.withValues(alpha: 0.35),
    );
    canvas.drawPath(
      bottomEdge(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = AppColors.goldMain.withValues(alpha: 0.85),
    );

    // 4) Berlian emas kecil di kanan bawah, di atas garis tepi.
    final c = Offset(size.width * 0.86, size.height - 44);
    const d = 4.5;
    final diamond = Path()
      ..moveTo(c.dx, c.dy - d)
      ..lineTo(c.dx + d, c.dy)
      ..lineTo(c.dx, c.dy + d)
      ..lineTo(c.dx - d, c.dy)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()..color = AppColors.goldMain.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Titik LIVE berdenyut halus untuk Live Jadwal.
class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final v = Curves.easeInOut.transform(_c.value);
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFF87171),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFFF87171)
                      .withValues(alpha: 0.25 + 0.55 * v),
                  blurRadius: 4 + 7 * v,
                  spreadRadius: 1 + 2.5 * v),
            ],
          ),
        );
      },
    );
  }
}
