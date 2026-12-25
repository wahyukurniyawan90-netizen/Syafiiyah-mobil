part of 'home_dashboard_screen.dart';

/// Angka dari server bisa teks; jangan cast paksa (layar merah).
double _principalNumDari(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}'.trim()) ?? 0;

int? _principalIntOrNull(dynamic v) =>
    v is num ? v.round() : int.tryParse('${v ?? ''}'.trim());

/// Kehadiran guru = guru terjadwal mengajar hari itu (Sandi
/// 2026-12-25): guru tidak terjadwal tidak dihitung belum/alpa.
/// Penyebut terjadwal belum dikirim server = jujur menunggu,
/// jangan mengarang dari total semua guru.
String _guruTerjadwalSubtitleKepsek(Map<String, dynamic> attT) {
  if (attT.isEmpty) return 'Belum termuat dari server.';
  final hadir = _principalIntOrNull(attT['hadir'] ?? attT['present']);
  int? terjadwal;
  for (final k in const [
    'scheduled_total',
    'total_terjadwal',
    'terjadwal',
    'scheduled',
    'guru_terjadwal',
    'scheduled_teachers',
    'total_scheduled',
  ]) {
    terjadwal = _principalIntOrNull(attT[k]);
    if (terjadwal != null) break;
  }
  if (terjadwal == null) {
    return 'Hadir ${hadir ?? '-'} \u2022 menunggu data terjadwal '
        'server; guru tidak terjadwal tidak dihitung belum/alpa.';
  }
  final tercatat = (hadir ?? 0) +
      (_principalIntOrNull(attT['izin'] ?? attT['permit']) ?? 0) +
      (_principalIntOrNull(attT['sakit'] ?? attT['sick']) ?? 0) +
      (_principalIntOrNull(attT['alpa'] ?? attT['absent']) ?? 0);
  var belum = _principalIntOrNull(attT['belum']) ?? (terjadwal - tercatat);
  if (belum < 0) belum = 0;
  return 'Hadir ${hadir ?? '-'} dari $terjadwal guru terjadwal '
      '\u2022 belum $belum \u2022 guru tidak terjadwal tidak dihitung';
}

/// Dashboard Kepala Sekolah: terdeteksi dari teacher.school_role ==
/// 'kepala_sekolah' pada /auth/me. Pantau jurnal semua guru +
/// kehadiran semua kelas dari /principal/* (hidup 2026-12-18),
/// buat pengumuman POST /principal/announcements, ditambah
/// /school-schedule, /teacher/duty, /agenda, /announcements.
extension _PrincipalView on _HomeDashboardScreenState {
  /// KPI kepsek premium (pengganti kotak pastel polos): gradasi
  /// lembut berwarna + ikon lembut, adaptif terang/gelap.
  Widget _principalKpi({
    required IconData icon,
    required String value,
    required String label,
    required Color bg,
    required Color fg,
    VoidCallback? onTap,
  }) =>
      Expanded(
        child: PremiumKpiTile(
            icon: icon, value: value, label: label, color: fg, onTap: onTap),
      );

