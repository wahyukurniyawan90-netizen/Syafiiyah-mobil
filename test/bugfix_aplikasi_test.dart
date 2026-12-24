// Regresi 4 bug audit 2026-12-24: PATCH aspirasi OSIS,
// field pengumuman OSIS, parser daftar/flag 1/"1", Beranda
// kosong total bila satu data berubah bentuk.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/core/api_client.dart';
import 'package:safiyah_mobile/core/json_value.dart';

void main() {
  test('flag server 1/"1"/true terbaca, 0/"0"/null tidak', () {
    for (final v in [true, 1, '1', 'true', 'ya']) {
      expect(jsonBool(v), isTrue, reason: '$v');
    }
    for (final v in [false, 0, '0', 'false', null, '']) {
      expect(jsonBool(v), isFalse, reason: '$v');
    }
  });

  test('parser daftar tahan kunci baru dan bentuk bersarang', () {
    expect(jsonList([1, 2]), [1, 2]);
    expect(jsonList({'items': [1]}), [1]);
    expect(jsonList({'aspirations': [1, 2]}), [1, 2]);
    expect(jsonList({'kunci_baru_server': [3]}), [3]);
    expect(jsonList({'data': {'items': [4]}}), [4]);
    expect(jsonList({'5': {'id': 5}, '6': {'id': 6}}).length, 2);
    expect(jsonList({'items': []}), isEmpty);
    expect(jsonList(null), isEmpty);
    expect(jsonMapList({'items': [{'id': 1}, 'bukan map']}).length, 1);
    expect(jsonMap('bukan map'), isEmpty);
  });

  test('pengumuman OSIS mengirim content, bukan description', () {
    final body = ApiClient.osisCreateBody('announcements',
        title: 'Judul', description: 'Isi pengumuman');
    expect(body, {'title': 'Judul', 'content': 'Isi pengumuman'});
    final agenda = ApiClient.osisCreateBody('agenda',
        title: 'Rapat', description: 'Di aula', date: '2026-12-25');
    expect(agenda['description'], 'Di aula');
    expect(agenda['date'], '2026-12-25');
  });

  test('PATCH didukung dan Beranda tidak cast mentah', () {
    final api = File('lib/core/api_client.dart').readAsStringSync();
    expect(api.contains("method == 'PATCH'"), isTrue);
    expect(api.contains('.patch(uri'), isTrue);
    final home =
        File('lib/screens/home_dashboard_screen.dart').readAsStringSync();
    expect(home.contains("sectionDyn('Ringkasan'"), isTrue);
    expect(home.contains('results[0] as Map'), isTrue); // di dalam cek is Map
    expect(RegExp(r'results\[\d+\] as List').hasMatch(home), isFalse);
    expect(RegExp(r'r\[\d+\] as (List|Map)').hasMatch(home), isFalse);
  });
}
