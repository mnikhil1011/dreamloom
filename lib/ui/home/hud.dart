import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/launch.dart';
import '../../game/model/game_state.dart';
import '../screens/event_screen.dart';
import '../islands/island_art.dart';
import '../screens/missions_sheet.dart';
import '../screens/night_pass_sheet.dart';
import '../screens/whats_next_sheet.dart';
import '../survey/survey_sheet.dart';
import '../widgets/bounce.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/murmur_ticker.dart';
import '../widgets/tiles.dart';
import 'calm.dart';
import 'chip_dismissals.dart';
import 'goal_card.dart';
import 'home_controller.dart';
import 'town_map.dart';
import '../../ui/widgets/txt.dart';

/// One goal chip on the map: its id, what it is about (it comes back
/// after a close only when this changes), and how it looks.
class GoalChip {
  const GoalChip({
    required this.id,
    required this.content,
    required this.icon,
    required this.color,
    required this.text,
    this.progress,
    this.onTap,
    this.news = false,
    this.claim = false,
  });

  final String id;
  final String content;
  final IconData icon;
  final Color color;
  final String text;
  final double? progress;
  final VoidCallback? onTap;

  /// Worth a dot on the goals button while folded away (a wish to claim,
  /// an unlock nearly there).
  final bool news;

  /// Something to collect: the only thing a red dot means (1.5).
  final bool claim;
}

/// The goals, at the bottom right above the card where a thumb reaches
/// (1.5): one goal chip at most, and a goals button with the rest.
///
/// A closed chip (X or a swipe) folds into the goals button until its
/// content changes; no other chip takes its place unless it has news.
/// Settings, "Show goal chips", folds them all.
class HudChips extends ConsumerWidget {
  const HudChips({super.key, required this.home});

  final HomeController home;

  /// Every chip that applies now, shown or folded.
  static List<GoalChip> chips(
    BuildContext context,
    WidgetRef ref,
    GameState g,
    HomeController home,
  ) {
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final next = Engine.nextUnlock(g);
    final wish = tonightsWish(g);
    final event = g.tutorialStep >= GameState.tutorialDone
        ? Engine.activeEvent(c.eventNow, g)
        : null;
    return [
      if (next != null)
        GoalChip(
          id: 'next-unlock',
          content: next.def.id,
          icon: Icons.lock_clock_rounded,
          color: Palette.moonGold,
          text: nextUnlockText(g, next, now),
          progress: next.fraction,
          news: next.fraction >= 0.9,
          onTap: () {
            final d = next.def.district;
            final st = next.def.station;
            if (d != null) {
              home.flyTo(TownMap.centreOf(d), zoom: 0.9);
            } else if (st != null) {
              home.flyTo(TownMap.stationPoint(st));
            }
          },
        ),
      if (Engine.boostRemaining(g, now) > Duration.zero)
        GoalChip(
          id: 'boost-chip',
          // A new or longer boost is news: a closed chip comes back.
          content: 'boost-${g.boostEndMs}',
          icon: Icons.bolt_rounded,
          color: Palette.moonGold,
          text: '2x BOOST',
        ),
      if (event != null)
        GoalChip(
          id: 'event-chip',
          // This edition, not its name: the next festival is news again.
          content: event.id,
          icon: Icons.celebration_rounded,
          color: const Color(0xFFFFC27A),
          text: event.name,
          onTap: () => EventScreen.open(context),
        ),
      if (SurveyRules.due(g, now) case final day?)
        GoalChip(
          id: 'survey-chip',
          content: '$day',
          icon: Icons.mail_rounded,
          color: Palette.aurora[1],
          text: 'Five quick taps for Luma?',
          onTap: () => SurveySheet.open(context, day),
        ),
      if (PassRules.ready(g) > 0)
        GoalChip(
          id: 'pass-chip',
          content:
              '${g.launch.pass.season}-${PassRules.reached(g.launch.pass)}',
          icon: Icons.confirmation_number_rounded,
          color: const Color(0xFFB98CFF),
          text: tr('Night Pass: {0} to take', [PassRules.ready(g)]),
          claim: true,
          onTap: () => NightPassSheet.open(context),
        ),
      if (wish != null)
        GoalChip(
          id: 'wish-chip',
          // Two wishes can read the same ("Wish granted! Claim it").
          content:
              '${g.missions.day}-'
              '${g.missions.daily.where((m) => m.claimed).length}-$wish',
          icon: Icons.auto_awesome_rounded,
          color: Palette.aurora[2],
          text: wish,
          news: wish.startsWith('Wish granted'),
          claim: wish.startsWith('Wish granted'),
          onTap: () =>
              showGameSheet<void>(context, (_) => const MissionsSheet()),
        ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final closed = ref.watch(chipDismissalsProvider);
    // Luma's own hint says it already.
    if (Calm.learning(g)) return const SizedBox.shrink();
    final all = chips(context, ref, g, home);
    final goal = GoalRules.current(g);
    // The mission says what to do; a chip joins it only with real news.
    final settled = Calm.news(g);
    final shown = goal == null || settled
        ? pick(all, closed, g.settings.goalChips)
        : null;
    final chip = goal != null && shown?.news != true ? null : shown;
    final dismissals = ref.read(chipDismissalsProvider.notifier);
    final waiting = all.length - (chip == null ? 0 : 1);
    Widget chipRow(GoalChip chip) => _Chip(
      key: Key(chip.id),
      icon: chip.icon,
      color: chip.color,
      text: chip.text,
      progress: chip.progress,
      onTap: chip.onTap,
      onClose: () => dismissals.dismiss(chip.id, chip.content),
    );
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (goal != null)
          Expanded(
            child: GoalCard(home: home, goal: goal),
          ),
        if (goal == null && chip != null) Flexible(child: chipRow(chip)),
        if ((goal == null || settled) &&
            (all.isNotEmpty || MurmurTicker.ready(g)))
          GoalsButton(
            count: waiting,
            claims: all.where((c) => c != chip && c.claim).length,
            onTap: () =>
                showGameSheet<void>(context, (_) => GoalsSheet(home: home)),
          ),
      ],
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [if (goal != null && chip != null) chipRow(chip), row],
      ),
    );
  }

  /// The one chip on the map: a chip with news first, else the first goal
  /// unless the player closed it.
  static GoalChip? pick(
    List<GoalChip> all,
    Map<String, String> closed,
    bool showChips,
  ) {
    if (!showChips) return null;
    bool open(GoalChip c) => closed[c.id] != c.content;
    for (final c in all) {
      if (c.news && open(c)) return c;
    }
    final first = all.firstOrNull;
    return first != null && open(first) ? first : null;
  }
}

