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
      // A slower player may take up to twice as long to the first hire.
      expect(
        result.failures(slack: tap > 2 ? 2 : 1),
        isEmpty,
        reason: 'tap every $tap s',
      );
    }
  });

  test('the first hour (1.4 plan): first buy, looks, six looms', () {
    final r = Simulator().run(dawns: 1);
    expect(r.firstHourFailures(), isEmpty, reason: r.timeline().join('\n'));
    // The Dream Post opens within 30 s and the first keeper by 3 min.
    expect(r.unlockTimes['post'], lessThanOrEqualTo(30));
    expect(r.firstHelperAt, lessThanOrEqualTo(3 * 60));
    expect(r.lookChanges.first, lessThanOrEqualTo(5 * 60));
  });

  test('a playtest-like player (slower taps, reading cards) still makes '
      'the first Dawn in 50-90 min', () {
    final r = Simulator.playtest().run(dawns: 1);
    expect(r.dawnTimes.single, inInclusiveRange(50 * 60, 90 * 60));
    expect(r.firstUpgradeAt, lessThanOrEqualTo(60));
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
    expect(r.firstHelperAt, lessThanOrEqualTo(3 * 60));
    expect(r.dawnTimes.single, inInclusiveRange(50 * 60, 90 * 60));
  });
}
