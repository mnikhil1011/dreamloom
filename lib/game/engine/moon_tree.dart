import '../../config/moon_tree.dart';
import '../model/game_state.dart';

/// Buying Moon Tree nodes with dream shards.
abstract final class SkillRules {
  /// The tree opens after the first Dawn.
  static bool treeOpen(GameState s) => s.dawnCount >= MoonTree.unlockDawns;

  static bool owned(GameState s, String id) => s.skills.contains(id);

  /// Whether every prerequisite of [id] is owned.
  static bool reachable(GameState s, String id) {
    final node = MoonTree.byId[id];
    return node != null && node.requires.every(s.skills.contains);
  }

  static bool canBuy(GameState s, String id) {
    final node = MoonTree.byId[id];
    return node != null &&
        treeOpen(s) &&
        !owned(s, id) &&
        reachable(s, id) &&
        s.shards >= node.cost;
  }

  static GameState buy(GameState s, String id) {
    if (!canBuy(s, id)) return s;
    final node = MoonTree.byId[id]!;
    return s.copyWith(shards: s.shards - node.cost, skills: {...s.skills, id});
  }

  /// Nodes not yet owned whose prerequisites are met, cheapest first.
  static List<SkillNode> available(GameState s) => [
    for (final n in MoonTree.nodes)
      if (!owned(s, n.id) && reachable(s, n.id)) n,
  ]..sort((a, b) => a.cost.compareTo(b.cost));

  // ------------------------------------------------------ Moonlit ranks

  static bool branchFull(GameState s, SkillBranch b) =>
      MoonTree.nodes.every((n) => n.branch != b || owned(s, n.id));

  static int rankOf(GameState s, SkillBranch b) => s.moonRanks[b.name] ?? 0;

  static int totalRanks(GameState s) =>
      s.moonRanks.values.fold(0, (a, b) => a + b);

  /// Shards for the branch's next rank.
  static int rankCost(GameState s, SkillBranch b) =>
      MoonTree.rankCost + rankOf(s, b) * MoonTree.rankCostStep;

  static bool canRankUp(GameState s, SkillBranch b) =>
      treeOpen(s) &&
      branchFull(s, b) &&
      rankOf(s, b) < MoonTree.maxRank &&
      s.shards >= rankCost(s, b);

  static GameState rankUp(GameState s, SkillBranch b) => !canRankUp(s, b)
      ? s
      : s.copyWith(
          shards: s.shards - rankCost(s, b),
          moonRanks: Map.unmodifiable({
            ...s.moonRanks,
            b.name: rankOf(s, b) + 1,
          }),
        );

  /// The perks the ranks give: steady steps, not compounding.
  static Iterable<Perk> rankPerks(GameState s) sync* {
    for (final b in SkillBranch.values) {
      final r = rankOf(s, b);
      if (r <= 0) continue;
      for (final e in MoonTree.rankPerks[b]!.$1) {
        yield Perk(e, 1 + MoonTree.rankBonus * r);
      }
    }
  }

  /// Shards still needed to own the whole tree.
  static int shardsToComplete(GameState s) => MoonTree.nodes
      .where((n) => !owned(s, n.id))
      .fold(0, (sum, n) => sum + n.cost);
}
