part of 'home_dashboard_screen.dart';

extension _TeacherView on _HomeDashboardScreenState {
  Map<String, dynamic> _tMap(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  String _shortSubjectName(String name) {
    final m = RegExp(r'\(([^)]+)\)\s*$').firstMatch(name.trim());
    return m != null ? m.group(1)! : name.trim();
  }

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


  /// Judul bagian premium (Perlu Perhatian & Layanan Guru):
  /// ikon gradasi emerald dalam chip lembut + aksen emas pendek.
  Widget _tPremiumSection(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 9, 16, 5),
      child: Row(children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF12805F), AppColors.emeraldDeep],
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: AppColors.goldMain.withValues(alpha: 0.55)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x33064E3B),
                  blurRadius: 6,
                  offset: Offset(0, 3)),
            ],
          ),
          child: Icon(icon, size: 13, color: Colors.white),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary)),
        ),
      ]),
    );
  }

  /// Kartu premium soft mint-krem bertepi emas, sekeluarga
  /// dengan kartu LIVE/timer yang sudah disetujui Sandi.
  Widget _tPremiumCard(Widget child,
      {EdgeInsets padding = const EdgeInsets.all(9)}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFEF9), Color(0xFFEFF7F1), Color(0xFFFFFAEC)],
          ),
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: AppColors.goldMain.withValues(alpha: 0.45)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14053D2E),
                blurRadius: 12,
                offset: Offset(0, 4)),
          ],
        ),
        child: child,
      ),
    );
  }

  /// Baris 4 tombol guru (Cari/Kalender/Pengingat/Bagikan):
  /// satu strip premium kompak, ikon gradasi emerald satu
  /// keluarga bercincin emas tipis, label utuh di bawah ikon.
  /// Fungsi sama persis dengan _smartToolsRow bersama.
  Widget _teacherSmartToolsRow() {
    Widget tile(IconData icon, String label, VoidCallback onTap) {
      return Expanded(
        child: _PressScale(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 29,
                height: 29,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF14936C), AppColors.emeraldDeep],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.goldMain.withValues(alpha: 0.6)),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x33064E3B),
                        blurRadius: 7,
                        offset: Offset(0, 3)),
                  ],
                ),
                child: Icon(icon, size: 15, color: Colors.white),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label,
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 9.3,
                        fontWeight: FontWeight.w900,
                        color: AppColors.emeraldDeep)),
              ),
            ]),
          ),
        ),
      );
    }

    Widget divider() => Container(
          width: 1,
          height: 32,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.goldMain.withValues(alpha: 0),
                AppColors.goldMain.withValues(alpha: 0.45),
                AppColors.goldMain.withValues(alpha: 0),
              ],
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_offline) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.goldMain),
            ),
            child: Row(children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 16, color: AppColors.goldDark),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  _cachedAt == null
                      ? 'Offline • menampilkan data terakhir'
                      : 'Offline • data terakhir ${DateFormat('d MMM HH:mm', 'id_ID').format(_cachedAt!)}',
                  style: const TextStyle(
                      fontSize: 10.8,
                      fontWeight: FontWeight.w800,
                      color: AppColors.goldDark),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFEF9), Color(0xFFEFF7F1), Color(0xFFFFFAEC)],
            ),
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: AppColors.goldMain.withValues(alpha: 0.45)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x14053D2E),
                  blurRadius: 12,
                  offset: Offset(0, 4)),
            ],
          ),
          child: Row(children: [
            tile(Icons.search_rounded, 'Cari', _openSearch),
            divider(),
            tile(Icons.calendar_month_rounded, 'Kalender', _openCalendar),
            divider(),
            tile(Icons.alarm_rounded, 'Pengingat', () => _openReminders()),
            divider(),
            tile(Icons.share_rounded, 'Bagikan', _shareTodaySummary),
          ]),
        ),
      ],
    );
  }

  /// Baris Perlu Perhatian premium kompak: ikon gradasi
  /// bercincin emas, chevron dalam lingkaran mint.
  Widget _teacherAttentionRow(
      IconData icon, String title, String subtitle, VoidCallback onTap,
      {List<Color> colors = const [AppColors.goldLight, AppColors.goldMain],
      Color iconColor = AppColors.emeraldDark}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Row(children: [
          Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.goldMain.withValues(alpha: 0.55)),
              boxShadow: [
                BoxShadow(
                    color: colors.last.withValues(alpha: 0.28),
                    blurRadius: 7,
                    offset: const Offset(0, 3)),
              ],
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 10.8,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary)),
                const SizedBox(height: 1),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 9.5,
                        height: 1.2,
                        color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            width: 21,
            height: 21,
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.goldMain.withValues(alpha: 0.4)),
            ),
            child: const Icon(Icons.chevron_right_rounded,
                size: 13, color: AppColors.emeraldDeep),
          ),
        ]),
      ),
    );
  }

  /// Masuk berurutan sekali saja lalu diam: ubin naik +
  /// membesar lembut bergiliran, hormati kurangi-animasi HP.
  Widget _livelyEntrance(int index, Widget child) {
    if (AppMotion.reduced(context)) return child;
    final start = (index * 0.055).clamp(0.0, 0.62);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 720),
      curve: Interval(start, 1, curve: Curves.easeOutBack),
      builder: (context, t, c) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 12 * (1 - t)),
          child: Transform.scale(scale: 0.86 + 0.14 * t, child: c),
        ),
      ),
      child: child,
    );
  }

  /// Grid Layanan Guru kompak: 4 kolom, jarak rapat.
  Widget _teacherMenuGrid(List<Widget> children) {
    return LayoutBuilder(builder: (context, constraints) {
      final cols = constraints.maxWidth < 260 ? 3 : 4;
      final w = (constraints.maxWidth - 5 * (cols - 1)) / cols;
      return Wrap(
        spacing: 5,
        runSpacing: 6,
        children: [
          for (var i = 0; i < children.length; i++)
            SizedBox(width: w, child: _livelyEntrance(i, children[i])),
        ],
      );
    });
  }

  /// Ubin Layanan Guru hidup bergairah dan terasa 3D premium:
  /// warna permata satu keluarga per menu, ubin kaca berlapis
  /// (kilau cahaya di atas, teduh lembut di bawah, bayangan
  /// sewarna), lencana ikon timbul dengan pelat kedalaman gelap
  /// di bawahnya, sorotan kaca miring, ikon berukir bayangan,
  /// badge hidup, masuk berurutan halus sekali saja (tidak
  /// bergerak terus), tekan membal lembut. Semua dari gradasi
  /// dan bayangan Flutter, tanpa aset gambar luar.
  Widget _teacherServiceTile(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap, {
    String? badge,
  }) {
    final labelHeight = MediaQuery.textScalerOf(context).scale(8.8) * 1.12 * 2;
    final deep = Color.lerp(color, Colors.black, 0.30)!;
    return PressableScale(
      pressedScale: 0.90,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(color, Colors.white, 0.93)!,
                Color.lerp(color, Colors.white, 0.84)!,
                Color.lerp(color, Colors.white, 0.74)!,
              ],
              stops: const [0, 0.55, 1],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.26)),
            boxShadow: [
              // Bayangan jatuh sewarna: ubin terangkat dari kartu.
              BoxShadow(
                color: color.withValues(alpha: 0.20),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
              // Garis cahaya tepi atas ubin kaca.
              const BoxShadow(
                color: Colors.white,
                blurRadius: 0,
                offset: Offset(0, -1),
                spreadRadius: -1,
              ),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              // Pelat kedalaman: sisi bawah lencana yang gelap,
              // memberi kesan tebal/timbul 3D.
              Positioned(
                left: 0,
                right: 0,
                top: 3.5,
                child: Container(
                  height: 41,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.lerp(color, Colors.black, 0.16)!,
                        deep,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              // Muka lencana: gradasi diagonal terang ke gelap,
              // sorotan kaca di separuh atas, ikon berukir.
              Container(
                width: 41,
                height: 41,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(color, Colors.white, 0.42)!,
                      color,
                      Color.lerp(color, Colors.black, 0.18)!,
                    ],
                    stops: const [0, 0.52, 1],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.75)),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.45),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Stack(children: [
                  // Kilau kaca: cahaya lembut separuh atas lencana.
                  Positioned(
                    left: 2,
                    right: 2,
                    top: 2,
                    height: 18,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(alpha: 0.55),
                            Colors.white.withValues(alpha: 0.06),
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                          bottom: Radius.elliptical(18, 7),
                        ),
                      ),
                    ),
                  ),
                  // Teduh dalam di tepi bawah muka lencana.
                  Positioned(
                    left: 2,
                    right: 2,
                    bottom: 1,
                    height: 10,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0),
                            Colors.black.withValues(alpha: 0.16),
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  // Ikon timbul 3D: dua lapisan ekstrusi gelap di
                  // bawah glif putih memberi ketebalan, lalu muka
                  // putih berukir bayangan + sorotan tipis di atas.
                  Center(
                    child: Stack(children: [
                      Transform.translate(
                        offset: const Offset(0, 2.4),
                        child: Icon(icon, color: deep, size: 22),
                      ),
                      Transform.translate(
                        offset: const Offset(0, 1.2),
                        child: Icon(
                          icon,
                          color: Color.lerp(color, Colors.black, 0.18),
                          size: 22,
                        ),
                      ),
                      Icon(
                        icon,
                        color: Colors.white,
                        size: 22,
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.30),
                            offset: const Offset(0, 2),
                            blurRadius: 3,
                          ),
                          Shadow(
                            color: Colors.white.withValues(alpha: 0.40),
                            offset: const Offset(0, -0.8),
                            blurRadius: 1,
                          ),
                        ],
                      ),
                    ]),
                  ),
                ]),
              ),
              if (badge != null)
                Positioned(
                  right: -6,
                  top: -6,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFFF9A6B),
                          Color(0xFFF4536B),
                          Color(0xFFD92B4F),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE63E62)
                              .withValues(alpha: 0.45),
                          blurRadius: 5,
                          offset: const Offset(0, 2.5),
                        ),
                      ],
                    ),
                    child: Text(badge,
                        style: const TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: Colors.white)),
                  ),
                ),
            ]),
            const SizedBox(height: 5),
            SizedBox(
              height: labelHeight,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 9.3,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.12),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// Strip semangat guru versi terang: header + Live sudah hijau
  /// gelap, strip gelap ketiga membuat atas layar terlalu berat.
  Widget _teacherSemangatStrip() {
    final seed =
        (_user['id'] ?? _user['username'] ?? _user['name'] ?? '').toString();
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.emeraldSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.45)),
      ),
      child: Row(children: [
        const Icon(Icons.auto_awesome_rounded,
            size: 18, color: AppColors.goldDark),
        const SizedBox(width: 9),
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
                  _teacherTimerCard(sessions),
                  const SizedBox(height: 9),
                ],
                _teacherSmartToolsRow(),
              ],
            ),
          ),
          // Mengajar hari ini versi ringkas: satu kartu ramping,
          // satu baris per sesi (jam, mapel singkat, kelas, status
          // jurnal). Ketuk membuka Ruang Mengajar. Detail lengkap
          // ada di sana, Beranda tidak ramai.
          if (sessions.isNotEmpty) ...[
            const SizedBox(height: 9),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _openModule(
                      AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFEF9),
                          Color(0xFFEFF7F1),
                          Color(0xFFFFF7E0)
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.goldMain.withOpacity(.45)),
                      boxShadow: [
                        BoxShadow(
                            color: AppColors.emeraldDeep.withOpacity(.06),
                            blurRadius: 10,
                            offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Icon(Icons.cast_for_education_rounded,
                              size: 14, color: AppColors.emeraldMain),
                          const SizedBox(width: 5),
                          const Text('Mengajar Hari Ini',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.textPrimary)),
                          const SizedBox(width: 5),
                          Text('${sessions.length} sesi',
                              style: const TextStyle(
                                  fontSize: 9.3,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.emeraldMain)),
                          const Spacer(),
                          const Icon(Icons.chevron_right_rounded,
                              size: 16, color: AppColors.textMuted),
                        ]),
                        const SizedBox(height: 5),
                        for (var i = 0; i < sessions.length; i++) ...[
                          if (i > 0)
                            Divider(
                                height: 9,
                                color:
                                    AppColors.goldMain.withOpacity(.25)),
                          Row(children: [
                            Text(
                                '${sessions[i]['start_time'] ?? ''}–${sessions[i]['end_time'] ?? ''}',
                                style: const TextStyle(
                                    fontSize: 9.3,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.emeraldDeep)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_shortSubjectName((sessions[i]['subject_name'] ?? sessions[i]['nama_mapel'] ?? '-').toString())} • ${sessions[i]['class_name'] ?? sessions[i]['nama_kelas'] ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 10.3,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                                _journalFilled(sessions[i])
                                    ? Icons.check_circle_rounded
                                    : Icons.edit_note_rounded,
                                size: 12,
                                color: _journalFilled(sessions[i])
                                    ? AppColors.emeraldMain
                                    : AppColors.goldDark),
                            const SizedBox(width: 3),
                            Text(
                                _journalFilled(sessions[i])
                                    ? 'Jurnal terisi'
                                    : 'Jurnal belum',
                                style: TextStyle(
                                    fontSize: 8.8,
                                    fontWeight: FontWeight.w800,
                                    color: _journalFilled(sessions[i])
                                        ? AppColors.emeraldDeep
                                        : AppColors.goldDark)),
                          ]),
                        ],
                      ],
                    ),
                  ),
                ),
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
            _tPremiumSection('Perlu Perhatian', Icons.priority_high_rounded),
            _tPremiumCard(Column(children: [
              if (journalPending > 0)
                _teacherAttentionRow(
                  Icons.edit_note_rounded,
                  '$journalPending jurnal sesi hari ini belum diisi',
                  'Ketuk untuk membuka Ruang Mengajar',
                  () => _openModule(
                      AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                  colors: const [Color(0xFF10B981), AppColors.emeraldDeep],
                  iconColor: Colors.white,
                ),
              if (sessions.isEmpty && _teacherTomorrowSessions.isNotEmpty)
                _teacherAttentionRow(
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
                  const Divider(height: 11, indent: 39),
                _teacherAttentionRow(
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
                  const Divider(height: 11, indent: 39),
                _teacherAttentionRow(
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
          _tPremiumSection(
              _isWaliKelas ? 'Layanan Guru & Wali Kelas' : 'Layanan Guru',
              Icons.apps_rounded),
          _tPremiumCard(
              _teacherMenuGrid([
                if (_isWaliKelas)
                  _teacherServiceTile(
                      'Kelas Saya',
                      Icons.groups_rounded,
                      const Color(0xFF0E7A5F),
                      () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => const HomeroomScreen())),
                      badge: _homeroomStudents.isEmpty
                          ? null
                          : '${_homeroomStudents.length}'),
                _teacherServiceTile(
                    'Ruang Mengajar',
                    Icons.cast_for_education_rounded,
                    const Color(0xFF0E9F6E),
                    () => _openModule(
                        AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
                    badge: sessions.isEmpty ? null : '${sessions.length}'),
                _teacherServiceTile(
                    'Jurnal & Presensi',
                    Icons.edit_note_rounded,
                    const Color(0xFF2563EB),
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TeacherWorkScreen()))),
                _teacherServiceTile(
                    'Piket Guru',
                    Icons.shield_rounded,
                    const Color(0xFF0F766E),
                    () => _openModule(
                        AcademicModuleType.teacherDuty, 'Piket Guru')),
                _teacherServiceTile(
                    'Titip KBM',
                    Icons.forward_to_inbox_rounded,
                    const Color(0xFF7C5CFC),
                    () => _openModule(
                        AcademicModuleType.kbmDelegations, 'Titip KBM')),
                _teacherServiceTile(
                    'Materi Ajar',
                    Icons.menu_book_rounded,
                    const Color(0xFF0891B2),
                    () => _openModule(
                        AcademicModuleType.materials, 'Materi Ajar'),
                    badge: _materials.isEmpty ? null : '${_materials.length}'),
                _teacherServiceTile(
                  'Modul Ajar',
                  Icons.auto_stories_rounded,
                  const Color(0xFFD97706),
                  () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const ModulAjarScreen())),
                ),
                _teacherServiceTile(
                    'Bank Soal CBT',
                    Icons.quiz_rounded,
                    const Color(0xFFDC4A6B),
                    () =>
                        _openModule(AcademicModuleType.exams, 'Bank Soal CBT'),
                    badge: _exams.isEmpty ? null : '${_exams.length}'),
                _teacherServiceTile(
                    'Tugas',
                    Icons.assignment_rounded,
                    const Color(0xFFF97316),
                    () => _openModule(AcademicModuleType.tasks, 'Tugas'),
                    badge: _tasks.isEmpty ? null : '${_tasks.length}'),
                _teacherServiceTile(
                    'Agenda',
                    Icons.event_note_rounded,
                    const Color(0xFF0284C7),
                    () => _openModule(
                        AcademicModuleType.agenda, 'Agenda Sekolah')),
                _teacherServiceTile(
                    'Izin Siswa',
                    Icons.event_busy_rounded,
                    const Color(0xFFDB2777),
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TeacherPermissionsScreen()))),
                _teacherServiceTile(
                    'Laporan Kelas',
                    Icons.groups_rounded,
                    const Color(0xFF4F46E5),
                    () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const TeacherClassReportScreen()))),
                _teacherServiceTile(
                  'AI Guru',
                  Icons.auto_awesome,
                  const Color(0xFFB8860B),
                  () => AiAssistantSheet.show(context),
                ),
              ]),
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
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

  /// Header guru premium rapi (2026-12-22, dari kode utama GitHub):
  /// gradasi hijau dalam + cahaya emas sangat samar di pojok,
  /// foto cincin emas tipis, chip peran emas, panel tanggal kaca.
  /// Tanpa bintang, tanpa corak ramai, tanpa animasi terus:
  /// tenang, tidak polos, tidak norak, enak dilihat.
  Widget _teacherHeader({
    required String name,
    required String code,
    required String photoUrl,
    required String todayStr,
    required String tp,
    required String smt,
    String? roleLabel,
  }) {
    // Tepi bawah lengkung kubah masjid: menonjol halus di
    // tengah, simetris, tidak kaku, elegan tidak norak.
    // Bayangan mengikuti bentuk kubah lewat PhysicalShape.
    return PhysicalShape(
      clipper: const _HeaderDomeClipper(),
      elevation: 7,
      color: AppColors.emeraldDeep,
      shadowColor: AppColors.emeraldDeep.withValues(alpha: 0.38),
      child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    stops: [0, 0.45, 0.78, 1],
                    colors: [
                      Color(0xFF042E22),
                      AppColors.emeraldDark,
                      AppColors.emeraldDeep,
                      Color(0xFF0A6B4F),
                    ],
                  ),
                ),
              ),
            ),
            // Cahaya emas sangat samar pojok kanan atas: memberi
            // kedalaman premium tanpa corak yang ramai/norak.
            Positioned(
              top: -70,
              right: -50,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.goldMain.withValues(alpha: 0.16),
                    AppColors.goldMain.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
            Positioned(
              bottom: -90,
              left: -60,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.emeraldLight.withValues(alpha: 0.14),
                    AppColors.emeraldLight.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
            // Garis cahaya diagonal sangat samar: aksen modern
            // premium, statis, tidak ramai/norak.
            Positioned(
              top: -40,
              right: 54,
              child: Transform.rotate(
                angle: 0.62,
                child: Container(
                  width: 1.4,
                  height: 230,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.goldLight.withValues(alpha: 0),
                        AppColors.goldLight.withValues(alpha: 0.34),
                        AppColors.goldLight.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: -40,
              right: 42,
              child: Transform.rotate(
                angle: 0.62,
                child: Container(
                  width: 3.2,
                  height: 230,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.goldMain.withValues(alpha: 0),
                        AppColors.goldMain.withValues(alpha: 0.10),
                        AppColors.goldMain.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Garis geometri Islami (khatam/girih) sangat tipis
            // dan samar di background hijau: elegan, teratur,
            // tidak ramai, teks tetap jelas. Tanpa medali bintang.
            const Positioned.fill(
              child: CustomPaint(painter: _HeaderIslamicLinesPainter()),
            ),
            // Garis emas ganda melengkung halus mengikuti sudut
            // bawah header: tanda premium paling jelas, tetap rapi.
            const Positioned.fill(
              child: CustomPaint(painter: _HeaderGoldCurvePainter()),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.of(context).padding.top + 9, 16, 10),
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
                    padding: const EdgeInsets.all(2.4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.goldLight, AppColors.goldMain],
                      ),
                      border: Border.all(
                          color: AppColors.goldLight.withValues(alpha: 0.75),
                          width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: PersonAvatar(name: name, photo: photoUrl, size: 46),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Assalamu'alaikum,",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.goldLight.withValues(alpha: 0.92),
                            fontSize: 10.3,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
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
                              fontSize: 15.2,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Garis aksen emas pendek di bawah nama +
                        // titik emas: detail premium modern.
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 2.4,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                gradient: const LinearGradient(colors: [
                                  AppColors.goldLight,
                                  AppColors.goldMain,
                                  Color(0x00C9A227),
                                ]),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              width: 4.5,
                              height: 4.5,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.goldLight,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2.5),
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
                                    fontSize: 9,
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
                                    fontSize: 9,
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
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.19),
                      AppColors.goldMain.withValues(alpha: 0.07),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: AppColors.goldLight.withValues(alpha: 0.48),
                      width: 0.9),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 27,
                      height: 27,
                      decoration: BoxDecoration(
                        color: AppColors.goldMain.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                            color: AppColors.goldLight.withValues(alpha: 0.35)),
                      ),
                      child: const Icon(Icons.calendar_month_rounded,
                          size: 15, color: AppColors.goldLight),
                    ),
                    const SizedBox(width: 9),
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
                                fontSize: 9.9,
                                height: 1.15,
                                fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'TA $tp • Semester $smt',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 9.4,
                                height: 1.15,
                                fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Ruang kubah: sisi header tetap di level lama,
              // hanya tengahnya menonjol turun membentuk kubah,
              // isi di bawah tidak tertutup.
              const SizedBox(height: 20),
            ],
          ),
        ),
            ),
          ],
      ),
    );
  }


  /// Kartu Timer Mengajar premium soft hijau-emas.
  /// Logika memakai jam lokal HP yang sama dengan kartu LIVE
  /// (kartu lama membandingkan jam dinding WIB dengan jam lokal
  /// sehingga sesi yang sedang berjalan terbaca sudah selesai).
  /// Berlangsung -> mapel/kelas/sisa waktu/progres; belum mulai ->
  /// sesi berikutnya; sesudah semua sesi baru tampil selesai.
  /// Diperbarui timer 30 detik dashboard, teks sisa per menit.
  Widget _teacherTimerCard(List<Map<String, dynamic>> sessions) {
    final now = DateTime.now();
    final parsed = <({Map<String, dynamic> s, DateTime start, DateTime end})>[];
    for (final s in sessions) {
      final start = _parseTimeToday(s['start_time'] ?? s['jam_mulai']);
      final end = _parseTimeToday(s['end_time'] ?? s['jam_selesai']);
      if (start != null && end != null && end.isAfter(start)) {
        parsed.add((s: s, start: start, end: end));
      }
    }
    parsed.sort((a, b) => a.start.compareTo(b.start));
    ({Map<String, dynamic> s, DateTime start, DateTime end})? current;
    ({Map<String, dynamic> s, DateTime start, DateTime end})? next;
    for (final e in parsed) {
      if (!now.isBefore(e.start) && now.isBefore(e.end)) {
        current ??= e;
      } else if (now.isBefore(e.start)) {
        next ??= e;
      }
    }
    final active = current ?? next;
    final running = current != null;
    final done = active == null;

    String subjectOf(Map<String, dynamic> s) =>
        (s['subject_name'] ?? s['nama_mapel'] ?? s['mapel'] ?? '-')
            .toString()
            .trim();
    String classOf(Map<String, dynamic> s) =>
        (s['class_name'] ?? s['nama_kelas'] ?? s['kelas'] ?? '')
            .toString()
            .trim();
    String hhmm(DateTime t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    String remainText(Duration d) {
      final mins = d.inMinutes + (d.inSeconds % 60 > 0 ? 1 : 0);
      if (mins >= 60) return '${mins ~/ 60}j ${mins % 60}m';
      return '$mins mnt';
    }

    final double? progress = running
        ? (now.difference(current.start).inSeconds /
                current.end.difference(current.start).inSeconds)
            .clamp(0.0, 1.0)
        : null;
    final journalDone = active != null && _journalFilled(active.s);
    final periods = active == null
        ? ''
        : ((active.s['periods'] as List?)?.join('-') ?? '');

    return InkWell(
      onTap: () =>
          _openModule(AcademicModuleType.teacherSessions, 'Ruang Mengajar'),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFEF9), Color(0xFFEFF7F1), Color(0xFFFFFAEC)],
          ),
          borderRadius: BorderRadius.circular(18),
          border:
              Border.all(color: AppColors.goldMain.withValues(alpha: 0.55)),
          boxShadow: [
            BoxShadow(
                color: AppColors.emeraldDeep.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: running
                            ? const Color(0xFFFEE2E2)
                            : AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: (running
                                    ? const Color(0xFFDC2626)
                                    : AppColors.emeraldMain)
                                .withValues(alpha: 0.35)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: running
                                ? const Color(0xFFDC2626)
                                : AppColors.emeraldMain,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          running
                              ? 'SEDANG MENGAJAR'
                              : done
                                  ? 'TIMER MENGAJAR'
                                  : 'SESI BERIKUTNYA',
                          style: TextStyle(
                              fontSize: 8.6,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                              color: running
                                  ? const Color(0xFFB91C1C)
                                  : AppColors.emeraldDeep),
                        ),
                      ]),
                    ),
                    if (active != null && classOf(active.s).isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: AppColors.goldMain.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color:
                                  AppColors.goldMain.withValues(alpha: 0.4)),
                        ),
                        child: Text(classOf(active.s),
                            style: const TextStyle(
                                fontSize: 8.6,
                                fontWeight: FontWeight.w900,
                                color: AppColors.goldDark)),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 6),
                  Text(
                    done
                        ? 'Semua sesi hari ini selesai'
                        : subjectOf(active.s),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12.6,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    done
                        ? 'Terima kasih, Bapak/Ibu. Jurnal jangan lupa dilengkapi.'
                        : '${hhmm(active.start)}–${hhmm(active.end)}'
                            '${periods.isEmpty ? '' : ' • Jam ke-$periods'}'
                            ' • ${journalDone ? 'Jurnal sudah diisi' : 'Jurnal belum diisi'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 9.8,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(children: [
                        Container(
                            height: 5,
                            color: AppColors.emeraldMain
                                .withValues(alpha: 0.14)),
                        FractionallySizedBox(
                          widthFactor: progress,
                          child: Container(
                            height: 5,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(colors: [
                                AppColors.emeraldMain,
                                AppColors.goldMain,
                              ]),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            if (done)
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: AppColors.goldMain.withValues(alpha: 0.5),
                      width: 1.4),
                ),
                child: const Icon(Icons.check_rounded,
                    color: AppColors.emeraldMain, size: 26),
              )
            else
              SizedBox(
                width: 62,
                height: 62,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox(
                    width: 62,
                    height: 62,
                    child: CircularProgressIndicator(
                      value: progress ?? 1,
                      strokeWidth: 5,
                      backgroundColor:
                          AppColors.emeraldMain.withValues(alpha: 0.13),
                      valueColor: const AlwaysStoppedAnimation(
                          AppColors.goldMain),
                    ),
                  ),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      remainText(running
                          ? current.end.difference(now)
                          : next!.start.difference(now)),
                      style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                          color: AppColors.emeraldDeep,
                          fontFeatures: [FontFeature.tabularFigures()]),
                    ),
                    Text(running ? 'tersisa' : 'lagi mulai',
                        style: const TextStyle(
                            fontSize: 7.8,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textSecondary)),
                  ]),
                ]),
              ),
          ],
        ),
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
          padding: const EdgeInsets.fromLTRB(6, 7, 6, 7),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: mine
                  ? const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)]
                  : const [Colors.white, Color(0xFFF0F7F2)],
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
                color: mine
                    ? AppColors.goldMain.withValues(alpha: 0.85)
                    : AppColors.emeraldMain.withValues(alpha: 0.16),
                width: mine ? 1.4 : 1),
            boxShadow: [
              BoxShadow(
                  color: AppColors.emeraldDeep.withValues(alpha: 0.07),
                  blurRadius: 10,
                  offset: const Offset(0, 4)),
            ],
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
                  border: Border.all(
                      color: (mine ? AppColors.goldMain : AppColors.emeraldMain)
                          .withValues(alpha: 0.35)),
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
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 23),
                child: Text(
                  shortSubject(r.item),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 10.8,
                      fontWeight: FontWeight.w900,
                      height: 1.15),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 17),
                child: Text(
                  mine ? 'Anda mengajar' : shortTeacher(r.item),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 8.7,
                      fontWeight: FontWeight.w700,
                      height: 1.15),
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 20,
                height: 2,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    Color(0x00F59E0B),
                    AppColors.goldMain,
                    Color(0x00F59E0B),
                  ]),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.schedule_rounded,
                      size: 10, color: AppColors.goldDark),
                  const SizedBox(width: 3),
                  Text(
                    'Jam ke-$periods • ${r.item['start_time'] ?? ''}–${r.item['end_time'] ?? ''}',
                    maxLines: 1,
                    style: const TextStyle(
                        color: AppColors.emeraldDeep,
                        fontSize: 8.4,
                        fontWeight: FontWeight.w900),
                  ),
                ]),
              ),
              const SizedBox(height: 5),
              if (progress != null)
                Stack(children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: progress,
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [
                          AppColors.emeraldMain,
                          Color(0xFF34D399),
                          AppColors.goldMain,
                        ]),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ]),
              if (progress != null) const SizedBox(height: 5),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: r.status == 'Berlangsung'
                      ? const Color(0xFFFEF2F2)
                      : AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: (r.status == 'Berlangsung'
                              ? const Color(0xFFF87171)
                              : AppColors.goldMain)
                          .withValues(alpha: 0.35)),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (r.status == 'Berlangsung')
                      const _PulseDot()
                    else
                      const Icon(Icons.circle,
                          size: 6, color: AppColors.goldDark),
                    const SizedBox(width: 4),
                    Text(
                      r.status,
                      maxLines: 1,
                      style: TextStyle(
                          color: r.status == 'Berlangsung'
                              ? const Color(0xFFB91C1C)
                              : AppColors.goldDark,
                          fontSize: 8.3,
                          fontWeight: FontWeight.w900),
                    ),
                  if (mine) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [AppColors.goldLight, AppColors.goldMain]),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text('Anda',
                          style: TextStyle(
                              color: AppColors.emeraldDark,
                              fontSize: 7.6,
                              fontWeight: FontWeight.w900)),
                    ),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // Live Jadwal soft premium: mint-krem terang, aksen emas
      // tipis, titik LIVE berdenyut tenang hanya saat pelajaran
      // benar-benar berlangsung. Teks gelap jelas, tidak norak.
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFEF9),
              Color(0xFFEFF7F1),
              Color(0xFFFFFAEC),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.goldMain.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
                color: AppColors.emeraldDeep.withValues(alpha: 0.13),
                blurRadius: 18,
                offset: const Offset(0, 6)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (anyCurrent) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: const Color(0xFFF87171)
                                .withValues(alpha: 0.45)),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        _PulseDot(),
                        SizedBox(width: 5),
                        Text(
                          'LIVE',
                          style: TextStyle(
                              color: Color(0xFFB91C1C),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        summary,
                        maxLines: 1,
                        style: const TextStyle(
                            color: AppColors.emeraldDark,
                            fontSize: 10.6,
                            fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: AppColors.goldMain.withValues(alpha: 0.45)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.schedule_rounded,
                          size: 11, color: AppColors.goldDark),
                      const SizedBox(width: 4),
                      Text(
                        clock,
                        style: const TextStyle(
                            color: AppColors.emeraldDeep,
                            fontSize: 9.8,
                            fontWeight: FontWeight.w900),
                      ),
                    ]),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                height: 1.2,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Color(0x00F59E0B),
                    AppColors.goldMain,
                    Color(0x00F59E0B),
                  ]),
                ),
              ),
              const SizedBox(height: 6),
              if (!_liveLoaded)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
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
                          if (r > 0) const SizedBox(width: 6),
                          SizedBox(width: 108, child: liveColumn(rows[r], r)),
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
                        if (r > 0) const SizedBox(width: 6),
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
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFEF4444),
            boxShadow: [
              BoxShadow(
                  color: const Color(0xFFEF4444)
                      .withValues(alpha: 0.15 + 0.30 * v),
                  blurRadius: 3 + 4 * v,
                  spreadRadius: 0.5 + 1.2 * v),
            ],
          ),
        );
      },
    );
  }
}

