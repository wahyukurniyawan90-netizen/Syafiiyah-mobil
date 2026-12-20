import 'role_markers.dart';

/// Hak OSIS per jabatan di aplikasi (audit 2026-12-20,
/// menyelaraskan menu aplikasi dengan rule portal OSIS Lisa).
///
/// Portal: admin_sistem semua; pembina lihat + review/aspirasi/
/// surat (tanpa menu umum); ketua + wakil menyatu (terluas);
/// sekretaris seperti ketua minus review/keuangan/evaluasi;
/// bendahara menu umum + keuangan; koordinator menu umum +
/// proker/kegiatan/evaluasi terikat divisinya; anggota menu
/// umum + progres program.
///
/// Aksi tambah yang ada di aplikasi hanya agenda, program
/// kerja, pengumuman, dokumentasi, jadi haknya dipetakan:
/// - Ketua/Wakil, Sekretaris, Admin Sistem: tambah keempatnya.
/// - Koordinator: tambah agenda/proker/dokumentasi,
///   BUKAN pengumuman.
/// - Bendahara & Anggota: tambah dokumentasi saja.
/// - Pembina: lihat saja di aplikasi (review/aspirasi/surat
///   tetap di portal).
///
/// Pintu menu: siswa berpenanda OSIS, guru pembina berpenanda
/// (`osis_role=pembina`/`is_osis_pembina`), admin berpenanda
/// OSIS / `osis_role=admin_sistem`. Bukan OSIS tidak melihat
/// menu sama sekali. Server tetap wajib menegakkan aturan
/// yang sama (403) — ini lapisan pertama di aplikasi.
enum OsisJabatan {
  adminSistem,
  pembina,
  ketua,
  wakilKetua,
  sekretaris,
  bendahara,
  koordinator,
  anggota,
  tidakAda,
}

class OsisAccess {
  final OsisJabatan jabatan;

  /// Teks jabatan apa adanya dari server, sudah dirapikan
  /// (mis. "Sie Kerohanian"); kosong bila server tidak kirim.
  final String jabatanText;

  /// Divisi koordinator/anggota bila server mengirimnya.
  final String divisionId;
  final String divisionName;

  /// Izin tambah eksplisit dari server (`permissions`), hanya
  /// dipakai bila bentuknya dikenali; kosong = ikut jabatan.
  final Set<String> _createPermissions;

  const OsisAccess._(
    this.jabatan, {
    this.jabatanText = '',
    this.divisionId = '',
    this.divisionName = '',
    Set<String> createPermissions = const {},
  }) : _createPermissions = createPermissions;

  static const none = OsisAccess._(OsisJabatan.tidakAda);

  bool get canView => jabatan != OsisJabatan.tidakAda;

  /// Label jabatan untuk badge: teks server bila ada, selain
  /// itu nama baku jabatannya.
  String get label {
    // Teks server yang spesifik (Sie Kerohanian, Ketua Seksi
    // Keamanan) dipertahankan; enum pendek portal memakai
    // nama baku (ketua -> Ketua OSIS, pembina -> Pembina OSIS).
    const enumPendek = {
      'Ketua',
      'Wakil Ketua',
      'Sekretaris',
      'Bendahara',
      'Koordinator',
      'Anggota',
      'Pembina',
      'Admin Sistem',
    };
    if (jabatanText.isNotEmpty && !enumPendek.contains(jabatanText)) {
      return jabatanText;
    }
    switch (jabatan) {
      case OsisJabatan.adminSistem:
        return 'Admin Sistem OSIS';
      case OsisJabatan.pembina:
        return 'Pembina OSIS';
      case OsisJabatan.ketua:
        return 'Ketua OSIS';
      case OsisJabatan.wakilKetua:
        return 'Wakil Ketua OSIS';
      case OsisJabatan.sekretaris:
        return 'Sekretaris OSIS';
      case OsisJabatan.bendahara:
        return 'Bendahara OSIS';
      case OsisJabatan.koordinator:
        return divisionName.isEmpty
            ? 'Koordinator Seksi'
            : 'Koordinator Seksi $divisionName';
      case OsisJabatan.anggota:
        return 'Anggota OSIS';
      case OsisJabatan.tidakAda:
        return '';
    }
  }

