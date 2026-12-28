import 'dart:io';

import 'package:dreamloom/ui/guide/luma_lessons.dart';
import 'package:flutter_test/flutter_test.dart';

/// QA (1.4 new-player playtest): two lines a new player reads in the
/// first two minutes were wrong.
void main() {
  test('the upgrade lesson points at the badge, not a tap', () {
    // Since 1.4 a tap only does the station's job; the card opens from
    // the arrow badge (or a long press).
    final said = lessons['upgrades']!.lines.map((l) => l.text).join(' ');
    expect(said, isNot(contains('Tap any building')));
    expect(said, contains('arrow badge'));
  });

  test('the slowest step is said in one plain word (1.9.1)', () {
    final words = File('assets/i18n/en.json').readAsStringSync().toLowerCase();
    for (final w in ['slowing', 'bottleneck', 'fix it']) {
      expect(words, isNot(contains(w)), reason: w);
    }
  });
}
