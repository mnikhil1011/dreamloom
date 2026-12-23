import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../home/welcome_show.dart';
import 'dunes/dunes_page.dart';
import 'garden/garden_page.dart';
import 'sea/sea_page.dart';

/// An island on the whole screen: its own page, and the one "Welcome
/// back" over it.
class IslandPage extends ConsumerWidget {
  const IslandPage({super.key, required this.id});

  final IslandId id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final welcome = ref.watch(gameProvider.select((m) => m.welcomeBack));
    return Material(
      key: Key('island-${id.name}'),
      color: Palette.skyTop,
      child: Stack(
        fit: StackFit.expand,
        children: [
          switch (id) {
            IslandId.sleepsea => const SeaPage(),
            IslandId.stargarden => const GardenPage(),
            IslandId.dunes => const DunesPage(),
          },
          if (welcome != null) ...[
            const Positioned.fill(child: ColoredBox(color: Color(0x99000010))),
            SafeArea(
              minimum: const EdgeInsets.all(14),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: WelcomeBackCard(report: welcome),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
