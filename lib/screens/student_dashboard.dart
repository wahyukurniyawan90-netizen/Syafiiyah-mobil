part of 'home_dashboard_screen.dart';

extension _StudentView on _HomeDashboardScreenState {
  Map<String, dynamic> _asMap(dynamic raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

  String _firstText(
      Map<String, dynamic> item, List<String> keys, String fallback) {
    for (final k in keys) {
      final v = stripHtmlInline(item[k]);
      if (v.isNotEmpty) return v;
    }
    return fallback;
  }

  DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString().replaceFirst(' ', 'T'));
  }

  String _fmtDate(DateTime d) =>
      DateFormat('EEE, d MMM yyyy', 'id_ID').format(d);

  /// Item terdekat tanggalnya (yang belum lewat didahulukan).
  Map<String, dynamic>? _nearest(List<dynamic> items, List<String> dateKeys) {
    if (items.isEmpty) return null;
    final now = DateTime.now();
    Map<String, dynamic>? best;
    DateTime? bestDate;
    for (final raw in items) {
      final item = _asMap(raw);
      DateTime? date;
      for (final k in dateKeys) {
        date = _parseDate(item[k]);
        if (date != null) break;
      }
      if (best == null) {
        best = item;
        bestDate = date;
        continue;
      }
      if (date == null) continue;
      if (bestDate == null) {
        best = item;
        bestDate = date;
        continue;
      }
      final dateFuture = !date.isBefore(now);
      final bestFuture = !bestDate.isBefore(now);
      if (dateFuture && !bestFuture) {
        best = item;
        bestDate = date;
      } else if (dateFuture == bestFuture &&
          (dateFuture ? date.isBefore(bestDate) : date.isAfter(bestDate))) {
        best = item;
        bestDate = date;
      }
    }
    return best;
  }

  DateTime? _itemDate(Map<String, dynamic> item, List<String> keys) {
    for (final k in keys) {
      final d = _parseDate(item[k]);
      if (d != null) return d;
    }
    return null;
  }

  Widget _sectionHeader(String title, {VoidCallback? onSeeAll}) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: context.premium.onSurface,
            ),
          ),
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text(
              'Lihat Semua',
              style: TextStyle(
                fontSize: 10.6,
                fontWeight: FontWeight.w800,
                color: AppColors.emeraldMain,
              ),
            ),
          ),
      ],
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding: padding ?? const EdgeInsets.all(9),
      decoration: context.premium.cardDecoration(radius: 18),
      child: child,
    );
  }

  Widget _buildStudentDashboard() {
    final period = _asMap(_dashboard['period']);
    final counts = _asMap(_dashboard['counts']);
    final rawName =
        (_dashboard['student_name'] ?? _user['name'] ?? 'Santri').toString();
    final name = rawName.isEmpty ? 'Santri' : dedupeRepeatedName(rawName);
    final className = (_dashboard['class_name'] ?? '').toString();
    final nisn =
        (_dashboard['nisn'] ?? _dashboard['nis'] ?? _user['username'] ?? '')
            .toString();
    final photoUrl = (_user['photo_url'] ?? '').toString();
    final tp = (period['tp'] ?? '').toString();
    final smt = (period['smt'] ?? period['semester'] ?? '').toString();

    return ListView(
      // Selalu bisa ditarik agar RefreshIndicator bekerja walau isi pendek.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 110),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _studentHeader(
                  name: name,
                  className: className,
                  nisn: nisn,
                  photoUrl: photoUrl,
                  tp: tp,
                  smt: smt,
                ),
                if (_error != null) _errorBanner(_error!),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppResponsive.horizontalPadding(context),
                    2,
                    AppResponsive.horizontalPadding(context),
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Strip Semangat Belajar mengisi gap di bawah header.
                      _semangatStripForRole(),
                      const SizedBox(height: 8),
                      _smartToolsRow(),
                      const SizedBox(height: 9),
                      _todayCard(),
                      const SizedBox(height: 9),
                      _attentionCard(),
                      const SizedBox(height: 9),
                      _layananAkademik(counts),
                      // Menu otomatis OSIS: hanya siswa berpenanda
                      // OSIS yang melihat kartu ini (hak tambah
                      // mengikuti jabatan, OsisPolicy).
                      if (ApiClient.instance.canAccessOsis) ...[
                        const SizedBox(height: 9),
                        OsisCard(
                          user: _user,
                          role: ApiClient.instance.currentRole,
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => const OsisScreen())),
                        ),
                      ],
                      const SizedBox(height: 9),
                      // Semua siswa boleh kirim aspirasi OSIS.
                      PressableScale(
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => OsisExpansionScreen(
                                          onCreate: (m, b) => ApiClient
                                              .instance
                                              .createOsisExpansionItem(m, b),
                                          onAction: (m, id, b) => ApiClient
                                              .instance
                                              .actOsisExpansionItem(m, id, b),
                                        ))),
                            child: Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [
                                  Color(0xFF4C1D95),
                                  Color(0xFF7C3AED),
                                  Color(0xFFBE185D)
                                ]),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Row(children: [
                                Icon(Icons.campaign_rounded,
                                    color: Colors.white, size: 26),
                                SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('Kirim Aspirasi OSIS',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w900)),
                                        Text(
                                            'Sampaikan usulanmu, boleh anonim. Pengurus OSIS yang menindaklanjuti.',
                                            style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 11)),
                                      ]),
                                ),
                                Icon(Icons.chevron_right_rounded,
                                    color: Colors.white),
                              ]),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 9),
                      _announcementCard(),
                      const SizedBox(height: 9),
                      _attendanceGradeRow(),
                      const SizedBox(height: 9),
                      _materialsCard(),
                      const SizedBox(height: 9),
                      _aiSmallCard(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _studentHeader({
    required String name,
    required String className,
    required String nisn,
    required String photoUrl,
    required String tp,
    required String smt,
  }) {
    // Header v5: dua baris, sedikit lebih lega dari v4 (identitas, lalu info +
    // tombol kartu sejajar) agar tidak memanjang ke bawah, tetap premium.
    final infoTop = nisn.isEmpty ? '-' : nisn;
    final infoBottom = [
      if (tp.isNotEmpty) 'TA $tp',
      if (smt.isNotEmpty) 'Semester ${smt.split(' ').first}',
    ].join('  \u2022  ');
    return ClipPath(
      clipper: IslamicHeaderClipper(),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.emeraldDark,
              AppColors.emeraldDeep,
              AppColors.emeraldMain,
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: Stack(
          children: [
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
            const Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _HeaderOrnamentPainter()),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 12,
                16,
                16,
              ),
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
                    // Baris 1 rapat: foto | sapaan + nama + chip kelas | lonceng.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Semantics(
                          button: true,
                          label: 'Kartu pelajar digital',
                          child: InkWell(
                            onTap: () => DigitalCardModal.show(context),
                            borderRadius: BorderRadius.circular(28),
                            child:
                                _avatarWidget(photoUrl, name: name, size: 50),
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
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w900,
                                        height: 1.15,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                  if (className.isNotEmpty) ...[
                                    const SizedBox(width: 10),
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 3.5,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              AppColors.goldLight,
                                              AppColors.goldMain,
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(18),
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
                                          AppResponsive.isCompact(context)
                                              ? className
                                              : 'SANTRI \u2022 $className',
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
                                ],
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: 40,
                                height: 3,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      AppColors.goldMain,
                                      AppColors.goldLight,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(3),
                                ),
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
                              if (_announcements.isNotEmpty ||
                                  _agenda.isNotEmpty)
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
                    const SizedBox(height: 9),
                    // Baris 2: panel info + tombol kartu. Layar sempit
                    // (<360dp) bertumpuk agar tidak sempit/terpotong.
                    LayoutBuilder(
                      builder: (context, constraints) {
                        // Anti-overflow (foto HP Sandi 2026-12-18:
                        // overflow bawah 1.00px): JANGAN tinggi tetap
                        // pas-pasan. Tinggi minimum 58 + padding lega,
                        // panel tumbuh mengikuti huruf HP.
                        final infoPanel = Container(
                          constraints: const BoxConstraints(minHeight: 58),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 9),
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color:
                                  AppColors.goldLight.withValues(alpha: 0.38),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'NIS / ID',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.goldLight
                                      .withValues(alpha: 0.9),
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.7,
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                infoBottom.isEmpty
                                    ? infoTop
                                    : '$infoTop  \u2022  $infoBottom',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.3,
                                  fontWeight: FontWeight.w800,
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        );
                        final cardButton = Semantics(
                          button: true,
                          label: 'Buka kartu pelajar',
                          child: InkWell(
                            onTap: () => DigitalCardModal.show(context),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 58),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 9),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.goldLight,
                                    AppColors.goldMain,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.goldMain
                                        .withValues(alpha: 0.38),
                                    blurRadius: 9,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.badge_rounded,
                                    size: 20,
                                    color: AppColors.emeraldDark,
                                  ),
                                  SizedBox(width: 7),
                                  Flexible(
                                    child: Text(
                                      'Kartu Pelajar',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.emeraldDark,
                                        fontSize: 11.8,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                        if (constraints.maxWidth < 360) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              infoPanel,
                              const SizedBox(height: 8),
                              cardButton,
                            ],
                          );
                        }
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: infoPanel),
                              const SizedBox(width: 10),
                              cardButton,
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerGlow(double size, Color color, double alpha) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _todayCard() {
    final items = _todaySchedule.map(_asMap).toList()
      ..sort(
        (a, b) =>
            (a['start_time'] ?? a['jam_mulai'] ?? '').toString().compareTo(
                  (b['start_time'] ?? b['jam_mulai'] ?? '').toString(),
                ),
      );
    final now = DateTime.now();
    Map<String, dynamic>? current;
    Map<String, dynamic>? next;
    for (final item in items) {
      final start = _parseTimeToday(item['start_time'] ?? item['jam_mulai']);
      final end = _parseTimeToday(item['end_time'] ?? item['jam_selesai']);
      if (start == null) continue;
      if (end != null && !now.isBefore(start) && now.isBefore(end)) {
        current = item;
      } else if (now.isBefore(start) && next == null) {
        next = item;
      }
    }
    final highlight =
        current ?? next ?? (items.isNotEmpty ? items.first : null);
    final dayName = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.premium.softGreen,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.today_rounded,
                  color: AppColors.emeraldDeep,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HARI INI',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                        color: AppColors.goldDark,
                      ),
                    ),
                    Text(
                      dayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.8,
                        fontWeight: FontWeight.w800,
                        color: context.premium.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: widget.onOpenScheduleTab,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text(
                  'Jadwal',
                  style: TextStyle(
                    fontSize: 10.6,
                    fontWeight: FontWeight.w800,
                    color: AppColors.emeraldMain,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading)
            const ShimmerBox(width: double.infinity, height: 56, radius: 14)
          else if (highlight == null)
            Text(
              'Tidak ada jadwal KBM hari ini. Selamat beristirahat dan tetap semangat belajar.',
              style: TextStyle(
                fontSize: 11.3,
                color: context.premium.muted,
                height: 1.4,
              ),
            )
          else
            InkWell(
              onTap: widget.onOpenScheduleTab,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: context.premium.softGreen,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            current != null
                                ? 'Sedang berlangsung'
                                : next != null
                                    ? 'Pelajaran berikutnya'
                                    : 'Pelajaran hari ini',
                            style: const TextStyle(
                              fontSize: 9.8,
                              fontWeight: FontWeight.w800,
                              color: AppColors.emeraldMain,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.premium.chipBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.goldMain),
                          ),
                          child: Text(
                            _timeRange(highlight),
                            style: TextStyle(
                              fontSize: 9.8,
                              fontWeight: FontWeight.w900,
                              color: context.premium.chipFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      (highlight['nama_mapel'] ??
                              highlight['subject_name'] ??
                              'Mata Pelajaran')
                          .toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        height: 1.25,
                        color: context.premium.onSurface,
                      ),
                    ),
                    if ((highlight['nama_guru'] ??
                            highlight['teacher_name'] ??
                            '')
                        .toString()
                        .isNotEmpty)
                      Text(
                        (highlight['nama_guru'] ?? highlight['teacher_name'])
                            .toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.3,
                          color: context.premium.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (!_loading && items.isNotEmpty) ...[
            const SizedBox(height: 10),
            _todayProgress(items, now),
          ],
        ],
      ),
    );
  }

  /// Garis kemajuan pelajaran hari ini dari jam asli jadwal vs jam sekarang.
  Widget _todayProgress(List<Map<String, dynamic>> items, DateTime now) {
    var done = 0;
    int? currentIndex;
    double currentFraction = 0;
    for (var i = 0; i < items.length; i++) {
      final start =
          _parseTimeToday(items[i]['start_time'] ?? items[i]['jam_mulai']);
      final end =
          _parseTimeToday(items[i]['end_time'] ?? items[i]['jam_selesai']);
      if (end != null && !now.isBefore(end)) {
        done++;
      } else if (start != null &&
          end != null &&
          !now.isBefore(start) &&
          now.isBefore(end)) {
        currentIndex = i;
        final total = end.difference(start).inSeconds;
        currentFraction = total > 0
            ? (now.difference(start).inSeconds / total).clamp(0.0, 1.0)
            : 0;
      }
    }
    final total = items.length;
    final fraction =
        ((done + (currentIndex != null ? currentFraction : 0)) / total)
            .clamp(0.0, 1.0);
    final percent = (fraction * 100).round();
    final String label;
    if (done >= total) {
      label = 'Semua $total pelajaran hari ini selesai';
    } else if (currentIndex != null) {
      label =
          'Pelajaran ke-${currentIndex + 1} dari $total \u2022 $done selesai';
    } else if (done == 0) {
      label = 'Belum mulai \u2022 0 dari $total pelajaran selesai';
    } else {
      label = 'Jeda \u2022 $done dari $total pelajaran selesai';
    }
    return Semantics(
      label: '$label, $percent persen',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.1,
                    fontWeight: FontWeight.w800,
                    color: AppColors.emeraldDeep,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 10.1,
                  fontWeight: FontWeight.w900,
                  color: AppColors.goldDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(height: 8, color: AppColors.emeraldSoft),
                FractionallySizedBox(
                  widthFactor: fraction == 0 ? 0.001 : fraction,
                  child: Container(
                    height: 8,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.goldMain, AppColors.emeraldMain],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ketuk kartu untuk melihat jadwal lengkap.',
            style: TextStyle(fontSize: 9.8, color: context.premium.muted),
          ),
        ],
      ),
    );
  }

  /// Hitung mundur tanggal (ujian/tugas): hari ini, besok, X hari lagi,
  /// atau jujur "sudah lewat" bila tanggalnya lampau.
  String? _countdownLabel(DateTime? date) {
    if (date == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    if (diff > 1) return '$diff hari lagi';
    if (diff == -1) return 'Sudah lewat kemarin';
    return 'Sudah lewat ${-diff} hari';
  }

  DateTime? _parseTimeToday(dynamic v) {
    if (v == null) return null;
    final parts = v.toString().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, h, m);
  }

  String _timeRange(Map<String, dynamic> item) {
    final start = (item['start_time'] ?? item['jam_mulai'] ?? '').toString();
    final end = (item['end_time'] ?? item['jam_selesai'] ?? '').toString();
    String trim(String t) => t.length >= 5 ? t.substring(0, 5) : t;
    if (start.isEmpty) return 'Jam ke-${item['jam_ke'] ?? '-'}';
    return end.isEmpty ? trim(start) : '${trim(start)}–${trim(end)}';
  }

  Widget _attentionCard() {
    const taskDateKeys = [
      'deadline',
      'due_date',
      'tanggal_selesai',
      'tenggat',
      'batas_waktu',
      'end_at',
      'tanggal',
    ];
    const examDateKeys = [
      'tanggal',
      'start_at',
      'tgl_mulai',
      'jadwal',
      'exam_date',
    ];
    final openTasks = _tasks.where((raw) {
      final t = _asMap(raw);
      final st = (t['status'] ?? t['submission_status'] ?? '')
          .toString()
          .toLowerCase();
      if (st.contains('kumpul') ||
          st.contains('submit') ||
          st.contains('dinilai') ||
          st.contains('graded') ||
          st.contains('selesai') ||
          st.contains('done')) return false;
      final d = _itemDate(t, taskDateKeys);
      if (d != null) {
        final now = DateTime.now();
        if (DateTime(d.year, d.month, d.day)
            .isBefore(DateTime(now.year, now.month, now.day))) return false;
      }
      return true;
    }).toList();
    final task = _nearest(openTasks, taskDateKeys);
    var exam = _nearest(_exams, examDateKeys);
    // Ujian yang tanggalnya sudah lampau bukan "perlu perhatian".
    final examDate = exam == null ? null : _itemDate(exam, examDateKeys);
    if (examDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      if (DateTime(examDate.year, examDate.month, examDate.day)
          .isBefore(today)) {
        exam = null;
      }
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Perlu Perhatian'),
          const SizedBox(height: 4),
          if (_loading)
            const ShimmerBox(width: double.infinity, height: 56, radius: 14)
          else if (task == null && exam == null)
            Text(
              'Tidak ada tugas atau ujian mendatang. Bagus, pertahankan!',
              style: TextStyle(fontSize: 11.3, color: context.premium.muted),
            )
          else ...[
            if (task != null)
              _attentionTile(
                icon: Icons.assignment_rounded,
                accent: const Color(0xFFD97706),
                bg: const Color(0xFFFFFBEB),
                tag: 'TUGAS TERDEKAT',
                title: _firstText(
                    task, ['title', 'judul_materi', 'nama_mapel'], 'Tugas'),
                subtitle: _subtitleWithDate(task, taskDateKeys, 'Tenggat'),
                countdown: _countdownLabel(_itemDate(task, taskDateKeys)),
                onTap: () =>
                    _openModule(AcademicModuleType.tasks, 'Tugas & PR'),
              ),
            if (task != null && exam != null) const SizedBox(height: 7),
            if (exam != null)
              _attentionTile(
                icon: Icons.computer_rounded,
                accent: const Color(0xFF2563EB),
                bg: const Color(0xFFEFF6FF),
                tag: 'UJIAN TERDEKAT',
                title: _firstText(exam, ['title', 'nama_mapel'], 'Ujian CBT'),
                subtitle: _subtitleWithDate(exam, examDateKeys, 'Jadwal'),
                countdown: _countdownLabel(_itemDate(exam, examDateKeys)),
                onTap: () => _openModule(AcademicModuleType.exams, 'Ujian CBT'),
              ),
          ],
        ],
      ),
    );
  }

  String _subtitleWithDate(
    Map<String, dynamic> item,
    List<String> dateKeys,
    String dateLabel,
  ) {
    final parts = <String>[];
    final mapel = (item['nama_mapel'] ?? '').toString();
    final title = _firstText(item, ['title', 'judul_materi', 'nama_mapel'], '');
    if (mapel.isNotEmpty && mapel != title) parts.add(mapel);
    final date = _itemDate(item, dateKeys);
    if (date != null) parts.add('$dateLabel: ${_fmtDate(date)}');
    final status = (item['status_ujian'] ?? item['status'] ?? '').toString();
    if (status.isNotEmpty) parts.add(status);
    return parts.isEmpty ? 'Ketuk untuk detail' : parts.join(' • ');
  }

  Widget _attentionTile({
    required IconData icon,
    required Color accent,
    required Color bg,
    required String tag,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? countdown,
  }) {
    final past = countdown != null && countdown.startsWith('Sudah lewat');
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: context.premium.surface,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppColors.goldLight),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tag,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: accent,
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.8,
                      fontWeight: FontWeight.w800,
                      color: context.premium.onSurface,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.1,
                      color: context.premium.muted,
                    ),
                  ),
                  if (countdown != null) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: past ? context.premium.softGold : context.premium.chipBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: (past ? const Color(0xFFDC2626) : accent)
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 13,
                              color: past ? const Color(0xFFDC2626) : accent,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                countdown,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9.8,
                                  fontWeight: FontWeight.w900,
                                  color:
                                      past ? const Color(0xFFDC2626) : accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: accent, size: 20),
          ],
        ),
      ),
    );
  }

  /// Layanan Akademik: grid menu utama siswa (menggantikan menu cepat 4
  /// agar tidak dobel). Setiap menu membuka halaman/fitur asli yang ada.
  Widget _layananAkademik(Map<String, dynamic> counts) {
    int n(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    Widget item(
      IconData icon,
      String label,
      String sub,
      List<Color> gradient,
      VoidCallback onTap, {
      int badge = 0,
    }) {
      return _PressScale(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 3),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                gradient.last.withValues(alpha: 0.10),
                gradient.first.withValues(alpha: 0.16),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: gradient.first.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: gradient.first.withValues(alpha: 0.14),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: gradient,
                      ),
                      // Squircle: lengkung besar tidak kaku.
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: gradient.first.withValues(alpha: 0.45),
                          blurRadius: 9,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: 18),
                  ),
                  if (badge > 0)
                    Positioned(
                      top: -6,
                      right: -8,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 19),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.goldMain, Color(0xFFEA580C)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white, width: 1.4),
                        ),
                        child: Text(
                          badge > 99 ? '99+' : '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(10.1) * 1.2 * 2,
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.1,
                    height: 1.2,
                    fontWeight: FontWeight.w900,
                    color: context.premium.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.3,
                  color: context.premium.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final items = <Widget>[
      item(
        Icons.computer_rounded,
        'Ujian CBT',
        '${_exams.length} ujian',
        const [Color(0xFF2563EB), Color(0xFF38BDF8)],
        () => _openModule(AcademicModuleType.exams, 'Ujian CBT'),
        badge: _exams.length,
      ),
      item(
        Icons.auto_stories_rounded,
        'Materi Ajar',
        '${counts['materials'] ?? _materials.length} materi',
        const [Color(0xFF7C3AED), Color(0xFFC084FC)],
        () => _openModule(AcademicModuleType.materials, 'Materi Ajar'),
        badge: n(counts['materials'] ?? _materials.length),
      ),
      item(
        Icons.assignment_rounded,
        'Tugas PR',
        '${counts['tasks'] ?? _tasks.length} tugas',
        const [Color(0xFFD97706), AppColors.goldMain],
        () => _openModule(AcademicModuleType.tasks, 'Tugas & PR'),
        badge: n(counts['tasks'] ?? _tasks.length),
      ),
      item(
        Icons.stars_rounded,
        'Nilai Raport',
        '${counts['grades'] ?? _grades.length} nilai',
        const [AppColors.emeraldMain, AppColors.emeraldLight],
        () => _openModule(AcademicModuleType.grades, 'Nilai Raport'),
        badge: n(counts['grades'] ?? _grades.length),
      ),
      item(
        Icons.calendar_month_rounded,
        'Jadwal Pelajaran',
        '${_todaySchedule.length} pelajaran',
        const [Color(0xFF0F766E), Color(0xFF2DD4BF)],
        widget.onOpenScheduleTab,
        badge: _todaySchedule.length,
      ),
      item(
        Icons.fact_check_rounded,
        'Presensi',
        'rekap hadir',
        const [AppColors.emeraldDeep, Color(0xFF34D399)],
        () => _openModule(AcademicModuleType.attendance, 'Kehadiran Saya'),
      ),
      item(
        Icons.folder_open_rounded,
        'Dokumen',
        'berkas siswa',
        const [Color(0xFFB45309), Color(0xFFFBBF24)],
        () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const DocumentsScreen()),
        ),
      ),
      item(
        Icons.event_busy_rounded,
        'Perizinan',
        'izin & sakit',
        const [Color(0xFF0891B2), Color(0xFF22D3EE)],
        () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StudentPermissionsScreen()),
        ),
      ),
      item(
        Icons.bar_chart_rounded,
        'Laporan',
        'grafik belajar',
        const [Color(0xFFBE185D), Color(0xFFF472B6)],
        () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LearningReportScreen()),
        ),
      ),
    ];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader('Layanan Akademik'),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              // HP kecil 3 kolom, umum/besar 5 kolom (9 menu, tanpa SPP).
              final cols = constraints.maxWidth < 300
                  ? 3
                  : (constraints.maxWidth < 380 ? 4 : 5);
              final w = (constraints.maxWidth - 8 * (cols - 1)) / cols;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final it in items) SizedBox(width: w, child: it),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _announcementCard() {
    final combined = <Map<String, dynamic>>[
      for (final raw in _announcements)
        {
          ..._asMap(raw),
          '_kind': (_asMap(raw)['category'] ?? '').toString() == 'berita'
              ? 'Berita'
              : 'Pengumuman'
        },
      for (final raw in upcomingAgenda(_agenda)) {...raw, '_kind': 'Agenda'},
    ];
    final now = DateTime.now();
    combined.sort((a, b) {
      final da = _itemDate(a, [
        'start_at',
        'tanggal',
        'date',
        'start_date',
        'tgl',
        'event_date',
        'published_at',
        'created_at'
      ]);
      final db = _itemDate(b, [
        'start_at',
        'tanggal',
        'date',
        'start_date',
        'tgl',
        'event_date',
        'published_at',
        'created_at'
      ]);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      final aFuture = !da.isBefore(now);
      final bFuture = !db.isBefore(now);
      if (aFuture != bFuture) return aFuture ? -1 : 1;
      return aFuture ? da.compareTo(db) : db.compareTo(da);
    });
    final latest = combined.take(2).toList();

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'Pengumuman & Agenda',
            onSeeAll: widget.onOpenNotificationsTab,
          ),
          const SizedBox(height: 4),
          if (_loading)
            const ShimmerBox(width: double.infinity, height: 52, radius: 14)
          else if (latest.isEmpty)
            Text(
              'Belum ada pengumuman atau agenda terbaru.',
              style: TextStyle(fontSize: 11.3, color: context.premium.muted),
            )
          else
            for (var i = 0; i < latest.length; i++) ...[
              if (i > 0) const Divider(height: 18),
              InkWell(
                onTap: widget.onOpenNotificationsTab,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: context.premium.softGold,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          latest[i]['_kind'] == 'Agenda'
                              ? Icons.event_note_rounded
                              : Icons.campaign_rounded,
                          color: AppColors.goldDark,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cleanField(
                                  latest[i], ['title', 'judul'], 'Informasi'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.8,
                                fontWeight: FontWeight.w800,
                                color: context.premium.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                latest[i]['_kind'].toString(),
                                if (_itemDate(latest[i], [
                                          'start_at',
                                          'tanggal',
                                          'date',
                                          'start_date',
                                          'tgl',
                                          'event_date',
                                          'published_at',
                                          'created_at',
                                        ]) !=
                                        null &&
                                    _itemDate(latest[i], [
                                      'start_at',
                                      'tanggal',
                                      'date',
                                      'start_date',
                                      'tgl',
                                      'event_date',
                                      'published_at',
                                      'created_at',
                                    ])!
                                        .isBefore(DateTime(
                                            now.year, now.month, now.day)))
                                  '',
                                if (_itemDate(latest[i], [
                                      'published_at',
                                      'start_at',
                                      'created_at',
                                    ]) !=
                                    null)
                                  _fmtDate(
                                    _itemDate(latest[i], [
                                      'published_at',
                                      'start_at',
                                      'created_at',
                                    ])!,
                                  ),
                                if (cleanField(latest[i], ['location'])
                                    .isNotEmpty)
                                  cleanField(latest[i], ['location']),
                              ].join(' • '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.1,
                                color: context.premium.muted,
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
        ],
      ),
    );
  }

  Map<String, int>? _attendanceSummary() {
    int? readInt(Map<String, dynamic> m, List<String> keys) {
      for (final k in keys) {
        final v = m[k];
        if (v is num) return v.toInt();
        final parsed = int.tryParse((v ?? '').toString());
        if (parsed != null) return parsed;
      }
      return null;
    }

    Map<String, int>? fromMap(Map<String, dynamic> m) {
      final hadir = readInt(m, [
        'hadir',
        'present',
        'jumlah_hadir',
        'total_hadir',
      ]);
      final izin = readInt(m, ['izin', 'permit', 'jumlah_izin']);
      final sakit = readInt(m, ['sakit', 'sick', 'jumlah_sakit']);
      final alpa = readInt(m, ['alpa', 'alpha', 'absent', 'jumlah_alpa']);
      if (hadir == null && izin == null && sakit == null && alpa == null) {
        return null;
      }
      return {
        'hadir': hadir ?? 0,
        'izin': izin ?? 0,
        'sakit': sakit ?? 0,
        'alpa': alpa ?? 0,
      };
    }

    final data = _attendance;
    if (data is Map) {
      final m = _asMap(data);
      final direct = fromMap(m);
      if (direct != null) return direct;
      for (final key in ['summary', 'rekap', 'data']) {
        if (m[key] is Map) {
          final nested = fromMap(_asMap(m[key]));
          if (nested != null) return nested;
        }
      }
      // Bentuk {items: [...]} dihitung dari status tiap catatan.
      for (final key in ['items', 'records', 'logs', 'data']) {
        if (m[key] is List) return _countAttendance(m[key] as List);
      }
      return null;
    }
    if (data is List) return _countAttendance(data);
    return null;
  }

  Map<String, int>? _countAttendance(List<dynamic> items) {
    if (items.isEmpty) return null;
    var hadir = 0, izin = 0, sakit = 0, alpa = 0;
    var recognized = 0;
    for (final raw in items) {
      final item = _asMap(raw);
      final status = (item['status'] ??
              item['keterangan'] ??
              item['status_kehadiran'] ??
              '')
          .toString()
          .toLowerCase();
      if (status.contains('hadir') ||
          status == 'h' ||
          status.contains('present')) {
        hadir++;
        recognized++;
      } else if (status.contains('izin') || status == 'i') {
        izin++;
        recognized++;
      } else if (status.contains('sakit') || status == 's') {
        sakit++;
        recognized++;
      } else if (status.contains('alpa') ||
          status.contains('alpha') ||
          status == 'a') {
        alpa++;
        recognized++;
      }
    }
    if (recognized == 0) return null;
    return {'hadir': hadir, 'izin': izin, 'sakit': sakit, 'alpa': alpa};
  }

  double? _gradeAverage() {
    final values = <double>[];
    for (final raw in _grades) {
      final item = _asMap(raw);
      final v = gradeValueOf(item);
      final parsed =
          v is num ? v.toDouble() : double.tryParse((v ?? '').toString());
      if (parsed != null && parsed >= 0 && parsed <= 100) values.add(parsed);
    }
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  Widget _attendanceGradeRow() {
    final summary = _attendanceSummary();
    final average = _gradeAverage();
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 300;
        final children = <Widget>[
          Expanded(
            child: InkWell(
              onTap: () =>
                  _openModule(AcademicModuleType.attendance, 'Kehadiran Saya'),
              borderRadius: BorderRadius.circular(18),
              child: _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.fact_check_rounded,
                          size: 18,
                          color: AppColors.emeraldMain,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Kehadiran',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.3,
                              fontWeight: FontWeight.w900,
                              color: context.premium.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    if (_loading)
                      const ShimmerBox(
                        width: double.infinity,
                        height: 34,
                        radius: 10,
                      )
                    else if (summary != null)
                      Text(
                        () {
                          final total =
                              summary.values.fold<int>(0, (a, b) => a + b);
                          final pct = total == 0
                              ? 0
                              : (summary['hadir']! * 100 / total).round();
                          return 'Hadir ${summary['hadir']} ($pct%) • Izin ${summary['izin']}\nSakit ${summary['sakit']} • Alpa ${summary['alpa']}';
                        }(),
                        style: TextStyle(
                          fontSize: 11.1,
                          height: 1.45,
                          fontWeight: FontWeight.w700,
                          color: context.premium.onSurface,
                        ),
                      )
                    else
                      Text(
                        'Ketuk untuk melihat rekap kehadiran.',
                        style: TextStyle(
                          fontSize: 11.1,
                          height: 1.4,
                          color: context.premium.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () =>
                  _openModule(AcademicModuleType.grades, 'Nilai Raport'),
              borderRadius: BorderRadius.circular(18),
              child: _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.stars_rounded,
                          size: 18,
                          color: AppColors.goldDark,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Rata-rata Nilai',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.3,
                              fontWeight: FontWeight.w900,
                              color: context.premium.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    if (_loading)
                      const ShimmerBox(
                        width: double.infinity,
                        height: 34,
                        radius: 10,
                      )
                    else if (average != null)
                      Text(
                        average.toStringAsFixed(1).replaceAll('.', ','),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: AppColors.emeraldDeep,
                        ),
                      )
                    else
                      Text(
                        'Belum ada nilai. Ketuk untuk detail.',
                        style: TextStyle(
                          fontSize: 11.1,
                          height: 1.4,
                          color: context.premium.muted,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ];
        if (narrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              children[0],
              const SizedBox(height: 10),
              children[2],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        );
      },
    );
  }

  Widget _materialsCard() {
    final latest = _materials.take(2).map(_asMap).toList();
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            'Materi Terbaru',
            onSeeAll: () =>
                _openModule(AcademicModuleType.materials, 'Materi Ajar'),
          ),
          const SizedBox(height: 4),
          if (_loading)
            const ShimmerBox(width: double.infinity, height: 52, radius: 14)
          else if (latest.isEmpty)
            Text(
              'Belum ada materi ajar terbaru.',
              style: TextStyle(fontSize: 11.3, color: context.premium.muted),
            )
          else
            for (var i = 0; i < latest.length; i++) ...[
              if (i > 0) const Divider(height: 18),
              InkWell(
                onTap: () =>
                    _openModule(AcademicModuleType.materials, 'Materi Ajar'),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: context.premium.iconBox,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: AppColors.goldLight),
                        ),
                        child: Icon(
                          Icons.menu_book_rounded,
                          color: context.premium.iconFg,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              excerptAtWordBoundary(
                                  latest[i]['title'] ??
                                      latest[i]['judul_materi'] ??
                                      'Materi Ajar',
                                  maxChars: 90),
                              maxLines: 3,
                              softWrap: true,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                fontSize: 11.8,
                                fontWeight: FontWeight.w800,
                                color: context.premium.onSurface,
                              ),
                            ),
                            if (excerptAtWordBoundary(
                                    latest[i]['description'] ??
                                        latest[i]['isi_materi'] ??
                                        latest[i]['body'] ??
                                        '',
                                    maxChars: 110)
                                .isNotEmpty)
                              Text(
                                excerptAtWordBoundary(
                                    latest[i]['description'] ??
                                        latest[i]['isi_materi'] ??
                                        latest[i]['body'] ??
                                        '',
                                    maxChars: 110),
                                maxLines: 3,
                                softWrap: true,
                                overflow: TextOverflow.clip,
                                style: TextStyle(
                                  fontSize: 10.3,
                                  height: 1.35,
                                  color: context.premium.muted,
                                ),
                              ),
                            if ((latest[i]['nama_mapel'] ?? '')
                                .toString()
                                .isNotEmpty)
                              Text(
                                latest[i]['nama_mapel'].toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.1,
                                  color: context.premium.muted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _aiSmallCard() {
    return InkWell(
      onTap: () => AiAssistantSheet.show(context),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.emeraldDark, AppColors.emeraldMain],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.emeraldDark.withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.goldMain,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: AppColors.emeraldDark,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tanya Safiyah AI',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Bantu PR, rangkum materi, latihan soal CBT',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white70, fontSize: 10.1),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_rounded,
              color: AppColors.goldLight,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // ==================== GURU / PENDIDIK DASHBOARD ====================
}

/// Ornamen header siswa v3: tiga garis lengkung emas yang jelas menyapu
/// diagonal dari kanan atas, pola titik emas teratur, berlian kecil, dan
/// garis emas tipis mengikuti lengkungan tepi bawah header.
class _HeaderOrnamentPainter extends CustomPainter {
  const _HeaderOrnamentPainter();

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
