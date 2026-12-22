import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/resources.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/world/sprite_bank.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/simulator.dart';
import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';

/// A game played by the simulator's greedy player for [d], ending at
/// [end] (the harness clock by default), past the tutorial and intro.
GameState playedFor(Duration d, {DateTime? end}) {
  final stop = end ?? appStart;
  var now = stop.subtract(d);
  var s = Engine.skipTutorial(
    GameState.initial(now.millisecondsSinceEpoch),
    now,
  );
  final sim = Simulator();
  const rng = FixedRandomSource(0.5);
  var t = 0;
  while (now.isBefore(stop)) {
    if (t % 2 == 0) s = sim.tap(s, now);
    s = sim.buyBest(s, now);
    now = now.add(const Duration(seconds: 1));
    s = Engine.tick(s, 1, now, rng);
    t++;
  }
  return s.copyWith(
    lastSeenMs: stop.millisecondsSinceEpoch,
    hintsSeen: {
      ...s.hintsSeen,
      'intro',
      'upgrade',
      'dawn',
      'shop',
      for (final r in Resource.values) r.hint,
    },
    seenLessons: {...s.seenLessons, for (final l in Lessons.all) l.id},
  );
}

/// Loads, for real and before the app starts, every sprite the town
/// shows for [g] (loads started inside the test's fake async zone would
/// never finish).
Future<void> preloadTown(
  WidgetTester tester,
  SpriteBank bank,
  GameState g,
) async {
  // With the manifest, so the tier art (1.4) is what gets loaded.
  final town = TownScene()
    ..manifest = bank.manifest
    ..sync(g, appStart);
  await preloadScene(tester, bank, town.scene);
  await tester.runAsync(() => bank.ensure(['prop_scaffold']));
}
