/// Penggabung daftar pengurus OSIS dari semua sumber server yang
/// SUDAH ada, supaya tab Pengurus tidak kosong padahal datanya ada
/// (keluhan Sandi 2026-12-19 23.08 WIB: Pengurus OSIS (0)).
///
/// Penyebab kosongnya: aplikasi hanya membaca `officers/members`
/// dari `GET /osis`, padahal respons live `GET /osis` TIDAK memuat
/// kunci itu (isinya portal_url, divisions, announcements,
/// events). Data pengurus yang benar-benar ada:
/// 1. `GET /osis/members` (login OSIS) — daftar resmi per jabatan.
/// 2. Koordinator tiap seksi bidang di `divisions[].coordinator_name`
///    dari `GET /osis` (live 2026-12-19: 5 dari 12 seksi terisi).
/// 3. Akun yang sedang login bila server menandainya pengurus
///    (nama + osis_role + photo_url di /auth/me, mis. Ketua OSIS).
/// Foto tiap pengurus wajib ikut digabung dari semua sumber
/// (photo_url/avatar/foto, termasuk bersarang student/user/
/// coordinator) — Sandi 2026-12-19 23.15 WIB: foto pengurus
/// kok tidak tampil di bagan struktur.
/// Ketiganya digabung + dedupe per nama; entri resmi members
/// menang atas koordinator orang yang sama (divisinya dilengkapi).
library;

String _text(dynamic v) => (v ?? '').toString().trim();

String _first(Map<String, dynamic> m, List<String> keys) {
  for (final k in keys) {
    final v = _text(m[k]);
    if (v.isNotEmpty) return v;
  }
  return '';
}

Iterable<Map<String, dynamic>> _maps(Map<String, dynamic>? user) sync* {
  if (user == null) return;
  yield user;
  for (final k in ['student', 'user', 'profile', 'data', 'coordinator']) {
    final v = user[k];
    if (v is Map) yield Map<String, dynamic>.from(v);
  }
}

/// Kunci foto yang mungkin dikirim server (members, koordinator
/// seksi, /auth/me). Urutan: nama resmi dulu, alias sesudahnya.
const _photoKeys = [
  'photo_url',
  'avatar_url',
  'profile_photo_url',
  'picture_url',
  'foto_url',
  'image_url',
  'photo',
  'avatar',
  'profile_photo',
  'picture',
  'foto',
  'image',
];

/// Foto pengurus dari satu peta data, termasuk bersarang
/// student/user/profile/coordinator. '' bila server belum kirim.
String osisOfficerPhoto(Map<String, dynamic>? m) {
  for (final map in _maps(m)) {
    final v = _first(map, _photoKeys);
    if (v.isNotEmpty) return v;
  }
  return '';
}

int _rank(String jabatan) {
  final j = jabatan.toLowerCase();
  // Ketua/wakil ketua SEKSI adalah koordinator seksi, bukan
  // Ketua OSIS — jangan naik ke puncak bagan.
  if (j.contains('ketua seksi') ||
      j.contains('ketua sie') ||
      j.startsWith('koordinator')) {
    return 5;
  }
  if (j.contains('ketua') && !j.contains('wakil')) return 0;
  if (j.contains('wakil')) return 1;
  if (j.contains('sekretaris')) return 2;
  if (j.contains('bendahara')) return 3;
  if (j.startsWith('koordinator')) return 5;
  return 4;
}

/// Tingkat bagan struktur organisasi OSIS (perintah Sandi
/// 2026-12-19 23.12 WIB: Pengurus bentuk struktur keren,
/// bukan daftar biasa): 0 Ketua, 1 Wakil, 2 Sekretaris,
/// 3 Bendahara, 4 pengurus lain, 5 koordinator seksi.
int osisOfficerRank(String jabatan) => _rank(jabatan);

