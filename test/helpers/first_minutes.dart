import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/world/world_camera.dart';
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
  int goals = 0;

  /// When each mission's reward was taken.
  final goalTimes = <double>[];
  final goalNames = <String>[];
  int shows = 0;
  double? tutorialDoneAt;
  double? secondLoomAt;
  double? thirdLoomAt;
  double? firstHelperAt;

  /// Water, first loom and letters all go by themselves.
  double? handsFreeAt;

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
/// screen: the opening story, Luma's finger (tap what she circles), then
/// the town map (tap the well, the looms, the Post and nightmares), the
/// station cards (build looms) and the Upgrades and Keepers tabs. One
/// action round every [roundSeconds] of game time.
Future<FirstMinutesLog> playFirstMinutes(
  WidgetTester tester,
  AppHarness h, {
  int minutes = 10,
  int roundSeconds = 2,
  Future<void> Function(double elapsed)? onRound,
}) async {
  final log = FirstMinutesLog();
  final start = h.clock.now();
  double elapsed() => h.clock.now().difference(start).inMilliseconds / 1000.0;
  var nextMinute = 60.0;
  await h.skipIntro(tester);

  /// Taps [key] in the current tab, scrolling to it like a player would.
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

  Future<void> closeCard() async {
    h.world.widget.home.select(null);
    await tester.pump();
  }

  int spentMarker() =>
      h.game.looms.fold<int>(0, (n, l) => n + l.level) +
      h.game.growth.jobs.length +
      h.game.growth.built +
      h.game.looms.where((l) => l.hasHelper).length +
      h.game.well.level +
      h.game.post.level +
      keeperStations.where((id) => h.game.station(id).keeper).length;

  while (elapsed() < minutes * 60) {
    final before = spentMarker();
    // A tap on the map can land on a pop-up and open the Journal: close
    // whatever is on top, as a player would.
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    for (var k = 0; k < 4 && nav.canPop(); k++) {
      await nav.maybePop();
      await h.settle(tester);
    }
    if (h.container.read(gameProvider).tab != 0) {
      await h.openTab(tester, 'Town');
    }
    final guided = h.game.tutorialStep < GameState.tutorialDone;
    // Luma first: while she circles something, that is all there is.
    final luma = await h.followLuma(tester, taps: 4);
    if (!luma) {
      // The hand cycles, on the map.
      if (!h.game.well.keeper && !h.game.well.running) {
        await h.tapMap(tester, 'well');
      }
      for (var i = 0; i < Balance.looms.length; i++) {
        final l = h.game.looms[i];
        if (l.owned && !l.hasHelper && !l.running && h.game.well.stock > 0) {
          await h.tapMap(tester, 'loom_$i');
        }
      }
      if (Pipeline.postOpen(h.game) &&
          !h.game.post.keeper &&
          !h.game.post.running &&
          h.game.porch > 0) {
        await h.tapMap(tester, 'post');
      }
      // The mission's reward, and the theater's show.
      if (GoalRules.current(h.game)?.done ?? false) {
        log.goalNames.add(GoalRules.current(h.game)!.def.text);
        await tapIfShown('goal-card');
        log.goals++;
        log.goalTimes.add(elapsed());
      }
      for (final t in Venues.all) {
        final v = h.game.venues.venue(t.id);
        if (v.level > 0 && !t.kind.steady) {
          final show = t.kind == VenueKind.show;
          if (VenueRules.ready(h.game, t, h.clock.now()) ||
              (show && !v.playing)) {
            final wasOn = v.playing;
            await h.tapMap(tester, 'venue_${t.id}');
            if (show && wasOn) log.shows++;
          }
        }
      }
      // The small dreams over the square, two a round.
      for (var i = 0, n = 0; i < Venues.dropSlots && n < 2; i++) {
        if (!VenueRules.drop(h.game, i, h.clock.now())) continue;
        await h.tapMap(tester, 'drop_$i');
        n++;
      }
      // A nightmare? Chase it.
      if (h.game.nightmareVisible &&
          await h.tapMap(tester, 'moment_${MomentView.nightmareSeq}')) {
        log.nightmaresTapped++;
      }
      await closeCard();
    }

    // The mission, like a player who only does what the game says.
    if (!luma && !guided) {
      final goal = GoalRules.current(h.game);
      final price = GoalRules.cost(h.game);
      if (goal != null &&
          price != null &&
          h.game.dreamlight >= price &&
          (goal.def.kind != GoalKind.venue || goal.have > 0)) {
        if (await tapIfShown('goal-card')) {
          await h.settle(tester);
          for (final key in switch (goal.def.kind) {
            GoalKind.helper || GoalKind.keeper => ['card-hire'],
            GoalKind.loom || GoalKind.build || GoalKind.unlock => [
              for (final b in GrowthRules.open(h.game)) 'build-${b.id}',
              'card-up-x1',
            ],
            GoalKind.machine => ['card-up-x1'],
            GoalKind.venue => [
              for (final b in GrowthRules.open(h.game)) 'build-${b.id}',
              'venue-buy',
            ],
            _ => ['card-up-x1'],
          }) {
            await tapIfShown(key);
          }
          await closeCard();
        }
      } else if (goal?.def.kind == GoalKind.cheer && !goal!.done) {
        for (var k = 0; k < 3; k++) {
          final who = h.world.town.scene.crew.where((m) => m.point).firstOrNull;
          if (who == null) break;
          final view = tester.getTopLeft(find.byType(WorldHome));
          final cam = h.world.widget.home.camera;
          await tester.tapAt(
            view + cam.toScreen(WorldPoint(who.pos.x, who.pos.z, 0.45)),
          );
          await tester.pump();
          await h.play(tester, const Duration(milliseconds: 400));
        }
      }
    }

    // Shopping, whenever Luma is not pointing at something (in the
    // guided steps 3 and 4 she waits while the player saves up).
    if (!luma && !guided) {
      // Keepers and helpers, from the Keepers tab. The guided hire is
      // worth saving for.
      final saveFor = guided && h.game.tutorialStep == 4
          ? Economy.helperCostFor(h.game, 0)
          : guided
          ? 0.0
          : _nextLoomSaving(h.game);
      var keepers = false;
      for (final id in keeperStations) {
        final cost = StationRules.keeperCost(h.game, id);
        if (cost != null &&
            StationRules.canHireKeeper(h.game, id) &&
            h.game.dreamlight - cost >= saveFor) {
          if (!keepers) await h.openTab(tester, 'Helpers');
          keepers = true;
          await tapIfShown('keeper-hire-${id.name}');
        }
      }
      for (var i = 0; i < Balance.looms.length; i++) {
        if (Engine.canHire(h.game, i)) {
          if (!keepers) await h.openTab(tester, 'Helpers');
          keepers = true;
          await tapIfShown('hire-$i');
        }
      }
      // Levels for the slowest station and loom upgrades, from the
      // Upgrades tab.
      var upgrades = false;
      Future<void> upgradesTab() async {
        if (!upgrades) await h.openTab(tester, 'Upgrades');
        upgrades = true;
      }

      for (var guard = 0; guard < 12; guard++) {
        final slow = Engine.stationRates(h.game, h.clock.now()).bottleneck;
        final String key;
        final double cost;
        if (slow == StationId.looms) {
          var best = -1;
          var bestCost = double.infinity;
          for (var i = 0; i < Balance.looms.length; i++) {
            if (!h.game.looms[i].owned) continue;
            final c = Engine.costFor(h.game, i, BuyMode.x1);
            if (c < bestCost) {
              best = i;
              bestCost = c;
            }
          }
          if (best < 0) break;
          key = 'station-up-loom_$best';
          cost = bestCost;
        } else {
          final c = StepUps.next(h.game, slow, h.clock.now())?.cost;
          if (c == null) break;
          key = 'station-up-${slow.name}';
          cost = c;
        }
        if (h.game.dreamlight - cost < saveFor) break;
        await upgradesTab();
        // Each kind of building has its tab.
        await tapIfShown(
          'group-${Upgrades.tabOf(key.substring('station-up-'.length)).name}',
        );
        final was = spentMarker();
        if (!await tapIfShown(key) || spentMarker() == was) break;
      }
      // A new building: tap its empty plot on the map and build it.
      final next = GrowthRules.open(h.game).firstOrNull;
      if (next != null && GrowthRules.canBuild(h.game, next)) {
        await h.openTab(tester, 'Town');
        h.world.openCard(next.id);
        await h.settle(tester, frames: 6);
        await tapIfShown('build-${next.id}');
        await h.settle(tester, frames: 6);
      }
    }

    if (spentMarker() > before) log.purchases.add(elapsed());
    final owned = h.game.looms.where((l) => l.owned).length;
    if (owned >= 2) log.secondLoomAt ??= elapsed();
    if (owned >= 3) log.thirdLoomAt ??= elapsed();
    if (h.game.looms.any((l) => l.hasHelper) ||
        keeperStations.any((id) => h.game.station(id).keeper)) {
      log.firstHelperAt ??= elapsed();
    }
    if (h.game.tutorialStep >= GameState.tutorialDone) {
      log.tutorialDoneAt ??= elapsed();
    }

    await h.play(tester, Duration(seconds: roundSeconds));
    if (h.game.well.keeper &&
        h.game.post.keeper &&
        h.game.looms.first.hasHelper) {
      log.handsFreeAt ??= elapsed();
    }
    await onRound?.call(elapsed());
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

/// After the tutorial, the mission on top or a new loom within reach (a
/// third of its price in hand) is worth saving for, like the bar that fills
/// on the card shows.
double _nextLoomSaving(GameState g) {
  if (g.tutorialStep < GameState.tutorialDone) return 0;
  bool near(double cost) => g.dreamlight * 3 >= cost;
  final mission = GoalRules.cost(g);
  if (mission != null && near(mission)) return mission;
  final next = GrowthRules.open(g).firstOrNull;
  if (next == null) return 0;
  final cost = GrowthRules.buildCost(g, next);
  return near(cost) ? cost : 0;
}
