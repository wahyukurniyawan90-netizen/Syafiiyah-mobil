/// Aturan akses data orang tua/wali (perintah Sandi 2026-12-19).
///
/// Data kosong (0/58) karena guru belum mengisi, bukan error.
/// - Siswa: TIDAK boleh melihat menu, mengedit, apalagi menghapus
///   data orang tua (bahaya dihapus murid).
/// - Orang tua: hanya mengusulkan perubahan data anaknya sendiri;
///   tidak bisa mengubah langsung dan tidak bisa menghapus.
/// - Wali kelas: isi/edit hanya siswa kelasnya sendiri (server
///   wajib 403 untuk kelas lain).
/// - Admin: isi/edit semua; hapus hanya admin (konfirmasi + audit
///   di server) — aplikasi tidak menyediakan tombol hapus untuk
///   siswa/orang tua/wali kelas.
class ParentContactPolicy {
  static String _role(Map<String, dynamic>? user) {
    var r = (user?['role'] ?? '').toString().toLowerCase().trim();
    if (r == 'wali_murid' || r == 'parent' || r == 'orangtua') {
      r = 'orang_tua';
    }
    // Alias server yang sama artinya dengan guru (selaras
    // deteksi wali di dashboard): teacher = guru, dan role
    // wali_kelas langsung berarti guru wali kelas.
    if (r == 'teacher') r = 'guru';
    return r;
  }

  static bool _truthy(dynamic v) =>
      v == true ||
      (v is num && v != 0) ||
      const {'1', 'true', 'ya', 'yes'}
          .contains((v ?? '').toString().trim().toLowerCase());

  static Map<String, dynamic> _teacher(Map<String, dynamic>? user) =>
      user?['teacher'] is Map
          ? Map<String, dynamic>.from(user!['teacher'] as Map)
          : const {};

  static bool isAdmin(Map<String, dynamic>? user) => _role(user) == 'admin';

  static bool isHomeroomTeacher(Map<String, dynamic>? user) {
    final role = _role(user);
    if (role == 'wali_kelas' || role == 'homeroom_teacher') return true;
    if (role != 'guru') return false;
    // Penanda longgar selaras dashboard: is_homeroom bisa
    // true/1/'true', school_role/role wali_kelas, atau ada
    // nama/id kelas wali — di user maupun nested teacher.
    for (final m in [user ?? const {}, _teacher(user)]) {
      if (_truthy(m['is_homeroom']) || _truthy(m['is_wali_kelas'])) {
        return true;
      }
      for (final k in ['school_role', 'role', 'position', 'jabatan']) {
        final v = (m[k] ?? '').toString().toLowerCase();
        if (v.contains('wali_kelas') || v.contains('wali kelas')) {
          return true;
        }
      }
      for (final k in [
        'homeroom_class_name',
        'homeroom_class_id',
        'homeroom_class',
        'wali_kelas',
      ]) {
        final v = (m[k] ?? '').toString().trim();
        if (v.isNotEmpty && v != 'null' && v != 'false') return true;
      }
    }
    return false;
  }

  /// Isi/edit langsung: wali kelas (kelasnya) atau admin saja.
  static bool canEditDirect(Map<String, dynamic>? user) =>
      isAdmin(user) || isHomeroomTeacher(user);

  /// Usul ubah: orang tua saja, berlaku setelah wali menyetujui.
  static bool canPropose(Map<String, dynamic>? user) =>
      _role(user) == 'orang_tua';

  /// Hapus: hanya admin, dan itu pun lewat konfirmasi + audit
  /// server. Tidak ada tombol hapus di aplikasi untuk peran lain.
  static bool canDelete(Map<String, dynamic>? user) => isAdmin(user);
}
