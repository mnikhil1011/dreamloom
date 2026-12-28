import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../build/builder_look.dart' show TownLevelBadge;
import '../islands/island_art.dart';
import '../islands/island_parts.dart' show HudPill;
import '../screens/journal_sheet.dart';
import '../home/calm.dart';
import '../home/breakdown.dart';
import '../home/flow_strip.dart' show FlowSheet;
import '../home/resources.dart';
import '../screens/settings_sheet.dart';
import '../shop/get_sheet.dart';
import 'common.dart';
import 'fly.dart';
import 'star_flights.dart';
import 'content_widgets.dart';
import 'pulse.dart';
import '../../ui/widgets/txt.dart';

/// Dreamlight, income per second, stars, boost timer and the
/// Journal and settings buttons (friends live in the Journal).
class TopBar extends ConsumerWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    // The game clock, read on every rebuild (every tick), never cached.
    final now = ref.read(gameProvider.notifier).now;
    final boosted = Engine.isBoosted(g, now);
    // What really comes in: with the Loomworks, the Market and fresh buns,
    // as the sheet behind it says.
    final income =
        Engine.stationRates(g, now, automatedOnly: true).income *
        HomecomingRules.glowNow(g);
    final claim = Claimables.of(g);
    final learning = Calm.learning(g);
    String fmt(double v) => Economy.format(v, g);
    // The counter itself has room for one digit more (2.0).
    String count(double v) => formatNumber(
      v,
      style: g.settings.scientific
          ? NumberStyle.scientific
          : NumberStyle.letters,
      digits: 4,
    );
    // On narrow phones the gems stand over their number: the dreamlight
    // keeps room for its own.
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 400;
    // Dreamlight for gems: on the smallest phones it is behind the gems' +.
    final plus = !learning && width >= 340;
    // The bar is a dense row of numbers and buttons: past 1.5x its text
    // stops growing, and numbers shrink to fit instead of turning into
    // "4...".
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 2),
        child: Row(
          children: [
            if (!learning) ...[
              const TownLevelBadge(),
              const SizedBox(width: 4),
            ],
            // The currencies explain themselves on a tap (1.4): the whole
            // dreamlight block, and the stars with their number.
            Expanded(
              child: InkWell(
                key: const Key('info-dreamlight'),
                borderRadius: BorderRadius.circular(12),
                // Where it comes from, and the slowest step (2.0).
                onTap: () => unawaited(FlowSheet.open(context)),
                onLongPress: () => BreakdownSheet.open(
                  context,
                  (g, now) => Breakdown.income(g, now, byHand: income <= 0),
                  resource: Resource.dreamlight,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 50),
                  child: HudPill(
                    radius: 20,
                    edge: boosted ? Palette.moonGold : const Color(0x4DF4F1FF),
                    padding: EdgeInsets.fromLTRB(
                      5,
                      3,
                      plus ? 0 : (narrow ? 8 : 12),
                      3,
                    ),
                    child: Row(
                      children: [
                        Counter(
                          icon: 'cur_dreamlight',
                          child: GameIcon(
                            'cur_dreamlight',
                            size: narrow ? 28 : 36,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Semantics(
                                label: tr('Dreamlight {0}', [
                                  fmt(g.dreamlight),
                                ]),
                                excludeSemantics: true,
                                child: CountUpText(
                                  key: const Key('dreamlight'),
                                  value: g.dreamlight,
                                  format: count,
                                  fit: true,
                                  style: baloo(
                                    22,
                                    weight: 800,
                                    height: 1.05,
                                  ).tabular,
                                ),
                              ),
                              if (income > 0 || boosted)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Txt(
                                    [
                                      // Too long for a phone, where the +
                                      // takes room too: the chain below has
                                      // the income as well.
                                      if (income > 0 &&
                                          !(width < 480 && boosted))
                                        '+${fmt(income)}/s',
                                      if (boosted)
                                        '2x ${formatDuration(Engine.boostRemaining(g, now))}',
                                    ].join('  •  '),
                                    key: const Key('income'),
                                    style: baloo(
                                      14,
                                      weight: 600,
                                      color: boosted
                                          ? Palette.moonGold
                                          : Palette.text,
                                    ),
                                    maxLines: 1,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (plus)
                          Semantics(
                            button: true,
                            label: tr('Get dreamlight'),
                            excludeSemantics: true,
                            child: InkResponse(
                              key: const Key('get-light'),
                              radius: 24,
                              onTap: () => unawaited(
                                GetSheet.open(context, light: true),
                              ),
                              child: const SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(child: _Plus()),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            if (!learning)
              InkWell(
                key: const Key('info-stars'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => unawaited(GetSheet.open(context)),
                onLongPress: () => ResourceSheet.open(context, Resource.stars),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: 48,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: HudPill(
                      padding: narrow
                          ? const EdgeInsets.fromLTRB(5, 2, 5, 1)
                          : const EdgeInsets.fromLTRB(5, 4, 8, 4),
                      child: Flex(
                        direction: narrow ? Axis.vertical : Axis.horizontal,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Counter(
                                icon: 'cur_star',
                                child: GameIcon(
                                  key: ref.watch(starCounterKeyProvider),
                                  'cur_star',
                                  size: narrow ? 22 : 26,
                                ),
                              ),
                              // More of them can be had here.
                              const _Plus(size: 16),
                            ],
                          ),
                          if (!narrow) const SizedBox(width: 3),
                          // Capped rather than Flexible: a Flexible took half the
                          // spare width on wide screens and left it empty after
                          // Settings.
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: narrow ? 42 : 72,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Txt(
                                formatNumber(g.stars.toDouble()),
                                key: const Key('stars'),
                                maxLines: 1,
                                style: baloo(
                                  narrow ? 15 : 16,
                                  weight: 800,
                                  height: narrow ? 1.1 : null,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (Calm.journal(g))
              IconButton(
                key: const Key('journal'),
                tooltip: tr('Journal'),
                onPressed: () => JournalSheet.open(context),
                // Pulses while an achievement waits to be claimed: in the
                // playtest 22 piled up unseen and stars stayed at 0.
                icon: PulseRing(
                  key: const Key('journal-pulse'),
                  active: claim.achievements > 0,
                  spread: 8,
                  child: CountBadge(
                    count: claim.journal > 0 ? claim.journal : null,
                    show: claim.journal > 0 || claim.skillReady,
                    child: const IslandPic('menu_book', height: 34),
                  ),
                ),
              ),
            IconButton(
              tooltip: tr('Settings'),
              onPressed: () =>
                  showGameSheet(context, (_) => const SettingsSheet()),
              icon: const IslandPic('menu_settings', height: 30),
            ),
          ],
        ),
      ),
    );
  }
}

/// More of it can be had here.
class _Plus extends StatelessWidget {
  const _Plus({this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) => Icon(
    Icons.add_circle_rounded,
    size: size,
    color: const Color(0xFF7FE0B0),
  );
}
