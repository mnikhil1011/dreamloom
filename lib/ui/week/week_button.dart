import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/week.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../home/calm.dart';
import '../home/side_icons.dart' show formatShortTime;
import '../widgets/common.dart';
import '../widgets/town_dock.dart';
import '../widgets/txt.dart';
import 'lantern_wheel.dart';
import 'week_sheet.dart';

/// The picture of a day: the main event's own, a bolt, or a wheel.
class PlanPic extends StatelessWidget {
  const PlanPic(this.plan, {super.key, this.icon, this.size = 32});

  final DayPlan plan;

  /// The main event's.
  final String? icon;
  final double size;

  @override
  Widget build(BuildContext context) => switch (plan) {
    DayPlan.main when icon != null => GameIcon(icon!, size: size),
    DayPlan.rush || DayPlan.main => Icon(
      Icons.bolt_rounded,
      size: size,
      color: Palette.moonGold,
    ),
    DayPlan.wheel => MiniWheel(size: size),
  };
}

/// The first icon at the right of the town (2.0): what is on now, always,
/// and how long.
class WeekButton extends ConsumerWidget {
  const WeekButton({super.key});

  static String _words(GameState g, DayPlan plan, DateTime now) {
    switch (plan) {
      case DayPlan.main:
        return formatShortTime(EventRules.timeLeft(now, g));
      case DayPlan.rush:
        final done = WeekRules.tasks(g, now).where((t) => t.done).length;
        return '$done/${Week.rush.length}';
      case DayPlan.wheel:
        if (WeekRules.canSpin(g, now)) return tr('Spin!');
        final t = now.toLocal();
        return formatShortTime(
          DateTime(t.year, t.month, t.day + 1).difference(t),
        );
    }
  }

  /// How much of it is done.
  static double? _part(GameState g, DayPlan plan, DateTime now) {
    switch (plan) {
      case DayPlan.main:
        final e = EventRules.active(now, g)!;
        return (EventRules.progressIn(g, e)?.goalsReached ?? 0) /
            e.goals.length;
      case DayPlan.rush:
        return WeekRules.tasks(g, now).where((t) => t.done).length /
            Week.rush.length;
      case DayPlan.wheel:
        return null;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final v = ref.watch(
      gameProvider.select((m) {
        final g = m.game;
        if (g == null || m.welcomeBack != null || Calm.learning(g)) return null;
        final now = c.eventNow;
        final plan = WeekRules.plan(g, now);
        return plan == null
            ? null
            : (
                plan: plan,
                icon: EventRules.active(now, g)?.icon,
                color: EventRules.active(now, g)?.color,
                ring: _part(g, plan, now),
                words: _words(g, plan, now),
                spins: plan == DayPlan.wheel && WeekRules.canSpin(g, now)
                    ? g.week.tickets + (WeekRules.freeSpin(g, now) ? 1 : 0)
                    : 0,
              );
      }),
    );
    if (v == null) return const SizedBox.shrink();
    return RoundButton(
      key: const Key('open-event'),
      label: v.words,
      say: '${tr('Events')}: ${v.words}',
      icon: PlanPic(v.plan, icon: v.icon, size: 34),
      ring: v.ring,
      edge: v.color == null ? null : Color(v.color!),
      count: v.spins,
      onTap: () => unawaited(WeekSheet.open(context)),
    );
  }
}
