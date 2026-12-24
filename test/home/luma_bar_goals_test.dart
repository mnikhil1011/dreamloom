import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA (1.5 UX review): the goals moved to the bottom right, under Luma's
/// hint bar ("Helpers are coming!"), which covered the goal chip, its X
/// and half the goals button for most of the tutorial.
void main() {
  for (final (size, font) in [
    (const Size(320, 640), 1.0),
    (const Size(360, 800), 1.0),
    (const Size(360, 800), 2.0),
    (const Size(411, 860), 1.0),
  ]) {
    testWidgets(
      'the hint bar is alone, and off the Center button at $size, font $font',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = font;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        var g = GameState.initial(appStart.millisecondsSinceEpoch);
        g = Engine.skipTutorial(g, appStart);
        final h = AppHarness(save: quietGame());
        await h.pump(tester, width: size.width, height: size.height);
        h.c.debugSetGame(
          g.copyWith(
            tutorialStep: 4,
            unlocked: {'well', 'loom', 'post'},
            hintsSeen: h.game.hintsSeen,
            dreamlight: 13,
          ),
        );
        await h.settle(tester);
        expect(find.byKey(const Key('luma-wait')), findsOneWidget);
        // One hint at a time (1.8): the goals wait until Luma is done.
        for (final k in ['next-unlock', 'goals-button']) {
          expect(find.byKey(Key(k)), findsNothing, reason: k);
        }
        // Panned away, the Center button does not lie under the bar.
        h.world.widget.home.camera.panBy(const Offset(-900, -700));
        await h.settle(tester);
        final moved = tester.getRect(find.byKey(const Key('luma-wait')));
        final center = tester.getRect(find.byKey(const Key('center-map')));
        expect(moved.overlaps(center), isFalse, reason: '$center under $moved');
      },
    );
  }
}
