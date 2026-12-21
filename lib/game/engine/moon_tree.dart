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

  /// Shards still needed to own the whole tree.
  static int shardsToComplete(GameState s) => MoonTree.nodes
      .where((n) => !owned(s, n.id))
      .fold(0, (sum, n) => sum + n.cost);
}
