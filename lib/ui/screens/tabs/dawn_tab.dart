import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/balance.dart';
import '../../../config/dawn_ranks.dart';
import '../../../config/moon_tree.dart';
import '../../../config/towns.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/economy.dart';
import '../../../game/engine/engine.dart';
import '../../guide/how_things_work.dart' show HowToButton;
import '../../home/station_pictures.dart';
import '../../islands/island_art.dart';
import '../../widgets/bubble.dart';
import '../../widgets/common.dart';
import '../../widgets/content_widgets.dart';
import '../../widgets/pulse.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../dialogs.dart';
import '../event_screen.dart';
import '../moon_tree_screen.dart';
import 'upgrades_tab.dart' show tabPadding;

/// One line on how each town plays.
String townTwistText(TownDef t) => switch (t.twist) {
  TownTwist.hearth => tr('Moon Tree roots: Dawns here give x{0} shards.', [
    Towns.villageShardBonus,
  ]),
  TownTwist.tides => tr(
    'Tides swing income x{0} to x{1}; catch high tide for a bonus.',
    [Towns.tideMin, Towns.tideMax],
  ),
  TownTwist.winds => 'Winds: each helper lifts the looms next to it.',
};

/// The end of the night: the sun behind the hills, what it brings, and
/// where the next night is spent.
class DawnTab extends ConsumerStatefulWidget {
  const DawnTab({super.key});

  @override
  ConsumerState<DawnTab> createState() => _DawnTabState();
}

