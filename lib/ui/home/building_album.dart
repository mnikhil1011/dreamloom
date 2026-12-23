import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../config/towns.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import 'town_map.dart';
import '../../ui/widgets/txt.dart';

/// One look of a building, for the album.
typedef BuildingLook = ({String asset, String name, int level});

/// Opens the building album from a card.
class AlbumButton extends StatelessWidget {
  const AlbumButton({super.key, required this.id, required this.level});

  final StationId id;
  final int level;

  @override
  Widget build(BuildContext context) => IconButton(
    key: const Key('card-album'),
    tooltip: tr('Building album'),
    onPressed: () => showGameSheet<void>(
      context,
      (_) => BuildingAlbum(id: id, level: level),
    ),
    icon: const Icon(Icons.photo_album_rounded, color: Palette.moonGold),
  );
}

/// Every look of one building (1.5): the earned ones in colour, the next
/// ones as dark shapes, and the decoration that comes next.
class BuildingAlbum extends ConsumerWidget {
  const BuildingAlbum({super.key, required this.id, required this.level});

  final StationId id;
  final int level;

  /// The level the Loomworks hall grows by: its machines' average.
  static int worksLevel(GameState g) =>
      Machine.values.fold<int>(
        0,
        (a, m) => a + g.station(StationId.works).track(m),
      ) ~/
      Machine.values.length;

  static List<BuildingLook> looks(GameState g, StationId id) {
    const root = 'assets/3d/webp';
    final twist = g.townDef.twist;
    if (id == StationId.lantern) {
      const names = ['Lantern Shed', 'Lantern Workshop', 'Lantern Hall'];
      const at = [1, 3, 5];
      return [
        for (var i = 0; i < 3; i++)
          (
            asset: '$root/village/${TownMap.lanternSprite(at[i])}.webp',
            name: names[i],
            level: at[i],
          ),
      ];
    }
    if (id == StationId.works) {
      const names = ['Workshed', 'Loomworks Hall', 'Grand Loomworks'];
      const at = [1, 10, 30];
      return [
        for (var i = 0; i < 3; i++)
          (
            asset: '$root/loomworks/loomworks_hall_${i + 1}.webp',
            name: names[i],
            level: at[i],
          ),
      ];
    }
    return [
      for (var t = 1; t <= Tiers.count; t++)
        (
          asset: switch ((id, twist)) {
            (StationId.looms, TownTwist.tides) =>
              '$root/harbour/harbour_workshop_t${t.clamp(1, 4)}.webp',
            (StationId.looms, TownTwist.winds) =>
              '$root/isles/isles_workshop_t${t.clamp(1, 4)}.webp',
            (_, TownTwist.hearth) =>
              '$root/showpieces/${Tiers.spriteBase[id]}_t$t.webp',
            (StationId.well, _) => '$root/showpieces/moon_well.webp',
            _ => '$root/showpieces/dream_post.webp',
          },
          name: Tiers.name(id, t),
          level: Tiers.levels[t - 1],
        ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.read(gameProvider).game!;
    final all = looks(g, id);
    final earned = all.where((l) => level >= l.level).length.clamp(1, 9);
    final flow = Tiers.spriteBase.containsKey(id);
    final prop = flow ? Tiers.nextProp(level) : null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Building album'),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Txt(
                  tr('{0} of {1} looks earned', [earned, all.length]),
                  key: const Key('album-count'),
                  style: baloo(15, weight: 700),
                ),
                if (flow)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Txt(
                      prop == null
                          ? 'Every decoration is up.'
                          : tr('Next decoration at Lv {0}: a {1}', [
                              prop.level,
                              prop.name,
                            ]),
                      key: const Key('album-prop'),
                      textAlign: TextAlign.center,
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (i, l) in all.indexed)
                      _look(i, l, i < earned, i == earned - 1),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _look(int i, BuildingLook l, bool got, bool now) => Container(
    key: Key('album-look-$i'),
    width: 140,
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: Palette.cardHigh,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: now ? Palette.moonGold : Colors.transparent,
        width: 2,
      ),
    ),
    child: Column(
      children: [
        SizedBox(
          height: 96,
          child: Image.asset(
            l.asset,
            fit: BoxFit.contain,
            cacheHeight: 256,
            // Not earned yet: only its shape shows.
            color: got ? null : const Color(0xFF0B0A24),
            colorBlendMode: got ? null : BlendMode.srcIn,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const Icon(
              Icons.house_siding_rounded,
              size: 48,
              color: Palette.textDim,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Txt(
          got ? l.name : '???',
          textAlign: TextAlign.center,
          style: baloo(14, weight: 700),
        ),
        Txt(
          now
              ? 'Now'
              : got
              ? 'Earned'
              : tr('At Lv {0}', [l.level]),
          style: baloo(14, color: now ? Palette.moonGold : Palette.textDim),
        ),
      ],
    ),
  );
}
