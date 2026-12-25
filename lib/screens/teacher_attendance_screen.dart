import 'package:flutter/material.dart';
import '../core/json_value.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';
import '../core/app_theme.dart';
import '../widgets/premium_form.dart';
import '../core/app_tour.dart';
import '../core/reminder_service.dart';
import '../widgets/menu_tour.dart';

// ============================================================
// ABSENSI GURU + POP-UP PERSIAPAN / SELESAI MENGAJAR
// Hasil simulasi guru Sandi 2026-12-23:
// sampai sekolah -> absen masuk -> kantor -> jam mengajar:
// pop-up persiapan (pertemuan terakhir, tugas, jurnal
// sebelumnya, modul ajar) tampil di dalam aplikasi saat dibuka
// / notifikasi diketuk; sesudah selesai diingatkan lagi bila
// absensi siswa / jurnal belum diisi.
// Jujur soal batas Android: pop-up di atas aplikasi lain butuh
// izin khusus "tampil di atas aplikasi lain", TIDAK dijanjikan
// di sini. Yang dibuat: notifikasi terjadwal berbunyi (sudah
// ada) membawa payload sesi; ketuk notifikasi / buka aplikasi
// -> pop-up premium ini tampil sekali per sesi per hari.
// ============================================================

bool _truthy(dynamic v) =>
    v == true ||
    (v is num && v != 0) ||
    const {'1', 'true', 'ya'}.contains('${v ?? ''}'.toLowerCase());

String _txt(Map<dynamic, dynamic> m, List<String> keys,
    [String fallback = '']) {
  for (final k in keys) {
    final v = '${m[k] ?? ''}'.trim();
    if (v.isNotEmpty && v != 'null') return v;
  }
  return fallback;
}

/// Satu sesi mengajar guru hari ini (dari /teacher/sessions).
class LessonSessionInfo {
  const LessonSessionInfo({
    required this.id,
    required this.subject,
    required this.className,
    required this.start,
    required this.end,
    required this.journalFilled,
    required this.attendanceFilled,
    this.classId = 0,
    this.subjectId = 0,
  });

  final String id;
  final String subject;
  final String className;
  final DateTime? start;
  final DateTime? end;

  /// null = belum diketahui dari data sesi (jangan dikarang).
  final bool? journalFilled;
  final bool? attendanceFilled;
  final int classId;
  final int subjectId;

  String get timeLabel {
    String hm(DateTime? d) => d == null
        ? '--:--'
        : '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    return '${hm(start)}–${hm(end)}';
  }

  static DateTime? _at(String hhmm, DateTime day) {
    final p = hhmm.split(':');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]);
    final min = int.tryParse(p[1]);
    if (h == null || min == null) return null;
    return DateTime(day.year, day.month, day.day, h, min);
  }

  static LessonSessionInfo? fromMap(Map<dynamic, dynamic> m, DateTime day) {
    final subject =
        _txt(m, ['subject_name', 'nama_mapel', 'subject'], 'Mengajar');
    if (subject.toUpperCase().contains('ISTIRAHAT') ||
        jsonBool(m['is_break'])) {
      return null;
    }
    final start = _at(_txt(m, ['start_time', 'jam_mulai', 'mulai']), day);
    final end = _at(_txt(m, ['end_time', 'jam_selesai', 'selesai']), day);
    if (start == null) return null;
    bool? flag(List<String> keys) {
      for (final k in keys) {
        if (m.containsKey(k) && m[k] != null) return _truthy(m[k]);
      }
      return null;
    }

    var journal = flag(['journal_filled', 'has_journal', 'is_journal_filled']);
    if (journal == null) {
      final j = m['journal'];
      if (j is Map && j.isNotEmpty) journal = true;
      if (j is String && j.trim().isNotEmpty) journal = true;
    }
    return LessonSessionInfo(
      id: _txt(
          m,
          ['schedule_id', 'session_id', 'id', 'id_jadwal'],
          '$subject-${_txt(m, ['class_name', 'kelas'])}-${_txt(m, [
                'start_time'
              ])}'),
      subject: subject,
      className: _txt(m, ['class_name', 'nama_kelas', 'kelas']),
      start: start,
      end: end,
      journalFilled: journal,
      attendanceFilled:
          flag(['attendance_filled', 'presensi_filled', 'has_attendance']),
      classId: int.tryParse('${m['class_id'] ?? m['id_kelas'] ?? 0}') ?? 0,
      subjectId: int.tryParse('${m['subject_id'] ?? m['id_mapel'] ?? 0}') ?? 0,
    );
  }
}

