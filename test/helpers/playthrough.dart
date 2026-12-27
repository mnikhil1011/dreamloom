import 'dart:math' as math;

import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/simulator.dart';
import 'app_harness.dart';

/// Moments the play-through reports, e.g. for store screenshots.
typedef Checkpoint = Future<void> Function(String name);

/// How the scripted player shops during the night.
enum Shopper {
  /// Best payback first, the way the card tips steer a player (fix the
  /// slowest step, then whatever pays back soonest): the simulator's
  /// ranking, applied to the live game.
  payback,

  /// A casual player: keepers, the slowest station, then the cheapest
  /// loom levels, looking at the shop every 15 s.
  casual,
}

/// A scripted player: new install, the tutorial through the real UI, then
/// a shopping strategy on the fake clock until Town Level [until], with a
/// building bought on the Build tab.
Future<Duration> runPlaythrough(
  WidgetTester tester,
  AppHarness h, {
  Checkpoint? checkpoint,
  Shopper shopper = Shopper.payback,
  int until = 10,
}) async {
  final sim = Simulator(tapIntervalSeconds: 4);
  // ---- Tutorial, through the UI: skip the story, then follow Luma's
  // finger. While she waits (the Post being built, saving up), the
  // player works the stations by hand.
  await h.skipIntro(tester);
  var shotTutorial = false;
  for (var round = 0; round < 3000; round++) {
    if (h.game.tutorialStep >= GameState.tutorialDone) break;
    if (!shotTutorial && h.game.tutorialStep >= 2) {
      shotTutorial = true;
      await checkpoint?.call('tutorial');
    }
    if (!await h.followLuma(tester)) {
      _tapAll(h);
      // Saving for the first helper: only the spare goes on levels.
      if (h.game.tutorialStep == 4) {
        _greedyLevels(h, reserve: Economy.helperCostFor(h.game, 0));
      }
    }
    await h.play(tester, const Duration(seconds: 1));
  }
  if (!shotTutorial) await checkpoint?.call('tutorial');
  expect(h.game.tutorialStep, GameState.tutorialDone);

  // ---- The evening, played greedily one minute at a time.
  final started = h.clock.now();
  var shotLooms = false;
  while (h.game.growth.level < until) {
    // A look at the shop every 15 s (1.4: was every minute, which left
    // this player far behind the simulator's playtest-like player).
    for (var s = 0; s < 15; s++) {
      _tapAll(h);
      h.clock.advance(const Duration(seconds: 1));
      h.c.advance();
    }
    // Chase nightmares like a player would.
    if (h.game.nightmareVisible) h.c.tapNightmare();
    // Takes the nightmare's bonus, as before; the other offers are extra.
    final offer = OfferRules.showing(h.game, null, h.c.now);
    if (offer?.kind == AdPlacement.nightmare) await h.c.takeOffer(offer!);
    switch (shopper) {
      case Shopper.payback:
        // What a player does on the map between purchases (keeper
        // skills, a lantern, the market's featured dream, the things to
        // catch, a minigame round), then the purchases, best payback
        // first. The same player as the simulator's playtest model.
        final now = h.clock.now();
        h.c.catchMote();
        for (final id in _slowest(h.game)) {
          h.c.tapBoost(id);
        }
        h.c.lightLantern(Engine.stationRates(h.game, now).bottleneck);
        if (Pipeline.marketOpen(h.game)) {
          h.c.setFeatured(
            Pipeline.bestKind(h.game, now.millisecondsSinceEpoch),
          );
        }
        for (final m in Engine.moments(h.game, now)) {
          if (m.kind == MomentKind.merchant &&
              m.price > h.game.dreamlight * 0.2) {
            h.c.dismissMoment(m.seq);
          } else {
            h.c.tapMoment(m.seq);
          }
        }
        var g = h.game;
        for (final def in Minigames.shipped) {
          if (MinigameRules.canStart(g, def.id, now)) {
            g = MinigameRules.simulatePlay(g, def.id, now);
          }
        }
        g = sim.buyBest(sim.story(g, now), now);
        if (!identical(g, h.game)) h.c.debugSetGame(g);
      case Shopper.casual:
        _greedy(h);
    }
    if (!shotLooms && h.game.looms.where((l) => l.owned).length >= 4) {
      shotLooms = true;
      await h.settle(tester, frames: 2);
      await _hearLuma(tester, h);
      await checkpoint?.call('looms');
    }
    final elapsed = h.clock.now().difference(started);
    if (elapsed > const Duration(hours: 4)) {
      fail('No Town Level $until after 4 hours of play: ${h.game.toJson()}');
    }
  }
  await h.settle(tester, frames: 3);
  await _hearLuma(tester, h);
  await checkpoint?.call('night');

  // ---- A building, through the Build tab.
  await h.openTab(tester, 'Build');
  await checkpoint?.call('build');
  final next = GrowthRules.open(h.game).firstOrNull;
  if (next != null) {
    h.c.debugSetGame(
      h.game.copyWith(
        dreamlight: math.max(
          h.game.dreamlight,
          GrowthRules.buildCost(h.game, next),
        ),
        growth: h.game.growth.copyWith(jobs: const []),
      ),
    );
    await h.settle(tester);
    await h.tap(tester, 'build-${next.id}');
    expect(GrowthRules.stage(h.game, next), isNot(BuildingStage.open));
  }
  await h.openTab(tester, 'Town');
  return h.clock.now().difference(started);
}

