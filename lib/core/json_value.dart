/// Pembaca nilai JSON server yang tahan bentuk berubah.
///
/// Server PHP/MySQL sering mengirim flag sebagai 1/"1" dan daftar
/// terbungkus kunci yang berbeda-beda. Membaca hanya `== true`
/// atau satu kunci daftar membuat menu/tombol/daftar hilang
/// diam-diam (audit bug 2026-12-24).

/// true untuk true, 1, "1", "true", "ya", "aktif".
bool jsonBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  final s = '${v ?? ''}'.trim().toLowerCase();
  return s == '1' || s == 'true' || s == 'ya' || s == 'aktif';
}

/// Map aman: bukan map menjadi {} (bukan lempar cast).
Map<String, dynamic> jsonMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

const _listKeys = [
  'data', 'items', 'results', 'children', 'announcements', 'agenda',
  'grades', 'materials', 'tasks', 'exams', 'documents', 'sessions',
  'records', 'users', 'students', 'teachers', 'classes', 'subjects',
  'schedules', 'attendance', 'journals', 'audit_logs', 'audit',
  'suggestions', 'contacts', 'participants', 'permissions', 'notes',
  'proposals', 'devices', 'crash_reports', 'logs', 'aspirations',
  'programs', 'divisions', 'officers', 'members', 'warnings',
  'delegations', 'duties', 'questions', 'banks', 'rows', 'list',
];

/// Daftar dari bentuk apa pun yang masuk akal:
/// - list langsung
/// - map berisi salah satu kunci daftar dikenal
/// - map berisi tepat satu nilai list (kunci baru dari server)
/// - map bersarang {data: {items: [...]}} (rekursi satu lapis)
/// - map id -> item (nilai semua map) menjadi daftar item
/// Selain itu kosong jujur.
List<dynamic> jsonList(dynamic data) {
  if (data is List) return data;
  if (data is Map) {
    for (final k in _listKeys) {
      if (data[k] is List) return data[k] as List;
    }
    final lists = data.values.whereType<List>().toList();
    if (lists.length == 1) return lists.single;
    for (final k in _listKeys) {
      if (data[k] is Map) {
        final inner = jsonList(data[k]);
        if (inner.isNotEmpty) return inner;
      }
    }
    if (data.isNotEmpty && data.values.every((v) => v is Map)) {
      return data.values.toList();
    }
  }
  return const [];
}

/// Daftar map aman dari [jsonList].
List<Map<String, dynamic>> jsonMapList(dynamic data) => jsonList(data)
    .whereType<Map>()
    .map((e) => Map<String, dynamic>.from(e))
    .toList();
