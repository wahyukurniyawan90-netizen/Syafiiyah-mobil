import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import 'academic_module_screen.dart';
import 'bk_records_screen.dart';
import 'api_features_screen.dart';
import 'documents_screen.dart';
import 'homeroom_parent_contacts_screen.dart';
import 'important_contacts_screen.dart';
import 'insights_screen.dart';
import 'school_calendar_screen.dart';
import 'suggestion_box_screen.dart';
import 'learning_report_screen.dart';
import 'notifications_screen.dart';
import 'osis_screen.dart';
import 'parent_dashboard_screen.dart';
import 'ppl_screen.dart';
import 'profile_screen.dart';
import 'qr_attendance_screen.dart';
import 'schedule_screen.dart';

/// Cari menu cepat untuk semua peran: ketik, ketuk, langsung terbuka.
class QuickMenuScreen extends StatefulWidget {
  const QuickMenuScreen({super.key});
  @override
  State<QuickMenuScreen> createState() => _QuickMenuScreenState();
}

class _Item {
  const _Item(this.icon, this.title, this.subtitle, this.page, {this.roles});
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget page;
  final Set<String>? roles;
}

class _QuickMenuScreenState extends State<QuickMenuScreen> {
  String _q = '';

  List<_Item> get _items {
    final api = ApiClient.instance;
    final all = <_Item>[
      const _Item(Icons.insights_rounded, 'Pusat Wawasan',
          'tugas, target, lencana, rekap per peran', InsightsScreen()),
      const _Item(Icons.calendar_month_rounded, 'Kalender Sekolah',
          'kalender agenda pengumuman ujian', SchoolCalendarScreen()),
      const _Item(Icons.markunread_mailbox_rounded, 'Kotak Saran',
          'saran masukan untuk sekolah', SuggestionBoxScreen()),
      const _Item(Icons.contact_phone_rounded, 'Kontak Penting',
          'kontak WA telepon sekolah', ImportantContactsScreen()),
      const _Item(Icons.schedule_rounded, 'Jadwal', 'jadwal pelajaran/mengajar',
          ScheduleScreen()),
      const _Item(Icons.notifications_rounded, 'Notifikasi & Pengumuman',
          'berita, agenda, pengumuman', NotificationsScreen()),
      const _Item(Icons.person_rounded, 'Profil', 'akun & pengaturan',
          ProfileScreen()),
      const _Item(Icons.assignment_rounded, 'Tugas & PR', 'tugas siswa',
          AcademicModuleScreen(type: AcademicModuleType.tasks, title: 'Tugas & PR')),
      const _Item(Icons.menu_book_rounded, 'Materi', 'materi ajar',
          AcademicModuleScreen(type: AcademicModuleType.materials, title: 'Materi')),
      const _Item(Icons.quiz_rounded, 'Ujian', 'ujian CBT',
          AcademicModuleScreen(type: AcademicModuleType.exams, title: 'Ujian')),
      const _Item(Icons.grade_rounded, 'Nilai', 'nilai siswa',
          AcademicModuleScreen(type: AcademicModuleType.grades, title: 'Nilai'),
          roles: {'siswa'}),
      const _Item(Icons.fact_check_rounded, 'Kehadiran', 'riwayat hadir',
          AcademicModuleScreen(
              type: AcademicModuleType.attendance, title: 'Kehadiran'),
          roles: {'siswa'}),
      const _Item(Icons.qr_code_scanner_rounded, 'Scan QR Presensi',
          'presensi QR', QrAttendanceScreen(), roles: {'siswa'}),
      const _Item(Icons.bar_chart_rounded, 'Laporan Pembelajaran',
          'kehadiran, nilai, tugas', LearningReportScreen(),
          roles: {'siswa'}),
      const _Item(Icons.folder_rounded, 'Dokumen', 'dokumen sekolah',
          DocumentsScreen()),
      const _Item(Icons.cast_for_education_rounded, 'Ruang Mengajar',
          'sesi & jurnal', AcademicModuleScreen(
              type: AcademicModuleType.teacherSessions, title: 'Ruang Mengajar'),
          roles: {'guru'}),
      const _Item(Icons.forward_to_inbox_rounded, 'Titip KBM',
          'delegasi mengajar', AcademicModuleScreen(
              type: AcademicModuleType.kbmDelegations, title: 'Titip KBM'),
          roles: {'guru'}),
      const _Item(Icons.bar_chart_rounded, 'Laporan Kelas',
          'nilai & kehadiran kelas', TeacherClassReportScreen(),
          roles: {'guru'}),
      const _Item(Icons.event_rounded, 'Agenda', 'agenda sekolah',
          AcademicModuleScreen(type: AcademicModuleType.agenda, title: 'Agenda')),
      const _Item(Icons.school_rounded, 'Peserta PPL', 'magang PPL', PplScreen()),
      if (api.isOsisStudent)
        const _Item(Icons.groups_rounded, 'OSIS', 'pengurus OSIS', OsisScreen()),
      if (api.canAccessBk)
        const _Item(Icons.favorite_rounded, 'Rekam Siswa Bermasalah',
            'catatan BK rahasia guru BK wali kelas', BkRecordsScreen()),
      if (api.canEditParentContact)
        const _Item(Icons.family_restroom_rounded, 'Lengkapi Data Orang Tua',
            'WA & biodata wali', HomeroomParentContactsScreen()),
      if (api.isParent)
        const _Item(Icons.child_care_rounded, 'Anak Saya',
            'ringkasan anak', ParentDashboardScreen()),
    ];
    final role = api.currentRole;
    return all.where((i) => i.roles == null || i.roles!.contains(role)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final items = _items
        .where((i) =>
            q.isEmpty ||
            i.title.toLowerCase().contains(q) ||
            i.subtitle.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Cari Menu Cepat')),
      body: ResponsiveContent(
        child: Column(children: [
          Padding(
            padding: AppResponsive.pagePadding(context, bottom: 8),
            child: TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                hintText: 'Ketik nama menu… misalnya tugas, jadwal, WA',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('Menu tidak ditemukan.'))
                : ListView.separated(
                    padding: AppResponsive.pagePadding(context, top: 2, bottom: 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 7),
                    itemBuilder: (_, i) {
                      final it = items[i];
                      return Card(
                        child: ListTile(
                          leading: Container(
                            width: 38, height: 38,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [
                                AppColors.emeraldDeep,
                                AppColors.emeraldLight,
                              ]),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(it.icon, color: Colors.white, size: 20),
                          ),
                          title: Text(it.title,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 13)),
                          subtitle: Text(it.subtitle,
                              style: const TextStyle(fontSize: 11)),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => it.page)),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}