enum LessonPopupKind { prep, finished }

class LessonPopupChoice {
  const LessonPopupChoice(this.kind, this.session);
  final LessonPopupKind kind;
  final LessonSessionInfo session;
  String shownKey(String date) =>
      'lesson_popup_${kind == LessonPopupKind.prep ? 'prep' : 'done'}_${date}_${session.id}';
}

/// Pilih pop-up yang layak tampil sekarang (murni, bisa dites):
/// 1) Persiapan: sesi sedang berlangsung atau mulai <=15 menit.
/// 2) Selesai: sesi terakhir yang sudah selesai hari ini dan
///    belum diketahui lengkap (jurnal/presensi belum / belum
///    terbaca). Sesi yang sudah lengkap tidak mengganggu.
/// [shown] = kunci penanda yang sudah pernah tampil hari ini.
LessonPopupChoice? chooseLessonPopup({
  required List<LessonSessionInfo> sessions,
  required DateTime now,
  required Set<String> shown,
  required String date,
}) {
  final sorted = [...sessions]
    ..sort((a, b) => (a.start ?? now).compareTo(b.start ?? now));
  for (final s in sorted) {
    final start = s.start;
    if (start == null) continue;
    final soon = !start.isAfter(now.add(const Duration(minutes: 15)));
    final notOver = s.end == null || s.end!.isAfter(now);
    if (soon && notOver) {
      final c = LessonPopupChoice(LessonPopupKind.prep, s);
      if (!shown.contains(c.shownKey(date))) return c;
    }
  }
  LessonSessionInfo? lastEnded;
  for (final s in sorted) {
    if (s.end != null && !s.end!.isAfter(now)) lastEnded = s;
  }
  if (lastEnded != null) {
    final complete =
        lastEnded.journalFilled == true && lastEnded.attendanceFilled == true;
    if (!complete) {
      final c = LessonPopupChoice(LessonPopupKind.finished, lastEnded);
      if (!shown.contains(c.shownKey(date))) return c;
    }
  }
  return null;
}

