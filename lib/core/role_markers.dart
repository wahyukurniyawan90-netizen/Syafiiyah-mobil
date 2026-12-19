/// Deteksi penanda peran tambahan dari data akun `/auth/me`.
///
/// - Guru Pamong PPL: guru yang ditunjuk admin membimbing peserta
///   PPL. Field resmi yang diminta ke server (API_REQUEST.md
///   butir 10): `is_ppl_mentor`, `ppl_mentee_count`,
///   `ppl_pending_count`, `ppl_mentor_appointed_at`,
///   `is_new_ppl_mentor`. Bentuk lain yang masuk akal juga
///   didukung agar menu otomatis tetap muncul bila server
///   memakai nama berbeda (is_guru_pamong, school_role
///   guru_pamong, daftar ppl_mentees, dst).
/// - OSIS: siswa pengurus OSIS. Field resmi yang diminta
///   (butir 11): `is_osis`, `osis_role`. Bentuk lain didukung:
///   osis_position/jabatan_osis, organization mengandung
///   "osis", daftar organizations.
class RoleMarkers {
  static bool truthy(dynamic v) {
    if (v == true) return true;
    if (v is num) return v != 0;
    final s = (v ?? '').toString().trim().toLowerCase();
    return s == 'true' || s == '1' || s == 'ya' || s == 'yes';
  }

  static int intOf(dynamic v) =>
      v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

  static String textOf(dynamic v) {
    final s = (v ?? '').toString().trim();
    if (s.isEmpty || s == 'null' || s == '-' || s.toLowerCase() == 'none') {
      return '';
    }
    return s;
  }

  /// Semua map yang mungkin memuat penanda: user, teacher,
  /// student, ppl, osis (nested dari /auth/me).
  static List<Map<String, dynamic>> maps(Map<String, dynamic>? user) {
    if (user == null) return const [];
    final out = <Map<String, dynamic>>[user];
    for (final k in ['teacher', 'student', 'ppl', 'osis', 'profile']) {
      final v = user[k];
      if (v is Map) out.add(Map<String, dynamic>.from(v));
    }
    return out;
  }

  static dynamic _first(Map<String, dynamic>? user, List<String> keys) {
    for (final m in maps(user)) {
      for (final k in keys) {
        if (m.containsKey(k) && m[k] != null) return m[k];
      }
    }
    return null;
  }

  // ---- Guru Pamong PPL ----

  static int pplMenteeCount(Map<String, dynamic>? user) {
    for (final m in maps(user)) {
      for (final k in [
        'ppl_mentee_count',
        'mentee_count',
        'ppl_participants_count',
        'ppl_participant_count',
        'guided_participants_count',
      ]) {
        final n = intOf(m[k]);
        if (n > 0) return n;
      }
      for (final k in ['ppl_mentees', 'mentees', 'ppl_participants']) {
        final v = m[k];
        if (v is List && v.isNotEmpty) return v.length;
      }
    }
    return 0;
  }

  static int pplPendingCount(Map<String, dynamic>? user) {
    for (final m in maps(user)) {
      for (final k in [
        'ppl_pending_count',
        'ppl_waiting_count',
        'pending_guidance_count',
        'ppl_pending_guidance_count',
      ]) {
        final n = intOf(m[k]);
        if (n > 0) return n;
      }
    }
    return 0;
  }

  static bool isPplMentor(Map<String, dynamic>? user) {
    for (final m in maps(user)) {
      for (final k in [
        'is_ppl_mentor',
        'is_guru_pamong',
        'is_mentor',
        'ppl_mentor',
        'guru_pamong',
        'is_ppl_supervisor',
      ]) {
        if (truthy(m[k])) return true;
      }
      final roleText = [
        m['school_role'],
        m['role'],
        m['position'],
        m['jabatan'],
      ].map((e) => (e ?? '').toString().toLowerCase()).join(' ');
      if (roleText.contains('guru_pamong') ||
          roleText.contains('guru pamong') ||
          roleText.contains('pembimbing_ppl') ||
          roleText.contains('pembimbing ppl')) {
        return true;
      }
    }
    return pplMenteeCount(user) > 0;
  }

