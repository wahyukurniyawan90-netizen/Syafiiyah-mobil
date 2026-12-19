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
    return r;
  }

  static Map<String, dynamic> _teacher(Map<String, dynamic>? user) =>
      user?['teacher'] is Map
          ? Map<String, dynamic>.from(user!['teacher'] as Map)
          : const {};

  static bool isAdmin(Map<String, dynamic>? user) => _role(user) == 'admin';

  static bool isHomeroomTeacher(Map<String, dynamic>? user) {
    if (_role(user) != 'guru') return false;
    final t = _teacher(user);
    return t['is_homeroom'] == true ||
        user?['is_homeroom'] == true ||
        (t['homeroom_class_name'] ?? '').toString().trim().isNotEmpty ||
        (t['school_role'] ?? '').toString() == 'wali_kelas';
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
