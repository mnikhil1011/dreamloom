import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/content.dart';
import '../../../config/sleepsea.dart';
import '../../../config/stargarden.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/helper_cards.dart';
import '../../../game/engine/stargarden.dart';
import '../../../game/model/garden_state.dart';
import '../../guide/how_things_work.dart' show HowToButton;
import '../../widgets/common.dart';
import '../../widgets/content_widgets.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';
import 'garden_parts.dart';

/// One bed: what grows there, and every seed that could.
class PlotSheet extends ConsumerStatefulWidget {
  const PlotSheet({super.key, required this.plot, this.fill = false});

  final int plot;

  /// Start with "every empty plot" on.
  final bool fill;

  @override
  ConsumerState<PlotSheet> createState() => _PlotSheetState();
}

class _PlotSheetState extends ConsumerState<PlotSheet> {
  late bool _fill = widget.fill;

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = GardenRules.of(g);
    final i = widget.plot;
    final p = s.plots[i];
    final kind = p.kind;
    final empties = GardenRules.empties(s).length;
    // The newest kinds first; without a seed they wait at the end.
    final kinds =
        [
          for (final k in s.known)
            if (GardenRules.hasHouse(s, k)) k,
        ]..sort((a, b) {
          final have = (GardenRules.hasSeed(s, b) ? 1 : 0).compareTo(
            GardenRules.hasSeed(s, a) ? 1 : 0,
          );
          return have != 0 ? have : b.compareTo(a);
        });
    return IslandSheet(
      id: 'plot',
      title: kind == null ? 'Plant a star' : Stargarden.nameOf(kind),
      help: 'stars_grow',
      children: [
        if (kind != null) ...[
          Row(
            children: [
              IslandPic(starPic(kind), height: 64),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(
                      GardenRules.ripe(s, i, c.now)
                          ? 'Ripe and ready'
                          : tr('Ready in {0}', [
                              formatDuration(GardenRules.left(s, i, c.now)),
                            ]),
                      style: baloo(15, weight: 700),
                    ),
                    const SizedBox(height: 4),
                    SoftBar(
                      value: GardenRules.progress(s, i, c.now),
                      color: gardenPink,
                      height: 10,
                    ),
                    const SizedBox(height: 4),
                    Txt(
                      tr('{0} stardust a harvest', [
                        formatNumber(GardenRules.dustOf(g, i, kind)),
                      ]),
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ],
                ),
              ),
              if (GardenRules.canMist(s, i, c.now))
                PopButton(
                  key: const Key('plot-mist'),
                  minWidth: 72,
                  color: gardenPink,
                  onPressed: () => c.mistStar(i),
                  child: const Txt('Mist'),
                ),
            ],
          ),
          const IslandHeading('Grow something else'),
          Txt(
            'You get the seed that grows here back.',
            style: baloo(14, color: Palette.textDim),
          ),
        ] else if (empties > 1)
          SwitchListTile(
            key: const Key('plant-fill'),
            contentPadding: EdgeInsets.zero,
            title: Txt(
              tr('Fill all {0} empty plots', [empties]),
              style: baloo(15, weight: 700),
            ),
            value: _fill,
            activeThumbColor: gardenPink,
            onChanged: (v) => setState(() => _fill = v),
          ),
        const SizedBox(height: 6),
        StarWrap(
          tile: 82,
          children: [
            for (final k in kinds)
              if (k != kind)
                _SeedTile(
                  kind: k,
                  state: s,
                  onTap: GardenRules.canPlant(s, k)
                      ? () {
                          _fill && kind == null
                              ? c.plantEmptyPlots(k)
                              : c.plantStar(i, k);
                          Navigator.of(context).pop();
                        }
                      : null,
                ),
          ],
        ),
      ],
    );
  }
}

class _SeedTile extends StatelessWidget {
  const _SeedTile({
    required this.kind,
    required this.state,
    required this.onTap,
  });

  final int kind;
  final GardenState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final starter = Stargarden.starters.contains(kind);
    final seeds = state.seedsOf(kind);
    final time = growTime(Stargarden.minutesOf(kind));
    final name = tr(Stargarden.nameOf(kind));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StarTile(
          key: Key('seed-$kind'),
          kind: kind,
          dim: onTap == null,
          label: starter ? time : '$time · x$seeds',
          say: starter
              ? tr('Plant {0}, {1}', [name, time])
              : tr('Plant {0}, {1}, {2} seeds', [name, time, seeds]),
          onTap: onTap,
        ),
        Txt(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: baloo(14, height: 1.05, color: Palette.textDim),
        ),
      ],
    );
  }
}

