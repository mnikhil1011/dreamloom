import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 1.9 took out the clock on requests, the free helper skills and the big
/// arrow. No text in the game may still explain them.
void main() {
  test('nothing talks about what is gone', () {
    final texts = (jsonDecode(
      File('assets/i18n/en.json').readAsStringSync(),
    ) as Map<String, Object?>).values.whereType<String>();
    final gone = RegExp(
      r'helper skill|use their skill|commission|time runs out|big arrow',
      caseSensitive: false,
    );
    expect([
      for (final t in texts)
        if (gone.hasMatch(t)) t,
    ], isEmpty);
  });
}