  /// Penunjukan baru: banner in-app "Anda ditunjuk sebagai Guru
  /// Pamong" hanya bila server mengirim field penunjukan.
  static bool isNewPplMentor(Map<String, dynamic>? user) {
    for (final m in maps(user)) {
      if (truthy(m['is_new_ppl_mentor']) ||
          truthy(m['ppl_mentor_new']) ||
          truthy(m['mentor_appointment_new'])) {
        return true;
      }
    }
    return false;
  }

  static String pplMentorAppointedAt(Map<String, dynamic>? user) =>
      textOf(_first(user, [
        'ppl_mentor_appointed_at',
        'mentor_appointed_at',
        'appointed_at',
      ]));

  // ---- OSIS ----

  static String osisRoleLabel(Map<String, dynamic>? user) {
    final raw = textOf(_first(user, [
      'osis_role',
      'osis_position',
      'jabatan_osis',
      'osis_title',
    ]));
    if (raw.isEmpty) return '';
    // "ketua_osis" -> "Ketua OSIS", "sekretaris" -> "Sekretaris".
    final words = raw.replaceAll('_', ' ').split(' ')
      ..removeWhere((w) => w.isEmpty);
    return words
        .map((w) => w.toLowerCase() == 'osis'
            ? 'OSIS'
            : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static bool _containsOsis(dynamic v) {
    if (v is List) return v.any(_containsOsis);
    if (v is Map) return v.values.any(_containsOsis);
    return (v ?? '').toString().toLowerCase().contains('osis');
  }

  /// Hanya siswa OSIS. [role] peran ternormalisasi ApiClient.
  static bool isOsisStudent(Map<String, dynamic>? user, String role) {
    if (role != 'siswa') return false;
    if (osisRoleLabel(user).isNotEmpty) return true;
    for (final m in maps(user)) {
      for (final k in ['is_osis', 'osis', 'is_osis_member', 'osis_member']) {
        if (truthy(m[k])) return true;
      }
      for (final k in [
        'organization',
        'organisasi',
        'organizations',
        'student_organizations',
        'extracurricular',
      ]) {
        if (_containsOsis(m[k])) return true;
      }
    }
    return false;
  }

  // ---- Kepala sekolah & wali kelas (satu deteksi bersama) ----

  static String _roleText(Map<String, dynamic> m) => [
        m['school_role'],
        m['role'],
        m['position'],
        m['jabatan'],
      ].map((e) => (e ?? '').toString().toLowerCase()).join(' ');

  /// Kepala sekolah: role langsung atau school_role bersarang
  /// di teacher/user. Satu helper untuk semua layar.
  static bool isPrincipal(Map<String, dynamic>? user) {
    for (final m in maps(user)) {
      final r = _roleText(m);
      if (r.contains('kepala_sekolah') ||
          r.contains('kepala sekolah') ||
          r.contains('kepsek') ||
          r.contains('principal')) {
        return true;
      }
      if (truthy(m['is_principal']) || truthy(m['is_kepala_sekolah'])) {
        return true;
      }
    }
    return false;
  }

  /// Wali kelas: semua penanda yang pernah dipakai server.
  static bool isHomeroom(Map<String, dynamic>? user) {
    for (final m in maps(user)) {
      if (truthy(m['is_homeroom']) ||
          truthy(m['is_wali_kelas']) ||
          truthy(m['homeroom'])) {
        return true;
      }
      final r = _roleText(m);
      if (r.contains('wali_kelas') || r.contains('wali kelas')) return true;
      if (textOf(m['homeroom_class_name']).isNotEmpty ||
          textOf(m['homeroom_class_id']).isNotEmpty ||
          textOf(m['wali_kelas_id']).isNotEmpty) {
        return true;
      }
    }
    return false;
  }
}