/// Every goal behind one round button: how many wait, and a red badge
/// with a count when something can be claimed.
class GoalsButton extends StatelessWidget {
  const GoalsButton({
    super.key,
    required this.count,
    required this.claims,
    required this.onTap,
  });

  final int count;
  final int claims;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tr('Goals'),
    child: Semantics(
      button: true,
      label: trn(
        trn(
          [
            'Goals',
            if (count > 0) tr('{0} waiting', [count]),
            if (claims > 0) tr('{0} to claim', [claims]),
          ].join(', '),
        ),
      ),
      excludeSemantics: true,
      child: InkResponse(
        key: const Key('goals-button'),
        onTap: onTap,
        radius: 26,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: CountBadge(
              count: claims > 0 ? claims : null,
              show: claims > 0,
              child: Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: const Color(0xE617143E),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Palette.moonGold.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.flag_rounded,
                      size: 17,
                      color: Palette.moonGold,
                    ),
                    if (count > 0)
                      Txt(
                        '$count',
                        key: const Key('goals-count'),
                        style: baloo(14, weight: 800),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Every goal chip, closed or not, in a sheet; "Show on the map" brings
/// the closed ones back.
class GoalsSheet extends ConsumerWidget {
  const GoalsSheet({super.key, required this.home});

  final HomeController home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final all = HudChips.chips(context, ref, g, home);
    return ListView(
      key: const Key('goals-sheet'),
      shrinkWrap: true,
      children: [
        const SheetTitle('Goals'),
        Bounce(
          key: const Key('goals-next'),
          onTap: () {
            // The sheet is gone by then: the next one opens on the screen.
            final nav = Navigator.of(context);
            nav.pop();
            unawaited(WhatsNextSheet.open(nav.context, ref));
          },
          child: TileCard(
            lit: true,
            accent: Palette.aurora[1],
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: Row(
              children: [
                const IslandPic('menu_next', height: 54),
                const SizedBox(width: 12),
                Expanded(
                  child: Txt('What’s next', style: baloo(18, weight: 800)),
                ),
                const Icon(Icons.chevron_right_rounded, color: Palette.text),
              ],
            ),
          ),
        ),
        if (all.isEmpty)
          Txt(
            'Nothing waiting right now.',
            style: baloo(14, color: Palette.textDim),
          ),
        for (final chip in all)
          ListTile(
            key: Key('goal-${chip.id}'),
            contentPadding: EdgeInsets.zero,
            leading: Icon(chip.icon, color: chip.color),
            title: Txt(chip.text, style: baloo(15, weight: 700)),
            subtitle: chip.progress == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: SoftBar(value: chip.progress!, color: chip.color),
                  ),
            trailing: chip.claim
                ? const Icon(Icons.circle, size: 10, color: Color(0xFFFF6B6B))
                : null,
            onTap: chip.onTap == null
                ? null
                : () {
                    Navigator.of(context).pop();
                    chip.onTap!();
                  },
          ),
        if (MurmurTicker.ready(g))
          ListTile(
            key: const Key('goals-news'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.campaign_rounded,
              color: Palette.moonGold,
            ),
            title: Txt('Town news', style: baloo(15, weight: 700)),
            subtitle: Txt(
              Engine.murmur(g, ref.read(gameProvider.notifier).now),
              style: baloo(14, color: Palette.textDim),
            ),
          ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            key: const Key('goals-restore'),
            onPressed: () {
              ref.read(chipDismissalsProvider.notifier).restoreAll();
              if (!g.settings.goalChips) {
                ref
                    .read(gameProvider.notifier)
                    .updateSettings((s) => s.copyWith(goalChips: true));
              }
              Navigator.of(context).pop();
            },
            child: Txt('Show on the map', style: baloo(15, weight: 700)),
          ),
        ),
      ],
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

/// Luma's one next goal for tonight: the first daily mission not yet
/// claimed, if any.
String? tonightsWish(GameState g) {
  // Wishes start once the town has grown past its first steps.
  if (g.tutorialStep < GameState.tutorialDone) return null;
  if (!UnlockRules.isOpen(g, 'works')) return null;
  for (final m in g.missions.daily) {
    if (m.claimed) continue;
    // Not one the player can't do yet: commissions need the Request
    // Board, and lucid moments the Lantern Workshop.
    final place = switch (MissionRules.template(m.templateId)?.metric) {
      MissionMetric.commissionsDone => 'board',
      MissionMetric.lucidCaught => 'lantern',
      _ => null,
    };
    if (!m.done && place != null && !UnlockRules.isOpen(g, place)) continue;
    final text = MissionRules.describe(m);
    return m.done ? 'Wish granted! Claim it' : tr('Wish: {0}', [text]);
  }
  return null;
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
    this.progress,
    this.onTap,
    this.onClose,
  });

  final IconData icon;
  final Color color;
  final String text;
  final double? progress;
  final VoidCallback? onTap;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final chip = Semantics(
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // A 34 dp chip in a 48 dp tap target.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Container(
            // As wide as the screen allows (QA round 7: the goal pill was
            // cut off at font x2), with a second line for big text.
            constraints: BoxConstraints(
              maxWidth: math.min(300, MediaQuery.sizeOf(context).width - 76),
              minHeight: 34,
            ),
            padding: const EdgeInsets.fromLTRB(8, 0, 0, 0),
            decoration: BoxDecoration(
              color: const Color(0xCC17143E),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: color.withValues(alpha: 0.55)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 5),
                Flexible(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 5,
                      bottom: 5,
                      // Room for the close button laid over the right end.
                      right: onClose == null ? 12 : 34,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Txt(
                          text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: baloo(14, weight: 700, height: 1.15),
                        ),
                        if (progress != null) ...[
                          const SizedBox(height: 2),
                          SizedBox(
                            width: 110,
                            child: SoftBar(
                              value: progress!,
                              color: color,
                              height: 3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (onClose == null) return chip;
    // The X's 48 dp target covers the chip's right end, top to bottom of
    // its tap row; a swipe sideways closes it too.
    return Dismissible(
      key: ValueKey('dismiss-${(key as ValueKey?)?.value ?? text}'),
      direction: DismissDirection.horizontal,
      onDismissed: (_) => onClose!(),
      child: Stack(
        children: [
          chip,
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 48,
            child: CloseX(onTap: onClose!),
          ),
        ],
      ),
    );
  }
}
