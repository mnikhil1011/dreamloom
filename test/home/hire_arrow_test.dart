import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA (1.5 UX review): arrows show only when something is affordable, but
/// that looked at upgrades alone. Luma's hire step says "Tap the arrow
/// badge", and with a well at Lv 8 the keeper (40) is affordable before
/// the next level (62): no arrow, and a tap on the well only draws.
void main() {
  Future<AppHarness> town(WidgetTester tester, double dreamlight) async {
    var g = GameState.initial(appStart.millisecondsSinceEpoch);
    g = Engine.skipTutorial(g, appStart);
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    h.c.debugSetGame(
      g
          .copyWith(
            tutorialStep: 4,
            unlocked: {'well', 'loom', 'post', 'well_keeper'},
            hintsSeen: h.game.hintsSeen,
            dreamlight: dreamlight,
          )
          .withStation(StationId.well, g.well.copyWith(level: 8)),
    );
    await h.settle(tester);
    return h;
  }

  bool arrow(AppHarness h) => h.world.town.scene.byId('well')!.fx!.badge;

  testWidgets('a keeper you can hire shows the arrow Luma asks for', (
    tester,
  ) async {
    final h = await town(tester, 50);
    expect(StationRules.canHireKeeper(h.game, StationId.well), isTrue);
    expect(StationRules.canBuyLevel(h.game, StationId.well), isFalse);
    expect(arrow(h), isTrue);
  });

  testWidgets('no arrow while neither is affordable', (tester) async {
    final h = await town(tester, 20);
    expect(arrow(h), isFalse);
  });
}
