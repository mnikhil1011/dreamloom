import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/stations.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../screens/event_screen.dart';
import '../screens/missions_sheet.dart';
import '../widgets/common.dart';
import 'home_controller.dart';
import 'town_map.dart';

/// The small chips under the top bar on the map: what opens next (and
/// roughly when), a running boost or event, and Tonight's wish.
class HudChips extends ConsumerWidget {
  const HudChips({super.key, required this.home});

  final HomeController home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final next = Engine.nextUnlock(g);
    final wish = tonightsWish(g);
    final event = g.tutorialStep >= GameState.tutorialDone
        ? Engine.activeEvent(ref.read(gameProvider.notifier).eventNow)
        : null;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
        child: Wrap(
          spacing: 8,
          runSpacing: 0,
          children: [
            if (next != null)
              _Chip(
                key: const Key('next-unlock'),
                icon: Icons.lock_clock_rounded,
                color: Palette.moonGold,
                text: nextUnlockText(g, next, now),
                progress: next.fraction,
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
              _Chip(
                key: const Key('boost-chip'),
                icon: Icons.bolt_rounded,
                color: Palette.moonGold,
                text: '2x BOOST',
              ),
            if (event != null)
              _Chip(
                key: const Key('event-chip'),
                icon: Icons.celebration_rounded,
                color: const Color(0xFFFFC27A),
                text: event.name,
                onTap: () => EventScreen.open(context),
              ),
            if (wish != null)
              _Chip(
                key: const Key('wish-chip'),
                icon: Icons.auto_awesome_rounded,
                color: Palette.aurora[2],
                text: wish,
                onTap: () =>
                    showGameSheet<void>(context, (_) => const MissionsSheet()),
              ),
          ],
        ),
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
    final rate = Engine.stationRates(g, now).income;
    if (rate > 0 && left / rate < 3600) {
      final secs = (left / rate).ceil();
      return '$title in ${secs < 60 ? '${secs}s' : formatDuration(Duration(seconds: secs))}';
    }
    return '$title: need ${formatNumber(left)}';
  }
  if (next.def.need == UnlockNeed.woven) {
    return '$title: spin ${formatNumber(left)} more';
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
  });

  final IconData icon;
  final Color color;
  final String text;
  final double? progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      // A 34 dp chip in a 48 dp tap target.
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 230, minHeight: 34),
          padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: baloo(12.5, weight: 700),
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: 2),
                      SizedBox(
                        width: 120,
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
            ],
          ),
        ),
      ),
    ),
  );
}