String _dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Tampilkan pop-up persiapan/selesai bila layak, sekali per
/// sesi per hari per akun. Dipanggil Beranda guru sesudah data
/// sesi termuat (aplikasi dibuka / kembali ke Beranda) dan
/// menghormati payload notifikasi yang diketuk.
Future<void> maybeShowTeacherLessonPopup(
  BuildContext context, {
  required List<dynamic> rawSessions,
  required VoidCallback onOpenWork,
  DateTime? nowOverride,
}) async {
  final now = nowOverride ?? DateTime.now();
  final sessions = <LessonSessionInfo>[
    for (final raw in rawSessions)
      if (raw is Map && LessonSessionInfo.fromMap(raw, now) != null)
        LessonSessionInfo.fromMap(raw, now)!,
  ];
  if (sessions.isEmpty) return;
  final account = AppTour.accountKey(ApiClient.instance.currentUser);
  final prefs = await SharedPreferences.getInstance();
  final date = _dateKey(now);
  final seenPrefix = 'lesson_popup_seen_${account}_';
  final shown = <String>{
    for (final k in prefs.getKeys())
      if (k.startsWith(seenPrefix) && k.contains('_${date}_'))
        k.substring(seenPrefix.length),
  };
  // Payload notifikasi diketuk: paksa sesi itu walau sudah
  // pernah tampil (guru memang membuka dari notifikasinya).
  final payload = await ReminderService.consumePendingPayload();
  LessonPopupChoice? choice;
  if (payload != null && payload.startsWith('lesson:')) {
    final parts = payload.split(':');
    if (parts.length >= 3) {
      final kind =
          parts[2] == 'done' ? LessonPopupKind.finished : LessonPopupKind.prep;
      for (final s in sessions) {
        if (s.id == parts[1]) choice = LessonPopupChoice(kind, s);
      }
    }
  }
  choice ??=
      chooseLessonPopup(sessions: sessions, now: now, shown: shown, date: date);
  if (choice == null || !context.mounted) return;
  final picked = choice;

  // Data persiapan dari server; gagal = jujur belum terbaca,
  // pop-up tetap tampil dengan info sesi yang diketahui HP.
  Map<String, dynamic>? prep;
  try {
    prep = await ApiClient.instance.getLessonPrep(
      scheduleId: int.tryParse(picked.session.id) ?? 0,
      classId: picked.session.classId,
      subjectId: picked.session.subjectId,
    );
  } catch (_) {
    prep = null;
  }
  if (!context.mounted) return;
  // Selesai dan ternyata sudah lengkap menurut server:
  // tandai sudah tampil, tidak mengganggu.
  if (picked.kind == LessonPopupKind.finished &&
      prep != null &&
      _truthy(prep['today_journal_filled']) &&
      _truthy(prep['today_presensi_done'])) {
    await prefs.setBool(
        'lesson_popup_seen_${account}_${picked.shownKey(date)}', true);
    return;
  }
  await prefs.setBool(
      'lesson_popup_seen_${account}_${picked.shownKey(date)}', true);
  if (!context.mounted) return;
  final goWork = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => picked.kind == LessonPopupKind.prep
        ? LessonPrepDialog(session: picked.session, prep: prep, now: now)
        : FinishedLessonDialog(session: picked.session, prep: prep),
  );
  if (goWork == true) onOpenWork();
}

// ---------------- Tampilan premium rapat hijau-emas ----------------

BoxDecoration _premiumBox({double radius = 16}) => BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFEF9), Color(0xFFEFF7F1), Color(0xFFFFFAEC)],
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.goldMain.withOpacity(0.45)),
      boxShadow: const [
        BoxShadow(
            color: Color(0x14053D2E), blurRadius: 12, offset: Offset(0, 4)),
      ],
    );

Widget _statusRow(IconData icon, String label, String value,
    {bool warn = false, bool ok = false}) {
  final color = warn
      ? const Color(0xFFB45309)
      : ok
          ? AppColors.emeraldMain
          : const Color(0xFF334155);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: warn
                ? const [Color(0xFFFCD34D), Color(0xFFF59E0B)]
                : const [Color(0xFF12A37A), AppColors.emeraldDeep],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: warn
                  ? const Color(0xFFD97706).withOpacity(0.55)
                  : AppColors.goldMain.withOpacity(0.65)),
          boxShadow: [
            BoxShadow(
                color: (warn ? const Color(0xFFF59E0B) : AppColors.emeraldDeep)
                    .withOpacity(0.28),
                blurRadius: 6,
                offset: const Offset(0, 2)),
          ],
        ),
        child: Icon(icon, size: 15, color: Colors.white),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 8.8,
                  letterSpacing: 0.7,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF8A9A93))),
          const SizedBox(height: 1),
          Text(value,
              style: TextStyle(
                  fontSize: 12,
                  height: 1.22,
                  fontWeight: FontWeight.w800,
                  color: color)),
        ]),
      ),
      if (warn || ok) ...[
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: warn ? const Color(0xFFFFF3D6) : const Color(0xFFE3F4EC),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: (warn ? AppColors.goldMain : AppColors.emeraldLight)
                    .withOpacity(0.55)),
          ),
          child: Text(warn ? 'Perlu' : 'Siap',
              style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  color:
                      warn ? const Color(0xFFB45309) : AppColors.emeraldMain)),
        ),
      ],
    ]),
  );
}

