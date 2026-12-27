import 'dart:io';

import 'package:dreamloom/config/dream_market.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

final _wednesday = DateTime(2027, 3, 10, 12);

GameState _town({double level = 20, Set<IslandId> visited = const {}}) {
  final g = GameState.initial(_wednesday.millisecondsSinceEpoch)
      .copyWith(tutorialStep: GameState.tutorialDone, dreamlight: 1e12);
  return g.copyWith(
    growth: g.growth.copyWith(town: level),
    islands: g.islands.copyWith(visited: visited),
  );
}

void main() {
  test('open on Wednesdays, once the town is big enough', () {
    expect(_wednesday.weekday, DateTime.wednesday);
    for (var d = 0; d < 7; d++) {
      final day = _wednesday.add(Duration(days: d));
      expect(MarketRules.open(_town(), day), d == 0);
    }
    expect(MarketRules.open(_town(level: 11.9), _wednesday), isFalse);
    expect(MarketRules.stalls(_town(level: 5), _wednesday), isEmpty);
  });

  test('island goods are for islands the player knows', () {
    Set<String> ids(GameState g) => {
      for (final d in MarketRules.stalls(g, _wednesday)) d.id,
    };
    expect(ids(_town()), {'card', 'decor', 'shards', 'rare'});
    expect(ids(_town(visited: {IslandId.sleepsea})), contains('pearls'));
    expect(ids(_town(visited: IslandId.values.toSet())), {
      for (final d in DreamMarket.all) d.id,
    });
  });

  test('each stall gives its goods once, for light', () {
    final all = _town(visited: IslandId.values.toSet());
    for (final d in DreamMarket.all) {
      final g = MarketRules.buy(all, d, _wednesday);
      expect(g.dreamlight, lessThan(all.dreamlight), reason: d.id);
      expect(MarketRules.taken(g, d, _wednesday), isTrue);
      expect(MarketRules.buy(g, d, _wednesday), same(g), reason: d.id);
      final got = switch (d.id) {
        'decor' => DecorRules.all(g) - DecorRules.all(all),
        'pearls' => g.islands.sea.pearls[1] - all.islands.sea.pearls[1],
        'fruit' => g.islands.garden.fruit - all.islands.garden.fruit,
        'sand' => g.islands.dunes.sand - all.islands.dunes.sand,
        'shards' => g.shards - all.shards,
        _ => g.cards.length - all.cards.length,
      };
      expect(got, greaterThan(0), reason: d.id);
      // The same stall is back a week later, and the save keeps today's.
      final next = _wednesday.add(const Duration(days: 7));
      expect(MarketRules.taken(g, d, next), isFalse);
      expect(
        MarketRules.taken(GameState.fromJson(g.toJson()), d, _wednesday),
        isTrue,
      );
      // It is no ad and uses none of the ads of the day.
      expect(g.offers.total, all.offers.total);
    }
  });

  test('a stall sells what its sign says', () {
    // Moon shards grow the Moon Tree; moonstones are something else.
    for (final d in DreamMarket.all) {
      final n = RegExp(r'^\d+').firstMatch(d.name)?[0];
      if (n == null) continue;
      expect(d.gift.values.fold(0.0, (a, b) => a + b), double.parse(n));
    }
    final stall = DreamMarket.all.firstWhere((d) => d.gift['shards'] != null);
    expect(stall.name, '${stall.gift['shards']!.round()} moon shards');
  });

  test('nothing without the light, or on another day', () {
    final poor = _town().copyWith(dreamlight: 1);
    expect(MarketRules.ready(poor, _wednesday), 0);
    expect(MarketRules.buy(poor, DreamMarket.decor, _wednesday), same(poor));
    final g = _town();
    expect(MarketRules.ready(g, _wednesday), 4);
    final thursday = _wednesday.add(const Duration(days: 1));
    expect(MarketRules.buy(g, DreamMarket.decor, thursday), same(g));
    expect(MarketRules.ready(g, thursday), 0);
  });

  test('its pictures exist', () {
    for (final d in DreamMarket.all) {
      expect(
        File('assets/3d/webp/islands/${d.picture}.webp').existsSync(),
        isTrue,
        reason: d.picture,
      );
    }
  });
}
