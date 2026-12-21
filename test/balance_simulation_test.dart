import 'package:flutter_test/flutter_test.dart';

import '../tool/simulator.dart';

/// Runs tool/simulate.dart's greedy player and fails if any balance target
/// from SPEC.md is missed.
void main() {
  test('balance simulator meets every target', () {
    final result = Simulator().run();
    expect(result.failures(), isEmpty, reason: result.log.join('\n'));
  });

  test('targets hold for faster and slower tappers', () {
    for (final tap in [1.0, 4.0]) {
      final result = Simulator(tapIntervalSeconds: tap).run();
      expect(result.failures(), isEmpty, reason: 'tap every $tap s');
    }
  });

  test('first day pacing details', () {
    final r = Simulator().run(dawns: 1);
    expect(r.threeLoomsAt, lessThanOrEqualTo(10 * 60));
    expect(r.firstHelperAt, lessThanOrEqualTo(20 * 60));
    expect(r.dawnTimes.single, inInclusiveRange(60 * 60, 120 * 60));
  });
}