  /// Modul yang boleh ditambah jabatan ini di aplikasi.
  Set<String> get createModules {
    switch (jabatan) {
      case OsisJabatan.adminSistem:
      case OsisJabatan.ketua:
      case OsisJabatan.wakilKetua:
      case OsisJabatan.sekretaris:
        return const {'agenda', 'programs', 'announcements', 'documentation'};
      case OsisJabatan.koordinator:
        return const {'agenda', 'programs', 'documentation'};
      case OsisJabatan.bendahara:
      case OsisJabatan.anggota:
        return const {'documentation'};
      case OsisJabatan.pembina:
      case OsisJabatan.tidakAda:
        return const {};
    }
  }

  bool canCreate(String module) {
    if (!createModules.contains(module)) return false;
    // Server mengirim permissions tambah yang dikenali:
    // hormati sebagai pembatas tambahan, jangan melonggarkan
    // hak jabatan.
    if (_createPermissions.isNotEmpty && !_createPermissions.contains(module)) {
      return false;
    }
    return true;
  }

  /// Ringkasan hak satu baris untuk badge/kartu menu.
  String get rightsSummary {
    switch (jabatan) {
      case OsisJabatan.adminSistem:
      case OsisJabatan.ketua:
      case OsisJabatan.wakilKetua:
      case OsisJabatan.sekretaris:
        return 'Bisa tambah agenda, proker, pengumuman & dokumentasi';
      case OsisJabatan.koordinator:
        return 'Bisa tambah agenda, proker & dokumentasi '
            '(pengumuman khusus pengurus inti)';
      case OsisJabatan.bendahara:
      case OsisJabatan.anggota:
        return 'Bisa tambah dokumentasi saja';
      case OsisJabatan.pembina:
        return 'Lihat saja di aplikasi (review & surat di portal)';
      case OsisJabatan.tidakAda:
        return '';
    }
  }
}

class OsisPolicy {
  /// Teks jabatan mentah dari semua bentuk field yang dikenal:
  /// osis_role (enum portal), osis_position/jabatan_osis,
  /// jabatan/position yang menyebut OSIS/pembina, nested osis.
  static String _rawJabatan(Map<String, dynamic>? user) {
    for (final m in RoleMarkers.maps(user)) {
      for (final k in [
        'osis_role',
        'osis_position',
        'jabatan_osis',
        'osis_title',
        'role_osis',
      ]) {
        final v = RoleMarkers.textOf(m[k]);
        if (v.isNotEmpty) return v;
      }
    }
    for (final m in RoleMarkers.maps(user)) {
      for (final k in ['jabatan', 'position', 'school_role']) {
        final v = RoleMarkers.textOf(m[k]);
        final low = v.toLowerCase();
        if (low.contains('osis') || low.contains('pembina')) return v;
      }
    }
    return '';
  }

  static bool _flag(Map<String, dynamic>? user, List<String> keys) {
    for (final m in RoleMarkers.maps(user)) {
      for (final k in keys) {
        if (RoleMarkers.truthy(m[k])) return true;
      }
    }
    return false;
  }

  static bool _containsOsis(dynamic v) {
    if (v is List) return v.any(_containsOsis);
    if (v is Map) return v.values.any(_containsOsis);
    return (v ?? '').toString().toLowerCase().contains('osis');
  }