/// Kepala pop-up: hijau gelap bergradasi, medali emas, cincin
/// khatam samar, chip emas hitung mundur / jam sesi.
Widget _popupHeader({
  required IconData icon,
  required String title,
  required String subtitle,
  String? badge,
}) {
  return ClipRRect(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
    child: Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF032E22), AppColors.emeraldDeep, Color(0xFF0E7A5C)],
        ),
      ),
      child: Stack(children: [
        // Cincin emas samar + titik bintang di kanan atas.
        Positioned(
          right: -34,
          top: -44,
          child: Container(
            width: 118,
            height: 118,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.goldMain.withOpacity(0.35), width: 1.4),
            ),
          ),
        ),
        Positioned(
          right: -10,
          top: -20,
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  color: AppColors.goldLight.withOpacity(0.30), width: 1.2),
            ),
          ),
        ),
        const Positioned(
          right: 18,
          top: 14,
          child: Icon(Icons.auto_awesome_rounded,
              size: 15, color: Color(0xCCFCD34D)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.55), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.goldMain.withOpacity(0.45),
                        blurRadius: 10,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: Icon(icon, size: 23, color: AppColors.emeraldDark),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 16.5,
                              height: 1.12,
                              fontWeight: FontWeight.w900,
                              color: Colors.white)),
                      const SizedBox(height: 2),
                      Text(subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11,
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withOpacity(0.82))),
                    ]),
              ),
            ]),
            if (badge != null && badge.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    Color(0xFFFDE68A),
                    Color(0xFFFBBF24),
                  ]),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                        color: AppColors.goldMain.withOpacity(0.40),
                        blurRadius: 7,
                        offset: const Offset(0, 2)),
                  ],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.schedule_rounded,
                      size: 12.5, color: AppColors.emeraldDark),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 10.8,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDark)),
                  ),
                ]),
              ),
            ],
          ]),
        ),
        // Garis emas tipis di kaki kepala.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            height: 2.4,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [
                Color(0x00F59E0B),
                Color(0xFFF59E0B),
                Color(0xFFFDE68A),
                Color(0x00F59E0B),
              ]),
            ),
          ),
        ),
      ]),
    ),
  );
}

Widget _dialogShell(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String subtitle,
  String? badge,
  required List<Widget> children,
  required String primaryLabel,
  IconData primaryIcon = Icons.arrow_forward_rounded,
}) {
  return Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    backgroundColor: Colors.transparent,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.92 + 0.08 * t, child: child),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFEF9), Color(0xFFF2F8F3), Color(0xFFFFFAEC)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.goldMain.withOpacity(0.55)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x33053D2E),
                blurRadius: 26,
                offset: Offset(0, 10)),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _popupHeader(
                icon: icon, title: title, subtitle: subtitle, badge: badge),
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 7, 13, 12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                // Semua baris rapat satu wadah, dipisah garis tipis.
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                        height: 1,
                        indent: 39,
                        color: AppColors.goldMain.withOpacity(0.22)),
                  children[i],
                ],
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: SizedBox(
                      height: 42,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.emeraldDeep,
                          backgroundColor: Colors.white.withOpacity(0.65),
                          side: BorderSide(
                              color: AppColors.goldMain.withOpacity(0.75)),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13)),
                        ),
                        child: const Text('Nanti',
                            style: TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Material(
                      color: Colors.transparent,
                      child: Ink(
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF12A37A), AppColors.emeraldDark],
                          ),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                              color: AppColors.goldMain.withOpacity(0.8)),
                          boxShadow: [
                            BoxShadow(
                                color: AppColors.emeraldDeep.withOpacity(0.38),
                                blurRadius: 10,
                                offset: const Offset(0, 4)),
                          ],
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => Navigator.of(context).pop(true),
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(primaryIcon,
                                    size: 16, color: const Color(0xFFFDE68A)),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(primaryLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white)),
                                ),
                              ]),
                        ),
                      ),
                    ),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    ),
  );
}

