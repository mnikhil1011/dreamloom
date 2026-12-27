import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/moon_tree.dart';
import '../../../config/roster.dart';
import '../../../config/town_ranks.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/engine.dart';
import '../../build/build_sheet.dart';
import '../../build/builder_look.dart';
import '../../islands/island_art.dart';
import '../../widgets/common.dart';
import '../../widgets/content_widgets.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../event_screen.dart';
import '../moon_tree_screen.dart';
import 'upgrades_tab.dart' show tabPadding;

/// What to build (1.9): the builders, what they are at, what can be built
/// now, and the shapes of what comes next.
class BuildTab extends ConsumerWidget {
  const BuildTab({super.key});

  /// How many shapes of buildings to come show.
  static const int misty = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final open = GrowthRules.open(g);
    final next = [
      for (final b in Roster.all)
        if (GrowthRules.stage(g, b) == BuildingStage.locked) b,
    ].take(misty).toList();
    void job(String id) => BuildSheet.open(context, id);
    return ListView(
      key: const Key('build-tab'),
      padding: tabPadding(context),
      children: [
        const EventBanner(),
        BuildersRow(onJob: job),
        const SizedBox(height: 4),
        if (g.growth.jobs.isNotEmpty) ...[
          const TileHeading('At work'),
          TileGrid(
            children: [
              for (final j in g.growth.jobs)
                PicTile(
                  key: Key('job-${j.id}'),
                  tapKey: Key('job-tap-${j.id}'),
                  onTap: () => job(j.id),
                  picture: IslandPic(buildingPicture(g, j.id), height: 86),
                  height: 88,
                  lit: true,
                  name: buildingName(g, j.id),
                  line: formatDuration(GrowthRules.left(j, now)),
                  lineColor: Palette.moonGold,
                  extra: [
                    const SizedBox(height: 6),
                    SoftBar(value: GrowthRules.progress(j, now)),
                  ],
                  button: PopButton(
                    key: Key('job-hurry-${j.id}'),
                    onPressed: () => job(j.id),
                    child: const Txt('Hurry'),
                  ),
                ),
            ],
          ),
        ],
        if (open.isNotEmpty) ...[
          const TileHeading('Ready to build'),
          TileGrid(
            children: [
              for (final b in open)
                PicTile(
                  key: Key('plan-${b.id}'),
                  tapKey: Key('plan-tap-${b.id}'),
                  onTap: () => job(b.id),
                  picture: IslandPic(buildingPicture(g, b.id), height: 86),
                  height: 88,
                  lit: GrowthRules.canBuild(g, b),
                  name: b.name,
                  line: formatDuration(
                    Duration(seconds: GrowthRules.buildSeconds(g, b).ceil()),
                  ),
                  button: BuildButton(def: b),
                ),
            ],
          ),
        ],
        if (next.isNotEmpty) ...[
          const TileHeading('Still in the mist'),
          TileGrid(children: [for (final b in next) MistTile(building: b)]),
        ],
        const TileHeading('For good'),
        TileGrid(
          children: [
            const _TreeTile(),
            _RankCard(level: GrowthRules.level(g)),
          ],
        ),
      ],
    );
  }
}

class _TreeTile extends ConsumerWidget {
  const _TreeTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final open = SkillRules.treeOpen(g);
    return PicTile(
      picture: IslandPic('menu_tree', height: 88, silhouette: !open),
      height: 88,
      accent: Palette.aurora[1],
      lit: open && Claimables.of(g).skillReady,
      name: 'Moon Tree',
      line: open
          ? tr('{0} of {1} grown', [g.skills.length, MoonTree.nodes.length])
          : tr('Town Level {0}', [MoonTree.unlockLevel]),
      extra: [if (open) Center(child: ShardAmount(g.shards))],
      button: open
          ? PopButton(
              key: const Key('open-tree'),
              color: Palette.aurora[1],
              semanticLabel: 'Open the Moon Tree',
              onPressed: () => MoonTreeScreen.open(context),
              child: const Txt('Open'),
            )
          : null,
    );
  }
}

/// The town's rank, for good.
class _RankCard extends StatelessWidget {
  const _RankCard({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final rank = TownRanks.rank(level);
    return PicTile(
      key: const Key('town-rank'),
      picture: IslandPic('menu_rank', height: 86, silhouette: rank == 0),
      height: 88,
      name: TownRanks.name(rank),
      line: rank > 0
          ? tr('+{0}% income', [(TownRanks.incomePerRank * 100 * rank).round()])
          : null,
      lineColor: Palette.moonGold,
      extra: [
        const SizedBox(height: 6),
        SoftBar(
          value: (level % TownRanks.every) / TownRanks.every,
          color: Palette.moonGold,
          height: 8,
        ),
        const SizedBox(height: 3),
        Txt(
          tr('Next at Town Level {0}', [TownRanks.nextAt(level)]),
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim, height: 1.2),
        ),
      ],
    );
  }
}
