import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

/// 1.8: the mission for the Moon Gate says how long it takes, like the
/// others.
void main() {
  testWidgets('the longest wait of the first night, for the Moon Gate, shows '
      'no clock', (tester) async {
    final q = playedFor(const Duration(minutes: 90));
    final gate = Goals.chain.indexWhere((d) => d.id == 'gate');
    final g = q.copyWith(
      dreamlight: 0,
      totalEarned: 2e9,
      venues: q.venues.copyWith(goal: gate),
      seenLessons: {for (final l in Lessons.all) l.id},
      unlocked: {...q.unlocked}..remove('gate'),
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    final now = h.clock.now();
    final wait = GoalRules.waitSeconds(h.game, now);
    expect(GoalRules.current(h.game)!.done, isFalse);
    expect(wait, greaterThan(60));
    // Nothing to buy, a place that opens by itself: no clock on it (1.9).
    expect(find.textContaining(RegExp(r'^in \d+ (min|h)$')), findsNothing);
    // And it is right: so much more light opens the gate, a bit less not.
    final income = Engine.stationRates(h.game, now, automatedOnly: true).income;
    GoalView after(double share) => GoalRules.current(
      h.game.copyWith(totalEarned: h.game.totalEarned + income * wait! * share),
    )!;
    expect(after(0.95).done, isFalse);
    expect(after(1.05).have, greaterThanOrEqualTo(after(1.05).need));
  });
}