class LessonPrepDialog extends StatelessWidget {
  const LessonPrepDialog(
      {super.key, required this.session, required this.prep, this.now});
  final LessonSessionInfo session;
  final Map<String, dynamic>? prep;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final p = prep;
    final last = p?['last_meeting'] is Map
        ? Map<String, dynamic>.from(p!['last_meeting'] as Map)
        : null;
    final modul = p?['modul_ajar'] is Map
        ? Map<String, dynamic>.from(p!['modul_ajar'] as Map)
        : null;
    final start = session.start;
    final ref = now ?? DateTime.now();
    final mins = start == null ? null : start.difference(ref).inMinutes;
    final when = mins == null
        ? session.timeLabel
        : mins > 0
            ? '$mins menit lagi • ${session.timeLabel}'
            : 'Sedang berlangsung • ${session.timeLabel}';
    final prevJournal = last == null ? null : _truthy(last['journal_filled']);
    return _dialogShell(
      context,
      icon: Icons.cast_for_education_rounded,
      title: 'Siap-siap Mengajar',
      subtitle:
          '${session.subject}${session.className.isEmpty ? '' : ' • ${session.className}'}',
      badge: when,
      primaryLabel: 'Siap, Masuk Kelas',
      primaryIcon: Icons.login_rounded,
      children: [
        if (p == null)
          _statusRow(Icons.cloud_off_rounded, 'Data persiapan',
              'Belum terbaca dari server — cek Ruang Mengajar',
              warn: true)
        else ...[
          if (last == null)
            _statusRow(Icons.menu_book_rounded, 'Pertemuan terakhir',
                'Belum ada pertemuan sebelumnya tercatat')
          else ...[
            _statusRow(
                Icons.menu_book_rounded,
                'Pertemuan terakhir${_txt(last, [
                      'date_label',
                      'tanggal'
                    ]).isEmpty ? '' : ' • ${_txt(last, [
                        'date_label',
                        'tanggal'
                      ])}'}',
                _txt(last, ['materi', 'material'], 'Materi belum tercatat')),
            _statusRow(
                Icons.assignment_rounded,
                'Tugas pertemuan lalu',
                _txt(last, ['tugas']).isEmpty
                    ? 'Tidak ada tugas'
                    : _txt(last, ['tugas'])),
            if (prevJournal == false)
              _statusRow(Icons.edit_note_rounded, 'Jurnal sebelumnya',
                  'Anda belum mengisi jurnal pertemuan sebelumnya', warn: true)
            else
              _statusRow(
                  Icons.edit_note_rounded, 'Jurnal sebelumnya', 'Sudah terisi',
                  ok: true),
          ],
          _statusRow(
              Icons.auto_stories_rounded,
              'Modul / media ajar',
              modul == null
                  ? 'Belum ada modul ajar untuk sesi ini'
                  : 'Siap: ${_txt(modul, ['title', 'judul'], 'Modul ajar')}',
              warn: modul == null,
              ok: modul != null),
        ],
      ],
    );
  }
}

class FinishedLessonDialog extends StatelessWidget {
  const FinishedLessonDialog(
      {super.key, required this.session, required this.prep});
  final LessonSessionInfo session;
  final Map<String, dynamic>? prep;

  @override
  Widget build(BuildContext context) {
    final p = prep;
    final journal =
        p != null ? _truthy(p['today_journal_filled']) : session.journalFilled;
    final presensi = p != null
        ? _truthy(p['today_presensi_done'])
        : session.attendanceFilled;
    final missing = <String>[
      if (journal == false) 'jurnal',
      if (presensi == false) 'absensi siswa',
    ];
    final unknown = journal == null || presensi == null;
    return _dialogShell(
      context,
      icon: Icons.task_alt_rounded,
      title: 'Jam Mengajar Selesai',
      subtitle:
          '${session.subject}${session.className.isEmpty ? '' : ' • ${session.className}'}',
      badge: 'Sesi ${session.timeLabel}',
      primaryLabel: 'Isi Jurnal / Presensi',
      primaryIcon: Icons.edit_note_rounded,
      children: [
        if (missing.isNotEmpty)
          _statusRow(Icons.warning_amber_rounded, 'Belum dilakukan',
              'Belum mengisi ${missing.join(' dan ')} sesi ini',
              warn: true),
        if (unknown)
          _statusRow(Icons.cloud_off_rounded, 'Status jurnal/presensi',
              'Belum terbaca dari server — silakan cek & lengkapi',
              warn: true),
        _statusRow(
            Icons.edit_note_rounded,
            'Jurnal sesi ini',
            journal == null
                ? 'Belum terbaca'
                : journal
                    ? 'Sudah terisi'
                    : 'Belum diisi',
            warn: journal == false,
            ok: journal == true),
        _statusRow(
            Icons.fact_check_rounded,
            'Absensi siswa',
            presensi == null
                ? 'Belum terbaca'
                : presensi
                    ? 'Sudah dilakukan'
                    : 'Belum dilakukan',
            warn: presensi == false,
            ok: presensi == true),
      ],
    );
  }
}

