/// Small shared pieces for the content screens: rarity colours and badges,
/// reward chips, shard counts and the claimable counts behind badges.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../config/moon_tree.dart';
import '../../config/islands.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/launch.dart';
import '../../game/model/game_state.dart';
import 'common.dart';
import '../../ui/widgets/txt.dart';

/// Rarity colours: soft silver, sky blue, violet and gold.
Color rarityColor(Rarity r) => switch (r) {
  Rarity.common => const Color(0xFFC9D3E6),
  Rarity.rare => const Color(0xFF6FC3FF),
  Rarity.epic => const Color(0xFFC86BFA),
  Rarity.legendary => Palette.moonGold,
};

/// A colour-coded rarity pill, e.g. "EPIC".
class RarityBadge extends StatelessWidget {
  const RarityBadge(this.rarity, {super.key, this.compact = false});

  final Rarity rarity;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = rarityColor(rarity);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 5 : 7, vertical: 1),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c, width: 1.2),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Txt(
          tr(rarityName(rarity)).toUpperCase(),
          maxLines: 1,
          style: baloo(compact ? 9 : 10, weight: 800, color: c),
        ),
      ),
    );
  }
}

/// A shard icon with an amount.
class ShardAmount extends StatelessWidget {
  const ShardAmount(
    this.amount, {
    super.key,
    this.size = 16,
    this.color = Palette.text,
    this.textKey,
  });

  final int amount;
  final double size;
  final Color color;
  final Key? textKey;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GameIcon('cur_shard', size: size + 2),
      const SizedBox(width: 3),
      Txt(
        formatNumber(amount.toDouble()),
        key: textKey,
        maxLines: 1,
        style: baloo(size, weight: 700, color: color),
      ),
    ],
  );
}

/// The parts of a reward as small chips.
class RewardChips extends StatelessWidget {
  const RewardChips(this.reward, {super.key, this.dim = false});

  final Reward reward;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final r = reward;
    Widget chip(Widget icon, String text, {Color? border}) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: Palette.cardHigh,
        borderRadius: BorderRadius.circular(8),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 3),
          Flexible(
            child: Txt(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: baloo(14, weight: 700),
            ),
          ),
        ],
      ),
    );
    return Opacity(
      opacity: dim ? 0.55 : 1,
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          if (r.stars > 0)
            chip(const GameIcon('cur_star', size: 12), '${r.stars}'),
          if (r.shards > 0)
            chip(const GameIcon('cur_shard', size: 12), '${r.shards}'),
          if (r.cards > 0)
            chip(
              Icon(
                Icons.style_rounded,
                size: 12,
                color: rarityColor(r.cardRarity),
              ),
              tr('{0} {1}', [r.cards, rarityName(r.cardRarity).toLowerCase()]),
              border: rarityColor(r.cardRarity),
            ),
        ],
      ),
    );
  }
}

/// A round badge with a number, or a dot when [count] is null or over
/// nine: "78" in red is a chore, not a gift (1.8).
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.child, this.count, this.show});

  final Widget child;
  final int? count;
  final bool? show;

  @override
  Widget build(BuildContext context) {
    final visible = show ?? (count ?? 0) > 0;
    return Badge(
      isLabelVisible: visible,
      backgroundColor: Palette.danger,
      smallSize: 12,
      label: count == null || count == 0 || count! > 9 ? null : Txt('$count'),
      child: child,
    );
  }
}

/// Everything that has a reward waiting, for the badges.
class Claimables {
  const Claimables({
    required this.missions,
    required this.achievements,
    required this.skillReady,
    required this.cardsReady,
    required this.commissions,
    this.pass = 0,
  });

  factory Claimables.of(GameState g) => Claimables(
    missions: missionsClaimable(g),
    achievements: Engine.claimableAchievements(g).length,
    skillReady:
        SkillRules.treeOpen(g) &&
        (MoonTree.nodes.any((n) => Engine.canBuySkill(g, n.id)) ||
            SkillBranch.values.any((b) => SkillRules.canRankUp(g, b))),
    // Keepers only: island crews level up on their island.
    cardsReady: g.cards.keys
        .where((id) => !Islands.isCrew(id) && Engine.canLevelUpCard(g, id))
        .length,
    commissions: g.commissions.where((c) => c.done).length,
    pass: PassRules.ready(g),
  );

  final int missions;
  final int achievements;

  /// A Moon Tree node can be bought now.
  final bool skillReady;
  final int cardsReady;
  final int commissions;

  /// Steps of the Night Pass to take.
  final int pass;

  /// What the Journal button counts.
  int get journal => missions + achievements + pass;

  static int missionsClaimable(GameState g) =>
      dailyClaimable(g) + weeklyClaimable(g);

  /// Finished daily missions, plus the bonus for finishing them all.
  static int dailyClaimable(GameState g) =>
      g.missions.daily.where((m) => m.done && !m.claimed).length +
      (MissionRules.dailyBonusReady(g) ? 1 : 0);

  /// Finished weekly missions, plus the weekly chest's waiting steps.
  static int weeklyClaimable(GameState g) =>
      g.missions.weekly.where((m) => m.done && !m.claimed).length +
      MissionRules.chestStepsReady(g);

  @override
  bool operator ==(Object other) =>
      other is Claimables &&
      other.missions == missions &&
      other.achievements == achievements &&
      other.skillReady == skillReady &&
      other.cardsReady == cardsReady &&
      other.commissions == commissions &&
      other.pass == pass;

  @override
  int get hashCode => Object.hash(
    missions,
    achievements,
    skillReady,
    cardsReady,
    commissions,
    pass,
  );
}

/// Time until the next local midnight (daily missions reset).
Duration untilNextDay(DateTime now) {
  final local = now.toLocal();
  final next = DateTime(local.year, local.month, local.day + 1);
  return next.difference(local);
}

/// Time until next Monday's local midnight (weekly missions reset).
Duration untilNextWeek(DateTime now) {
  final local = now.toLocal();
  final daysToMonday = (DateTime.monday - local.weekday + 7) % 7;
  final next = DateTime(
    local.year,
    local.month,
    local.day + (daysToMonday == 0 ? 7 : daysToMonday),
  );
  return next.difference(local);
}

/// "2d 4h", "3h 05m" or "4m 10s".
String formatLongDuration(Duration d) {
  if (d.inDays >= 1) return '${d.inDays}d ${d.inHours % 24}h';
  return formatDuration(d);
}
