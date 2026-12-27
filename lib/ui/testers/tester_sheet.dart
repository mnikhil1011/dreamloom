import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/islands.dart';
import '../../game/engine/sleepsea.dart';
import '../../game/engine/dunes.dart';
import '../../game/engine/stargarden.dart';
import '../widgets/common.dart';

/// Skips ahead in days and Town Levels, for testers (TestTools). Plain [Text]
/// on purpose: it is never translated, as no player sees it.
class TesterSheet extends ConsumerWidget {
  const TesterSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    Widget go(String key, String label, VoidCallback onPressed) => PopButton(
      key: Key(key),
      semanticLabel: label,
      onPressed: onPressed,
      child: Text(label),
    );
    return Column(
      key: const Key('tester-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetTitle('Tester menu'),
        Text(
          'Day ${IslandRules.day(g, c.now)}, Town Level ${g.growth.level}. '
          'Skipped so far: ${g.testSkipDays} days.\n'
          'Skipped days cannot be undone in this save.',
          key: const Key('tester-state'),
          style: baloo(14),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in const [1, 7, 20])
              go('skip-$d', d == 1 ? '+1 day' : '+$d days', () {
                c.skipDays(d);
              }),
            go('skip-levels', '+3 Town Levels', () => c.skipLevels(3)),
            if (SeaRules.open(g))
              go('boost-sea', 'Sleepsea: pay for the next hull', c.boostSea),
            if (GardenRules.open(g))
              go(
                'boost-garden',
                'Stargarden: pay for a greenhouse, ripen everything',
                c.boostGarden,
              ),
            if (DunesRules.open(g))
              go(
                'boost-dunes',
                'Dunes: pay for an oasis, caravans home, glass full',
                c.boostDunes,
              ),
          ],
        ),
      ],
    );
  }
}
