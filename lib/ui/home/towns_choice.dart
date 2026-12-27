import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/towns.dart';
import '../../game/engine/engine.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'station_pictures.dart';

/// One line on how each town plays.
String townTwistText(TownDef t) => switch (t.twist) {
  TownTwist.hearth => tr('Home. Always +{0}%.', [
    ((Towns.hearthIncome - 1) * 100).round(),
  ]),
  TownTwist.tides => tr('Tides: x{0} to x{1}.', [Towns.tideMin, Towns.tideMax]),
  TownTwist.winds => tr('Winds: helpers lift the looms next door.'),
};

/// The three skies behind the Moon Gate: step through as often as you
/// like, the town comes along.
class TownsChoice extends ConsumerWidget {
  const TownsChoice({super.key, this.onMoved});

  final VoidCallback? onMoved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final open = Engine.unlockedTowns(g);
    return TileGrid(
      tile: 100,
      most: 3,
      children: [
        for (final (i, t) in Towns.all.indexed)
          PicTile(
            key: Key('town-pick-$i'),
            picture: IslandPic(
              townPicture(t.twist),
              height: 76,
              silhouette: !open.contains(i),
              mist: const Color(0xFF6F66B8),
            ),
            height: 78,
            accent: Color(t.looms.first.color),
            lit: i == g.town,
            name: t.name,
            line: open.contains(i)
                ? townTwistText(t)
                : tr('Town Level {0}', [t.level]),
            button: i == g.town
                ? Txt(
                    'Here',
                    style: baloo(16, weight: 800, color: Palette.moonGold),
                  )
                : open.contains(i)
                ? PopButton(
                    key: Key('town-go-$i'),
                    minWidth: 72,
                    semanticLabel: tr('Go to {0}', [tr(t.name)]),
                    onPressed: () {
                      c.moveTown(i);
                      onMoved?.call();
                    },
                    child: const Txt('Go'),
                  )
                : null,
          ),
      ],
    );
  }
}
