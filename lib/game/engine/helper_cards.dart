import 'dart:math' as math;

import '../../config/content.dart';
import '../../config/moon_tree.dart';
import '../../config/sleepsea.dart';
import '../../config/towns.dart';
import '../model/game_state.dart';
import 'perks.dart';

/// Helper cards: each loom's helper (by loom id, across towns) collects
/// cards. The best rarity received sets the max level; copies pay for
/// levels; each level multiplies that loom's output. Permanent.
abstract final class HelperCards {
  static CardState of(GameState s, String loomId) =>
      s.cards[loomId] ?? const CardState();

  /// Output bonus per level, including perks.
  static double levelBonus(GameState s) =>
      Cards.levelBonus + Perks.value(s, PerkEffect.cardLevelBonusAdd);

  /// Output multiplier from [loomId]'s card level.
  static double multiplier(GameState s, String loomId) {
    final card = s.cards[loomId];
    if (card == null || card.level <= 0) return 1;
    return math.pow(1 + levelBonus(s), card.level).toDouble();
  }

  static int maxLevel(GameState s, CardState card) =>
      Cards.maxLevel[card.rarity.clamp(0, 3)] +
      Perks.value(s, PerkEffect.cardMaxLevelAdd).round();

  /// Copies the next step costs: a level below the max, a promotion to
  /// the next rarity at the max; null when fully maxed or before the
  /// first card.
  static int? copiesForNext(GameState s, String loomId) {
    final card = of(s, loomId);
    if (card.level <= 0) return null;
    if (card.level < maxLevel(s, card)) {
      final i = card.level - 1;
      return i < Cards.copiesToLevel.length ? Cards.copiesToLevel[i] : null;
    }
    return card.rarity < Rarity.legendary.index
        ? Cards.promoteCopies[card.rarity]
        : null;
  }

  /// Whether the next step for [loomId] is a promotion (rarity up).
  static bool nextIsPromotion(GameState s, String loomId) {
    final card = of(s, loomId);
    return card.level > 0 &&
        card.level >= maxLevel(s, card) &&
        card.rarity < Rarity.legendary.index;
  }

  /// Whether [loomId]'s helper can't improve any more (legendary at max);
  /// further copies would be wasted.
  static bool isMaxed(GameState s, String loomId) =>
      of(s, loomId).level > 0 && copiesForNext(s, loomId) == null;

  /// Levels and promotions [loomId]'s helper still has before it is maxed.
  static int stepsLeft(GameState s, String loomId) {
    final card = of(s, loomId);
    final last = Rarity.legendary.index;
    final top = maxLevel(s, card.copyWith(rarity: last));
    return math.max(0, top - card.level) + math.max(0, last - card.rarity);
  }

  static bool canLevelUp(GameState s, String loomId) {
    final need = copiesForNext(s, loomId);
    return need != null && of(s, loomId).copies >= need;
  }

  /// Spends copies for one level, or for a promotion at the max level.
  /// Refused (same state) if not possible.
  static GameState levelUp(GameState s, String loomId) {
    if (!canLevelUp(s, loomId)) return s;
    final card = of(s, loomId);
    final need = copiesForNext(s, loomId)!;
    final promote = nextIsPromotion(s, loomId);
    return s.copyWith(
      cards: {
        ...s.cards,
        loomId: card.copyWith(
          level: promote ? card.level : card.level + 1,
          rarity: promote ? card.rarity + 1 : card.rarity,
          copies: card.copies - need,
        ),
      },
      stats: s.stats.copyWith(cardLevelUps: s.stats.cardLevelUps + 1),
    );
  }

  /// A loom's helper or a Sleepsea diver.
  static bool known(String id) =>
      Towns.loomById.containsKey(id) || Sleepsea.isCrew(id);

  /// Adds [count] cards of [rarity] to [loomId]'s helper. The first card
  /// makes the helper level 1; a rarer card raises the max level.
  static GameState add(GameState s, String loomId, Rarity rarity, int count) {
    if (count <= 0 || !known(loomId)) return s;
    final card = of(s, loomId);
    var copies = card.copies + Cards.copiesPerCard[rarity.index] * count;
    var level = card.level;
    if (level == 0) {
      level = 1;
      copies -= 1;
    }
    return s.copyWith(
      cards: {
        ...s.cards,
        loomId: CardState(
          rarity: math.max(card.rarity, rarity.index),
          level: level,
          copies: math.max(0, copies),
        ),
      },
    );
  }

  /// The helper (any town) fewest copies away from its next level, or
  /// null when no helper can level. Ties go to the first in town order.
  static String? nearestLevelUp(GameState s) {
    String? best;
    var bestMissing = 1 << 30;
    for (final def in Towns.allLooms) {
      final need = copiesForNext(s, def.id);
      if (need == null) continue;
      final missing = need - of(s, def.id).copies;
      if (missing < bestMissing) {
        bestMissing = missing;
        best = def.id;
      }
    }
    return best;
  }

  /// Sum of every helper's card level.
  static int totalLevels(GameState s) =>
      s.cards.values.fold(0, (sum, c) => sum + c.level);

  /// Helpers whose best card is at least [rarity].
  static int helpersOfRarity(GameState s, int rarity) =>
      s.cards.values.where((c) => c.level > 0 && c.rarity >= rarity).length;
}
