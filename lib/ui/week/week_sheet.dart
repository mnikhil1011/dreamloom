import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/events.dart';
import '../../config/nights.dart';
import '../../config/week.dart';
import '../../core/clock.dart';
import '../widgets/content_widgets.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../../game/model/week_state.dart';
import '../screens/event_screen.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'lantern_wheel.dart';
import 'lawn_prize.dart';
import 'week_button.dart';

/// The events in one place: what is on today, the next days, the badges.
class WeekSheet extends ConsumerWidget {
  const WeekSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const WeekSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).eventNow;
    final plan = WeekRules.plan(g, now);
    final e = EventRules.active(now, g);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(switch (plan) {
          DayPlan.main => e!.name,
          DayPlan.rush => Week.rushName,
          DayPlan.wheel => Week.wheelName,
          null => 'Events',
        }),
        Flexible(
          child: ListView(
            key: const Key('week-sheet'),
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            children: [
              switch (plan) {
                DayPlan.main => _Main(g: g, e: e!, now: now),
                DayPlan.rush => _Rush(g: g, now: now),
                DayPlan.wheel => const LanternWheel(),
                null => const SizedBox.shrink(),
              },
              const SizedBox(height: 14),
              const TileHeading('This week'),
              const SizedBox(height: 6),
              WeekStrip(g: g, now: now),
              const SizedBox(height: 14),
              const TileHeading('Your badges'),
              const SizedBox(height: 6),
              _Badges(g: g),
            ],
          ),
        ),
      ],
    );
  }
}

class _Main extends StatelessWidget {
  const _Main({required this.g, required this.e, required this.now});

  final GameState g;
  final EventDef e;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = EventRules.progressIn(g, e);
    final k = p?.goalsReached ?? 0;
    final done = k >= e.goals.length;
    String n(double v) => Economy.format(v, g);
    return TileCard(
      accent: Color(e.color),
      lit: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              GameIcon(e.icon, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(
                      tr('Ends in {0}', [
                        formatLongDuration(EventRules.timeLeft(now, g)),
                      ]),
                      key: const Key('week-left'),
                      style: baloo(16, weight: 800),
                    ),
                    Txt(
                      tr('Goals: {0} of {1}', [k, e.goals.length]),
                      style: baloo(15, color: Palette.textDim),
                    ),
                    if (e.tier > 0) _Tier(e.tier),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (done)
            Txt('Every goal is yours!', style: baloo(16, weight: 800))
          else ...[
            SoftBar(value: (p?.earned ?? 0) / e.goals[k].target, height: 10),
            const SizedBox(height: 4),
            Wrap(
              spacing: 10,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Txt(
                  tr('{0} of {1} {2}', [
                    n(p?.earned ?? 0),
                    n(e.goals[k].target),
                    e.currency,
                  ]),
                  style: baloo(15, weight: 700),
                ),
                RewardChips(e.goals[k].reward),
              ],
            ),
          ],
          if (e.prize.isNotEmpty && !g.week.prizes.contains(e.prize)) ...[
            const SizedBox(height: 8),
            LawnPrizeRow(e.prize, at: Week.goldAt),
          ],
          const SizedBox(height: 12),
          PopButton(
            key: const Key('week-play'),
            minWidth: 200,
            maxWidth: 320,
            onPressed: () => unawaited(EventScreen.open(context)),
            child: const Txt('Play'),
          ),
        ],
      ),
    );
  }
}

/// How many steps harder an event is.
class _Tier extends StatelessWidget {
  const _Tier(this.tier);

  final int tier;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < tier; i++)
        const Icon(Icons.star_rounded, size: 18, color: Palette.moonGold),
      const SizedBox(width: 4),
      Flexible(
        child: Txt(
          'Harder, with better prizes',
          style: baloo(14, color: Palette.moonGold),
        ),
      ),
    ],
  );
}

class _Rush extends StatelessWidget {
  const _Rush({required this.g, required this.now});

