import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/hud.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA 1.5 playtest: with every building still worked by hand, the goal
/// chip read "Loom helpers in 1m 14s" and stayed there for ten minutes,
/// because nothing earns until the player taps.
void main() {
  String chip(GameState g) => nextUnlockText(g, Engine.nextUnlock(g)!);

  GameState early() => GameState.initial(appStart.millisecondsSinceEpoch)
      .copyWith(
        unlocked: {'well', 'loom', 'post', 'upgrades'},
        totalEarned: 29,
        runEarned: 29,
      );

  test('worked by hand: what is needed, not a time that never passes', () {
    final g = early();
    expect(Engine.stationRates(g, appStart).income, greaterThan(0));
    expect(Engine.stationRates(g, appStart, automatedOnly: true).income, 0);
    expect(chip(g), startsWith('Loom helpers: need '));
  });

  test('keepers everywhere: still a goal, never a time (1.9)', () {
    final g = early();
    final kept = g
        .withLoom(0, g.looms[0].copyWith(hasHelper: true))
        .withStation(StationId.well, g.well.copyWith(keeper: true))
        .withStation(StationId.post, g.post.copyWith(keeper: true, level: 1));
    expect(
      Engine.stationRates(kept, appStart, automatedOnly: true).income,
      greaterThan(0),
    );
    expect(chip(kept), startsWith('Loom helpers: need '));
  });
}