/// Everything stardust buys, the gardeners and the garden's friends.
class GardenSheet extends ConsumerWidget {
  const GardenSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = GardenRules.of(g);
    return IslandSheet(
      id: 'garden',
      title: 'The garden',
      help: 'gardeners',
      purse: const GardenPurse(),
      children: [
        Txt(
          tr('{0} stardust a minute with every star picked in time', [
            formatNumber(GardenRules.dustRate(g) * 60),
          ]),
          style: baloo(14, weight: 700, color: gardenPink),
        ),
        for (final u in GardenUpgrade.values) GardenUpgradeRow(u),
        if (s.level(GardenUpgrade.gardener) > 0) ...[
          const IslandHeading('Gardeners'),
          for (var i = 0; i < s.level(GardenUpgrade.gardener); i++)
            _GardenerCard(index: i),
        ],
        const IslandHeading('Garden friends'),
        for (var i = 0; i < Stargarden.friends.length; i++)
          GardenFriendTile(index: i, state: s),
      ],
    );
  }
}

class _GardenerCard extends ConsumerWidget {
  const _GardenerCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final def = Stargarden.gardeners[index];
    final card = HelperCards.of(g, def.id);
    final rarity = Rarity.values[card.rarity];
    final need = HelperCards.copiesForNext(g, def.id);
    final from = index * Stargarden.plotsPerGardener;
    return Padding(
      key: Key('gardener-$index'),
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          IslandPic('gardener_$index', height: 60),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  tr('{0} · Lv {1}', [def.name, card.level]),
                  style: baloo(16, weight: 800),
                ),
                Txt(
                  tr('{0} · {1}% more stardust', [
                    tr(rarityName(rarity)),
                    (Stargarden.gardenerStep * (card.level - 1) * 100)
                        .round()
                        .clamp(0, 999),
                  ]),
                  style: baloo(14, weight: 700, color: rarityColor(rarity)),
                ),
                Txt(
                  tr('Plots {0} to {1}', [
                    from + 1,
                    from + Stargarden.plotsPerGardener,
                  ]),
                  style: baloo(14, color: Palette.textDim),
                ),
                if (need != null)
                  Txt(
                    tr('{0} of {1} cards to the next step', [
                      card.copies,
                      need,
                    ]),
                    style: baloo(14, color: Palette.textDim),
                  ),
              ],
            ),
          ),
          if (HelperCards.canLevelUp(g, def.id))
            PopButton(
              key: Key('gardener-level-$index'),
              minWidth: 72,
              semanticLabel: tr('Level up {0}', [def.name]),
              onPressed: () =>
                  ref.read(gameProvider.notifier).levelUpCard(def.id),
              child: const Txt('Level up'),
            ),
        ],
      ),
    );
  }
}

/// A garden companion: its level, or what brings it.
class GardenFriendTile extends StatelessWidget {
  const GardenFriendTile({super.key, required this.index, required this.state});

  final int index;
  final GardenState state;

  @override
  Widget build(BuildContext context) {
    final def = Stargarden.friends[index];
    final level = GardenRules.friendLevel(state, index);
    final have = switch (index) {
      0 => state.moths,
      1 => state.mists,
      _ => state.known.length,
    };
    final next = level < def.steps.length
        ? tr('{0} of {1}', [
            have,
            tr(def.how, [def.steps[level]]),
          ])
        : null;
    return ListTile(
      key: Key('garden-friend-${def.id}'),
      contentPadding: EdgeInsets.zero,
      leading: SizedBox(
        width: 56,
        child: IslandPic(def.id, height: 48, silhouette: level == 0),
      ),
      title: Txt(
        level == 0 ? '?' : tr('{0} · Lv {1}', [tr(def.name), level]),
        style: baloo(15, weight: 800),
      ),
      subtitle: Txt(
        [if (level > 0) tr(def.what), ?next].join(' · '),
        style: baloo(14, color: Palette.textDim),
      ),
    );
  }
}

