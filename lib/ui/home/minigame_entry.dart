import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/minigames.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../widgets/common.dart';

/// The one way into the minigames (the Lantern Watchtower's Nightmare
/// Run, the Nightmare Lab's Bottle the Nightmare) from the town.
///
/// TODO(merge): the minigame screens are built in lib/ui/minigames/ with
/// the entry widget `MinigamesSheet`. When they land, open that here
/// (e.g. `showGameSheet(context, (_) => MinigamesSheet(initial: id))`).
/// Until then this sheet builds and upgrades the building and shows its
/// plays.
Future<void> openMinigame(BuildContext context, String id) =>
    showGameSheet<void>(context, (_) => _MinigameBuildingSheet(id: id));

/// The one way into the Companion Nook from the town.
///
/// TODO(merge): replace with `CompanionNookSheet` from lib/ui/companions/
/// when it lands. Until then: hatch tamed nightmares and pick the active
/// companion.
Future<void> openCompanionNook(BuildContext context) =>
    showGameSheet<void>(context, (_) => const _NookSheet());

class _MinigameBuildingSheet extends ConsumerWidget {
  const _MinigameBuildingSheet({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final def = Minigames.byId[id];
    if (def == null) return const SizedBox.shrink();
    final now = c.now;
    final st = g.minigame(id);
    final cost = MinigameRules.buildCost(g, def);
    final plays = MinigameRules.playsLeft(g, id, now);
    return ListView(
      key: Key('minigame-$id'),
      shrinkWrap: true,
      children: [
        SheetTitle(def.building),
        Text(def.name, style: baloo(16, weight: 700, color: Palette.moonGold)),
        const SizedBox(height: 4),
        Text(
          st.level <= 0
              ? 'Build the ${def.building} to play ${def.name}.'
              : 'Level ${st.level} · ${plays == null ? 'unlimited plays' : '$plays plays left today'}',
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PopButton(
              key: const Key('minigame-build'),
              maxWidth: 200,
              onPressed: cost != null && cost <= g.dreamlight
                  ? () => c.buildMinigame(id)
                  : null,
              child: Text(
                cost == null
                    ? 'Fully built'
                    : '${st.level <= 0 ? 'Build' : 'Upgrade'} ${Economy.format(cost, g)}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'The game itself opens here soon.',
          textAlign: TextAlign.center,
          style: baloo(12, color: Palette.textDim),
        ),
      ],
    );
  }
}

class _NookSheet extends ConsumerWidget {
  const _NookSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final owned = [
      for (final e in g.companions.levels.entries)
        if (e.value > 0) e.key,
    ];
    return ListView(
      key: const Key('companion-nook'),
      shrinkWrap: true,
      children: [
        const SheetTitle('Companion Nook'),
        Text(
          'Tamed nightmares sleep here for a night and wake as companions.',
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 8),
        Center(
          child: PopButton(
            key: const Key('nook-hatch'),
            maxWidth: 200,
            onPressed: c.hatch,
            child: const Text('Check the nests'),
          ),
        ),
        const SizedBox(height: 8),
        for (final id in owned)
          ListTile(
            title: Text(id, style: baloo(15, weight: 700)),
            subtitle: Text(
              'Level ${g.companions.levelOf(id)}',
              style: baloo(12, color: Palette.textDim),
            ),
            trailing: g.companions.active.contains(id)
                ? const Icon(Icons.star_rounded, color: Palette.moonGold)
                : TextButton(
                    onPressed: () => c.setActiveCompanion(id),
                    child: const Text('Bring'),
                  ),
          ),
      ],
    );
  }
}
