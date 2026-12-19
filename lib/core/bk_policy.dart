import 'role_markers.dart';

/// Aturan akses Rekam Siswa Bermasalah / BK (form Sandi
/// 2026-12-19). Catatan ini SENSITIF: hanya guru BK, wali
/// kelas (kelasnya), kepala sekolah, dan admin. Siswa, orang
/// tua, peserta PPL, dan guru biasa TIDAK boleh melihat
/// catatan siswa mana pun. Server wajib menegakkan aturan
/// yang sama (403) — penjaga aplikasi ini lapisan pertama.
class BkPolicy {
  static bool _textHas(Map<String, dynamic>? user, List<String> needles) {
    for (final m in RoleMarkers.maps(user)) {
      final text = [
        m['school_role'],
        m['role'],
        m['position'],
        m['jabatan'],
        m['teacher_role'],
      ].map((e) => (e ?? '').toString().toLowerCase()).join(' ');
      if (needles.any(text.contains)) return true;
    }
    return false;
  }

  static bool isBkTeacher(Map<String, dynamic>? user) {
    for (final m in RoleMarkers.maps(user)) {
      for (final k in [
        'is_bk',
        'is_guru_bk',
        'is_counselor',
        'is_counsellor',
        'bk_teacher',
        'guru_bk',
      ]) {
        if (RoleMarkers.truthy(m[k])) return true;
      }
    }
    return _textHas(user, [
      'guru_bk',
      'guru bk',
      'bimbingan_konseling',
      'bimbingan konseling',
      'konselor',
      'counselor',
    ]);
  }

  static bool isHomeroom(Map<String, dynamic>? user) {
    for (final m in RoleMarkers.maps(user)) {
      if (RoleMarkers.truthy(m['is_homeroom'])) return true;
      if (RoleMarkers.textOf(m['homeroom_class_name']).isNotEmpty) {
        return true;
      }
      if (RoleMarkers.textOf(m['homeroom_class_id']).isNotEmpty) {
        return true;
      }
    }
    return _textHas(user, ['wali_kelas', 'wali kelas']);
  }

  static bool isPrincipal(Map<String, dynamic>? user, String role) =>
      role == 'kepala_sekolah' ||
      _textHas(user, ['kepala_sekolah', 'kepala sekolah']);

  /// [role] peran ternormalisasi ApiClient.currentRole.
  static bool canAccess(Map<String, dynamic>? user, String role) {
    // Peran sensitif ditolak mutlak, walau ada penanda aneh.
    if (role == 'siswa' || role == 'orang_tua' || role == 'ppl') {
      return false;
    }
    if (role == 'admin') return true;
    if (isPrincipal(user, role)) return true;
    // Alias longgar selaras dashboard/policy kontak ortu:
    // role wali_kelas langsung = wali kelas; teacher = guru.
    if (role == 'wali_kelas' || role == 'homeroom_teacher') return true;
    if (role != 'guru' && role != 'teacher') return false;
    return isBkTeacher(user) || isHomeroom(user);
  }

  static String roleLabel(Map<String, dynamic>? user, String role) {
    if (role == 'admin') return 'Admin';
    if (isPrincipal(user, role)) return 'Kepala Sekolah';
    if (isBkTeacher(user)) return 'Guru BK';
    if (role == 'wali_kelas' ||
        role == 'homeroom_teacher' ||
        isHomeroom(user)) {
      return 'Wali Kelas';
    }
    return '';
  }
}