/// Ondo: supply runs, and what the whale takes starfruit for.
class OndoSheet extends ConsumerWidget {
  const OndoSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = GardenRules.of(g);
    final run = s.run;
    final loom = GardenRules.starLoomCost(s);
    final light = GardenRules.starlightCost(g.islands.sea);
    Widget use({
      required String key,
      required IconData icon,
      required String name,
      required String what,
      required int? cost,
      required VoidCallback onBuy,
      String? locked,
    }) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: gardenPink, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(name, style: baloo(15, weight: 800, height: 1.15)),
                Txt(
                  what,
                  style: baloo(14, color: Palette.textDim, height: 1.2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          BuyButton(
            key: Key('fruit-$key'),
            label: '',
            cost: cost?.toDouble(),
            have: s.fruit.toDouble(),
            icon: 'cur_starfruit',
            color: gardenPink,
            format: formatNumber,
            semanticLabel: name,
            lockedText: locked,
            onBuy: onBuy,
          ),
        ],
      ),
    );
    return IslandSheet(
      id: 'ondo',
      title: 'Ondo, the sky-whale',
      help: 'ondo',
      purse: const GardenPurse(),
      children: [
        const Center(child: IslandPic('ondo', height: 130)),
        if (run == null) ...[
          Txt(
            'Where to? The longer the flight, the more seeds and starfruit.',
            style: baloo(15),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (i, r) in Stargarden.runs.entries.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: PopButton(
                    key: Key('ondo-${r.key}'),
                    minWidth: 0,
                    maxWidth: double.infinity,
                    color: gardenPink,
                    onPressed: () => c.sendOndo(r.key),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Txt(tr('{0} h', [r.key ~/ 60])),
                        Txt(tr('{0} seeds', [r.value])),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ] else if (GardenRules.runBack(s, c.now))
          WideButton(
            key: const Key('ondo-unpack'),
            color: Palette.moonGold,
            text: 'Back! Unpack the gondola',
            onPressed: () {
              final haul = c.unpackOndo();
              if (haul == null) return;
              unawaited(
                showGameDialog<void>(
                  context,
                  (_) => _OndoHaul(
                    seeds: haul.seeds,
                    fruit: haul.fruit,
                    card: haul.card,
                  ),
                ),
              );
            },
          )
        else ...[
          SoftBar(
            value:
                1 -
                GardenRules.runLeft(run, c.now).inSeconds / (run.minutes * 60),
            color: gardenPink,
            height: 10,
          ),
          const SizedBox(height: 3),
          Txt(
            tr('Somewhere above the clouds. Back in {0}', [
              formatDuration(GardenRules.runLeft(run, c.now)),
            ]),
            style: baloo(14, color: Palette.textDim),
          ),
        ],
        const IslandHeading(
          'What starfruit is good for',
          help: HowToButton('starfruit'),
        ),
        use(
          key: 'loom',
          icon: Icons.cloud_rounded,
          name: tr('Star loom {0}', [s.starLooms + 1]),
          what: tr('Every dream in the town is worth {0}% more, for good.', [
            (Stargarden.starLoomStep * 100).round(),
          ]),
          cost: loom,
          onBuy: c.buyStarLoom,
        ),
        use(
          key: 'light',
          icon: Icons.light_mode_rounded,
          name: 'Starlight for the Bell',
          what: g.islands.sea.starlight == 0
              ? 'A lamp that opens the Starlit Deep in the Sleepsea.'
              : tr('The Bell sees further: step {0} of {1}.', [
                  g.islands.sea.starlight,
                  Sleepsea.starlightMax,
                ]),
          cost: light,
          onBuy: c.buyStarlight,
        ),
        use(
          key: 'skills',
          icon: Icons.bolt_rounded,
          name: 'Wake the keepers',
          what: 'Every keeper’s skill is ready again.',
          cost: Stargarden.skillFruit,
          locked: GardenRules.tiredKeepers(g, c.now).isEmpty
              ? 'All awake'
              : null,
          onBuy: c.refreshSkills,
        ),
        use(
          key: 'research',
          icon: Icons.menu_book_rounded,
          name: 'Help the Library',
          what: 'The research under way ends an hour sooner.',
          cost: Stargarden.researchFruit,
          locked: g.research.running ? null : 'Nothing to help with',
          onBuy: c.hurryResearch,
        ),
      ],
    );
  }
}

class _OndoHaul extends StatelessWidget {
  const _OndoHaul({
    required this.seeds,
    required this.fruit,
    required this.card,
  });

  final List<int> seeds;
  final int fruit;
  final int? card;

  @override
  Widget build(BuildContext context) {
    final count = <int, int>{};
    for (final k in seeds) {
      count[k] = (count[k] ?? 0) + 1;
    }
    return GameDialog(
      key: const Key('ondo-haul'),
      title: 'Ondo is back',
      centreActions: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Txt(
              tr('{0} seeds from far gardens', [seeds.length]),
              style: baloo(16, weight: 800),
            ),
            const SizedBox(height: 6),
            // A dialog measures its content first: no StarWrap here.
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in count.entries)
                  SizedBox(
                    width: 72,
                    child: StarTile(kind: e.key, label: 'x${e.value}'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const GameIcon('cur_starfruit', size: 30),
                const SizedBox(width: 8),
                Expanded(
                  child: Txt(
                    tr('+{0} starfruit', [fruit]),
                    style: baloo(15, weight: 700),
                  ),
                ),
              ],
            ),
            if (card != null)
              Row(
                children: [
                  IslandPic('gardener_$card', height: 44),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Txt(
                      tr('A card for {0}', [Stargarden.gardeners[card!].name]),
                      style: baloo(15, weight: 700),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
      actions: [
        PopButton(
          key: const Key('ondo-haul-ok'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Txt('Lovely!'),
        ),
      ],
    );
  }
}
