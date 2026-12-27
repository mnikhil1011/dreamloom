import 'package:dreamloom/config/roster.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dreamloom/game/engine/engine.dart';

import '../tool/long_sim.dart';

/// Runs the simulator's players for their first days and checks the start,
/// which decides whether someone keeps the game. The month is in
/// balance_long_test.dart.
void main() {
  late LongSimResult free;

  setUpAll(() => free = LongSimulator(PlayerProfile.free).run(days: 2));

  test('the first levels come fast', () {
    double minute(int l) => free.levels[l]!.play / 60;
    expect(minute(2), lessThanOrEqualTo(3));
    expect(minute(5), inInclusiveRange(4.5, 13));
    expect(minute(10), inInclusiveRange(20, 40));
    expect(free.first('look')!.play, lessThanOrEqualTo(5 * 60));
  });

  test('in the first ten minutes a buy comes every few seconds', () {
    final gaps = free.gaps(0, 600);
    expect(gaps[gaps.length ~/ 2], lessThanOrEqualTo(20));
    expect(free.firstHourGap, lessThanOrEqualTo(180));
  });

  test('the first evening builds a real town', () {
    final s = free.days.first.s;
    for (final id in ['loom_3', 'works', 'board', 'lantern', 'boulevard']) {
      expect(GrowthRules.isBuilt(s, id), isTrue, reason: id);
    }
    expect(s.growth.level, greaterThanOrEqualTo(10));
  });

  test('buildings open in the order of their Town Levels', () {
    for (var i = 1; i < Roster.all.length; i++) {
      expect(
        Roster.all[i].level,
        greaterThanOrEqualTo(Roster.all[i - 1].level),
        reason: Roster.all[i].id,
      );
    }
  });
}
