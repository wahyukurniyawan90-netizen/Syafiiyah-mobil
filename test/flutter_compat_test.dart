// Penjaga kompatibilitas Flutter laptop Sandi (3.27.3).
// API di bawah baru ada di Flutter lebih baru dan membuat build
// di laptop Sandi gagal (activeThumbColor: 2026-12-18 dan
// terulang 2026-12-19 di Kotak Saran). Pakai API lama setara:
// activeColor, CardTheme, DialogTheme. WidgetStateProperty wajib
// (MaterialStateProperty generik gagal build 2026-12-25).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/ bebas API Flutter yang belum ada di Flutter Sandi', () {
    const banned = [
      'activeThumbColor',
      'inactiveThumbColor',
      'activeTrackColor',
      'inactiveTrackColor',
      'CardThemeData',
      'DialogThemeData',
      'MaterialState',
      'fontSizeFactor',
      'fontSizeDelta',
      'RoundedSuperellipseBorder',
      'RadioGroup',
      'toARGB32',
    ];
    final offenders = <String>[];
    for (final entity
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!entity.path.endsWith('.dart')) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].trimLeft();
        if (line.startsWith('//')) continue; // komentar aturan boleh
        for (final word in banned) {
          if (line.contains(word)) {
            offenders.add('${entity.path}:${i + 1} $word');
          }
        }
      }
    }
    expect(offenders, isEmpty,
        reason: 'API Flutter baru dilarang (AGENTS.md): $offenders');
  });
}