/// Gabungkan pengurus dari [members] (GET /osis/members dan/atau
/// officers GET /osis), koordinator [divisions], dan akun login
/// [currentUser] + [currentJabatan]. Hasil terurut jabatan inti
/// dulu, koordinator seksi terakhir; tanpa nama kosong/dobel.
List<Map<String, dynamic>> mergeOsisOfficers({
  List<Map<String, dynamic>> members = const [],
  List<Map<String, dynamic>> divisions = const [],
  Map<String, dynamic>? currentUser,
  String currentJabatan = '',
}) {
  final entries = <Map<String, dynamic>>[];

  String normName(Map<String, dynamic> e) =>
      _text(e['name']).toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  void add(Map<String, dynamic> entry, {required bool official}) {
    if (_text(entry['name']).isEmpty) return;
    // Orang yang sama = id sama, ATAU nama sama dengan kelas
    // sama/kosong di salah satu sisi. Nama sama tapi kelas beda
    // = dua orang berbeda, jangan digabung.
    Map<String, dynamic>? existing;
    for (final e in entries) {
      final sameId = _text(entry['id']).isNotEmpty &&
          _text(entry['id']) == _text(e['id']);
      final classA = _text(entry['class_name']).toLowerCase();
      final classB = _text(e['class_name']).toLowerCase();
      final samePerson = normName(entry) == normName(e) &&
          (classA.isEmpty || classB.isEmpty || classA == classB);
      if (sameId || samePerson) {
        existing = e;
        break;
      }
    }
    if (existing == null) {
      entries.add(entry);
      return;
    }
    // Orang yang sama: entri resmi (members/akun login) menang,
    // field kosong dilengkapi dari entri lain (mis. divisi dari
    // koordinator seksi).
    final winner = official && existing['source'] == 'coordinator'
        ? entry
        : existing;
    final loser = identical(winner, entry) ? existing : entry;
    for (final k in ['id', 'osis_role', 'class_name', 'division', 'photo_url']) {
      if (_text(winner[k]).isEmpty && _text(loser[k]).isNotEmpty) {
        winner[k] = loser[k];
      }
    }
    entries[entries.indexOf(existing)] = winner;
  }

  for (final m in members) {
    // Nama/kelas bisa bersarang di student/user (bentuk server
    // lain) — baca semua peta, bukan hanya tingkat atas.
    var name = '';
    var className = '';
    var id = '';
    for (final map in _maps(m)) {
      if (name.isEmpty) {
        name = _first(map, ['name', 'full_name', 'student_name', 'nama']);
      }
      if (className.isEmpty) {
        className = _first(map, ['class_name', 'class', 'kelas', 'rombel']);
      }
      if (id.isEmpty) {
        id = _first(map, ['id', 'user_id', 'student_id', 'nis']);
      }
    }
    if (name.isEmpty) continue;
    final divisionRaw = m['division'];
    add({
      'id': id,
      'name': name,
      'osis_role': _first(
          m, ['osis_role', 'position', 'jabatan', 'role', 'title']),
      'class_name': className,
      'division': divisionRaw is Map
          ? _first(Map<String, dynamic>.from(divisionRaw),
              ['name', 'division_name', 'nama'])
          : _first(m, ['division', 'division_name', 'seksi', 'bidang']),
      'photo_url': osisOfficerPhoto(m),
      'source': 'members',
    }, official: true);
  }

  // Akun login sendiri (mis. Ketua OSIS) — hanya bila server
  // menandainya pengurus; nama dari /auth/me, tidak mengarang.
  if (currentJabatan.trim().isNotEmpty) {
    var name = '';
    var className = '';
    for (final m in _maps(currentUser)) {
      if (name.isEmpty) {
        name = _first(m, ['name', 'full_name', 'student_name', 'nama']);
      }
      if (className.isEmpty) {
        className = _first(m, ['class_name', 'class', 'kelas', 'rombel']);
      }
    }
    final photo = osisOfficerPhoto(currentUser);
    if (name.isNotEmpty) {
      add({
        'id': currentUser == null
            ? ''
            : _first(currentUser, ['id', 'user_id', 'nis']),
        'name': name,
        'osis_role': currentJabatan.trim(),
        'class_name': className,
        'division': '',
        'photo_url': photo,
        'source': 'self',
      }, official: true);
    }
  }

  for (final d in divisions) {
    final nested = d['coordinator'] is Map
        ? Map<String, dynamic>.from(d['coordinator'] as Map)
        : const <String, dynamic>{};
    final coordinator = _first(d, ['coordinator_name']).isNotEmpty
        ? _first(d, ['coordinator_name'])
        : _first(nested, ['name', 'full_name', 'student_name', 'nama']);
    final division = _text(d['name']);
    if (coordinator.isEmpty || division.isEmpty) continue;
    // Foto koordinator: kunci berawalan coordinator_ di seksi,
    // atau foto di peta coordinator bersarang, atau photo_url
    // seksi itu sendiri.
    var photo = _first(d, [
      'coordinator_photo_url',
      'coordinator_avatar_url',
      'coordinator_profile_photo_url',
      'coordinator_foto_url',
      'coordinator_image_url',
      'coordinator_photo',
      'coordinator_avatar',
      'coordinator_foto',
      'coordinator_image',
    ]);
    if (photo.isEmpty) photo = osisOfficerPhoto(nested);
    // image_url/photo_url SEKSI adalah gambar seksi, bukan foto
    // koordinator — jangan dipakai sebagai foto orang.
    add({
      'id': _first(d, ['coordinator_id', 'coordinator_user_id']).isNotEmpty
          ? _first(d, ['coordinator_id', 'coordinator_user_id'])
          : _first(nested, ['id', 'user_id', 'student_id', 'nis']),
      'name': coordinator,
      'osis_role': 'Koordinator Seksi $division',
      'class_name': _first(d, ['coordinator_class_name', 'coordinator_class', 'coordinator_kelas']).isNotEmpty
          ? _first(d, ['coordinator_class_name', 'coordinator_class', 'coordinator_kelas'])
          : _first(nested, ['class_name', 'class', 'kelas', 'rombel']),
      'division': division,
      'photo_url': photo,
      'source': 'coordinator',
    }, official: false);
  }

  final result = entries.toList()
    ..sort((a, b) {
      final r = _rank(_text(a['osis_role']))
          .compareTo(_rank(_text(b['osis_role'])));
      if (r != 0) return r;
      return _text(a['name'])
          .toLowerCase()
          .compareTo(_text(b['name']).toLowerCase());
    });
  for (final o in result) {
    if (_text(o['osis_role']).isEmpty) o['osis_role'] = 'Pengurus OSIS';
  }
  return result;
}
