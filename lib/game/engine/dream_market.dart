import 'dart:math' as math;

import '../../config/dream_market.dart';
import '../../config/islands.dart';
import '../model/game_state.dart';
import '../../core/number_format.dart';
import 'economy.dart';
import 'engine.dart';
import 'offers.dart';

/// The Wednesday market. What was bought today is counted with the other
/// daily limits (OffersState.used), so it needs nothing of its own saved.
abstract final class MarketRules {
  static String _key(MarketStall d) => 'market:${d.id}';

  static bool open(GameState s, DateTime now) =>
      now.weekday == DreamMarket.weekday &&
      s.tutorialStep >= GameState.tutorialDone &&
      GrowthRules.level(s) >= DreamMarket.fromLevel;

  /// Today's stalls: goods only for islands the player knows.
  static List<MarketStall> stalls(GameState s, DateTime now) => !open(s, now)
      ? const []
      : [
          for (final d in DreamMarket.all)
            if (switch (d.id) {
              'pearls' => s.islands.visited.contains(IslandId.sleepsea),
              'fruit' => s.islands.visited.contains(IslandId.stargarden),
              'sand' => s.islands.visited.contains(IslandId.dunes),
              'decor' =>
                taken(s, d, now) || DecorRules.fewest(s, any: true) != null,
              _ => true,
            })
              d,
        ];

  static bool taken(GameState s, MarketStall d, DateTime now) =>
      OfferRules.usedToday(s, now, _key(d)) > 0;

  static double price(GameState s, MarketStall d) => clampValue(
    math.max(
      100.0,
      Economy.potentialIncome(s, boosted: false) * d.minutes * 60,
    ),
  ).roundToDouble();

  /// Something here can be bought right now.
  static int ready(GameState s, DateTime now) => stalls(
    s,
    now,
  ).where((d) => !taken(s, d, now) && price(s, d) <= s.dreamlight).length;

  /// Buys [d]. The same state when it can't be.
  static GameState buy(GameState s, MarketStall d, DateTime now) {
    if (!stalls(s, now).contains(d) || taken(s, d, now)) return s;
    final cost = price(s, d);
    if (cost > s.dreamlight) return s;
    var next = OfferRules.stamp(GrowthRules.pay(s, cost), now, _key(d));
    if (d.id == DreamMarket.decor.id) {
      return DecorRules.raise(next, DecorRules.fewest(s, any: true)!);
    }
    return OfferRules.give(next, {
      ...d.gift,
      if (d.id == DreamMarket.sand.id)
        'sand': math
            .max(
              DreamMarket.leastSand,
              s.islands.dunes.lifetimeSand * DreamMarket.sandShare,
            )
            .roundToDouble(),
    }, now);
  }
}