/// Pola garis geometri Islami di background header guru:
/// ubin khatam (segi delapan + dua persegi bersilang) digambar
/// garis saja, sangat tipis dan samar, berskala besar dan
/// teratur agar elegan premium, tidak norak, teks tetap jelas.
class _HeaderIslamicLinesPainter extends CustomPainter {
  const _HeaderIslamicLinesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const tile = 88.0;
    const rOuter = 31.0; // segi delapan luar
    const rStar = 21.0; // dua persegi bersilang di dalam
    const diag = 0.7071;

    // Memudar halus ke kiri agar area foto/nama tetap tenang,
    // sedikit lebih terlihat di kanan sebagai aksen elegan.
    Paint linePaint(double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = LinearGradient(colors: [
        AppColors.goldLight.withValues(alpha: 0.06),
        AppColors.goldLight.withValues(alpha: 0.13),
        AppColors.goldLight.withValues(alpha: 0.19),
      ]).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final outerPaint = linePaint(1.0);
    final innerPaint = linePaint(0.7);

    Path polygon(Offset c, double r, List<Offset> unit) {
      final path = Path();
      for (var i = 0; i < unit.length; i++) {
        final p = Offset(c.dx + unit[i].dx * r, c.dy + unit[i].dy * r);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      return path..close();
    }

    const octagon = [
      Offset(1, 0),
      Offset(diag, diag),
      Offset(0, 1),
      Offset(-diag, diag),
      Offset(-1, 0),
      Offset(-diag, -diag),
      Offset(0, -1),
      Offset(diag, -diag),
    ];
    const squareA = [
      Offset(diag, diag),
      Offset(-diag, diag),
      Offset(-diag, -diag),
      Offset(diag, -diag),
    ];
    const squareB = [
      Offset(1, 0),
      Offset(0, 1),
      Offset(-1, 0),
      Offset(0, -1),
    ];

    var row = 0;
    for (var y = -tile / 2; y < size.height + tile; y += tile, row++) {
      final xOffset = row.isOdd ? tile / 2 : 0.0;
      for (var x = -tile / 2 + xOffset; x < size.width + tile; x += tile) {
        final c = Offset(x, y);
        canvas.drawPath(polygon(c, rOuter, octagon), outerPaint);
        canvas.drawPath(polygon(c, rStar, squareA), innerPaint);
        canvas.drawPath(polygon(c, rStar, squareB), innerPaint);
        // Garis penghubung tipis antar-ubin: kesan girih teratur.
        canvas.drawLine(Offset(x + rOuter, y),
            Offset(x + tile - rOuter, y), innerPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Jalur tepi bawah header berbentuk kubah masjid:
/// sisi kiri/kanan lebih tinggi, tengah menonjol turun halus
/// dengan puncak kubah yang lembut di tengah. Simetris,
/// elegan, tidak kaku. [inset] menggeser jalur ke atas
/// untuk garis emas pendamping; [closeTop] menutup jalur
/// menjadi bentuk penuh untuk clip header.
Path _headerDomePath(Size size,
    {double inset = 0, bool closeTop = false}) {
  const dome = 24.0;
  final w = size.width;
  final sideY = size.height - dome - inset;
  final centerY = size.height - inset;
  final path = Path();
  if (closeTop) {
    path
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, sideY);
  } else {
    path.moveTo(0, sideY);
  }
  if (closeTop) {
    // Dari kanan menuju tengah lalu kiri (arah berlawanan).
    path
      ..cubicTo(w * 0.90, centerY - 4, w * 0.66, centerY, w / 2, centerY)
      ..cubicTo(w * 0.34, centerY, w * 0.10, centerY - 4, 0, sideY)
      ..close();
  } else {
    path
      ..cubicTo(w * 0.10, centerY - 4, w * 0.34, centerY, w / 2, centerY)
      ..cubicTo(w * 0.66, centerY, w * 0.90, centerY - 4, w, sideY);
  }
  return path;
}

/// Clip header guru mengikuti lengkung kubah masjid.
class _HeaderDomeClipper extends CustomClipper<Path> {
  const _HeaderDomeClipper();

  @override
  Path getClip(Size size) => _headerDomePath(size, closeTop: true);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Garis emas ganda mengikuti lengkung kubah persis:
/// garis utama di tepi kubah, garis pendamping tipis samar
/// di atasnya. Statis, rapi, premium modern.
class _HeaderGoldCurvePainter extends CustomPainter {
  const _HeaderGoldCurvePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final mainPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(colors: [
        Color(0x00C9A227),
        AppColors.goldMain,
        AppColors.goldLight,
        AppColors.goldMain,
        Color(0x00C9A227),
      ]).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(_headerDomePath(size, inset: 1.4), mainPaint);

    final thinPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(colors: [
        AppColors.goldLight.withValues(alpha: 0),
        AppColors.goldLight.withValues(alpha: 0.55),
        AppColors.goldLight.withValues(alpha: 0),
      ]).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(_headerDomePath(size, inset: 6.5), thinPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
