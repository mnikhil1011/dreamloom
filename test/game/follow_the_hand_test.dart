import 'package:dreamloom/core/clock.dart';

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// Someone who thinks of nothing: does the mission when they can, buys what
/// the hand points at, taps what is ready, and otherwise waits (1.8: "zero
/// brain"). Returns when each mission was done, in seconds.
List<(int, String)> followTheHand({int minutes = 30}) {
  final start = DateTime(2026, 1, 5, 20);
  var s = GameState.initial(start.millisecondsSinceEpoch);
  final rng = DartRandomSource(7);
  final done = <(int, String)>[];
  for (var t = 0; t < minutes * 60; t++) {
    final now = start.add(Duration(seconds: t));
    s = Engine.tick(s, 1, now, rng);
    if (t % 3 != 0) continue;
    if (!s.well.keeper) s = Engine.tapWell(s, now);
    for (var i = 0; i < Balance.looms.length; i++) {
      if (s.looms[i].owned && !s.looms[i].hasHelper) {
        s = Engine.tapLoom(s, i, now);
      }
    }
    if (!s.post.keeper) s = Engine.tapPost(s, now);
    if (s.tutorialStep < GameState.tutorialDone) {
      if (Engine.canHire(s, 0)) {
        s = Engine.hireHelper(s, 0, now);
      } else if (s.looms[0].level < 2 && Engine.canBuy(s, 0, BuyMode.x1)) {
        s = Engine.buyLevels(s, 0, BuyMode.x1, now);
      }
      continue;
    }
    for (final d in Venues.all) {
      s = VenueRules.collect(s, d, now);
      s = VenueRules.start(s, d, 0, now);
    }
    final goal = GoalRules.current(s)!;
    if (goal.done) {
      done.add((t, goal.def.text));
      s = GoalRules.claim(s, now);
      continue;
    }
    final d = goal.def;
    if (d.kind == GoalKind.cheer) {
      s = TapRules.tap(s, TapRules.working(s).first, now);
    }
    if (d.kind == GoalKind.drops) {
      for (var i = 0; i < Venues.dropSlots; i++) {
        if (!VenueRules.drop(s, i, now)) continue;
        s = VenueRules.catchDrop(s, i, now);
        break;
      }
    }
    final price = GoalRules.cost(s);
    if (price != null && s.dreamlight >= price) {
      // A building's card has one button: what it buys is what they get.
      GameState button(StationId id, {int loom = 0}) {
        final step = StepUps.next(s, id, now, loom: loom)!;
        return step.cost > s.dreamlight
            ? s
            : step.next.copyWith(dreamlight: s.dreamlight - step.cost);
      }

      s = switch (d.kind) {
        GoalKind.loom when s.looms[d.index].owned => button(
          StationId.looms,
          loom: d.index,
        ),
        GoalKind.loom => Engine.buyLevels(s, d.index, BuyMode.x1, now),
        GoalKind.helper => Engine.hireHelper(s, d.index, now),
        GoalKind.keeper => Engine.hireKeeper(s, d.station!, now),
        GoalKind.station => button(d.station!),
        GoalKind.machine => Engine.buyMachine(
          s,
          StationRules.nextMachine(s)!,
          now,
        ),
        GoalKind.venue => VenueRules.build(s, Venues.byId[d.id]!),
        _ => s,
      };
      continue;
    }
    final hand = GoalRules.bestBuy(s, now);
    if (hand == null) continue;
    final loom = hand.startsWith('loom_') ? int.parse(hand.substring(5)) : 0;
    final id = hand.startsWith('loom_')
        ? StationId.looms
        : StationId.values.byName(hand);
    final step = StepUps.next(s, id, now, loom: loom);
    if (step != null && step.cost <= s.dreamlight) {
      s = step.next.copyWith(dreamlight: s.dreamlight - step.cost);
    }
  }
  return done;
}

void main() {
  test('following the mission and the hand is enough for a good start', () {
    final done = followTheHand(minutes: 11);
    // All of chapter four's first half, and hardly a wait.
    expect(done.length, greaterThanOrEqualTo(28));
    for (var i = 1; i < done.length; i++) {
      final (t, what) = done[i];
      expect(t - done[i - 1].$1, lessThanOrEqualTo(150), reason: what);
    }
  });

  test('and it never leaves you waiting long, up to the clock tower', () {
    final done = followTheHand(minutes: 62);
    var tower = false;
    for (var i = 1; i < done.length; i++) {
      final (t, what) = done[i];
      // Under four minutes up to the clock tower, then never over six.
      expect(
        t - done[i - 1].$1,
        lessThanOrEqualTo(tower ? 360 : 230),
        reason: what,
      );
      if (what == 'Raise the Clock Tower') tower = true;
    }
    expect([for (final d in done) d.$2], contains('Hire the Warden'));
  });

  test('the hand rests when the mission is seconds away', () {
    final now = DateTime(2026, 1, 5, 20);
    var g = Engine.skipTutorial(
      GameState.initial(now.millisecondsSinceEpoch),
      now,
    );
    g = GoalRules.tick(g);
    final helper = Goals.chain.indexWhere(
      (d) => d.kind == GoalKind.helper && d.index == 1,
    );
    g = g.copyWith(
      venues: g.venues.copyWith(goal: helper),
      stations: {
        ...g.stations,
        StationId.well: g.well.copyWith(keeper: true, level: 20),
        StationId.post: g.post.copyWith(keeper: true, level: 5),
      },
      looms: [
        g.looms[0].copyWith(level: 20, hasHelper: true),
        g.looms[1].copyWith(level: 1),
        ...g.looms.skip(2),
      ],
      unlocked: {...g.unlocked, 'post', 'loom_helper', 'postmaster'},
    );
    final want = GoalRules.cost(g)!;
    final income = Engine.stationRates(g, now).income;
    expect(income, greaterThan(0));
    // Far from it: something small to buy meanwhile.
    final far = g.copyWith(dreamlight: want * 0.5);
    expect(GoalRules.bestBuy(far, now), isNotNull);
    // Seconds from it: nothing that sends the bar back.
    final near = g.copyWith(dreamlight: want - income * 5);
    expect(GoalRules.bestBuy(near, now), isNull);
    // There: the mission.
    expect(GoalRules.bestBuy(g.copyWith(dreamlight: want), now), 'loom_1');
  });

  test('the one button of a building moves the mission about it', () {
    final now = DateTime(2026, 1, 5, 20);
    final g = Engine.skipTutorial(
      GameState.initial(now.millisecondsSinceEpoch),
      now,
    );
    for (final (i, d) in Goals.chain.indexed) {
      if (d.kind != GoalKind.loom && d.kind != GoalKind.station) continue;
      if (d.kind == GoalKind.loom && d.amount <= 1) continue;
      final station = d.station ?? StationId.looms;
      for (final level in [1, d.amount.toInt() - 1]) {
        final looms = d.kind == GoalKind.loom;
        final s = g.copyWith(
          dreamlight: 1e15,
          unlocked: {for (final u in Unlocks.schedule) u.id},
          venues: g.venues.copyWith(goal: i),
          looms: [
            for (final l in g.looms) l.copyWith(level: level, hasHelper: true),
          ],
          stations: {
            ...g.stations,
            if (!looms)
              station: g.station(station).copyWith(level: level, keeper: true),
          },
        );
        final step = StepUps.next(s, station, now, loom: looms ? d.index : 0);
        expect(step?.kind, StepKind.level, reason: '${d.text} from $level');
      }
    }
  });
}
