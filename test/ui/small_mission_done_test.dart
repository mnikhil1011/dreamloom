import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'earn20_test.dart';

/// 2.0: a small mission that fills a wait must not hide the reward of the
/// story mission.
void main() {
  test('a mission done in the meantime is not hidden', () {
    final base = saving();
    final goal = Goals.chain.indexWhere((d) => d.text == 'Build a fifth loom');
    var g = GoalRules.fill(base, appStart);
    expect(GoalRules.current(g)!.small, isTrue);
    // The builder is done.
    g = g.withLoom(4, const LoomState(level: 1));
    expect(GoalRules.mission(g)!.number, goal);
    expect(GoalRules.mission(g)!.done, isTrue);
    g = GoalRules.fill(g, appStart.add(const Duration(seconds: 5)));
    expect(GoalRules.current(g)!.done, isTrue);
  });
}
