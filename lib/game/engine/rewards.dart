import '../../config/content.dart';
import '../model/game_state.dart';
import 'helper_cards.dart';
import 'seeded.dart';

/// Grants [Reward]s. Cards go to helpers picked from a seed so the same
/// mission or commission always gives the same cards.
abstract final class Rewards {
  /// Loom ids that can receive cards: the current town's owned looms
  /// whose helper card isn't maxed, else any owned loom, else the town's
  /// first loom.
  static List<String> cardCandidates(GameState s) {
    final looms = s.townDef.looms;
    final owned = [
      for (var i = 0; i < looms.length; i++)
        if (s.looms[i].owned) looms[i].id,
    ];
    if (owned.isEmpty) return [looms.first.id];
    final open = [
      for (final id in owned)
        if (!HelperCards.isMaxed(s, id)) id,
    ];
    return open.isEmpty ? owned : open;
  }

  /// The loom id that card number [k] of a reward with [seed] goes to.
  static String cardTarget(GameState s, int seed, int k) {
    final c = cardCandidates(s);
    return c[Seeded.below(c.length, seed, k, 77)];
  }

  /// Grants [r]. Cards go to [cardLoom] when given (a commission's own
  /// helper), else to seeded picks from [cardCandidates].
  static GameState grant(GameState s, Reward r, int seed, {String? cardLoom}) {
    if (r.isEmpty) return s;
    var next = s.copyWith(
      stars: s.stars + r.stars,
      shards: s.shards + r.shards,
      stats: r.shards > 0
          ? s.stats.copyWith(shardsEarned: s.stats.shardsEarned + r.shards)
          : null,
    );
    for (var k = 0; k < r.cards; k++) {
      final target = cardLoom != null && !HelperCards.isMaxed(next, cardLoom)
          ? cardLoom
          : cardTarget(s, seed, k);
      next = HelperCards.add(next, target, r.cardRarity, 1);
    }
    return next;
  }

  /// Adds shards (and counts them as earned).
  static GameState addShards(GameState s, int shards) => shards <= 0
      ? s
      : s.copyWith(
          shards: s.shards + shards,
          stats: s.stats.copyWith(shardsEarned: s.stats.shardsEarned + shards),
        );
}