/// Luma's lessons for what opened meanwhile, heard out (she leaves a few
/// seconds between lessons).
Future<void> _hearLuma(WidgetTester tester, AppHarness h) async {
  for (var i = 0; i < 30; i++) {
    if (await h.followLuma(tester)) continue;
    await h.play(tester, const Duration(seconds: 6));
    if (!await h.followLuma(tester)) break;
  }
}

/// One hand cycle wherever there is no keeper: the well, the looms and
/// the Post.
void _tapAll(AppHarness h) {
  h.c.tapWell();
  for (var i = 0; i < h.game.looms.length; i++) {
    final l = h.game.looms[i];
    if (l.owned && !l.hasHelper && !l.running) h.c.tapLoom(i);
  }
  h.c.tapPost();
  h.c.runLine();
}

/// Buys the cheapest next level among looms up to [maxIndex] while it
/// leaves at least [reserve] unspent.
void _greedyLevels(
  AppHarness h, {
  int maxIndex = 7,
  double reserve = 0,
  bool whileSlowest = false,
}) {
  for (var guard = 0; guard < 500; guard++) {
    if (whileSlowest &&
        Engine.stationRates(h.game, h.clock.now()).bottleneck !=
            StationId.looms) {
      return;
    }
    var best = -1;
    var bestCost = double.infinity;
    for (var i = 0; i <= maxIndex; i++) {
      if (!h.game.looms[i].owned) {
        continue;
      }
      final cost = Economy.levelCost(Balance.looms[i], h.game.looms[i].level);
      if (cost < bestCost) {
        bestCost = cost;
        best = i;
      }
    }
    if (best < 0 || bestCost > h.game.dreamlight - reserve) return;
    h.c.buyLoom(best, mode: BuyMode.x1);
  }
}

/// Helpers and upgrades first when affordable, then unlock the next loom,
/// then spread levels.
void _greedy(AppHarness h) {
  final now = h.clock.now();
  for (final id in keeperStations) {
    h.c.hireKeeper(id);
  }
  h.c.catchMote();
  for (final id in _slowest(h.game)) {
    h.c.tapBoost(id);
  }
  // Keep the well and the Post ahead of the looms.
  for (var guard = 0; guard < 200; guard++) {
    final slow = Engine.stationRates(h.game, now).bottleneck;
    if (slow == StationId.looms) break;
    final before = h.game;
    if (slow == StationId.post &&
        (StationRules.carrierCost(h.game) ?? double.infinity) <
            (StationRules.levelCost(h.game, slow) ?? double.infinity)) {
      h.c.buyCarrier();
    } else {
      h.c.upgradeStation(slow);
    }
    if (identical(before, h.game)) break;
  }
  for (var i = 0; i < h.game.looms.length; i++) {
    if (Engine.canHire(h.game, i)) h.c.hireHelper(i);
  }
  // The town: a lantern on the slowest station, the best price at the
  // market, and machines, town levels and research while they are cheap.
  h.c.lightLantern(Engine.stationRates(h.game, now).bottleneck);
  if (Pipeline.marketOpen(h.game)) {
    h.c.setFeatured(Pipeline.bestKind(h.game, now.millisecondsSinceEpoch));
  }
  bool cheap(double? cost) => cost != null && cost < h.game.dreamlight * 0.1;
  for (final m in Machine.values) {
    while (cheap(StationRules.machineCost(h.game, m))) {
      final before = h.game;
      h.c.buyMachine(m);
      if (identical(before, h.game)) break;
    }
  }
  for (final id in supportStations) {
    if (cheap(StationRules.levelCost(h.game, id))) h.c.upgradeStation(id);
  }
  for (final r in StationRules.researchAvailable(h.game)) {
    if (StationRules.canStartResearch(h.game, r.id) && cheap(r.cost)) {
      h.c.startResearch(r.id);
    }
  }
  final next = GrowthRules.open(h.game).firstOrNull;
  if (next != null && GrowthRules.freeBuilders(h.game) > 0) {
    if (GrowthRules.canBuild(h.game, next)) {
      h.c.buildPlot(next);
    } else if (h.game.dreamlight * 4 > GrowthRules.buildCost(h.game, next)) {
      return; // save up for the next building
    }
  }
  // Loom levels only while the looms are the slowest step (the card's
  // "slowing you" tip): otherwise save for the well or the Post.
  _greedyLevels(h, whileSlowest: true);
}

/// The buildings a person would tap: the slowest step of the town.
List<String> _slowest(GameState g) {
  final slow = Pipeline.rates(g).bottleneck;
  return [
    for (final id in TapRules.working(g))
      if (id.startsWith(slow == StationId.looms ? 'loom_' : slow.name)) id,
  ];
}
