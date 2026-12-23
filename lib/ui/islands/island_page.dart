import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../core/number_format.dart';
import '../guide/game_guide.dart';
import '../home/resources.dart';
import '../home/welcome_show.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';
import 'island_art.dart';
import 'garden/garden_page.dart';
import 'sea/sea_page.dart';
import 'world_map.dart';

/// The frame every island shares: its name, the stars that travel, the
/// "i" and the Islands button in the corner it has in the town. What fills
/// it is the island's own.
class IslandPage extends ConsumerWidget {
  const IslandPage({super.key, required this.id});

  final IslandId id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final def = Islands.of(id);
    final welcome = ref.watch(gameProvider.select((m) => m.welcomeBack));
    final stars = ref.watch(gameProvider.select((m) => m.game!.stars));
    return Material(
      key: Key('island-${id.name}'),
      color: Palette.skyTop,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(Color(def.color), Palette.skyTop, 0.55)!,
              Palette.skyTop,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 4, 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Txt(
                            def.name,
                            style: baloo(20, weight: 800, height: 1.1),
                          ),
                        ),
                        InkWell(
                          key: const Key('island-stars'),
                          onTap: () =>
                              ResourceSheet.open(context, Resource.stars),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const GameIcon('cur_star', size: 24),
                                const SizedBox(width: 4),
                                Text(
                                  formatNumber(stars.toDouble()),
                                  style: baloo(16, weight: 700),
                                ),
                              ],
                            ),
                          ),
                        ),
                        GuideButton(page: GuidePage.values[id.index + 1]),
                      ],
                    ),
                  ),
                  Expanded(
                    child: switch (id) {
                      IslandId.sleepsea => const SeaPage(),
                      IslandId.stargarden => const GardenPage(),
                      // Built in the next steps; never reached before.
                      _ => Center(
                        child: IslandPic(IslandPic.mapName(id), height: 220),
                      ),
                    },
                  ),
                ],
              ),
              if (welcome != null) ...[
                const Positioned.fill(
                  child: ColoredBox(color: Color(0x99000010)),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14,
                  top: 14,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: WelcomeBackCard(report: welcome),
                    ),
                  ),
                ),
              ],
              if (id == IslandId.dunes)
                const Positioned(right: 10, bottom: 10, child: IslandsButton()),
            ],
          ),
        ),
      ),
    );
  }
}
