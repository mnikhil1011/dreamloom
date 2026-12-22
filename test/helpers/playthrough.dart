import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

/// Moments the play-through reports, e.g. for store screenshots.
typedef Checkpoint = Future<void> Function(String name);

/// A scripted player: new install, the tutorial through the real UI, then
/// a simple greedy strategy on the fake clock until all eight looms are
/// owned and the first Dawn is reached through the Dawn tab.
Future<Duration> runPlaythrough(
  WidgetTester tester,
  AppHarness h, {
  Checkpoint? checkpoint,
}) async {
  // ---- Tutorial, through the UI.
  await h.tap(tester, 'tap-0');
  await h.play(tester, const Duration(seconds: 2));
  while (h.game.tutorialStep < 2) {
    if (Engine.canBuy(h.game, 0, BuyMode.x1)) {
      await h.tap(tester, 'buy-0');
    } else {
      _tapAll(h);
      await h.play(tester, const Duration(milliseconds: 1100));
    }
  }
  while (!h.game.looms[1].owned) {
    _tapAll(h);
    await h.play(tester, const Duration(seconds: 1));
    if (h.game.dreamlight >= Balance.looms[1].baseCost) {
      await h.tap(tester, 'buy-1');
    } else if (Engine.canBuy(h.game, 0, BuyMode.x1) &&
        h.game.looms[0].level < 8) {
      h.c.buyLoom(0, mode: BuyMode.x1);
    }
  }
  await checkpoint?.call('tutorial');
  while (!h.game.looms[0].hasHelper) {
    _greedyLevels(h, maxIndex: 2, reserve: Balance.looms[0].helperCost);
    _tapAll(h);
    await h.play(tester, const Duration(seconds: 5));
    if (Engine.canHire(h.game, 0)) {
      await h.openTab(tester, 'Helpers');
      await h.tap(tester, 'hire-0');
      await h.openTab(tester, 'Town');
    }
  }
  while (h.game.tutorialStep < GameState.tutorialDone) {
    _tapAll(h);
    _greedyLevels(h, reserve: Engine.loomUpgradeCost(h.game, 0)!);
    await h.play(tester, const Duration(seconds: 10));
    if (Engine.canBuyLoomUpgrade(h.game, 0)) {
      await h.openTab(tester, 'Upgrades');
      await h.tap(tester, 'up-0-buy');
      await h.openTab(tester, 'Town');
    }
  }
  expect(h.game.tutorialStep, GameState.tutorialDone);

  // ---- The night, played greedily one minute at a time.
  final started = h.clock.now();
  var shotLooms = false;
  while (!Economy.canDawn(h.game) || h.game.looms.any((l) => !l.owned)) {
    for (var s = 0; s < 60; s++) {
      _tapAll(h);
      h.clock.advance(const Duration(seconds: 1));
      h.c.advance();
    }
    // Chase nightmares like a player would.
    if (h.game.nightmareVisible) h.c.tapNightmare();
    if (h.container.read(gameProvider).nightmareAdOffer) {
      await h.c.watchNightmareAd();
    }
    _greedy(h);
    if (!shotLooms && h.game.looms.where((l) => l.owned).length >= 6) {
      shotLooms = true;
      await h.settle(tester, frames: 2);
      await checkpoint?.call('looms');
    }
    final elapsed = h.clock.now().difference(started);
    if (elapsed > const Duration(hours: 4)) {
      fail('No Dawn after 4 hours of play: ${h.game.toJson()}');
    }
  }
  await h.settle(tester, frames: 3);
  await checkpoint?.call('night');

  // ---- Dawn, through the UI.
  await h.openTab(tester, 'Dawn');
  await checkpoint?.call('dawn');
  final gain = Economy.dawnGain(h.game);
  await h.tap(tester, 'dawn-button');
  await h.tap(tester, 'dawn-confirm');
  expect(h.game.dawnCount, 1);
  expect(h.game.moonstones, gain);
  expect(h.game.looms.where((l) => l.owned).length, 1);
  await h.openTab(tester, 'Town');
  return h.clock.now().difference(started);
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
void _greedyLevels(AppHarness h, {int maxIndex = 7, double reserve = 0}) {
  for (var guard = 0; guard < 500; guard++) {
    var best = -1;
    var bestCost = double.infinity;
    for (var i = 0; i <= maxIndex; i++) {
      if (!h.game.looms[i].owned && i > 0 && !h.game.looms[i - 1].owned) {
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
  for (final id in flowStations) {
    h.c.useKeeperSkill(id);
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
    if (Engine.canBuyLoomUpgrade(h.game, i)) h.c.buyLoomUpgrade(i);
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
  for (final id in townStations) {
    if (cheap(StationRules.levelCost(h.game, id))) h.c.upgradeStation(id);
  }
  for (final r in StationRules.researchAvailable(h.game)) {
    if (StationRules.canStartResearch(h.game, r.id) && cheap(r.cost)) {
      h.c.startResearch(r.id);
    }
  }
  final next = h.game.looms.indexWhere((l) => !l.owned);
  if (next >= 0) {
    final cost = Balance.looms[next].baseCost;
    if (h.game.dreamlight >= cost) {
      h.c.buyLoom(next, mode: BuyMode.x1);
    } else if (h.game.dreamlight * 4 > cost) {
      return; // save up for the next loom
    }
  }
  _greedyLevels(h);
}
