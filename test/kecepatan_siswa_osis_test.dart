// Regresi kecepatan siswa/OSIS 2026-12-24: koneksi HTTP
// persisten, cache tidak dihapus registrasi perangkat, OSIS
// dashboard+modul paralel, segarkan tanpa spinner kosong.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/api_client.dart';

void main() {
  test('registrasi perangkat/auth tidak menghapus cache GET', () {
    expect(ApiClient.shouldClearGetCacheAfterWrite('/devices'), isFalse);
    expect(ApiClient.shouldClearGetCacheAfterWrite('/auth/login'), isFalse);
    expect(ApiClient.shouldClearGetCacheAfterWrite('/auth/refresh'), isFalse);
    expect(ApiClient.shouldClearGetCacheAfterWrite('/osis/announcements'),
        isTrue);
    expect(ApiClient.shouldClearGetCacheAfterWrite('/tasks/1/submit'), isTrue);
  });

  test('satu http.Client persisten untuk semua request', () {
    final api = File('lib/core/api_client.dart').readAsStringSync();
    expect(api.contains('final http.Client _http = http.Client();'), isTrue);
    expect(RegExp(r'await http\s*\n\s*\.(get|post|put|patch|delete)')
        .hasMatch(api), isFalse);
    expect(api.contains('request.send()'), isFalse);
  });

  test('OSIS dashboard dan modul paralel, refresh tanpa spinner', () {
    final osis = File('lib/screens/osis_screen.dart').readAsStringSync();
    expect(osis.contains('final dashFuture ='), isTrue);
    expect(osis.contains('final dash = await ApiClient.instance'), isFalse);
    expect(osis.contains('_loading = _officers.isEmpty'), isTrue);
    final expansion =
        File('lib/screens/osis_expansion_screen.dart').readAsStringSync();
    expect(expansion.contains('_items.values.every'), isTrue);
  });
}
