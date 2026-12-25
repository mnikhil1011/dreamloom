import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/txt.dart';
import 'goal_card.dart';
import 'home_controller.dart';

/// The mission under the light counter (1.8): the one thing on the town
/// that says what to do. Goal chips, the goals sheet and the news line it
/// replaced are gone; their places are in the Journal.
class MissionBar extends ConsumerWidget {
  const MissionBar({super.key, required this.home});

  final HomeController home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final goal = GoalRules.current(g);
    if (goal == null) return const SizedBox.shrink();
    // A small phone keeps its town in view: a slimmer card.
    final slim = GoalCard.slim(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: slim ? 1.15 : 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
        child: GoalCard(home: home, goal: goal),
      ),
    );
  }
}

/// "Loomworks in ~2:10" when the town's flow says so, else what is
/// still needed ("Loomworks: earn 1.2K more").
String nextUnlockText(GameState g, UnlockProgress next, DateTime now) {
  final left = math.max(0.0, next.need - next.have);
  final title = next.def.title.replaceFirst(RegExp(r'^(The|A) '), '');
  if (next.def.need == UnlockNeed.earned) {
    // Only what keepers earn on their own: a time would never pass while
    // the player has to tap for every dreamlight.
    final rate = Engine.stationRates(g, now, automatedOnly: true).income;
    if (rate > 0 && left / rate < 3600) {
      final secs = (left / rate).ceil();
      return tr('{0} in {1}', [
        title,
        secs < 60 ? '${secs}s' : formatDuration(Duration(seconds: secs)),
      ]);
    }
    return tr('{0}: need {1}', [title, formatNumber(left)]);
  }
  if (next.def.need == UnlockNeed.woven) {
    // Counted in spins of the first loom (1.4): "Dream Post: 3 more spins".
    final per = Economy.basePerCycle(g, 0);
    final spins = per > 0 ? (left / per).ceil() : left.ceil();
    return tr('{0}: {1} more {2}', [
      title,
      spins,
      spins == 1 ? 'spin' : 'spins',
    ]);
  }
  return tr('{0}: {1}', [title, next.text.toLowerCase()]);
}