  /// Penanda OSIS apa pun (tanpa melihat peran aplikasi).
  static bool hasMarker(Map<String, dynamic>? user) {
    if (_rawJabatan(user).isNotEmpty) return true;
    if (_flag(user, [
      'is_osis',
      'is_osis_member',
      'osis_member',
      'is_osis_pembina',
      'osis_pembina',
      'is_pembina_osis',
    ])) {
      return true;
    }
    for (final m in RoleMarkers.maps(user)) {
      // `osis: true` penanda; `osis: {...}` map nested sudah
      // dibaca lewat RoleMarkers.maps.
      if (RoleMarkers.truthy(m['osis'])) return true;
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

  /// Keanggotaan nonaktif dari server menutup pintu menu.
  static bool _isInactive(Map<String, dynamic>? user) {
    for (final m in RoleMarkers.maps(user)) {
      for (final k in ['osis_is_active', 'is_osis_active']) {
        if (m.containsKey(k) && m[k] != null && !RoleMarkers.truthy(m[k])) {
          return true;
        }
      }
      final nested = m['osis'];
      if (nested is Map) {
        final active = nested['is_active'];
        if (active != null && !RoleMarkers.truthy(active)) return true;
        final status = RoleMarkers.textOf(nested['status']).toLowerCase();
        if (status.contains('nonaktif') ||
            status.contains('tidak aktif') ||
            status == 'inactive') {
          return true;
        }
      }
    }
    return false;
  }

  /// Parse teks jabatan jadi enum. Urutan penting: wakil
  /// sebelum ketua, koordinator seksi ("Ketua Seksi ...",
  /// "Sie ...") sebelum ketua OSIS.
  static OsisJabatan parseJabatan(String raw) {
    final t = raw.toLowerCase().replaceAll('_', ' ').trim();
    if (t.isEmpty) return OsisJabatan.tidakAda;
    if (t.contains('admin sistem') || t == 'admin') {
      return OsisJabatan.adminSistem;
    }
    if (t.contains('pembina')) return OsisJabatan.pembina;
    if (t.contains('wakil') && t.contains('ketua')) {
      return OsisJabatan.wakilKetua;
    }
    if (t.contains('koordinator') ||
        t.contains('seksi') ||
        t.contains('divisi') ||
        t.contains('bidang') ||
        RegExp(r'\bsie\b').hasMatch(t)) {
      return OsisJabatan.koordinator;
    }
    if (t.contains('ketua')) return OsisJabatan.ketua;
    if (t.contains('sekretaris')) return OsisJabatan.sekretaris;
    if (t.contains('bendahara')) return OsisJabatan.bendahara;
    if (t.contains('anggota') ||
        t.contains('member') ||
        t.contains('pengurus') ||
        t.contains('osis')) {
      return OsisJabatan.anggota;
    }
    return OsisJabatan.tidakAda;
  }

  static String _pretty(String raw) {
    final words = raw.replaceAll('_', ' ').split(' ')
      ..removeWhere((w) => w.isEmpty);
    return words
        .map((w) => w.toLowerCase() == 'osis'
            ? 'OSIS'
            : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static String _divisionId(Map<String, dynamic>? user) {
    for (final m in RoleMarkers.maps(user)) {
      for (final k in ['division_id', 'osis_division_id', 'divisi_id']) {
        final v = RoleMarkers.textOf(m[k]);
        if (v.isNotEmpty) return v;
      }
      for (final k in ['division', 'divisi']) {
        final d = m[k];
        if (d is Map) {
          final v = RoleMarkers.textOf(d['id']);
          if (v.isNotEmpty) return v;
        }
      }
    }
    return '';
  }

  static String _divisionName(Map<String, dynamic>? user) {
    for (final m in RoleMarkers.maps(user)) {
      for (final k in ['division_name', 'osis_division_name', 'nama_divisi']) {
        final v = RoleMarkers.textOf(m[k]);
        if (v.isNotEmpty) return v;
      }
      for (final k in ['division', 'divisi']) {
        final d = m[k];
        if (d is Map) {
          final v = RoleMarkers.textOf(d['name'] ?? d['nama']);
          if (v.isNotEmpty) return v;
        } else {
          final v = RoleMarkers.textOf(d);
          if (v.isNotEmpty) return v;
        }
      }
    }
    return '';
  }

  /// `permissions` server: daftar string atau map bool.
  /// Hanya nama tambah yang dikenali yang diambil; bentuk
  /// lain (mis. izin portal) diabaikan agar tidak mengunci
  /// semua aksi aplikasi.
  static Set<String> _createPermissions(Map<String, dynamic>? user) {
    const aliases = {
      'agenda': 'agenda',
      'programs': 'programs',
      'program': 'programs',
      'proker': 'programs',
      'announcements': 'announcements',
      'announcement': 'announcements',
      'pengumuman': 'announcements',
      'documentation': 'documentation',
      'dokumentasi': 'documentation',
    };
    final out = <String>{};
    void consider(String raw) {
      final t = raw.toLowerCase().trim();
      final isCreate = t.contains('create') ||
          t.contains('tambah') ||
          t.contains('store') ||
          t.contains('upload') ||
          t.contains('unggah');
      if (!isCreate) return;
      for (final e in aliases.entries) {
        if (t.contains(e.key)) out.add(e.value);
      }
    }

    for (final m in RoleMarkers.maps(user)) {
      final p = m['permissions'] ?? m['osis_permissions'];
      if (p is List) {
        for (final v in p) {
          consider(v.toString());
        }
      } else if (p is Map) {
        p.forEach((k, v) {
          if (RoleMarkers.truthy(v)) consider(k.toString());
        });
      }
    }
    return out;
  }

  /// Akses OSIS akun ini. [role] peran ternormalisasi
  /// ApiClient.currentRole (siswa/guru/admin/...).
  static OsisAccess access(Map<String, dynamic>? user, String role) {
    if (user == null || _isInactive(user)) return OsisAccess.none;
    // Orang tua & peserta PPL tidak pernah pengurus OSIS.
    if (role == 'orang_tua' || role == 'ppl') return OsisAccess.none;

    final raw = _rawJabatan(user);
    var jabatan = parseJabatan(raw);
    final pembinaFlag =
        _flag(user, ['is_osis_pembina', 'osis_pembina', 'is_pembina_osis']);
    if (jabatan == OsisJabatan.tidakAda && pembinaFlag) {
      jabatan = OsisJabatan.pembina;
    }

    final isTeacher = role == 'guru' ||
        role == 'teacher' ||
        role == 'kepala_sekolah' ||
        role == 'wali_kelas';
    if (role == 'siswa') {
      if (!hasMarker(user)) return OsisAccess.none;
      // Berpenanda tapi jabatan belum jelas: hak paling kecil.
      if (jabatan == OsisJabatan.tidakAda) jabatan = OsisJabatan.anggota;
    } else if (isTeacher) {
      // Guru hanya masuk sebagai pembina (lihat saja) atau
      // admin sistem portal; guru biasa tidak melihat menu.
      if (jabatan != OsisJabatan.pembina &&
          jabatan != OsisJabatan.adminSistem) {
        return OsisAccess.none;
      }
    } else if (role == 'admin') {
      // Admin aplikasi hanya bila berpenanda OSIS/admin_sistem.
      if (!hasMarker(user)) return OsisAccess.none;
      if (jabatan == OsisJabatan.tidakAda || jabatan == OsisJabatan.anggota) {
        jabatan = OsisJabatan.adminSistem;
      }
    } else {
      return OsisAccess.none;
    }

    return OsisAccess._(
      jabatan,
      jabatanText: raw.isEmpty ? '' : _pretty(raw),
      divisionId: _divisionId(user),
      divisionName: _divisionName(user),
      createPermissions: _createPermissions(user),
    );
  }

  static bool canAccess(Map<String, dynamic>? user, String role) =>
      access(user, role).canView;
}
