/// The Night Pass (1.6 launch): 30 steps in 30 days, for playing anywhere.
library;

import 'content.dart';

abstract final class NightPass {
  /// A season lasts this long from the player's own first day of it, so
  /// nobody joins half way through.
  static const int days = 30;
  static const int steps = 30;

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

  /// The paid second row. Off until its looks (weaver outfit, companion
  /// look, town theme) are drawn; nothing of it shows and it can't be
  /// bought while this is false.
  static const bool paidOn = false;
  static const String productId = 'night_pass';

  static Reward free(int step) {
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

  static Reward paid(int step) {
    if (step == steps) {
      return const Reward(stars: 80, cards: 1, cardRarity: Rarity.legendary);
    }
    return step % 5 == 0
        ? const Reward(stars: 40, cards: 1, cardRarity: Rarity.epic)
        : const Reward(stars: 15, shards: 5);
  }
}
