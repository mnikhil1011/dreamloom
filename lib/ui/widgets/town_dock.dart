import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/economy.dart';
import '../home/calm.dart';
import '../home/home_controller.dart';
import '../islands/island_art.dart';
import '../islands/island_parts.dart';
import 'common.dart';
import 'content_widgets.dart';

/// The town's five places along the bottom, a big picture each (1.6.2).
/// It floats over the map like the docks of the islands.
class TownDock extends ConsumerWidget {
  const TownDock({super.key, required this.home, required this.tab});

  final HomeController home;
  final int tab;

  /// About how high it stands, with its margin.
  static const double height = 78;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final shown = ref.watch(
      gameProvider.select((m) => Calm.dock(m.game!).length),
    );
    // Still learning: the town and Luma's finger are all there is.
    if (shown == 0 && tab == 0) return const SizedBox.shrink();
    final claim = ref.watch(gameProvider.select((m) => Claimables.of(m.game!)));
    final dawn = ref.watch(
      gameProvider.select((m) => Economy.canDawn(m.game!)),
    );
    final places = [
      ('Town', 'map_town', 0),
      // Town orders live at the top of Upgrades.
      ('Upgrades', 'menu_upgrade', claim.commissions),
      ('Keepers', 'portraits/portrait_wellkeeper_l1', claim.cardsReady),
      ('Dawn', 'menu_dawn', dawn ? 1 : 0),
      ('Shop', 'menu_shop', 0),
    ];
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ReadableWidth.max),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: HudPill(
                key: const Key('nav'),
                radius: 24,
                edge: Palette.moonGold.withValues(alpha: 0.5),
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 3),
                child: Row(
                  children: [
                    for (final (i, (label, picture, count)) in places.indexed)
                      if (i < shown || i == 0 || i == tab)
                        Expanded(
                          child: DockButton(
                            key: home.navKeys[i],
                            label: label,
                            count: count,
                            selected: i == tab,
                            onTap: () {
                              home.select(null);
                              c.setTab(i);
                            },
                            picture: IslandPic(picture, height: 40),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A picture button floating at the map's edge: games, islands.
class FloatPicture extends StatelessWidget {
  const FloatPicture({
    super.key,
    required this.label,
    required this.picture,
    required this.onTap,
    this.count = 0,
  });

  final String label;
  final String picture;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: SizedBox(
      width: 68,
      child: HudPill(
        radius: 20,
        padding: const EdgeInsets.fromLTRB(2, 1, 2, 2),
        child: DockButton(
          label: label,
          count: count,
          onTap: onTap,
          picture: IslandPic(picture, height: 38),
        ),
      ),
    ),
  );
}
