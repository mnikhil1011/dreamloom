import 'dart:math' as math;

import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

/// What happened in the first minutes, for the tests to check.
class FirstMinutesLog {
  /// Game seconds at which each purchase (level, loom, helper, upgrade)
  /// happened.
  final purchases = <double>[];

  /// Minute-by-minute snapshot: looms owned, helpers, tutorial step.
  final minutes = <({int looms, int helpers, int step, double dreamlight})>[];

  int nightmaresTapped = 0;
  double? tutorialDoneAt;
  double? thirdLoomAt;
  double? firstHelperAt;

  /// Longest stretch without buying anything, in seconds.
  double get longestWait {
    var last = 0.0;
    var worst = 0.0;
    for (final t in purchases) {
      if (t - last > worst) worst = t - last;
      last = t;
    }
    return worst;
  }
}

/// A new player's first [minutes] minutes, played only through what is on
/// screen: tap the loom cards, press Buy and Unlock, follow the tutorial
/// to the Helpers and Upgrades tabs, and tap nightmares. One action
/// round every [roundSeconds] of game time.
Future<FirstMinutesLog> playFirstMinutes(
  WidgetTester tester,
  AppHarness h, {
  int minutes = 10,
  int roundSeconds = 2,
}) async {
  final log = FirstMinutesLog();
  final start = h.clock.now();
  double elapsed() => h.clock.now().difference(start).inMilliseconds / 1000.0;
  var nextMinute = 60.0;

  /// Taps [key], scrolling the list to it like a player would. Only
  /// fails when the control does not exist in the current tab.
  Future<bool> tapIfShown(String key) async {
    final f = find.byKey(Key(key));
    if (f.hitTestable().evaluate().isEmpty) {
      await h.scrollTo(tester, f);
    }
    if (f.evaluate().isEmpty) return false;
    if (f.hitTestable().evaluate().isEmpty) return false;
    await tester.tap(f.first, warnIfMissed: false);
    await tester.pump();
    return true;
  }

  int spentMarker() =>
      h.game.looms.fold<int>(0, (n, l) => n + l.level + l.upgrades) +
      h.game.looms.where((l) => l.hasHelper).length;

  while (elapsed() < minutes * 60) {
    final before = spentMarker();
    final tab = h.container.read(gameProvider).tab;
    if (tab != 0) await h.openTab(tester, 'Town');

    // Draw moonlight at the well (through the controller until the town
    // screen has its own Moon Well control).
    h.c.tapWell();
    // Tap every idle loom card that is on screen.
    for (var i = 0; i < Balance.looms.length; i++) {
      final l = h.game.looms[i];
      if (l.owned && !l.hasHelper && !l.running) {
        // The card when it is on screen; the town scene's loom otherwise.
        if (!await tapIfShown('tap-$i')) h.c.tapLoom(i);
      }
    }
    // What the tutorial asks for next is worth saving for: the first
    // loom helper, then the first upgrade.
    final step = h.game.tutorialStep;
    final saveFor = switch (step) {
      3 when UnlockRules.isOpen(h.game, 'loom_helper') => Economy.helperCostFor(
        h.game,
        0,
      ),
      4 => Engine.loomUpgradeCost(h.game, 0) ?? 0.0,
      _ => _nextLoomSaving(h.game),
    };
    // Send the Dream Post, and hire keepers as they open (likewise).
    h.c.tapPost();
    for (final id in keeperStations) {
      final cost = StationRules.keeperCost(h.game, id);
      if (cost != null && h.game.dreamlight - cost >= saveFor) {
        h.c.hireKeeper(id);
      }
    }
    // Keep the well and the Post ahead of the looms.
    for (var guard = 0; guard < 20; guard++) {
      final slow = Engine.stationRates(h.game, h.clock.now()).bottleneck;
      if (slow == StationId.looms) break;
      final cost = StationRules.levelCost(h.game, slow);
      if (cost == null || h.game.dreamlight - cost < saveFor) break;
      final before = h.game;
      h.c.upgradeStation(slow);
      if (identical(before, h.game)) break;
    }
    // A nightmare? Chase it.
    if (h.game.nightmareVisible && await tapIfShown('nightmare')) {
      log.nightmaresTapped++;
    }
    // Hire when the Helpers tab has something affordable.
    for (var i = 0; i < Balance.looms.length; i++) {
      if (Engine.canHire(h.game, i)) {
        await h.openTab(tester, 'Helpers');
        await h.tap(tester, 'hire-$i');
        await h.openTab(tester, 'Town');
      }
    }
    // Buy loom upgrades when affordable.
    for (var i = 0; i < Balance.looms.length; i++) {
      if (Engine.canBuyLoomUpgrade(h.game, i)) {
        await h.openTab(tester, 'Upgrades');
        await h.tap(tester, 'up-$i-buy');
        await h.openTab(tester, 'Town');
      }
    }
    // Buy the cheapest affordable loom level or unlock on screen, but
    // save up for a helper once the first one is within reach.
    final reserve = h.game.looms.any((l) => l.hasHelper)
        ? 0.0
        : Balance.looms[0].helperCost * 0.5;
    for (var guard = 0; guard < 20; guard++) {
      var best = -1;
      var bestCost = double.infinity;
      // Levels only help where the looms are the slowest station (the
      // screen marks it); a new loom always does.
      final loomsSlow =
          Engine.stationRates(h.game, h.clock.now()).bottleneck ==
          StationId.looms;
      for (var i = 0; i < Balance.looms.length; i++) {
        if (i > 0 && !h.game.looms[i - 1].owned) break;
        if (h.game.looms[i].owned && !loomsSlow) continue;
        final cost = Engine.costFor(h.game, i, BuyMode.x1);
        if (cost < bestCost) {
          best = i;
          bestCost = cost;
        }
      }
      // A new loom may use the savings, except the tutorial's.
      final isNew =
          best >= 0 &&
          !h.game.looms[best].owned &&
          h.game.tutorialStep >= GameState.tutorialDone;
      final spendable = isNew
          ? h.game.dreamlight
          : h.game.tutorialStep < GameState.tutorialDone
          ? h.game.dreamlight - saveFor
          : h.game.dreamlight - math.max(reserve, saveFor);
      if (best < 0 || bestCost > spendable) break;
      if (!await tapIfShown('buy-$best')) break;
    }

    if (spentMarker() > before) log.purchases.add(elapsed());
    final owned = h.game.looms.where((l) => l.owned).length;
    if (owned >= 3) log.thirdLoomAt ??= elapsed();
    if (h.game.looms.any((l) => l.hasHelper)) log.firstHelperAt ??= elapsed();
    if (h.game.tutorialStep >= GameState.tutorialDone) {
      log.tutorialDoneAt ??= elapsed();
    }

    await h.play(tester, Duration(seconds: roundSeconds));
    if (elapsed() >= nextMinute) {
      nextMinute += 60;
      log.minutes.add((
        looms: owned,
        helpers: h.game.looms.where((l) => l.hasHelper).length,
        step: h.game.tutorialStep,
        dreamlight: h.game.dreamlight,
      ));
    }
  }
  return log;
}

/// After the tutorial, a new loom within reach (a third of its price in
/// hand) is worth saving for, like the screen's "next loom" goal shows.
double _nextLoomSaving(GameState g) {
  if (g.tutorialStep < GameState.tutorialDone) return 0;
  final next = g.looms.indexWhere((l) => !l.owned);
  if (next < 0) return 0;
  final cost = Engine.costFor(g, next, BuyMode.x1);
  return g.dreamlight * 3 >= cost ? cost : 0;
}
