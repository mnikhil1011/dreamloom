import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/helper_cards.dart';
import '../../../game/engine/sleepsea.dart';
import '../../widgets/bubble.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import 'sea_parts.dart';
import 'sea_scene.dart';

/// A diver who is free to go: three trips, one tap each.
class DiverBubble extends ConsumerWidget {
  const DiverBubble(this.berth, {super.key});

  final int berth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final crew = Sleepsea.crew[berth];
    final trip = SeaRules.of(g).trips[berth];
    final up = HelperCards.canLevelUp(g, crew.id);
    return Column(
      key: Key('diver-bubble-$berth'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BubbleHead(
          picture: IslandPic('diver_$berth', height: 64),
          title: tr('{0} · Lv {1}', [
            crew.name,
            HelperCards.of(g, crew.id).level,
          ]),
          line: trip == null
              ? 'Where to?'
              : tr('Back in {0}', [
                  formatDuration(SeaRules.tripLeft(trip, c.now)),
                ]),
          color: seaTeal,
          trailing: !up
              ? null
              : PopButton(
                  key: Key('bubble-level-$berth'),
                  minWidth: 64,
                  semanticLabel: tr('Level up {0}', [crew.name]),
                  onPressed: () => c.levelUpCard(crew.id),
                  child: const Icon(
                    Icons.keyboard_double_arrow_up_rounded,
                    color: Palette.skyTop,
                  ),
                ),
        ),
        const SizedBox(height: 10),
        if (trip != null)
          SoftBar(
            value:
                1 -
                SeaRules.tripLeft(trip, c.now).inSeconds / (trip.minutes * 60),
            color: seaTeal,
            height: 12,
          )
        else
          Row(
            children: [
              for (final (i, t) in Sleepsea.trips.entries.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: PopButton(
                    key: Key('go-$berth-${t.key}'),
                    minWidth: 0,
                    maxWidth: double.infinity,
                    color: seaTeal,
                    semanticLabel:
                        '${tr('{0} min', [t.key])}, '
                        '${tr('{0} pearls', [(t.value * SeaRules.crewBonus(g, berth)).round()])}',
                    onPressed: () {
                      c.sendDiver(berth, t.key);
                      Navigator.of(context).pop();
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const GameIcon('cur_pearl', size: 24),
                            Txt(
                              '${(t.value * SeaRules.crewBonus(g, berth)).round()}',
                              style: baloo(
                                18,
                                weight: 800,
                                color: Palette.skyTop,
                              ),
                            ),
                          ],
                        ),
                        Txt(tr('{0} min', [t.key])),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}

/// One coral: what grows in it, and the pearls that can be planted now.
class ReefBubble extends ConsumerWidget {
  const ReefBubble(this.plot, {super.key, required this.onMore});

  final int plot;

  /// Opens the whole reef.
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => SeaRules.of(m.game!)));
    final c = ref.read(gameProvider.notifier);
    final plots = ReefPlot.of(s);
    final p = plots[plot.clamp(0, plots.length - 1)];
    final can = [
      for (var g = s.pearls.length - 1; g >= 0; g--)
        if (SeaRules.canPlant(s, g)) g,
    ];
    return Column(
      key: const Key('reef-bubble'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BubbleHead(
          picture: IslandPic(p.pic, height: 64),
          title: p.count == 0
              ? tr('Room for {0} pearls', [Sleepsea.pearlsPerPlot])
              : '${p.count} × ${tr(Sleepsea.pearls[p.grade].name)}',
          line: p.count == 0
              ? null
              : tr('+{0} a second', [
                  formatRate(Sleepsea.glowOf(p.grade) * p.count),
                ]),
          color: seaTeal,
        ),
        const SizedBox(height: 10),
        if (can.isEmpty)
          Txt(
            s.bagCount == 0 ? 'Dive for pearls to plant' : 'The reef is full',
            textAlign: TextAlign.center,
            style: baloo(15, weight: 700, color: Palette.textDim),
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final g in can)
                Semantics(
                  button: true,
                  label: tr('Plant {0}', [tr(Sleepsea.pearls[g].name)]),
                  excludeSemantics: true,
                  child: InkWell(
                    key: Key('bubble-plant-$g'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => c.plantPearl(g),
                    child: Ink(
                      width: 62,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: PearlCount(g, s.pearls[g], size: 40),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          PopButton(
            key: const Key('bubble-plant-best'),
            minWidth: double.infinity,
            maxWidth: double.infinity,
            color: seaTeal,
            onPressed: c.plantBestPearls,
            child: const Txt('Plant the best pearls'),
          ),
        ],
        const SizedBox(height: 6),
        TextButton(
          key: const Key('bubble-more'),
          onPressed: () {
            Navigator.of(context).pop();
            onMore();
          },
          child: Txt('The whole reef', style: baloo(15, weight: 700)),
        ),
      ],
    );
  }
}
