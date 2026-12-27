import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

/// 1.8: the mission for the Moon Gate says how long it takes, like the
/// others.
void main() {
  testWidgets('a long wait for the town to grow shows no clock', (
    tester,
  ) async {
    final q = playedFor(const Duration(minutes: 90));
    final gate = Goals.chain.indexWhere(
      (d) => d.kind == GoalKind.town && d.amount == 20,
    );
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
    expect(wait, isNull);
    // Levels, not light: no clock on it (1.9).
    expect(find.textContaining(RegExp(r'^in \d+ (min|h)$')), findsNothing);
  });
}