  /// Judul bagian kepsek premium (pengganti judul polos).
  Widget _principalSection(String title, IconData icon, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(children: [
        Expanded(child: PremiumSectionTitle(icon: icon, title: title)),
        if (trailing != null) ...[const SizedBox(width: 8), trailing],
      ]),
    );
  }

  /// Kartu isi kepsek premium (pengganti kartu putih polos).
  Widget _principalCard(Widget child,
          {EdgeInsets padding = const EdgeInsets.all(12)}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: PremiumCard(padding: padding, radius: 22, child: child),
      );

  /// Baris Perlu Perhatian premium adaptif terang/gelap.
  Widget _principalAttentionRow(
          IconData icon, String title, String subtitle, VoidCallback onTap) =>
      PremiumListRow(
        icon: icon,
        iconColor: AppColors.goldDark,
        title: title,
        subtitle: subtitle,
        onTap: onTap,
      );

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
          _principalSection('Ringkasan Sekolah Hari Ini', Icons.school_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _principalKpi(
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
                _principalKpi(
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
                _principalKpi(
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
                _principalKpi(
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
                  gradient: LinearGradient(colors: [
                    context.premium.softGold,
                    AppColors.goldMain
                        .withValues(alpha: context.premium.dark ? 0.16 : 0.10),
                  ]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.goldMain.withValues(
                          alpha: context.premium.dark ? 0.6 : 0.45)),
                ),
                child: Row(children: [
                  const PremiumSoftIcon(
                      icon: Icons.cloud_off_rounded,
                      color: AppColors.goldDark,
                      size: 34),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Ringkasan pantau sekolah belum termuat, angka bertanda - belum tentu kosong. Tarik ke bawah untuk memuat ulang.',
                      style: TextStyle(
                          fontSize: 10.8,
                          height: 1.35,
                          color: context.premium.onSurface),
                    ),
                  ),
                ]),
              ),
            ),
          // Grafik pelajaran per kelas hari ini.
          if (classEntries.isNotEmpty) ...[
            _principalSection('Pelajaran per Kelas', Icons.bar_chart_rounded,
                trailing: Text('${lessons.length} pelajaran',
                    style: const TextStyle(
                        fontSize: 10.8,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emeraldMain))),
            _principalCard(InkWell(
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
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: context.premium.onSurface)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: classEntries[i].value / maxLessons,
                              minHeight: 10,
                              backgroundColor: context.premium.softGreen,
                              valueColor: AlwaysStoppedAnimation(i.isEven
                                  ? AppColors.emeraldMain
                                  : AppColors.goldMain),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${classEntries[i].value}',
                            style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: context.premium.dark
                                    ? AppColors.goldLight
                                    : AppColors.emeraldDeep)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Ketuk untuk membuka Jadwal Sekolah lengkap.',
                      style: TextStyle(
                          fontSize: 10.3, color: context.premium.muted),
                    ),
                  ),
                ],
              ),
            )),
          ],
          // Pantau jurnal semua guru + kehadiran semua kelas +
          // grafik mingguan dari /principal/*.
          _principalSection(
              'Pantau Jurnal & Kehadiran', Icons.fact_check_rounded),
          _principalCard(
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                children: [
                  const PremiumSoftIcon(
                      icon: Icons.edit_note_rounded,
                      color: AppColors.emeraldMain,
                      size: 36),
                  const SizedBox(width: 9),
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
                      ? _principalNumDari((_principalSummary['journals']
                              as Map)['filled']) /
                          _principalNumDari((_principalSummary['journals']
                              as Map)['total_sessions'])
                      : (sessions.isEmpty
                          ? 0
                          : (sessions.length - journalPending) /
                              sessions.length),
                  minHeight: 9,
                  backgroundColor: context.premium.softGreen,
                  valueColor:
                      const AlwaysStoppedAnimation(AppColors.emeraldMain),
                ),
              ),
              const SizedBox(height: 6),
              PremiumListRow(
                icon: Icons.badge_rounded,
                iconColor: const Color(0xFF2563EB),
                title: 'Kehadiran guru terjadwal hari ini',
                subtitle: _guruTerjadwalSubtitleKepsek(
                    _tMap(_principalSummary['attendance_teachers'])),
                onTap: () => open(const PrincipalMonitorScreen()),
              ),
              Divider(height: 20, color: context.premium.border),
              if (!_principalAttendanceLoaded)
                Text('Memuat kehadiran kelas…',
                    style:
                        TextStyle(fontSize: 11, color: context.premium.muted))
              else if (_principalAttendanceToday.isEmpty)
                Text(
                    monitorFailed
                        ? 'Kehadiran kelas gagal dimuat dari server. Tarik ke bawah untuk mencoba lagi.'
                        : 'Kehadiran kelas belum ada data dari server hari ini.',
                    style:
                        TextStyle(fontSize: 11, color: context.premium.muted))
              else
                for (var i = 0; i < _principalAttendanceToday.length; i++) ...[
                  if (i > 0) const SizedBox(height: 9),
                  InkWell(
                    onTap: () => open(const PrincipalMonitorScreen()),
                    borderRadius: BorderRadius.circular(14),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        children: [
                          Container(
                            width: 62,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 6),
                            decoration: BoxDecoration(
                              color: context.premium.softGreen.withValues(
                                  alpha: context.premium.dark ? 0.55 : 0.75),
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                  color: context.premium.border
                                      .withValues(alpha: 0.7)),
                            ),
                            child: Text(
                                '${_principalAttendanceToday[i]['class_name']}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: context.premium.onSurface)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: (_principalAttendanceToday[i]['total'] ??
                                            0) ==
                                        0
                                    ? 0
                                    : (_principalAttendanceToday[i]
                                                ['present'] ??
                                            0) /
                                        (_principalAttendanceToday[i]['total']),
                                minHeight: 10,
                                backgroundColor: context.premium.softGreen,
                                valueColor: AlwaysStoppedAnimation(i.isEven
                                    ? AppColors.emeraldMain
                                    : AppColors.goldMain),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                                '${_principalAttendanceToday[i]['present']}/${_principalAttendanceToday[i]['total']} hadir',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: context.premium.dark
                                        ? AppColors.goldLight
                                        : AppColors.emeraldDeep)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 70, top: 2),
                    child: Text(
                      'Sakit ${_principalAttendanceToday[i]['sick']} • Izin ${_principalAttendanceToday[i]['permit']} • Alpa ${_principalAttendanceToday[i]['absent']}',
                      style:
                          TextStyle(fontSize: 10, color: context.premium.muted),
                    ),
                  ),
                ],
              if (_principalWeekAttendance.isNotEmpty) ...[
                Divider(height: 20, color: context.premium.border),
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
                              style: TextStyle(
                                  fontSize: 9.5, color: context.premium.muted),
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
          _principalSection('Perlu Perhatian', Icons.priority_high_rounded),
          _principalCard(Column(
            children: [
              _principalAttentionRow(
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
              Divider(height: 14, color: context.premium.border),
              _principalAttentionRow(
                Icons.forward_to_inbox_rounded,
                requests.isEmpty
                    ? 'Tidak ada titip KBM'
                    : '${requests.length} data titip KBM tercatat',
                'Kelola delegasi mengajar guru',
                () =>
                    _openModule(AcademicModuleType.kbmDelegations, 'Titip KBM'),
              ),
              Divider(height: 14, color: context.premium.border),
              _principalAttentionRow(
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
              Divider(height: 14, color: context.premium.border),
              _principalAttentionRow(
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
          _principalSection('Layanan Kepala Sekolah', Icons.apps_rounded),
          _principalCard(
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
          _principalSection('Guru & Piket', Icons.groups_rounded),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _principalKpi(
                    icon: Icons.groups_rounded,
                    value: _teacherDuty.isEmpty ? '-' : '$allTeachers',
                    label: 'Guru Terdaftar',
                    bg: const Color(0xFFEFF6FF),
                    fg: const Color(0xFF2563EB),
                    onTap: () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                const SizedBox(width: 8),
                _principalKpi(
                    icon: Icons.calendar_view_week_rounded,
                    value: '${dutyStats['total_roster'] ?? '-'}',
                    label: 'Jadwal Piket',
                    bg: AppColors.emeraldSoft,
                    fg: AppColors.emeraldDeep,
                    onTap: () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                const SizedBox(width: 8),
                _principalKpi(
                    icon: Icons.campaign_rounded,
                    value: _error != null && _announcements.isEmpty
                        ? '-'
                        : '${_announcements.length}',
                    label: 'Pengumuman',
                    bg: const Color(0xFFFFFBEB),
                    fg: AppColors.goldDark,
                    onTap: widget.onOpenNotificationsTab),
                const SizedBox(width: 8),
                _principalKpi(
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
          _principalSection('Pengumuman & Agenda', Icons.campaign_rounded),
          _principalCard(
            _announcements.isEmpty && agendaSorted.isEmpty
                ? PremiumListRow(
                    icon: Icons.campaign_rounded,
                    iconColor: AppColors.goldDark,
                    title: _error != null
                        ? 'Pengumuman & agenda gagal dimuat'
                        : 'Belum ada pengumuman atau agenda',
                    subtitle: _error != null
                        ? 'Tarik ke bawah untuk mencoba lagi.'
                        : 'Belum ada pengumuman atau agenda mendatang.',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_announcements.isEmpty)
                        const PremiumListRow(
                          icon: Icons.campaign_rounded,
                          iconColor: AppColors.goldDark,
                          title: 'Pengumuman: belum ada dari server.',
                        ),
                      for (final a in _announcements.map(_tMap).take(2))
                        PremiumListRow(
                          icon: Icons.campaign_rounded,
                          iconColor: AppColors.goldDark,
                          title:
                              cleanField(a, ['title', 'judul'], 'Pengumuman'),
                          badge: 'Info',
                          badgeColor: AppColors.goldDark,
                        ),
                      for (final a in agendaSorted.take(3))
                        PremiumListRow(
                          icon: Icons.event_rounded,
                          title: cleanField(a, ['title', 'judul'], '-'),
                          subtitle: [
                            formatDateId(dateOfFields(a, agendaDateKeys)),
                            cleanField(a, ['location', 'tempat']),
                          ].where((e) => e.isNotEmpty).join(' \u2022 '),
                          badge: 'Agenda',
                          onTap: () => _openModule(
                              AcademicModuleType.agenda, 'Agenda Sekolah'),
                        ),
                    ],
                  ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          ),
        ],
      ),
    );
  }
}
