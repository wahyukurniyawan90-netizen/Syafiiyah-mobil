part of 'home_dashboard_screen.dart';

extension _TeacherView on _HomeDashboardScreenState {
  Map<String, dynamic> _tMap(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  Widget _tSection(String title, IconData icon, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 7),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.emeraldSoft, Color(0xFFFFF3D6)],
              ),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                  color: AppColors.goldMain.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, size: 15, color: AppColors.emeraldMain),
          ),
          const SizedBox(width: 8),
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
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFFFFCF4)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: AppColors.goldMain.withValues(alpha: 0.22)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x14053D2E),
                  blurRadius: 16,
                  offset: Offset(0, 6)),
              BoxShadow(
                  color: Color(0x0A053D2E),
                  blurRadius: 4,
                  offset: Offset(0, 1)),
            ],
          ),
          child: child,
        ),
      );

  /// Strip semangat guru versi terang: header + Live sudah hijau
  /// gelap, strip gelap ketiga membuat atas layar terlalu berat.
  Widget _teacherSemangatStrip() {
    final seed =
        (_user['id'] ?? _user['username'] ?? _user['name'] ?? '').toString();
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [AppColors.emeraldSoft, Color(0xFFFFF3D6)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
              color: AppColors.goldMain.withValues(alpha: 0.14),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.goldLight, AppColors.goldMain],
            ),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: AppColors.goldMain.withValues(alpha: 0.35),
                  blurRadius: 7,
                  offset: const Offset(0, 3)),
            ],
          ),
          child: const Icon(Icons.auto_awesome_rounded,
              size: 17, color: AppColors.emeraldDark),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(SemangatMotivasi.titleFor(_semangatRole),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.emeraldDeep,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      height: 1.15)),
              Text(SemangatMotivasi.quoteFor(_semangatRole, seed),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10.3,
                      fontStyle: FontStyle.italic,
                      height: 1.25)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildTeacherDashboard() {
    final period = _tMap(_dashboard['period']);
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
      child: DecoratedBox(
        // Background tidak polos (minta Sandi 2026-12-22):
        // gradasi mint-krem sangat lembut + corak khatam
        // sangat samar, tetap soft premium, teks jelas.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEAF5EE), Color(0xFFF7F3E8), Color(0xFFEFF6F1)],
            stops: [0, 0.45, 1],
          ),
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _KhatamBgPatternPainter()),
              ),
            ),
            ListView(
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
            child: _teacherSemangatStrip(),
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
          // Mengajar hari ini: hanya bila ada sesi. Kartu kosong
          // "tidak ada jadwal" mengulang Live/Perlu Perhatian.
          if (sessions.isNotEmpty) ...[
            _tSection('Mengajar Hari Ini', Icons.cast_for_education_rounded,
                trailing: Text('${sessions.length} sesi',
                    style: const TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldMain))),
            _tCard(
              Column(
                children: [
                  for (var i = 0; i < sessions.length; i++) ...[
                    if (i > 0) const Divider(height: 18),
                    InkWell(
                      onTap: () => _openModule(
                          AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.emeraldSoft,
                                  Color(0xFFFFF3D6)
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.goldMain
                                      .withValues(alpha: 0.35)),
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
          ],
          // Perlu Perhatian hanya berisi yang butuh tindakan.
          // Kabar kosong (tidak piket/tidak titip) bukan perhatian.
          if (journalPending > 0 ||
              onDuty ||
              _delegationsFailed ||
              requests.isNotEmpty ||
              (sessions.isEmpty && _teacherTomorrowSessions.isNotEmpty)) ...[
            _tSection('Perlu Perhatian', Icons.priority_high_rounded),
            _tCard(Column(children: [
              if (journalPending > 0)
                _attentionRow(
                  Icons.edit_note_rounded,
                  '$journalPending jurnal sesi hari ini belum diisi',
                  'Ketuk untuk membuka Ruang Mengajar',
                  () => _openModule(
                      AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                  colors: const [Color(0xFF10B981), AppColors.emeraldDeep],
                  iconColor: Colors.white,
                ),
              if (sessions.isEmpty && _teacherTomorrowSessions.isNotEmpty)
                _attentionRow(
                  Icons.menu_book_rounded,
                  'Besok mengajar ${_teacherTomorrowSessions.length} sesi',
                  'Siapkan materi dan modul ajar untuk besok',
                  () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const ModulAjarScreen())),
                  colors: const [AppColors.goldLight, AppColors.goldMain],
                ),
              if (onDuty) ...[
                if (journalPending > 0 ||
                    (sessions.isEmpty && _teacherTomorrowSessions.isNotEmpty))
                  const Divider(height: 18),
                _attentionRow(
                  Icons.shield_rounded,
                  'Hari ini Anda bertugas piket',
                  dutyTeam.isEmpty
                      ? 'Ketuk untuk melihat tim piket'
                      : 'Piket: ${dutyTeam.map((d) => d['teacher_name']).join(', ')}',
                  () =>
                      _openModule(AcademicModuleType.teacherDuty, 'Piket Guru'),
                  colors: const [Color(0xFF10B981), AppColors.emeraldDeep],
                  iconColor: Colors.white,
                ),
              ],
              if (_delegationsFailed || requests.isNotEmpty) ...[
                if (journalPending > 0 ||
                    onDuty ||
                    (sessions.isEmpty && _teacherTomorrowSessions.isNotEmpty))
                  const Divider(height: 18),
                _attentionRow(
                  Icons.forward_to_inbox_rounded,
                  _delegationsFailed
                      ? 'Titip KBM gagal dimuat'
                      : '${requests.length} data titip KBM tercatat',
                  _delegationsFailed
                      ? 'Kosong di sini belum tentu data asli — tarik untuk mencoba lagi'
                      : 'Kelola delegasi mengajar',
                  () => _openModule(
                      AcademicModuleType.kbmDelegations, 'Titip KBM'),
                ),
              ],
            ])),
          ],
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
                      const Color(0xFF0E6B52),
                      () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const HomeroomScreen())),
                      badge: _homeroomStudents.isEmpty
                          ? null
                          : '${_homeroomStudents.length}'),
                _quickMenuTile(
                    'Ruang Mengajar',
                    Icons.cast_for_education_rounded,
                    const Color(0xFF095544),
                    () => _openModule(
                        AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                    badge: sessions.isEmpty ? null : '${sessions.length}'),
                _quickMenuTile(
                    'Jurnal & Presensi',
                    Icons.edit_note_rounded,
                    const Color(0xFF127A5E),
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TeacherWorkScreen()))),
                _quickMenuTile(
                    'Piket Guru',
                    Icons.shield_rounded,
                    const Color(0xFF0A6350),
                    () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                _quickMenuTile(
                    'Titip KBM',
                    Icons.forward_to_inbox_rounded,
                    const Color(0xFF0E6B52),
                    () => _openModule(
                        AcademicModuleType.kbmDelegations, 'Titip KBM')),
                _quickMenuTile(
                    'Materi Ajar',
                    Icons.menu_book_rounded,
                    const Color(0xFF095544),
                    () => _openModule(
                        AcademicModuleType.materials, 'Materi Ajar'),
                    badge: _materials.isEmpty ? null : '${_materials.length}'),
                _quickMenuTile(
                  'Modul Ajar',
                  Icons.auto_stories_rounded,
                  const Color(0xFFB8860B),
                  () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const ModulAjarScreen())),
                ),
                _quickMenuTile(
                    'Bank Soal CBT',
                    Icons.quiz_rounded,
                    const Color(0xFF127A5E),
                    () =>
                        _openModule(AcademicModuleType.exams, 'Bank Soal CBT'),
                    badge: _exams.isEmpty ? null : '${_exams.length}'),
                _quickMenuTile(
                    'Tugas',
                    Icons.assignment_rounded,
                    const Color(0xFF0A6350),
                    () => _openModule(AcademicModuleType.tasks, 'Tugas'),
                    badge: _tasks.isEmpty ? null : '${_tasks.length}'),
                _quickMenuTile(
                    'Agenda',
                    Icons.event_note_rounded,
                    const Color(0xFF0B5D47),
                    () => _openModule(
                        AcademicModuleType.agenda, 'Agenda Sekolah')),
                _quickMenuTile(
                    'Izin Siswa',
                    Icons.event_busy_rounded,
                    const Color(0xFF0B5D47),
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TeacherPermissionsScreen()))),
                _quickMenuTile(
                    'Laporan Kelas',
                    Icons.groups_rounded,
                    const Color(0xFF0B5D47),
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TeacherClassReportScreen()))),
                _quickMenuTile(
                  'AI Guru',
                  Icons.auto_awesome,
                  const Color(0xFFB8860B),
                  () => AiAssistantSheet.show(context),
                ),
              ]),
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 12)),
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
          if (_tomorrowLoaded && _teacherTomorrowSessions.isNotEmpty) ...[
            _tSection('Jadwal Besok', Icons.calendar_month_rounded,
                trailing: Text('${_teacherTomorrowSessions.length} sesi',
                    style: const TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldMain))),
            _tCard(
              Column(
                children: [
                  for (var i = 0; i < _teacherTomorrowSessions.length; i++) ...[
                    if (i > 0) const Divider(height: 16),
                    Builder(builder: (context) {
                      final ses = _tMap(_teacherTomorrowSessions[i]);
                      return Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.emeraldSoft,
                                  Color(0xFFFFF3D6)
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.goldMain
                                      .withValues(alpha: 0.35)),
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
                              crossAxisAlignment: CrossAxisAlignment.start,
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
            ],
            ),
          ],
        ),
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
                fg: const Color(0xFF0B5D47),
                onTap: openHomeroom),
            const SizedBox(width: 8),
            _kpiBox(
                icon: Icons.event_busy_rounded,
                value:
                    '${cls['permissions_pending'] ?? (_homeroomClassFailed ? '-' : 0)}',
                label: 'Izin Menunggu',
                bg: const Color(0xFFECFEFF),
                fg: const Color(0xFF0B5D47),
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
    String? roleLabel,
  }) {
    // Header tenang premium berlengkung tengah (minta Sandi
    // 2026-12-22): tinggi header sama seperti sebelum lengkungan,
    // tepi bawah cekung landai naik di tengah. Medali bintang
    // dihapus atas penilaian Sandi, lengkungannya saja cukup.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _TeacherHeaderShadowPainter()),
            ),
          ),
          ClipPath(
            clipper: const _TeacherHeaderClipper(),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF06382A),
                    AppColors.emeraldDeep,
                    Color(0xFF127A5B),
                    Color(0xFF0B5D47),
                  ],
                  stops: [0, 0.45, 0.8, 1],
                ),
              ),
              child: Stack(
                children: [
                  // Corak khatam (bintang segi delapan) sangat samar,
                  // statis — memperkaya tanpa gerak/ramai.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _KhatamPatternPainter()),
                    ),
                  ),
                  // Cahaya emas lembut pojok kanan atas, statis.
                  Positioned(
                    right: -46,
                    top: -58,
                    child: IgnorePointer(
                      child: Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            AppColors.goldMain.withValues(alpha: 0.34),
                            AppColors.goldMain.withValues(alpha: 0),
                          ]),
                        ),
                      ),
                    ),
                  ),
          Padding(
        padding: EdgeInsets.fromLTRB(
            14, MediaQuery.of(context).padding.top + 10, 14, 16),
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
                  Container(
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.goldLight, AppColors.goldMain],
                      ),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.goldMain.withValues(alpha: 0.4),
                            blurRadius: 9,
                            offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(1.5),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.emeraldDeep,
                      ),
                      child:
                          PersonAvatar(name: name, photo: photoUrl, size: 52),
                    ),
                  ),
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
                                    color: Colors.white.withValues(alpha: 0.55),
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
                            right: 2,
                            top: 2,
                            child: Container(
                              constraints: const BoxConstraints(
                                  minWidth: 18, minHeight: 18),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.goldMain,
                                borderRadius: BorderRadius.circular(10),
                                border:
                                    Border.all(color: Colors.white, width: 1.5),
                              ),
                              child: Text(
                                '${(_announcements.length + _agenda.length) > 9 ? '9+' : _announcements.length + _agenda.length}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: AppColors.emeraldDark,
                                    fontSize: 9.5,
                                    height: 1.1,
                                    fontWeight: FontWeight.w900),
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
                  gradient: LinearGradient(colors: [
                    Colors.white.withValues(alpha: 0.13),
                    Colors.white.withValues(alpha: 0.05),
                  ]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16)),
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
                  ],
                ),
              ),
            ],
          ),
        ),
                  ),
                ],
              ),
            ),
          ),
          // Garis emas mengikuti lengkungan (satu garis, bukan dobel).
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _TeacherHeaderEdgePainter()),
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
    final classes = <String>{for (final i in today) classOf(i)}.toList()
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
      if (current != null) {
        anyCurrent = true;
        rows.add((
          item: current,
          status: 'Berlangsung',
          color: const Color(0xFF0B5D47)
        ));
      } else if (next != null) {
        rows.add((
          item: next,
          status: breakNow ? 'Setelah istirahat' : 'Berikutnya',
          color: AppColors.goldDark
        ));
      }
      // Kelas yang hari ini sudah selesai tidak ditampilkan, dan
      // jadwal besok tidak dicampur ke kartu ini: besok tampil di
      // bagian Jadwal Besok pribadi di bawah.
    }

    // Tidak ada pelajaran berlangsung/berikutnya hari ini: kartu
    // disembunyikan. Jadwal besok pribadi tampil di bagiannya
    // sendiri, tidak dicampur ke sini.
    if (_liveLoaded && !_liveFailed && rows.isEmpty) {
      return const SizedBox.shrink();
    }
    final summary = !_liveLoaded
        ? 'Memuat jadwal kelas…'
        : _liveFailed && rows.isEmpty
            ? 'Live Jadwal gagal dimuat — tarik untuk mencoba lagi'
            : anyCurrent
                ? 'Sedang berlangsung di ${rows.length} kelas'
                : breakNow && earliestNext != null
                    ? 'Istirahat — berikutnya ${DateFormat('HH:mm').format(earliestNext)}'
                    : earliestNext != null
                        ? 'Berikutnya mulai ${DateFormat('HH:mm').format(earliestNext)}'
                        : 'Jadwal hari ini';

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

    // Satu keluarga warna: teal-emas saja, bukan pelangi per kelas.
    Widget liveColumn(
        ({Map<String, dynamic> item, String status, Color color}) r,
        int index) {
      final mine = isMine(r.item);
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
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          decoration: BoxDecoration(
            color: mine
                ? AppColors.goldSoft
                : Colors.white.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: mine
                    ? AppColors.goldMain.withValues(alpha: 0.65)
                    : AppColors.emeraldMain.withValues(alpha: 0.14),
                width: mine ? 1.2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: mine
                      ? AppColors.goldMain.withValues(alpha: 0.18)
                      : AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    classOf(r.item),
                    maxLines: 1,
                    style: TextStyle(
                        color: mine
                            ? AppColors.goldDark
                            : AppColors.emeraldDeep,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 22),
                child: Text(
                  shortSubject(r.item),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      height: 1.12),
                ),
              ),
              Text(
                mine ? 'Anda mengajar' : shortTeacher(r.item),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 8.8,
                    fontWeight: FontWeight.w700,
                    height: 1.12),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Jam ke-$periods • ${r.item['start_time'] ?? ''}–${r.item['end_time'] ?? ''}',
                  maxLines: 1,
                  style: TextStyle(
                      color: mine
                          ? AppColors.goldDark
                          : AppColors.emeraldMain,
                      fontSize: 8.6,
                      fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 5),
              if (progress != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 3.5,
                    backgroundColor:
                        AppColors.emeraldMain.withValues(alpha: 0.14),
                    valueColor: AlwaysStoppedAnimation<Color>(
                        mine ? AppColors.goldMain : AppColors.emeraldLight),
                  ),
                ),
              if (progress != null) const SizedBox(height: 5),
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
                    style: const TextStyle(
                        color: AppColors.emeraldDeep,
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
      // Live Jadwal soft kecil jelas (Sandi 2026-12-22): mint
      // lembut tidak pekat, teks gelap terbaca, titik LIVE
      // berdenyut tenang hanya saat benar-benar berlangsung.
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF2FAF6),
              AppColors.emeraldSoft,
              Color(0xFFDFF2E8),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: AppColors.goldMain.withValues(alpha: 0.38)),
          boxShadow: [
            BoxShadow(
                color: AppColors.emeraldDeep.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (anyCurrent) ...[
                    const _PulseDot(),
                    const SizedBox(width: 5),
                    const Text(
                      'LIVE',
                      style: TextStyle(
                          color: Color(0xFFDC2626),
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6),
                    ),
                    const SizedBox(width: 7),
                  ],
                  Expanded(
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.emeraldDeep,
                          fontSize: 10,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                  const Icon(Icons.schedule_rounded,
                      size: 12, color: AppColors.goldDark),
                  const SizedBox(width: 4),
                  Text(
                    'Sekarang $clock',
                    style: const TextStyle(
                        color: AppColors.goldDark,
                        fontSize: 10,
                        fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Container(
                height: 1,
                color: AppColors.goldMain.withValues(alpha: 0.28),
              ),
              const SizedBox(height: 5),
              if (!_liveLoaded)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: AppColors.emeraldMain),
                    ),
                  ),
                )
              else if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    _liveFailed
                        ? 'Live Jadwal gagal dimuat. Tarik untuk mencoba lagi.'
                        : 'Belum ada jadwal pelajaran dari server untuk hari ini.',
                    style: const TextStyle(
                        color: AppColors.textSecondary,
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
                          SizedBox(width: 118, child: liveColumn(rows[r], r)),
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

/// Corak khatam statis sangat samar untuk header guru/kepsek:
/// bintang segi delapan (dua persegi diputar 45 derajat) + titik
/// kecil, emas transparan rendah, tanpa animasi.
class _KhatamPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = AppColors.goldLight.withValues(alpha: 0.09);
    final dot = Paint()..color = AppColors.goldLight.withValues(alpha: 0.11);
    const step = 62.0;
    const r = 15.0;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        final cx = x + ((y / step).round().isOdd ? step / 2 : 0);
        final c = Offset(cx, y);
        for (final rot in [0.0, 0.7853981633974483]) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(rot);
          canvas.drawRect(
              Rect.fromCenter(center: Offset.zero, width: r * 1.42, height: r * 1.42),
              stroke);
          canvas.restore();
        }
        canvas.drawCircle(c, 1.6, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Jalur tepi header guru: sudut bawah membulat, lalu cekungan
/// sangat landai selebar hampir seluruh header naik di tengah
/// (lengkung ke dalam premium, minta Sandi 2026-12-22). Kurva
/// bezier lebar dengan garis singgung mendatar di sudut dan di
/// tengah, jadi transisinya mulus tanpa sudut/titik tajam.
Path _teacherHeaderPath(Size size) {
  const r = 30.0; // radius sudut bawah
  final w = size.width;
  final baseY = size.height;
  final path = Path()
    ..moveTo(0, 0)
    ..lineTo(w, 0)
    ..lineTo(w, baseY - r)
    ..quadraticBezierTo(w, baseY, w - r, baseY);
  _teacherHeaderBottomCurve(path, size, fromRight: true);
  path
    ..quadraticBezierTo(0, baseY, 0, baseY - r)
    ..close();
  return path;
}

/// Cekungan dangkal elegan di tepi bawah header: satu kurva
/// bezier sangat lebar dari sudut ke tengah lalu ke sudut lain.
/// Titik kontrol jauh dari tengah membuat lengkungan naik
/// perlahan sekali, tanpa bahu tajam dan tanpa dataran kaku.
void _teacherHeaderBottomCurve(Path path, Size size,
    {required bool fromRight}) {
  const r = 30.0;
  const dip = 14.0; // cekungan dangkal elegan, kurva sangat lebar
  final w = size.width;
  final baseY = size.height;
  final apexY = size.height - dip;
  final cx = w / 2;
  if (fromRight) {
    path
      ..cubicTo(cx + w * 0.30, baseY, cx + w * 0.11, apexY, cx, apexY)
      ..cubicTo(cx - w * 0.11, apexY, cx - w * 0.30, baseY, r, baseY);
  } else {
    path
      ..cubicTo(cx - w * 0.30, baseY, cx - w * 0.11, apexY, cx, apexY)
      ..cubicTo(cx + w * 0.11, apexY, cx + w * 0.30, baseY, w - r, baseY);
  }
}

class _TeacherHeaderClipper extends CustomClipper<Path> {
  const _TeacherHeaderClipper();
  @override
  Path getClip(Size size) => _teacherHeaderPath(size);
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _TeacherHeaderShadowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawShadow(_teacherHeaderPath(size),
        AppColors.emeraldDeep.withValues(alpha: 0.55), 7, false);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Satu garis emas tipis mengikuti tepi bawah + lengkungan,
/// memakai kurva yang sama persis dengan clip header.
class _TeacherHeaderEdgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const r = 30.0;
    final w = size.width;
    final baseY = size.height;
    final path = Path()
      ..moveTo(0, baseY - r)
      ..quadraticBezierTo(0, baseY, r, baseY);
    _teacherHeaderBottomCurve(path, size, fromRight: false);
    path.quadraticBezierTo(w, baseY, w, baseY - r);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..color = AppColors.goldMain.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Corak khatam sangat samar untuk background dashboard:
/// hijau-emas transparan rendah di atas gradasi mint-krem,
/// statis, tidak mengganggu keterbacaan teks.
class _KhatamBgPatternPainter extends CustomPainter {
  const _KhatamBgPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.emeraldMain.withValues(alpha: 0.045);
    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.goldMain.withValues(alpha: 0.05);
    const step = 84.0;
    const r = 19.0;
    for (var y = -step; y < size.height + step; y += step) {
      for (var x = -step; x < size.width + step; x += step) {
        final cx = x + ((y / step).round().isOdd ? step / 2 : 0);
        final c = Offset(cx, y);
        for (final rot in [0.0, 0.7853981633974483]) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(rot);
          canvas.drawRect(
              Rect.fromCenter(
                  center: Offset.zero, width: r * 1.42, height: r * 1.42),
              rot == 0 ? stroke : gold);
          canvas.restore();
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
