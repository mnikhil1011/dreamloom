import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/sleepsea.dart';
import '../../../config/stargarden.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/sea_haul.dart';
import '../../../game/engine/sleepsea.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import 'sea_finds.dart';
import 'sea_parts.dart';

/// Shows what came home from a dive or a diver's trip.
Future<void> showHaul(
  BuildContext context,
  SeaHaul haul, {
  required String title,
  String? note,
}) => showGameDialog<void>(
  context,
  (context) => HaulDialog(haul: haul, title: title, note: note),
);

class HaulDialog extends ConsumerWidget {
  const HaulDialog({
    super.key,
    required this.haul,
    required this.title,
    this.note,
  });

  final SeaHaul haul;
  final String title;
  final String? note;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canPlant = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        return [
          for (var g = 0; g < s.pearls.length; g++) SeaRules.canPlant(s, g),
        ].any((v) => v);
      }),
    );
    Widget line(Widget pic, String text, {Key? key}) => Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 48, height: 44, child: Center(child: pic)),
          const SizedBox(width: 10),
          Expanded(child: Txt(text, style: baloo(15, weight: 600))),
        ],
      ),
    );
    return GameDialog(
      key: const Key('haul'),
      title: title,
      centreActions: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (note != null)
              Txt(note!, style: baloo(14, color: Palette.textDim)),
            if (haul.empty)
              Txt('Nothing in the hold this time.', style: baloo(15)),
            if (haul.pearlCount > 0) ...[
              Txt(
                haul.pearlCount == 1
                    ? '1 pearl'
                    : tr('{0} pearls', [haul.pearlCount]),
                key: const Key('haul-pearls'),
                style: baloo(16, weight: 800),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  for (var g = haul.pearls.length - 1; g >= 0; g--)
                    if (haul.pearls[g] > 0) PearlCount(g, haul.pearls[g]),
                ],
              ),
            ],
            if (haul.glow > 0)
              line(
                const GameIcon('cur_deepglow', size: 32),
                tr('+{0} deepglow', [formatNumber(haul.glow)]),
              ),
            for (final d in haul.dreams)
              line(
                const IslandPic('sea_dream', height: 40),
                tr('A sunken dream: {0}', [tr(d.name)]),
                key: Key('haul-dream-${d.id}'),
              ),
            for (final s in haul.stories)
              line(
                const IslandPic('sea_page', height: 40),
                tr('A page of “{0}”', [tr(s.name)]),
                key: Key('haul-page-${s.id}'),
              ),
            if (haul.stars > 0)
              line(
                const GameIcon('cur_star', size: 32),
                tr('The whole story: a postcard for you. +{0} stars', [
                  haul.stars,
                ]),
                key: const Key('haul-stars'),
              ),
            for (final f in haul.friends)
              line(
                IslandPic(f.id, height: 44),
                tr('{0}: {1}', [tr(f.name), tr(f.what)]),
                key: Key('haul-friend-${f.id}'),
              ),
            for (final c in haul.crewCards)
              line(
                IslandPic('diver_${Sleepsea.crew.indexOf(c)}', height: 44),
                tr('A card for {0}', [c.name]),
              ),
            for (final k in haul.seeds)
              line(
                const IslandPic('star_seed', height: 36),
                tr('A seed: {0}', [tr(Stargarden.nameOf(k))]),
              ),
            if (haul.whales > 0)
              line(
                const IslandPic('sea_whale', height: 34),
                tr('You greeted the Dream Whale. +{0} moon shards', [
                  haul.shards,
                ]),
              ),
          ],
        ),
      ),
      actions: [
        if (haul.stories.isNotEmpty)
          PopButton(
            key: const Key('haul-read'),
            minWidth: 96,
            maxWidth: 150,
            color: Palette.windowGlow,
            onPressed: () {
              Navigator.of(context).pop();
              unawaited(
                showGameSheet<void>(
                  context,
                  (_) => FindsSheet(story: haul.stories.first.id),
                ),
              );
            },
            child: const Txt('Read it'),
          ),
        if (canPlant)
          PopButton(
            key: const Key('haul-plant'),
            minWidth: 110,
            maxWidth: 170,
            color: seaTeal,
            onPressed: () {
              ref.read(gameProvider.notifier).plantBestPearls();
              Navigator.of(context).pop();
            },
            child: const Txt('Plant the best'),
          )
        else
          PopButton(
            key: const Key('haul-ok'),
            onPressed: () => Navigator.of(context).pop(),
            child: const Txt('Lovely!'),
          ),
      ],
    );
  }
}
