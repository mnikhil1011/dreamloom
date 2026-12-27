import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/islands.dart';
import '../../../config/stargarden.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/stargarden.dart';
import '../../../game/engine/trade.dart';
import '../../../game/model/garden_state.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';
import 'garden_parts.dart';

/// All 96 kinds, family by family. A shadow whose parents are both known
/// says so.
class StarbookSheet extends ConsumerWidget {
  const StarbookSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => GardenRules.of(m.game!)));
    final near = GardenRules.withinReach(s).toSet();
    final homes = GardenRules.houses(s);
    return IslandSheet(
      id: 'starbook',
      title: 'Starbook',
      help: 'crosses',
      children: [
        Txt(
          tr('{0} of {1} kinds found', [s.known.length, Stargarden.kindCount]),
          style: baloo(15, weight: 700),
        ),
        const SizedBox(height: 4),
        SoftBar(
          value: s.known.length / Stargarden.kindCount,
          color: gardenPink,
          height: 10,
        ),
        for (final (f, family) in Stargarden.families.indexed)
          if (f <= homes) ...[
            IslandHeading(
              tr('{0}: {1} of {2}', [
                tr(family.name),
                s.known.where((k) => Stargarden.familyOf(k) == f).length,
                Stargarden.perFamily,
              ]),
            ),
            if (f == homes)
              Txt(
                'They need a greenhouse of their own.',
                style: baloo(14, color: Palette.textDim),
              )
            else ...[
              Txt(family.what, style: baloo(14, color: Palette.textDim)),
              const SizedBox(height: 6),
              StarWrap(
                children: [
                  for (
                    var k = Stargarden.kind(f, 0);
                    k < Stargarden.kind(f + 1, 0);
                    k++
                  )
                    StarTile(
                      key: Key('book-$k'),
                      kind: k,
                      known: s.known.contains(k),
                      mark: near.contains(k),
                      label: s.known.contains(k)
                          ? growTime(Stargarden.minutesOf(k))
                          : near.contains(k)
                          ? 'Near!'
                          : '?',
                      onTap: () => showGameDialog<void>(
                        context,
                        (_) => StarCard(
                          kind: k,
                          state: s,
                          landmark: TradeRules.placeBonus(
                            ref.read(gameProvider).game!,
                            IslandId.stargarden,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
      ],
    );
  }
}

/// One star: what it gives, and where it comes from as far as is known.
class StarCard extends StatelessWidget {
  const StarCard({
    super.key,
    required this.kind,
    required this.state,
    this.landmark = 1,
  });

  final int kind;
  final GardenState state;

  /// What the Lamp Tree adds.
  final double landmark;

  @override
  Widget build(BuildContext context) {
    final known = state.known.contains(kind);
    final parents = Stargarden.parents[kind];
    final need = needText(kind);
    String parent(int k) =>
        state.known.contains(k) ? tr(Stargarden.nameOf(k)) : '?';
    final from = parents == null
        ? tr('One of the first seeds')
        : tr('Grows from {0} + {1}', [parent(parents.$1), parent(parents.$2)]);
    Widget fact(String icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          GameIcon(icon, size: 24),
          const SizedBox(width: 8),
          Expanded(child: Txt(text, style: baloo(15))),
        ],
      ),
    );
    return GameDialog(
      key: const Key('star-card'),
      title: known ? Stargarden.nameOf(kind) : 'Not found yet',
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: IslandPic(starPic(kind), height: 110, silhouette: !known),
            ),
            const SizedBox(height: 8),
            Txt(
              known || GardenRules.withinReach(state).contains(kind)
                  ? from
                  : 'Its parents are still to be found.',
              textAlign: TextAlign.center,
              style: baloo(15, weight: 700),
            ),
            if (need != null)
              Txt(
                need,
                textAlign: TextAlign.center,
                style: baloo(14, color: Palette.moonGold),
              ),
            if (known) ...[
              const SizedBox(height: 8),
              fact(
                'cur_stardust',
                tr('{0} stardust in {1}', [
                  formatNumber(
                    Stargarden.dustOf(kind) *
                        GardenRules.dustBonus(state) *
                        landmark,
                  ),
                  growTime(Stargarden.minutesOf(kind)),
                ]),
              ),
              if (Stargarden.fruitOf(kind) > 0)
                fact(
                  'cur_starfruit',
                  tr('{0} starfruit a harvest', [Stargarden.fruitOf(kind)]),
                ),
              fact(
                'cur_star_seeds',
                tr('{0} seeds and {1} harvested stars', [
                  state.seedsOf(kind),
                  state.starsOf(kind),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
