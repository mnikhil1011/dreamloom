/// The Night Pass (1.6 launch): 30 steps in 30 days, for playing anywhere.
library;

import 'content.dart';

abstract final class NightPass {
  /// A season lasts this long from the player's own first day of it, so
  /// nobody joins half way through.
  static const int days = 30;
  static const int steps = 30;

  /// The first season begins at this Town Level.
  static const int fromLevel = 3;

  /// This close to the end, a payment counts for the next season: nobody
  /// buys a pass that is over in a few hours.
  static const int lastDays = 3;

  /// Its card opens by itself, once a season, from this Town Level on.
  static const int cardFrom = 8;

  /// Points each step takes. Three daily missions are a step and a half:
  /// playing on two days of three finishes the pass, without the islands.
  static const int stepPoints = 20;
  static const int points = steps * stepPoints;

  static const int perDaily = 10;
  static const int perWeekly = 20;

  /// A dive, a diver back, a star picked or a caravan sent, and the most a
  /// day's islands give.
  static const int perIsland = 1;
  static const int islandADay = 20;

  /// Bought for one season at a time, at a small price (Nikhil, December
  /// 2026: cheap, not free). Steps count from the season's first day, so
  /// buying late still pays every step reached.
  static const String productId = 'night_pass';

  /// The Midnight Pass: the Night Pass and a second, richer row. Whoever
  /// has the Night Pass pays only the difference.
  static const String midnightId = 'midnight_pass';
  static const String upgradeId = 'midnight_upgrade';
  static const Set<String> products = {productId, midnightId, upgradeId};

  static Reward gift(int step, {bool midnight = false}) {
    if (midnight) {
      if (step == steps) {
        return const Reward(stars: 80, cards: 1, cardRarity: Rarity.legendary);
      }
      return step % 5 == 0
          ? const Reward(stars: 40, cards: 1, cardRarity: Rarity.epic)
          : const Reward(stars: 15, shards: 5);
    }
    if (step == steps) {
      return const Reward(stars: 60, cards: 1, cardRarity: Rarity.epic);
    }
    return switch (step % 5) {
      1 => const Reward(stars: 10),
      2 => const Reward(shards: 10),
      3 => const Reward(cards: 2),
      4 => const Reward(stars: 15),
      _ => const Reward(stars: 25, cards: 1, cardRarity: Rarity.rare),
    };
  }

  /// Everything a season's row holds, for the offer.
  static final Reward all = _sum([for (var i = 1; i <= steps; i++) gift(i)]);
  static final Reward allMidnight = _sum([
    for (var i = 1; i <= steps; i++) gift(i, midnight: true),
  ]);

  static Reward _sum(List<Reward> gifts) {
    var stars = 0, shards = 0, cards = 0;
    for (final r in gifts) {
      stars += r.stars;
      shards += r.shards;
      cards += r.cards;
    }
    return Reward(stars: stars, shards: shards, cards: cards);
  }
}
