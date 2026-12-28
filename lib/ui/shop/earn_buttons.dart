import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/txt.dart';
import '../../app/game_controller.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/launch.dart';
import '../build/build_sheet.dart';
import '../build/builder_look.dart';
import '../home/calm.dart';
import '../islands/island_art.dart';
import '../screens/night_pass_sheet.dart';
import '../widgets/town_dock.dart';
import 'gifts.dart';

/// At the top right of the town (1.9.1): the Night Pass, the gifts for an
/// ad, and the builder an ad would hurry. Always in the same place.
class EarnButtons extends ConsumerWidget {
  const EarnButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final welcome = ref.watch(
      gameProvider.select((m) => m.welcomeBack != null),
    );
    if (welcome || Calm.learning(g)) return const SizedBox.shrink();
    final now = ref.read(gameProvider.notifier).now;
    final job = GiftView.job(g, now);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A builder with a real wait ahead; the quick ones end by themselves.
        if (job != null && GrowthRules.left(job, now).inSeconds >= 60)
          RoundButton(
            key: const Key('open-job'),
            label: formatDuration(GrowthRules.left(job, now)),
            say: tr('Hurry the builder, {0} left', [
              formatDuration(GrowthRules.left(job, now)),
            ]),
            icon: IslandPic(buildingPicture(g, job.id), height: 34),
            film: !g.removeAds,
            onTap: () => unawaited(BuildSheet.open(context, job.id)),
          ),
        RoundButton(
          key: const Key('open-gifts'),
          label: 'Gifts',
          icon: const IslandPic('menu_gift', height: 34),
          film: !g.removeAds,
          onTap: () => unawaited(GiftsSheet.open(context)),
        ),
        if (PassRules.running(g))
          RoundButton(
            key: const Key('open-pass'),
            label: 'Pass',
            say: tr('Night Pass'),
            icon: const IslandPic('menu_pass', height: 34),
            count: PassRules.ready(g),
            onTap: () => unawaited(NightPassSheet.open(context)),
          ),
      ],
    );
  }
}