  final GameState g;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final tasks = WeekRules.tasks(g, now);
    final done = tasks.where((t) => t.done).length;
    final end = GameEvents.dayStart(GameEvents.mondayOf(now) + 2);
    return Column(
      children: [
        TileCard(
          lit: true,
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Txt(
                tr('Six small tasks. Ends in {0}', [
                  formatLongDuration(end.difference(now)),
                ]),
                textAlign: TextAlign.center,
                style: baloo(15, color: Palette.textDim),
              ),
              const SizedBox(height: 6),
              if (done >= tasks.length)
                Txt(
                  'All done! The wheel turns on Wednesday.',
                  key: const Key('rush-done'),
                  textAlign: TextAlign.center,
                  style: baloo(16, weight: 800),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Txt('Next prize', style: baloo(16, weight: 800)),
                    RewardChips(Week.rush[done]),
                    Txt('and a wheel ticket', style: baloo(15)),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (final (i, t) in tasks.indexed) ...[
          _Task(key: Key('rush-task-$i'), g: g, task: t),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _Task extends StatelessWidget {
  const _Task({super.key, required this.g, required this.task});

  final GameState g;
  final RushTask task;

  @override
  Widget build(BuildContext context) {
    final have = WeekRules.have(g, task);
    String n(double v) => Economy.format(v, g);
    return TileCard(
      accent: task.done ? Palette.moonGold : Palette.lilac,
      child: Row(
        children: [
          Icon(
            task.done
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: task.done ? Palette.moonGold : Palette.textDim,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  tr(Week.taskById[task.id]!.text, [n(task.target)]),
                  style: baloo(
                    16,
                    weight: 700,
                    color: task.done ? Palette.textDim : Palette.text,
                  ),
                ),
                if (!task.done) ...[
                  const SizedBox(height: 4),
                  SoftBar(value: have / task.target),
                ],
              ],
            ),
          ),
          if (!task.done) ...[
            const SizedBox(width: 10),
            Txt(
              '${n(have)}/${n(task.target)}',
              style: baloo(14, weight: 700, color: Palette.textDim),
            ),
          ],
        ],
      ),
    );
  }
}

/// Today and the six days after it, with the moon nights and festivals on
/// top.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.g, required this.now});

  final GameState g;
  final DateTime now;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final today = localDayIndex(now);
    final special = <(String, NightRun)>[];
    final cells = <Widget>[];
    for (var i = 0; i < 7; i++) {
      final day = GameEvents.dayStart(today + i);
      // Late enough for a moon night, which begins in the evening.
      final noon = i == 0 ? now : day.add(const Duration(hours: 12));
      final plan = WeekRules.plan(g, noon) ?? Week.planOf(noon);
      final run = Nights.at(day.add(const Duration(hours: 21)));
      final name = i == 0 ? tr('Today') : tr(_days[day.weekday - 1]);
      if (run != null && special.every((s) => s.$2.id != run.id)) {
        special.add((name, run));
      }
      cells.add(
        Expanded(
          child: Container(
            key: Key('week-day-$i'),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: i == 0 ? const Color(0x33FFD36E) : const Color(0x22FFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: i == 0 ? Border.all(color: Palette.moonGold) : null,
            ),
            child: Column(
              children: [
                FittedBox(child: Txt(name, style: baloo(14, weight: 700))),
                const SizedBox(height: 4),
                PlanPic(plan, icon: EventRules.active(noon, g)?.icon, size: 26),
                SizedBox(
                  height: 18,
                  child: run == null
                      ? null
                      : const Icon(
                          Icons.nightlight_round,
                          size: 14,
                          color: Palette.moonGold,
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final next = EventRules.active(now, g) == null
        ? EventRules.upcoming(now)
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Row(children: cells),
        ),
        const SizedBox(height: 6),
        Txt(
          tr('This month: {0}', [tr(MonthLook.of(now).name)]),
          key: const Key('week-month'),
          style: baloo(15, weight: 700),
        ),
        if (next != null)
          Txt(
            tr('{0}: {1}', [tr('Thu'), tr(next.name)]),
            style: baloo(15, weight: 700),
          ),
        for (final (day, run) in special)
          Txt(
            tr('{0}: {1}', [day, tr(run.def.name)]),
            style: baloo(15, weight: 700),
          ),
      ],
    );
  }
}

/// The best badge of every theme.
class _Badges extends StatelessWidget {
  const _Badges({required this.g});

  final GameState g;

  static const _tones = {
    EventBadge.bronze: Color(0xFFD08A5A),
    EventBadge.silver: Color(0xFFC9D3E8),
    EventBadge.gold: Palette.moonGold,
    EventBadge.dream: Color(0xFFC9A6FF),
  };

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final e in GameEvents.themes.entries)
        _badge(e.value, WeekRules.badge(g, e.key)),
    ],
  );

  static Widget _badge(EventDef e, (EventBadge, int)? mine) {
    final tone = mine == null ? const Color(0x40FFFFFF) : _tones[mine.$1]!;
    return Semantics(
      label:
          '${tr(e.name)}: '
          '${mine == null ? tr('No badge yet') : tr(mine.$1.label)}',
      excludeSemantics: true,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2F2468),
                border: Border.all(color: tone, width: 4),
              ),
              child: Opacity(
                opacity: mine == null ? 0.35 : 1,
                child: GameIcon(e.icon, size: 34),
              ),
            ),
            FittedBox(
              child: Row(
                children: [
                  Txt(
                    mine?.$1.label ?? '',
                    style: baloo(14, weight: 700, color: tone),
                  ),
                  for (var i = 0; i < (mine?.$2 ?? 0); i++)
                    Icon(Icons.star_rounded, size: 14, color: tone),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