class _DawnTabState extends ConsumerState<DawnTab> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final gain = Economy.dawnGain(g);
    final can = Economy.canDawn(g);
    final bonus = Economy.moonstoneBonus(g);
    final nextNeeded = g.moonstones + Balance.dawnMinGain;
    final needed = Economy.earnedForMoonstones(nextNeeded.toDouble());
    final open = Engine.dawnTowns(g);
    var town = _picked ?? g.town;
    if (!open.contains(town)) town = open.isEmpty ? 0 : open.first;
    return ListView(
      key: const Key('dawn-tab'),
      padding: tabPadding(context),
      children: [
        const EventBanner(),
        ShortWords(
          max: 1.5,
          child: _Sunrise(
            moonstones: g.moonstones,
            bonusNow: (bonus * g.moonstones * 100).round(),
            bonusAfter: (bonus * (g.moonstones + gain) * 100).round(),
            gain: gain,
            shards: Engine.shardsForDawn(g, now),
            can: can,
            progress: needed <= 0
                ? 1
                : (g.totalEarned / needed).clamp(0.0, 1.0),
            missing: Economy.format(needed - g.totalEarned, g),
          ),
        ),
        const TileHeading('Spend the next night in'),
        TileGrid(
          tile: 96,
          children: [
            for (var t = 0; t < Towns.all.length; t++)
              _TownChoice(
                town: t,
                selected: t == town,
                unlocked: open.contains(t),
                onTap: () => setState(() => _picked = t),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Txt(
            townTwistText(Towns.all[town]),
            textAlign: TextAlign.center,
            style: baloo(14, color: Palette.textDim),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: PulseRing(
            active: can,
            child: PopButton(
              key: const Key('dawn-button'),
              semanticLabel: 'End the night',
              minWidth: 220,
              maxWidth: 280,
              onPressed: can
                  ? () => confirmDawn(context, ref, town: town)
                  : null,
              child: Txt(
                'End the night',
                style: baloo(
                  18,
                  weight: 800,
                  color: can ? Palette.skyTop : Palette.text,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TileGrid(
          children: [
            _TreeTile(open: SkillRules.treeOpen(g)),
            _DawnRankCard(dawns: g.dawnCount),
          ],
        ),
      ],
    );
  }
}

/// The scene at the top: the sun comes up as far as the night has earned.
class _Sunrise extends StatelessWidget {
  const _Sunrise({
    required this.moonstones,
    required this.bonusNow,
    required this.bonusAfter,
    required this.gain,
    required this.shards,
    required this.can,
    required this.progress,
    required this.missing,
  });

  final int moonstones;
  final int bonusNow;
  final int bonusAfter;
  final int gain;
  final int shards;
  final bool can;
  final double progress;
  final String missing;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: can
              ? const [Color(0xFF4A3A9A), Color(0xFFB4588F), Color(0xFFF09A5B)]
              : const [Color(0xFF1C1850), Color(0xFF3B2F7C), Color(0xFF7A4C8A)],
          stops: const [0, 0.6, 1],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(right: 0, top: 0, child: HowToButton('dawn')),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Txt(
                    tr('Moonstones: {0}', [
                      formatNumber(moonstones.toDouble()),
                    ]),
                    key: const Key('moonstones'),
                    textAlign: TextAlign.center,
                    style: baloo(18, weight: 800),
                  ),
                ),
                Txt(
                  tr('+{0}% on everything, forever', [formatCount(bonusNow)]),
                  textAlign: TextAlign.center,
                  style: baloo(14, weight: 600),
                ),
                const SizedBox(height: 4),
                Center(
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      can ? const Color(0xFFFFFFFF) : const Color(0xFFA09AD8),
                      BlendMode.modulate,
                    ),
                    child: const IslandPic('menu_dawn', height: 124),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xB3151238),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    children: [
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 16,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const GameIcon('cur_moonstone', size: 30),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Txt(
                                  tr('+{0} moonstones', [formatCount(gain)]),
                                  key: const Key('dawn-gain'),
                                  style: baloo(
                                    20,
                                    weight: 800,
                                    color: Palette.moonGold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          ShardAmount(
                            shards,
                            size: 20,
                            textKey: const Key('dawn-shards'),
                          ),
                        ],
                      ),
                      if (can)
                        Txt(
                          tr('New bonus: +{0}%', [formatCount(bonusAfter)]),
                          textAlign: TextAlign.center,
                          style: baloo(15, weight: 700),
                        )
                      else ...[
                        const SizedBox(height: 4),
                        SoftBar(value: progress, height: 10),
                        const SizedBox(height: 4),
                        Txt(
                          tr('Earn {0} more dreamlight first', [missing]),
                          textAlign: TextAlign.center,
                          style: baloo(14, weight: 600),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _TreeTile extends ConsumerWidget {
  const _TreeTile({required this.open});

  final bool open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    return PicTile(
      picture: IslandPic('menu_tree', height: 88, silhouette: !open),
      height: 88,
      accent: Palette.aurora[1],
      lit: open && Claimables.of(g).skillReady,
      name: 'Moon Tree',
      line: open
          ? tr('{0} of {1} grown', [g.skills.length, MoonTree.nodes.length])
          : 'Opens after your first Dawn',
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

/// The player's Dawn rank: ten Dawns each, for good.
class _DawnRankCard extends StatelessWidget {
  const _DawnRankCard({required this.dawns});

  final int dawns;

  @override
  Widget build(BuildContext context) {
    final rank = DawnRanks.rank(dawns);
    final income = (DawnRanks.incomePerRank * 100 * rank).round();
    final hours = rank ~/ DawnRanks.hoursEvery;
    return PicTile(
      key: const Key('dawn-rank'),
      picture: IslandPic('menu_rank', height: 86, silhouette: rank == 0),
      height: 88,
      name: tr('Dawn rank: {0}', [DawnRanks.name(rank)]),
      line: rank > 0
          ? tr('+{0}% income{1}', [
              income,
              hours > 0 ? tr(' and +{0} h away', [hours]) : '',
            ])
          : null,
      lineColor: Palette.moonGold,
      extra: [
        const SizedBox(height: 6),
        SoftBar(
          value: (dawns % DawnRanks.every) / DawnRanks.every,
          color: Palette.moonGold,
          height: 8,
        ),
        const SizedBox(height: 3),
        Txt(
          tr('{0} of {1} Dawns: {2}', [
            dawns,
            DawnRanks.nextAt(dawns),
            DawnRanks.gift(rank + 1),
          ]),
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim, height: 1.2),
        ),
      ],
    );
  }
}

/// A town as a picture; a locked one is a shape, and says why on a tap.
class _TownChoice extends ConsumerWidget {
  const _TownChoice({
    required this.town,
    required this.selected,
    required this.unlocked,
    required this.onTap,
  });

  final int town;
  final bool selected;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final def = Towns.all[town];
    String lockText() {
      final need = TownRules.unlockDawns(g, town);
      final days = (g.lastSeenMs - g.installMs) / Duration.millisecondsPerDay;
      final parts = <String>[
        tr('Needs {0} Dawns (this one makes {1})', [need, g.dawnCount + 1]),
        if (days < def.unlockDays)
          tr('from day {0} of play', [def.unlockDays + 1]),
      ];
      final charter = MoonTree.nodes.where(
        (n) =>
            n.perk.effect == PerkEffect.townUnlockSooner &&
            n.perk.param == town,
      );
      for (final n in charter) {
        parts.add(
          g.skills.contains(n.id)
              ? tr('{0}: {1} sooner', [n.name, n.perk.value.round()])
              : tr('Moon Tree {0}: {1} Dawns sooner', [
                  n.name,
                  n.perk.value.round(),
                ]),
        );
      }
      return parts.join(' · ');
    }

    final picture = IslandPic(
      townPicture(def.twist),
      height: 76,
      silhouette: !unlocked,
    );
    return Builder(
      builder: (context) => PicTile(
        tapKey: Key('town-pick-$town'),
        onTap: unlocked
            ? onTap
            : () => showBubble<void>(
                context,
                at: globalRect(context),
                builder: (_) => BubbleHead(
                  picture: picture,
                  title: tr(def.name),
                  line: lockText(),
                  color: Palette.text,
                ),
              ),
        picture: picture,
        height: 78,
        accent: Color(def.looms.first.color),
        lit: selected,
        name: def.name,
        line: unlocked
            ? null
            : TownRules.unlockDawns(g, town) > g.dawnCount + 1
            ? tr('{0} Dawns', [TownRules.unlockDawns(g, town)])
            : tr('Day {0}', [def.unlockDays + 1]),
        lineKey: Key('town-lock-$town'),
        corner: SizedBox.square(
          dimension: 44,
          child: Icon(
            selected
                ? Icons.check_circle_rounded
                : unlocked
                ? null
                : Icons.lock_rounded,
            color: selected ? Palette.moonGold : Palette.textDim,
            size: 22,
          ),
        ),
      ),
    );
  }
}
