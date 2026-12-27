// 1.8, played as a new player: when the Loomworks opened, six lessons came
// back to back for over a minute, over a mission that could be done.
import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/luma_guide.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

GameState _game({required double dreamlight}) {
  final g = quietGame(dreamlight: dreamlight);
  return g.copyWith(
    seenLessons: {for (final l in Lessons.all) l.id}
      ..removeAll(['works', 'boulevard']),
    unlocked: {...g.unlocked, 'works', 'boulevard'},
    venues: g.venues.copyWith(
      goal: Goals.chain.indexWhere((d) => d.kind == GoalKind.machine),
    ),
  );
}

void main() {
  testWidgets('a lesson never covers a mission that can be done now', (
    tester,
  ) async {
    final h = AppHarness(save: _game(dreamlight: 1e12));
    await h.pump(tester);
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    expect(GoalRules.canAct(h.game), isTrue);
    expect(guide.playing, isEmpty);
    // Nothing to do but wait: now Luma has the time.
    h.c.debugSetGame(h.game.copyWith(dreamlight: 0));
    await h.settle(tester);
    expect(guide.playing, 'lesson-works');
  });

  testWidgets('with a mission always within reach it still comes, a minute '
      'later', (tester) async {
    final h = AppHarness(save: _game(dreamlight: 1e9));
    await h.pump(tester);
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    await h.play(tester, const Duration(seconds: 40));
    expect(guide.playing, isEmpty);
    await h.play(tester, const Duration(seconds: 30));
    expect(guide.playing, 'lesson-works');
  });

  testWidgets('two lessons leave time to play in between', (tester) async {
    final h = AppHarness(save: _game(dreamlight: 10));
    await h.pump(tester);
    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    expect(guide.playing, 'lesson-works');
    await h.followLuma(tester, taps: 8);
    expect(h.game.seenLessons, contains('works'));
    h.c.debugSetGame(h.game.copyWith(dreamlight: 0));
    await h.play(tester, const Duration(seconds: 20));
    expect(guide.playing, isEmpty, reason: 'twenty seconds later');
    h.c.debugSetGame(h.game.copyWith(dreamlight: 0));
    await h.play(tester, const Duration(seconds: 30));
    expect(guide.playing, 'lesson-boulevard', reason: 'later it does come');
  });
}
