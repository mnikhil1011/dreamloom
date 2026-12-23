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
import '../../game/model/game_state.dart';
import '../screens/event_screen.dart';
import '../screens/missions_sheet.dart';
import '../widgets/common.dart';
import 'chip_dismissals.dart';
import 'home_controller.dart';
import 'town_map.dart';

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
}

/// The small chips under the top bar on the map: what opens next (and
/// roughly when), a running boost or event, and Tonight's wish.
///
/// 1.4: each chip has a close button (and can be swiped away). Closed
/// chips fold into a goals button, which shows a dot when one of them
/// has news; a chip comes back by itself only when its content changes.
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
        ? Engine.activeEvent(c.eventNow)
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
          content: event.name,
          icon: Icons.celebration_rounded,
          color: const Color(0xFFFFC27A),
          text: event.name,
          onTap: () => EventScreen.open(context),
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
          onTap: () =>
              showGameSheet<void>(context, (_) => const MissionsSheet()),
        ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final closed = ref.watch(chipDismissalsProvider);
    final all = chips(context, ref, g, home);
    final showAll = g.settings.goalChips;
    final shown = [
      for (final chip in all)
        if (showAll && closed[chip.id] != chip.content) chip,
    ];
    final folded = all.length - shown.length;
    final news = all.any((c) => !shown.contains(c) && c.news);
    final dismissals = ref.read(chipDismissalsProvider.notifier);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
        child: Wrap(
          spacing: 8,
          runSpacing: 0,
          children: [
            for (final chip in shown)
              _Chip(
                key: Key(chip.id),
                icon: chip.icon,
                color: chip.color,
                text: chip.text,
                progress: chip.progress,
                onTap: chip.onTap,
                onClose: () => dismissals.dismiss(chip.id, chip.content),
              ),
            if (folded > 0)
              GoalsButton(
                count: folded,
                news: news,
                onTap: () =>
                    showGameSheet<void>(context, (_) => GoalsSheet(home: home)),
              ),
          ],
        ),
      ),
    );
  }
}

/// The closed chips, folded into one round button (with a dot for news).
class GoalsButton extends StatelessWidget {
  const GoalsButton({
    super.key,
    required this.count,
    required this.news,
    required this.onTap,
  });

  final int count;
  final bool news;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: news ? 'Goals, something new' : 'Goals',
    excludeSemantics: true,
    child: InkResponse(
      key: const Key('goals-button'),
      onTap: onTap,
      radius: 26,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xCC17143E),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Palette.moonGold.withValues(alpha: 0.55),
                ),
              ),
              child: const Icon(
                Icons.flag_rounded,
                size: 18,
                color: Palette.moonGold,
              ),
            ),
            if (news)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  key: const Key('goals-dot'),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF6B6B),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF17143E)),
                  ),
                ),
              ),
          ],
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
    return Column(
      key: const Key('goals-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SheetTitle('Goals'),
        if (all.isEmpty)
          Text(
            'Nothing waiting right now.',
            style: baloo(14, color: Palette.textDim),
          ),
        for (final chip in all)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(chip.icon, color: chip.color),
            title: Text(chip.text, style: baloo(15, weight: 700)),
            trailing: chip.news
                ? const Icon(Icons.circle, size: 10, color: Color(0xFFFF6B6B))
                : null,
            onTap: chip.onTap == null
                ? null
                : () {
                    Navigator.of(context).pop();
                    chip.onTap!();
                  },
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
            child: Text('Show on the map', style: baloo(15, weight: 700)),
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
    final rate = Engine.stationRates(g, now).income;
    if (rate > 0 && left / rate < 3600) {
      final secs = (left / rate).ceil();
      return '$title in ${secs < 60 ? '${secs}s' : formatDuration(Duration(seconds: secs))}';
    }
    return '$title: need ${formatNumber(left)}';
  }
  if (next.def.need == UnlockNeed.woven) {
    // Counted in spins of the first loom (1.4): "Dream Post: 3 more spins".
    final per = Economy.basePerCycle(g, 0);
    final spins = per > 0 ? (left / per).ceil() : left.ceil();
    return '$title: $spins more ${spins == 1 ? 'spin' : 'spins'}';
  }
  return '$title: ${next.text.toLowerCase()}';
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
    return m.done ? 'Wish granted! Claim it' : 'Wish: $text';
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
              maxWidth: math.max(
                200,
                math.min(340, MediaQuery.sizeOf(context).width - 76),
              ),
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
                        Text(
                          text,
                          maxLines:
                              MediaQuery.textScalerOf(context).scale(1) > 1.1
                              ? 2
                              : 1,
                          overflow: TextOverflow.ellipsis,
                          style: baloo(12.5, weight: 700, height: 1.15),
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
            child: _CloseX(onTap: onClose!),
          ),
        ],
      ),
    );
  }
}

/// A chip's close button: a small X centred in a 48 dp tap target.
class _CloseX extends StatelessWidget {
  const _CloseX({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Close',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox.expand(
        key: Key('chip-close'),
        child: Icon(Icons.close_rounded, size: 15, color: Palette.textDim),
      ),
    ),
  );
}
