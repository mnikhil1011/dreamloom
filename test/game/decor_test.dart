import 'dart:io';

import 'package:dreamloom/config/decor.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

GameState _town(double level) {
  final g = GameState.initial(0)
      .copyWith(tutorialStep: GameState.tutorialDone, dreamlight: 1e60);
  return g.copyWith(growth: g.growth.copyWith(town: level));
}

DateTime _day(int n) => DateTime(2027, 3, 10 + n, 12);

void main() {
  test('ten pieces of each kind, all of them painted', () {
    expect(Decor.pieces, hasLength(Decor.most));
    for (final d in Decor.pieces) {
      expect(
        File('assets/3d/webp/${d.picture}.webp').existsSync(),
        isTrue,
        reason: d.picture,
      );
    }
    // All of them can stand before the last Town Level.
    for (final b in BuildGroup.values) {
      expect(Decor.opensAt(b, Decor.most - 1), lessThanOrEqualTo(40));
    }
  });

  test('one after the other, each helps the town a little', () {
    var g = _town(7.5);
    const homes = BuildGroup.homes;
    expect(DecorRules.open(g, homes), isFalse);
    expect(DecorRules.add(g, homes, _day(0)), same(g));
    g = _town(59);
    for (var n = 0; n < Decor.most; n++) {
      final income = Economy.globalMultiplier(g, boosted: false);
      final town = g.growth.town;
      final light = g.dreamlight;
      g = DecorRules.add(g, homes, _day(n));
      // One a day.
      expect(DecorRules.add(g, homes, _day(n)), same(g));
      expect(DecorRules.ready(g, _day(n)), isNull);
      expect(DecorRules.count(g, homes), n + 1);
      expect(g.dreamlight, lessThanOrEqualTo(light));
      expect(g.growth.town, greaterThanOrEqualTo(town));
      expect(Economy.globalMultiplier(g, boosted: false), greaterThan(income));
    }
    expect(DecorRules.next(g, homes), isNull);
    expect(DecorRules.cost(g, homes), isNull);
    expect(DecorRules.add(g, homes, _day(20)), same(g));
    expect(DecorRules.multiplier(g), closeTo(1.05, 1e-9));
  });

  test('not without the light for it', () {
    final g = _town(12).copyWith(dreamlight: 1);
    expect(DecorRules.open(g, BuildGroup.homes), isTrue);
    expect(DecorRules.add(g, BuildGroup.homes, _day(0)), same(g));
  });

  test('saved; odd saves are put right', () {
    final g = DecorRules.add(_town(20), BuildGroup.fun, _day(0));
    expect(GameState.fromJson(g.toJson()).growth.decor, {'fun': 1});
    final odd = GrowthState.fromJson({
      'town': 5,
      'decor': {'fun': 99, 'homes': 'x', 'nowhere': 3},
    });
    expect(odd.decor, {'fun': Decor.most});
  });

  test('time away makes the bar fill twice as fast, for a while', () {
    final g = _town(20.1);
    final tired = GrowthRules.pay(
      g,
      Economy.potentialIncome(g, boosted: false) * 1000,
    );
    final fresh = GrowthRules.rested(g, 8 * 3600);
    expect(fresh.growth.rest, greaterThan(0));
    final paid = GrowthRules.pay(
      fresh,
      Economy.potentialIncome(g, boosted: false) * 1000,
    );
    expect(
      paid.growth.town - g.growth.town,
      closeTo(2 * (tired.growth.town - g.growth.town), 1e-9),
    );
    expect(paid.growth.rest, lessThan(fresh.growth.rest));
    // A month away is no more than a night or two.
    expect(
      GrowthRules.rested(g, 30 * 86400).growth.rest,
      GrowthRules.rested(g, 86400.0 * 2).growth.rest,
    );
    // Not on the first evening, nor for a moment, nor a broken clock.
    expect(GrowthRules.rested(_town(9), 8 * 3600).growth.rest, 0);
    expect(GrowthRules.rested(g, 60).growth.rest, 0);
    expect(GrowthRules.rested(g, double.nan).growth.rest, 0);
  });
}
