import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../config/night_pass.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/launch.dart';
import '../../game/model/game_state.dart';
import '../bedtime/bedtime_sheet.dart';
import '../homecoming/homecoming_ui.dart';
import '../islands/island_art.dart';
import '../nights/night_layer.dart';
import '../screens/night_pass_sheet.dart';
import '../shop/gifts.dart';
import '../week/week_button.dart';
import '../widgets/common.dart';
import '../widgets/town_dock.dart';
import '../widgets/txt.dart';
import '../week/week_button.dart';
import 'calm.dart';
import 'home_controller.dart';
import 'station_cards.dart' show HomeTabs;

/// The icons at the two edges of the town (2.0): what is worth a look now
/// and then, always in the same place. Money and gifts at the left, things
/// to play at the right. Not over an open card, which needs the room.
class SideIcons extends ConsumerWidget {
  const SideIcons({super.key, required this.home});

  final HomeController home;

  /// On either side; more would hide the town.
  static const int most = 4;

  /// How wide a column is, with its margin.
  static const double width = RoundButton.width + 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final welcome = ref.watch(
      gameProvider.select((m) => m.welcomeBack != null),
    );
    if (welcome || Calm.learning(g)) return const SizedBox.shrink();
    final now = ref.read(gameProvider.notifier).now;
    final (left, right) = (_left(context, ref, g, now), _right(ref, g, now));
    return ListenableBuilder(
      listenable: home,
      builder: (context, _) => home.selected != null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final (key, list) in [('left', left), ('right', right)])
                    Column(
                      key: Key('side-$key'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final w in list.take(most))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: w,
                          ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }

  List<Widget> _left(
    BuildContext context,
    WidgetRef ref,
    GameState g,
    DateTime now,
  ) {
    final c = ref.read(gameProvider.notifier);
    void shop() {
      home.select(null);
      c.setTab(HomeTabs.shop);
    }

    final p = g.launch.pass;
    return [
      if (PassRules.running(g))
        RoundButton(
          key: const Key('open-pass'),
          label: 'Pass',
          say: tr('Night Pass'),
          icon: const IslandPic('menu_pass', height: 34),
          // How far to the next gift.
          ring: PassRules.reached(p) >= NightPass.steps
              ? 1
              : p.points % NightPass.stepPoints / NightPass.stepPoints,
          count: PassRules.ready(g),
          onTap: () => unawaited(NightPassSheet.open(context)),
        ),
      RoundButton(
        key: const Key('open-free'),
        label: 'Gifts',
        icon: const IslandPic('menu_gift', height: 34),
        film: !g.removeAds,
        onTap: () => unawaited(GiftsSheet.open(context)),
      ),
      if (Engine.starterPackOffered(g, now))
        RoundButton(
          key: const Key('open-starter'),
          label: formatShortTime(
            Duration(
              milliseconds:
                  g.starterPackDeadlineMs! - now.millisecondsSinceEpoch,
            ),
          ),
          say: tr('Starter pack'),
          icon: const IslandPic('menu_gems_1', height: 34),
          onTap: shop,
        ),
      if (g.jarStars >= DreamJarRules.capacity(g))
        RoundButton(
          key: const Key('open-jar'),
          label: 'Full!',
          say: tr('Dream jar'),
          icon: const GameIcon('dream_jar', size: 32),
          onTap: shop,
        ),
    ];
  }

  List<Widget> _right(WidgetRef ref, GameState g, DateTime now) => [
    const WeekButton(),
    if (NightRules.running(g, now) != null) const NightIcon(),
    if (HomecomingIcon.shows(g)) const HomecomingIcon(),
    if (BedtimeIcon.shows(g, now)) const BedtimeIcon(),
  ];
}

/// "5h" or "2d" on a small label.
String formatShortTime(Duration d) => d.inHours >= 48
    ? tr('{0}d', [d.inDays])
    : d.inMinutes >= 60
    ? tr('{0}h', [d.inHours])
    : tr('{0}m', [d.inMinutes < 1 ? 1 : d.inMinutes]);
