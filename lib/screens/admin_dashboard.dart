part of 'home_dashboard_screen.dart';

extension _AdminView on _HomeDashboardScreenState {
  Widget _buildAdminDashboard() {
    final counts = _dashboard['counts'] is Map
        ? Map<String, dynamic>.from(_dashboard['counts'])
        : <String, dynamic>{};
    return ResponsiveContent(
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            AppResponsive.horizontalPadding(context),
            MediaQuery.of(context).padding.top + 16,
            AppResponsive.horizontalPadding(context),
            120),
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_error != null) _errorBanner(_error!),
          Container(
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
                  'EXECUTIVE DASHBOARD',
                  style: TextStyle(
                    color: AppColors.goldLight,
                    fontSize: 10.3,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  (_user['name'] ?? 'Administrator').toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _kpiBox(
                      icon: Icons.school_rounded,
                      value: '${counts['students'] ?? '-'}',
                      label: 'Santri',
                      bg: Colors.white,
                      fg: AppColors.emeraldDeep,
                      onTap: () => _showDetails(
                          'Santri', 'students', counts['students']),
                    ),
                    const SizedBox(width: 8),
                    _kpiBox(
                      icon: Icons.badge_rounded,
                      value: '${counts['teachers'] ?? '-'}',
                      label: 'Guru',
                      bg: Colors.white,
                      fg: const Color(0xFF2563EB),
                      onTap: () =>
                          _showDetails('Guru', 'teachers', counts['teachers']),
                    ),
                    const SizedBox(width: 8),
                    _kpiBox(
                      icon: Icons.meeting_room_rounded,
                      value: '${counts['classes'] ?? '-'}',
                      label: 'Kelas',
                      bg: Colors.white,
                      fg: const Color(0xFFD97706),
                      onTap: () =>
                          _showDetails('Kelas', 'classes', counts['classes']),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Semangat Mengelola: kalimat khas admin, beda dari
          // peran lain, berganti tiap 3 jam dan tiap hari.
          _semangatStripForRole(),
        ],
      ),
    );
  }

  void _showDetails(String title, String key, dynamic total) {
    final rows = _dashboard[key];
    showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
                child: ListView(shrinkWrap: true, children: [
              ListTile(
                  title: Text(title), subtitle: Text('Total: ${total ?? "-"}')),
              if (rows is List && rows.isNotEmpty)
                for (final item in rows)
                  ListTile(
                      title: Text(item is Map
                          ? (item['name'] ??
                                  item['nama'] ??
                                  item['nama_kelas'] ??
                                  '-')
                              .toString()
                          : item.toString()))
              else
                const ListTile(
                    title: Text('Rincian belum tersedia dari server.')),
              TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _loadAll();
                  },
                  child: const Text('Perbarui data'))
            ])));
  }
}
