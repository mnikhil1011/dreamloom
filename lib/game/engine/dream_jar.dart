import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/moon_tree.dart';
import '../model/game_state.dart';
import 'perks.dart';
import 'rewards.dart';

/// The dream jar fills with stars as the player plays; a small purchase
/// (product [DreamJar.productId]) empties it into the player's stars.
abstract final class DreamJarRules {
  static int capacity(GameState s) =>
      DreamJar.capacity + Perks.value(s, PerkEffect.jarCapAdd).round();

  static bool isFull(GameState s) => s.jarStars >= capacity(s);

  /// Whether the jar can be bought open now: only when it is full, so its
  /// price always buys the same.
  static bool canOpen(GameState s) => isFull(s);

  /// Adds play points; every [DreamJar.pointsPerStar] make a star, up to
  /// the capacity (points stop counting when full).
  static GameState addPoints(GameState s, int points) {
    if (points <= 0) return s;
    final cap = capacity(s);
    if (s.jarStars >= cap) return s;
    final total = s.jarPoints + points;
    final stars = math.min(cap, s.jarStars + total ~/ DreamJar.pointsPerStar);
    return s.copyWith(
      jarStars: stars,
      jarPoints: stars >= cap ? 0 : total % DreamJar.pointsPerStar,
    );
  }

  /// Who the bonus card can go to, each with the same chance: shown on
  /// the jar before it is bought, as Google Play asks for random items.
  static List<String> cardHelpers(GameState s) => [
    for (final id in Rewards.cardCandidates(s))
      s.townDef.looms.firstWhere((l) => l.id == id).helperName,
  ];

  /// Grants the jar after a confirmed purchase: its stars and a bonus
  /// card. Granted whatever the fill, because the purchase went through.
  static GameState open(GameState s, int seed) {
    final next = Rewards.grant(
      s.copyWith(jarStars: 0, jarPoints: 0),
      Reward(stars: s.jarStars, cards: 1, cardRarity: DreamJar.bonusCard),
      seed,
    );
    return next.copyWith(
      stats: next.stats.copyWith(jarsOpened: next.stats.jarsOpened + 1),
    );
  }
}
