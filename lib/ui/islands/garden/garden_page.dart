import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/stargarden.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/garden_goals.dart';
import '../../../game/engine/stargarden.dart';
import '../../../game/model/garden_state.dart';
import '../../home/resources.dart';
import '../../widgets/common.dart';
import '../../widgets/pulse.dart';
import '../../widgets/txt.dart';
import '../island_parts.dart';
import '../world_map.dart';
import 'garden_parts.dart';
import 'garden_scene.dart';
import 'garden_sheets.dart';
import 'night_sky.dart';
import 'pollinator.dart';
import 'starbook.dart';

/// The Stargarden (1.6), inside the frame every island shares: money and
/// Ondo's next step on top, the garden in the middle, and one big button
/// and five places at the bottom.
class GardenPage extends ConsumerStatefulWidget {
  const GardenPage({super.key});

  @override
  ConsumerState<GardenPage> createState() => _GardenPageState();
}

class _GardenPageState extends ConsumerState<GardenPage> {
  final GlobalKey<GardenSceneState> _scene = GlobalKey();

  void _sheet(Widget sheet) =>
      unawaited(showGameSheet<void>(context, (_) => sheet));

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('garden-page'),
    children: [
      ReadableWidth(
        child: ShrinkToFit(
          maxFraction: 0.24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Money(onWeek: () => _sheet(const WeekSheet())),
              const _GoalStrip(),
            ],
          ),
        ),
      ),
      Expanded(
        child: ReadableWidth(
          child: GardenScene(
            key: _scene,
            onPlot: (i) => _sheet(PlotSheet(plot: i)),
            onGarden: () => _sheet(const GardenSheet()),
            onCross: () => _sheet(const PollinatorSheet()),
            onOndo: () => _sheet(const OndoSheet()),
            onSky: () => _sheet(const NightSkySheet()),
          ),
        ),
      ),
      ReadableWidth(
        child: ShrinkToFit(
          maxFraction: 0.5,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MainButton(
                        onPlant: (i) => _sheet(PlotSheet(plot: i, fill: true)),
                        onDust: (d) => _scene.currentState?.earned(d),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: IslandsButton(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _Nav(open: _sheet),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

class _Money extends ConsumerWidget {
  const _Money({required this.onWeek});
  final VoidCallback onWeek;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (dust, fruit, week, falling) = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        return (
          formatNumber(s.dust),
          formatCount(s.fruit),
          GardenRules.season(c.now),
          GardenRules.shower(c.now),
        );
      }),
    );
    return MoneyRow(
      children: [
        MoneyChip(
          key: const Key('garden-dust'),
          icon: 'cur_stardust',
          text: dust,
          say: tr('{0} stardust', [dust]),
          onTap: () => ResourceSheet.open(context, Resource.stardust),
        ),
        MoneyChip(
          key: const Key('garden-fruit'),
          icon: 'cur_starfruit',
          text: fruit,
          say: tr('{0} starfruit', [fruit]),
          onTap: () => ResourceSheet.open(context, Resource.starfruit),
        ),
        InfoChip(
          key: const Key('garden-week'),
          color: falling ? Palette.moonGold : gardenPink,
          text: falling ? 'Falling stars!' : Stargarden.seasonNames[week.index],
          onTap: onWeek,
        ),
      ],
    );
  }
}

class _GoalStrip extends ConsumerWidget {
  const _GoalStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (index, ready, dust) = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        return (
          s.goal,
          GardenGoals.ready(s),
          formatNumber(GardenGoals.dust(m.game!)),
        );
      }),
    );
    if (index >= GardenGoals.all.length) return const SizedBox.shrink();
    final goal = GardenGoals.all[index];
    return GuideStrip(
      id: 'garden',
      picture: 'ondo',
      title: 'Ondo’s next step',
      text: goal.text,
      ready: ready,
      accent: gardenPink,
      rewards: [
        if (dust != '0') ('cur_stardust', dust),
        if (goal.stars > 0) ('cur_star', '${goal.stars}'),
      ],
      onClaim: ref.read(gameProvider.notifier).claimGardenGoal,
    );
  }
}

/// The one big button does what helps most now: harvest, plant, mist, or
/// say how long until the next star.
class _MainButton extends ConsumerWidget {
  const _MainButton({required this.onPlant, required this.onDust});