// ---------------- Kartu + layar Absensi Guru ----------------

Map<String, dynamic> _mapOf(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

String _jamOf(dynamic v) {
  final s = '${v ?? ''}'.trim();
  final m = RegExp(r'(\d{2}):(\d{2})').firstMatch(s);
  return m == null ? '' : '${m.group(1)}:${m.group(2)}';
}

/// Ambil status diri dari balasan server apa pun bentuknya:
/// {me:{...}}, {data:{me:{...}}}, {data:{check_in_at..}},
/// {attendance:{...}}, atau langsung {check_in_at..}.
Map<String, dynamic> teacherAttendanceMeOf(Map<String, dynamic> d) {
  final me = _mapOf(d['me']);
  if (me.isNotEmpty) return me;
  final data = _mapOf(d['data']);
  final dataMe = _mapOf(data['me']);
  if (dataMe.isNotEmpty) return dataMe;
  if (data.containsKey('check_in_at') || data.containsKey('check_out_at')) {
    return data;
  }
  final attendance = _mapOf(d['attendance']);
  if (attendance.isNotEmpty) return attendance;
  if (d.containsKey('check_in_at') || d.containsKey('check_out_at')) return d;
  return const {};
}

void openTeacherAttendance(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => MenuTourGate(
      menuId: 'absensi_guru',
      title: 'Absensi Guru',
      account: AppTour.accountKey(ApiClient.instance.currentUser),
      child: const TeacherAttendanceScreen(),
    ),
  ));
}

/// Kartu absensi guru di atas Beranda guru (rapat premium).
class TeacherAttendanceCard extends StatefulWidget {
  const TeacherAttendanceCard({super.key, this.previewData, this.onChanged});
  final Map<String, dynamic>? previewData;

  /// Data segar sesudah absen masuk/pulang + muat ulang server,
  /// supaya layar induk (rekap/status) tidak basi.
  final void Function(Map<String, dynamic> data)? onChanged;

  @override
  State<TeacherAttendanceCard> createState() => _TeacherAttendanceCardState();
}

