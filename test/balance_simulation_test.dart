import 'package:dreamloom/config/stations.dart';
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

  test('unlocks come on time, and something new every few minutes', () {
    final r = Simulator().run();
    expect(r.pacingFailures(), isEmpty, reason: r.timeline().join('\n'));
    // Districts in their order, each at its target time.
    final order = [
      for (final d in Districts.all.skip(1)) r.unlockTimes[d.unlock]!,
    ];
    expect(order, orderedEquals([...order]..sort()));
  });

  test('no income without the Post, and no runaway loops', () {
    final r = Simulator(tapIntervalSeconds: 2).run(dawns: 1);
    expect(r.unlockTimes['post'], greaterThan(0));
    expect(r.dawnTimes.single, greaterThan(30 * 60));
  });

  test('first day pacing details', () {
    final r = Simulator().run(dawns: 1);
    expect(r.threeLoomsAt, lessThanOrEqualTo(10 * 60));
    expect(r.firstHelperAt, lessThanOrEqualTo(20 * 60));
    expect(r.dawnTimes.single, inInclusiveRange(60 * 60, 120 * 60));
  });
}