  final ValueChanged<int> onPlant;
  final ValueChanged<double> onDust;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (ready, empty, dry, next, first) = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        var dry = 0;
        Duration? next;
        for (var i = 0; i < s.plots.length; i++) {
          if (s.plots[i].kind == null) continue;
          if (GardenRules.canMist(s, i, c.now)) dry++;
          final left = GardenRules.left(s, i, c.now);
          if (left > Duration.zero && (next == null || left < next)) {
            next = left;
          }
        }
        final empty = GardenRules.empties(s);
        return (
          GardenRules.ready(s, c.now),
          empty.isEmpty ? null : empty.first,
          dry,
          next == null ? null : formatDuration(next),
          s.harvests == 0,
        );
      }),
    );
    final (String text, VoidCallback? go) = ready > 0
        ? (
            ready == 1 ? 'Harvest 1 star' : tr('Harvest {0} stars', [ready]),
            () => onDust(c.harvestAllStars()),
          )
        : empty != null
        ? ('Plant a star', () => onPlant(empty))
        : dry > 0
        ? (
            dry == 1 ? 'Mist 1 star' : tr('Mist {0} stars', [dry]),
            c.mistAllStars,
          )
        : (tr('Next star in {0}', [next ?? '']), null);
    return PulseRing(
      active: first && go != null,
      circle: false,
      child: WideButton(
        key: const Key('garden-main'),
        color: ready > 0 ? Palette.moonGold : gardenPink,
        text: text,
        onPressed: go,
      ),
    );
  }
}

class _Nav extends ConsumerWidget {
  const _Nav({required this.open});
  final ValueChanged<Widget> open;

  /// Constellations with a star in hand that fits.
  static int _sky(GardenState s) => [
    for (final c in GardenRules.openSky(s))
      if ([
        for (var p = 0; p < Stargarden.sky[c].points.length; p++)
          GardenRules.canPlace(s, c, p),
      ].any((v) => v))
        c,
  ].length;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (cross, sky, garden, ondo) = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        return (
          [
            for (var i = 0; i < s.crosses.length; i++)
              if (GardenRules.crossDone(s, i, c.now)) i,
          ].length,
          _sky(s),
          gardenAffordable(s),
          GardenRules.runBack(s, c.now) || (s.run == null && s.harvests > 1)
              ? 1
              : 0,
        );
      }),
    );
    return IslandNav(
      island: 'garden',
      items: [
        NavItem(
          'cross',
          'Pollinate',
          Icons.local_florist_rounded,
          cross,
          () => open(const PollinatorSheet()),
        ),
        NavItem(
          'book',
          'Starbook',
          Icons.auto_stories_rounded,
          0,
          () => open(const StarbookSheet()),
        ),
        NavItem(
          'sky',
          'Sky',
          Icons.auto_awesome_rounded,
          sky,
          () => open(const NightSkySheet()),
        ),
        NavItem(
          'garden',
          'Garden',
          Icons.yard_rounded,
          garden,
          () => open(const GardenSheet()),
        ),
        NavItem(
          'ondo',
          'Ondo',
          Icons.air_rounded,
          ondo,
          () => open(const OndoSheet()),
        ),
      ],
    );
  }
}

/// The garden's weather: this week's season, and the falling stars.
class WeekSheet extends ConsumerWidget {
  const WeekSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.read(gameProvider.notifier).now;
    final season = GardenRules.season(now);
    return IslandSheet(
      id: 'week',
      title: 'The garden’s weather',
      children: [
        Txt(
          'Four weeks take turns. Six special stars can only be crossed in '
          'a week of their own.',
          style: baloo(15),
        ),
        const SizedBox(height: 6),
        for (final v in GardenSeason.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(switch (v) {
              GardenSeason.blossom => Icons.local_florist_rounded,
              GardenSeason.sunny => Icons.wb_sunny_rounded,
              GardenSeason.leaf => Icons.eco_rounded,
              GardenSeason.snow => Icons.ac_unit_rounded,
            }, color: v == season ? gardenPink : Palette.textDim),
            title: Txt(
              Stargarden.seasonNames[v.index],
              style: baloo(15, weight: v == season ? 800 : 500),
            ),
            subtitle: v == season
                ? Txt('This week', style: baloo(14, color: gardenPink))
                : null,
          ),
        const IslandHeading('Falling stars'),
        Txt(
          'Every Saturday and Sunday stars fall over the garden. Catch them '
          'for seeds. Cometstars can only be crossed then.',
          style: baloo(15),
        ),
      ],
    );
  }
}