class _TeacherAttendanceCardState extends State<TeacherAttendanceCard> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.previewData != null) {
      _data = widget.previewData;
      _loading = false;
    } else {
      _load();
    }
  }

  @override
  void didUpdateWidget(TeacherAttendanceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Layar induk memuat ulang: kartu ikut data terbaru,
    // jangan menempel pada data lama (basi).
    if (widget.previewData != null &&
        widget.previewData != oldWidget.previewData &&
        !_busy) {
      _data = widget.previewData;
      _loading = false;
      _error = null;
    }
  }

  Future<Map<String, dynamic>?> _load() async {
    try {
      final d = await ApiClient.instance.getTeacherAttendanceToday();
      if (mounted) {
        setState(() {
          _data = d;
          _loading = false;
          _error = null;
        });
      }
      return d;
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e is ApiException && e.statusCode == 404
              ? 'Menunggu server absensi guru'
              : 'Absensi belum terbaca';
        });
      }
      return null;
    }
  }

  Future<void> _act(bool checkIn) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final d = checkIn
          ? await ApiClient.instance.teacherCheckIn()
          : await ApiClient.instance.teacherCheckOut();
      if (!mounted) return;
      // Status teks wajib mengikuti server, bukan tebakan
      // lokal: muat ulang status hari ini sesudah aksi.
      // Gagal muat ulang -> pakai balasan aksi apa adanya.
      final fresh = await _load();
      if (!mounted) return;
      if (fresh == null) {
        setState(() {
          _data = {...?_data, 'me': teacherAttendanceMeOf(d)};
          _error = null;
        });
      }
      final dataNow = _data;
      if (dataNow != null) widget.onChanged?.call(dataNow);
      final me = teacherAttendanceMeOf(_data ?? const {});
      final jam = _jamOf(me[checkIn ? 'check_in_at' : 'check_out_at']);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(jam.isEmpty
              ? (checkIn
                  ? 'Absen masuk tercatat. Status di atas sudah '
                      'dimuat ulang dari server.'
                  : 'Absen pulang tercatat. Status di atas sudah '
                      'dimuat ulang dari server.')
              : (checkIn
                  ? 'Absen masuk tercatat pukul $jam'
                  : 'Absen pulang tercatat pukul $jam'))));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e is ApiException
                ? e.message
                : 'Gagal mencatat absensi, coba lagi')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = teacherAttendanceMeOf(_data ?? const {});
    final inAt = _jamOf(me['check_in_at']);
    final outAt = _jamOf(me['check_out_at']);
    final checkedIn = inAt.isNotEmpty;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: widget.previewData != null
            ? null
            : () => openTeacherAttendance(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: _premiumBox(),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF14936C), AppColors.emeraldDeep]),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppColors.goldMain.withOpacity(0.6)),
              ),
              child: const Icon(Icons.how_to_reg_rounded,
                  size: 19, color: Colors.white),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Absensi Guru Hari Ini',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.emeraldDeep)),
                    Text(
                      _loading
                          ? 'Memuat status absensi…'
                          : _error ??
                              (checkedIn
                                  ? 'Masuk $inAt${outAt.isEmpty ? '' : ' • Pulang $outAt'}'
                                  : 'Belum absen masuk'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: checkedIn
                              ? AppColors.emeraldMain
                              : const Color(0xFFB45309)),
                    ),
                  ]),
            ),
            const SizedBox(width: 8),
            if (!_loading && outAt.isEmpty)
              ElevatedButton(
                onPressed: _busy ? null : () => _act(!checkedIn),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      checkedIn ? Colors.white : AppColors.emeraldDeep,
                  foregroundColor:
                      checkedIn ? AppColors.emeraldDeep : Colors.white,
                  side: BorderSide(color: AppColors.goldMain.withOpacity(0.7)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11)),
                ),
                child: Text(
                    _busy
                        ? 'Memproses…'
                        : checkedIn
                            ? 'Absen Pulang'
                            : 'Absen Masuk',
                    style: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w900)),
              )
            else if (outAt.isNotEmpty)
              const Icon(Icons.verified_rounded,
                  size: 20, color: AppColors.emeraldMain),
          ]),
        ),
      ),
    );
  }
}

/// Layar Absensi Guru: status diri sendiri; admin/kepala
/// sekolah melihat rekap hari ini siapa sudah/belum absen.
class TeacherAttendanceScreen extends StatefulWidget {
  const TeacherAttendanceScreen({super.key, this.previewData});
  final Map<String, dynamic>? previewData;

  @override
  State<TeacherAttendanceScreen> createState() =>
      _TeacherAttendanceScreenState();
}

