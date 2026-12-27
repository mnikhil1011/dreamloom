import 'dart:convert';

import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/trade.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/stargarden.dart';
import 'package:dreamloom/game/engine/trade.dart';
import 'package:dreamloom/game/model/dunes_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/garden_state.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:dreamloom/game/model/sea_state.dart';
import 'package:dreamloom/game/model/trade_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  const all = {IslandId.sleepsea, IslandId.stargarden, IslandId.dunes};

  GameState game({
    bool boat = true,
    Set<IslandId> visited = all,
    TradeState trade = const TradeState(),
    int dives = 0,
    int harvests = 0,
    int loads = 0,
  }) => quietGame().copyWith(
    islands: IslandsState(
      boatRepaired: boat,
      visited: visited,
      trade: trade,
      sea: SeaState(dives: dives),
      garden: GardenState(harvests: harvests),
      dunes: DunesState(loads: loads),
    ),
  );

  GameState with_(GameState s, {int? dives, int? harvests}) => s.copyWith(
    islands: s.islands.copyWith(
      sea: s.islands.sea.copyWith(dives: dives),
      garden: s.islands.garden.copyWith(harvests: harvests),
    ),
  );

  test('nothing is made before the boat sails', () {
    final s = game(boat: false, dives: 50);
    expect(TradeRules.tick(s, 3600), same(s));
    expect(TradeRules.away(s, 3600), same(s));
  });

  test('the first look: thread in hand, enough for the first light', () {
    final s = TradeRules.tick(game(), 0);
    expect(TradeRules.have(s, IslandId.sleepsea), Trade.firstThread);
    expect(TradeRules.canRaise(s, IslandId.sleepsea), isTrue);
    expect(TradeRules.canRaise(s, IslandId.stargarden), isFalse);
    // A second look finds nothing new.
    expect(TradeRules.tick(s, 0), same(s));
  });

  test('a game from before the ring gets a gift, but not the moon', () {
    final s = TradeRules.tick(game(dives: 5000, harvests: 4, loads: 0), 0);
    expect(TradeRules.have(s, IslandId.stargarden), Trade.oldGameGift);
    expect(TradeRules.have(s, IslandId.dunes), 4);
    expect(TradeRules.have(s, null), 0);
  });

  test('doing things makes goods, less and less for each', () {
    var s = TradeRules.tick(game(), 0);
    final gains = <double>[];
    for (final n in [10, 20, 30]) {
      final before = TradeRules.of(s).made[TradeGood.starlight.index];
      s = TradeRules.tick(with_(s, harvests: n), 0);
      gains.add(TradeRules.of(s).made[TradeGood.starlight.index] - before);
    }
    expect(gains[0], greaterThan(gains[1]));
    expect(gains[1], greaterThan(gains[2]));
    expect(gains[2], greaterThan(0));
  });

  test('counting often or once gives the same', () {
    var often = TradeRules.tick(game(), 0);
    for (var i = 1; i <= 40; i++) {
      often = TradeRules.tick(with_(often, dives: i), 0);
    }
    final once = TradeRules.tick(
      with_(TradeRules.tick(game(), 0), dives: 40),
      0,
    );
    expect(
      TradeRules.of(often).stock[TradeGood.pearl.index],
      closeTo(TradeRules.of(once).stock[TradeGood.pearl.index], 1e-9),
    );
  });

  test('the town spins on while away, for eight hours at most', () {
    final s = TradeRules.tick(game(), 0);
    double thread(GameState g) =>
        TradeRules.of(g).stock[TradeGood.thread.index] - Trade.firstThread;
    expect(thread(TradeRules.away(s, 3600)), Trade.threadAway);
    expect(thread(TradeRules.away(s, 1e7)), 8 * Trade.threadAway);
    expect(thread(TradeRules.away(s, -50)), 0);
    expect(thread(TradeRules.away(s, double.nan)), 0);
  });

  test('lighting pays the good, and helps the island and the town', () {
    final s = TradeRules.tick(game(), 0);
    final up = TradeRules.raise(s, IslandId.sleepsea);
    expect(TradeRules.level(up, IslandId.sleepsea), 1);
    expect(
      TradeRules.have(up, IslandId.sleepsea),
      Trade.firstThread - Trade.cost(0),
    );
    expect(TradeRules.placeBonus(up, IslandId.sleepsea), closeTo(1.04, 1e-9));
    expect(TradeRules.placeBonus(up, IslandId.dunes), 1);
    expect(TradeRules.townBonus(up), closeTo(1.01, 1e-9));
    expect(
      Economy.globalMultiplier(up, boosted: false) /
          Economy.globalMultiplier(s, boosted: false),
      closeTo(1.01, 1e-9),
    );
    // Nothing left for a second one.
    expect(TradeRules.raise(up, IslandId.sleepsea), same(up));
  });

  test('the Lamp Tree makes every star give more', () {
    GameState lit(int n) => game(trade: TradeState(levels: [0, n, 0, 0]));
    final kind = lit(0).islands.garden.known.firstOrNull ?? 0;
    expect(
      GardenRules.dustOf(lit(10), 0, kind) /
          GardenRules.dustOf(lit(0), 0, kind),
      closeTo(1.4, 1e-9),
    );
  });

  test('a landmark can be tended once its island was visited', () {
    const rich = TradeState(stock: [99, 99, 99, 99], seen: [0, 0, 0, 0]);
    final s = game(visited: {IslandId.sleepsea}, trade: rich);
    expect(TradeRules.canRaise(s, IslandId.sleepsea), isTrue);
    expect(TradeRules.canRaise(s, IslandId.stargarden), isFalse);
    expect(TradeRules.canRaise(s, null), isFalse);
    expect(TradeRules.canRaise(game(trade: rich), null), isTrue);
  });

  test('the top is the top', () {
    final s = game(
      trade: const TradeState(
        stock: [1e6, 1e6, 1e6, 1e6],
        levels: [Trade.maxLevel, 0, 0, 0],
      ),
    );
    expect(TradeRules.cost(s, IslandId.sleepsea), isNull);
    expect(TradeRules.raise(s, IslandId.sleepsea), same(s));
    expect(TradeRules.look(0), 0);
    expect(TradeRules.look(Trade.maxLevel), Trade.looks.length);
  });

  test('it is saved, and broken or old saves still load', () {
    const t = TradeState(
      stock: [1.5, 2, 3, 4],
      levels: [1, 2, 3, 4],
      seen: [0, 9, 8, 7],
      made: [5, 6, 7, 8],
    );
    final back = TradeState.fromJson(
      jsonDecode(jsonEncode(t.toJson())) as Map<String, Object?>,
    );
    expect(back, t);
    expect(back.hashCode, t.hashCode);
    expect(TradeState.fromJson(const {}), const TradeState());
    expect(
      TradeState.fromJson(const {
        'stock': [-5, 'x'],
        'levels': [9999, null, -3],
        'seen': 'no',
      }).levels,
      [Trade.maxLevel, 0, 0, 0],
    );
    final s = game(trade: t);
    expect(IslandsState.fromJson(s.islands.toJson()).trade, t);
  });

  test('every landmark takes the good of the place before it', () {
    for (final (i, l) in Trade.landmarks.indexed) {
      expect(l.good.index, i);
      final from = Trade.goodOf(l.good).from;
      expect(from, i == 0 ? null : IslandId.values[i - 1]);
      expect(l.place, i < 3 ? IslandId.values[i] : null);
    }
  });
}
