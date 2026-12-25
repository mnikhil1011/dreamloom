// 1.8, played as a new player: "Send dreams, earn light!" stayed up while
// nothing on the map said how; dreams had to be spun first.
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/luma_guide.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  testWidgets('while Luma waits for light, a hand shows the next tap', (
    tester,
  ) async {
    final g = GameState.initial(appStart.millisecondsSinceEpoch);
    final h = AppHarness(
      save: g
          .copyWith(
            tutorialStep: 3,
            dreamlight: 0,
            hintsSeen: {GameController.introHint},
            unlocked: {...g.unlocked, 'post'},
          )
          .withStation(StationId.well, g.well.copyWith(stock: 0)),
      asIs: true,
    );
    await h.pump(tester);
    await h.settle(tester);
    List<String> hands() => [
      for (final s in h.world.town.scene.sprites)
        if ((s.fx?.point ?? false) || (s.fx?.best ?? false)) s.id,
    ];
    Future<void> set(GameState g) async {
      h.c.debugSetGame(g);
      await h.play(tester, const Duration(milliseconds: 300));
    }

    final guide = tester.state<LumaGuideState>(find.byType(LumaGuide));
    expect(guide.playing, 'tut-3-wait');
    // No moonlight: the well. Moonlight: the loom. A dream: the Post.
    expect(hands(), ['well']);
    await set(
      h.game.withStation(StationId.well, h.game.well.copyWith(stock: 1)),
    );
    expect(hands(), ['loom_0']);
    await set(h.game.copyWith(porch: 1));
    expect(hands(), ['post']);
    // Light to spend: Luma's own finger points, no second hand.
    await set(h.game.copyWith(dreamlight: 1000));
    expect(guide.playing, 'tut-3');
    expect(hands(), isEmpty);
  });
}
