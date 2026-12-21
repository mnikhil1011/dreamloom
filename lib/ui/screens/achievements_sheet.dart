import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../widgets/common.dart';

class AchievementsSheet extends ConsumerWidget {
  const AchievementsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    // Claimable first, then in progress, then claimed.
    int rank(AchievementDef a) {
      if (g.claimedAchievements.contains(a.id)) return 2;
      return Engine.achievementComplete(g, a) ? 0 : 1;
    }

    final list = [...Balance.achievements]
      ..sort((a, b) => rank(a).compareTo(rank(b)));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Achievements'),
        Flexible(
          child: ListView.separated(
            key: const Key('achievements-list'),
            shrinkWrap: true,
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final a = list[i];
              final claimed = g.claimedAchievements.contains(a.id);
              final done = Engine.achievementComplete(g, a);
              final progress = (Engine.achievementProgress(g, a) / a.target)
                  .clamp(0.0, 1.0);
              return GlowCard(
                key: Key('ach-${a.id}'),
                glow: done && !claimed ? Palette.moonGold : null,
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.title, style: baloo(15, weight: 700)),
                          Text(
                            _describe(a),
                            style: baloo(12, color: Palette.textDim),
                          ),
                          const SizedBox(height: 4),
                          SoftBar(value: progress),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (claimed)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Palette.moonGold,
                      )
                    else
                      PopButton(
                        key: Key('claim-${a.id}'),
                        minWidth: 64,
                        semanticLabel: 'Claim ${a.stars} stars',
                        onPressed: done ? () => c.claimAchievement(a.id) : null,
                        child: Text('${a.stars}★'),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  static String _describe(AchievementDef a) {
    final n = formatNumber(a.target);
    return switch (a.kind) {
      AchievementKind.ownLoom => 'Unlock ${Balance.looms[a.loomIndex].name}',
      AchievementKind.anyLoomLevel => 'Get any loom to level $n',
      AchievementKind.allLoomsLevel => 'Get every loom to level $n',
      AchievementKind.helpers =>
        a.target == 1 ? 'Hire a helper' : 'Hire $n helpers',
      AchievementKind.upgradesBought => 'Buy $n loom upgrades',
      AchievementKind.dawns =>
        a.target == 1 ? 'Reach your first Dawn' : 'Reach $n Dawns',
      AchievementKind.totalEarned => 'Earn $n dreamlight in total',
      AchievementKind.taps => 'Spin looms by hand $n times',
      AchievementKind.nightmares => 'Chase off $n nightmares',
      AchievementKind.chestStreak => 'Claim the daily chest $n days in a row',
    };
  }
}