class _TeacherAttendanceScreenState extends State<TeacherAttendanceScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.previewData != null) {
      _data = widget.previewData;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await ApiClient.instance.getTeacherAttendanceToday();
      if (mounted) {
        setState(() {
          _data = d;
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              e is ApiException ? e.message : 'Tidak bisa memuat absensi guru';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = teacherAttendanceMeOf(_data ?? const {});
    final rekapRaw = _data?['rekap'] ?? _mapOf(_data?['data'])['rekap'];
    final rekap = rekapRaw is List
        ? rekapRaw.map(_mapOf).toList()
        : <Map<String, dynamic>>[];
    bool terjadwal(Map<String, dynamic> r) =>
        r['scheduled_today'] == true || r['terjadwal_hari_ini'] == true;
    final adaFlagTerjadwal = rekap.any((r) =>
        r.containsKey('scheduled_today') ||
        r.containsKey('terjadwal_hari_ini'));
    final guruTerjadwal =
        adaFlagTerjadwal ? rekap.where(terjadwal).toList() : rekap;
    final sudah =
        guruTerjadwal.where((r) => _jamOf(r['check_in_at']).isNotEmpty).length;
    return Scaffold(
      appBar: premiumAppBar(title: 'Absensi Guru'),
      body: PremiumPageBackground(
          child: RefreshIndicator(
        onRefresh: widget.previewData != null ? () async {} : _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            TeacherAttendanceCard(
              previewData: _data,
              onChanged: (fresh) {
                if (mounted) {
                  setState(() {
                    _data = fresh;
                    _loading = false;
                    _error = null;
                  });
                }
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Absen masuk dicatat jam server, sekali per hari. '
              'Jam masuk resmi sekolah belum diatur di sistem, '
              'jadi status terlambat tidak dikarang.',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 28),
                child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.emeraldMain)),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: _premiumBox(),
                  child: Text(_error!,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800)),
                ),
              )
            else if (rekap.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.groups_rounded,
                    size: 17, color: AppColors.emeraldMain),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                      'Rekap Guru Terjadwal Hari Ini • $sudah dari ${guruTerjadwal.length} sudah absen',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary)),
                ),
              ]),
              const Padding(
                padding: EdgeInsets.only(top: 3, bottom: 7),
                child: Text(
                  'Dihitung dari guru yang terjadwal mengajar hari ini. '
                  'Guru tidak terjadwal tidak dihitung belum absen; '
                  'yang datang karena acara tetap tampil.',
                  style: TextStyle(
                      fontSize: 10.5,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: _premiumBox(),
                child: Column(children: [
                  for (var i = 0; i < rekap.length; i++) ...[
                    if (i > 0)
                      Divider(
                          height: 1,
                          color: AppColors.goldMain.withOpacity(0.25)),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        Icon(
                            _jamOf(rekap[i]['check_in_at']).isEmpty
                                ? Icons.schedule_rounded
                                : Icons.check_circle_rounded,
                            size: 17,
                            color: _jamOf(rekap[i]['check_in_at']).isEmpty
                                ? const Color(0xFFB45309)
                                : AppColors.emeraldMain),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                              _txt(rekap[i], ['name', 'nama_guru'], 'Guru'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w800)),
                        ),
                        Text(
                          _jamOf(rekap[i]['check_in_at']).isEmpty
                              ? 'Belum absen'
                              : (adaFlagTerjadwal && !terjadwal(rekap[i])
                                  ? 'Acara • Masuk ${_jamOf(rekap[i]['check_in_at'])}'
                                      '${_jamOf(rekap[i]['check_out_at']).isEmpty ? '' : ' • Pulang ${_jamOf(rekap[i]['check_out_at'])}'}'
                                  : 'Masuk ${_jamOf(rekap[i]['check_in_at'])}'
                                      '${_jamOf(rekap[i]['check_out_at']).isEmpty ? '' : ' • Pulang ${_jamOf(rekap[i]['check_out_at'])}'}'),
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: _jamOf(rekap[i]['check_in_at']).isEmpty
                                  ? const Color(0xFFB45309)
                                  : AppColors.emeraldMain),
                        ),
                      ]),
                    ),
                  ],
                ]),
              ),
            ] else if (me.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(11),
                decoration: _premiumBox(),
                child: Text(
                  _jamOf(me['check_in_at']).isEmpty
                      ? 'Anda belum absen masuk hari ini. Ketuk Absen Masuk saat sampai sekolah.'
                      : 'Anda sudah absen masuk pukul ${_jamOf(me['check_in_at'])}'
                          '${_jamOf(me['check_out_at']).isEmpty ? '.' : ', pulang pukul ${_jamOf(me['check_out_at'])}.'}',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      )),
    );
  }
}
