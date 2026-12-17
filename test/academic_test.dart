import 'package:flutter_test/flutter_test.dart';
import 'package:safiyah_mobile/screens/academic_module_screen.dart';

void main() {
  test('Empty response stays empty', () {
    for (final key in [
      'items',
      'sessions',
      'records',
      'assignments',
      'delegations',
      'logs'
    ]) {
      expect(academicItems({key: [], 'total': 0}), isEmpty);
    }
  });
  test('Handles records and list responses', () {
    final row = {'id': 1};
    expect(academicItems(row), [row]);
    expect(academicItems([row]), [row]);
    expect(
        academicItems({
          'records': [row]
        }),
        [row]);
    expect(academicItems(null), isEmpty);
  });
}
