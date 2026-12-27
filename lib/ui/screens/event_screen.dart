import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/calm_route.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/events.dart';
import '../../config/islands.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../islands/island_parts.dart' show HudPill;
import '../islands/island_art.dart';
import '../islands/scene/backdrop.dart';
import '../widgets/ad_gift_button.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/content_widgets.dart';
import '../widgets/ui_zoom.dart';
import '../../ui/widgets/txt.dart';

/// The running event's colour.
Color _tone(EventDef? e) => Color(e?.color ?? 0xFFFFC27A);

/// On the Town tab while an event runs: its name, time left and goals,
/// opening the Event screen. A few days before, a "coming soon" note.
class EventBanner extends ConsumerWidget {
  const EventBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.eventNow;
    if (g.tutorialStep < GameState.tutorialDone) return const SizedBox.shrink();
    final e = Engine.activeEvent(now, g);
    if (e == null) {
      final next = EventRules.upcoming(now);
      if (next == null) return const SizedBox.shrink();
      final wait = Duration(
        milliseconds: next.startMs - now.millisecondsSinceEpoch,
      );
      if (wait > const Duration(days: 7)) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GlowCard(
          key: const Key('event-soon'),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.celebration_rounded, color: _tone(next)),
              const SizedBox(width: 8),
              Expanded(
                child: Txt(
                  tr('{0} begins in {1}', [
                    next.name,
                    formatLongDuration(wait),
                  ]),
                  style: baloo(14, weight: 700),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final p = EventRules.progressIn(g, e);
    final reached = p?.goalsReached ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('event-banner'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => EventScreen.open(context),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xFF5A2E6E), Color(0xFF43338F)],
              ),
              border: Border.all(color: _tone(e), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: _tone(e).withValues(alpha: 0.4),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Row(
              children: [
                GameIcon(e.icon, size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Txt(e.name, style: baloo(16, weight: 800)),
                      Txt(
                        tr('Goals {0}/{1} · ends in {2}', [
                          reached,
                          e.goals.length,
                          formatLongDuration(EventRules.timeLeft(now, g)),
                        ]),
                        style: baloo(14, color: Palette.textDim),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: _tone(e)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Beside the "i" on an island while a festival runs: opens it from there.
class FestivalButton extends ConsumerWidget {
  const FestivalButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched, so it comes and goes with the festival.
    ref.watch(gameProvider.select((m) => m.game!.lastSeenMs ~/ 60000));
    final e = Engine.activeEvent(
      ref.read(gameProvider.notifier).eventNow,
      ref.read(gameProvider).game,
    );
    if (e == null) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: trn(e.name),
      excludeSemantics: true,
      child: InkWell(
        key: const Key('island-festival'),
        customBorder: const CircleBorder(),
        onTap: () => EventScreen.open(context),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF3A2456),
                border: Border.all(color: _tone(e), width: 1.5),
              ),
              child: GameIcon(e.icon, size: 26),
            ),
          ),
        ),
      ),
    );
  }
}

/// The event's own little town: its looms (tap, buy levels, hire), the
/// goal ladder with rewards, and the time left. Every goal can be reached
/// by playing; nothing here costs money.
class EventScreen extends ConsumerStatefulWidget {
  const EventScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(CalmRoute<void>(builder: (_) => const UiZoom(child: EventScreen())));

  @override
  ConsumerState<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends ConsumerState<EventScreen> {
  /// The event this screen was showing, for its goodbye line.
  EventDef? _last;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameProvider.notifier).joinEvent();
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.eventNow;
    final e = Engine.activeEvent(now, g);
    if (e != null) _last = e;
    return Scaffold(
      key: const Key('event-screen'),
      backgroundColor: Palette.skyTop,
      appBar: AppBar(
        backgroundColor: const Color(0xFF3A2456),
        foregroundColor: Palette.text,
        title: Txt(e?.name ?? 'Festival', style: baloo(20, weight: 800)),
      ),
      // Side insets: a landscape navigation bar or a camera cutout.
      body: SafeArea(
        top: false,
        bottom: false,
        child: ReadableWidth(
          child: e == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Txt(
                      _last?.thanks ??
                          'No event just now. The next one is on its way.',
                      textAlign: TextAlign.center,
                      style: baloo(16),
                    ),
                  ),
                )
              : _body(g, e, now),
        ),
      ),
    );
  }

  Widget _body(GameState g, EventDef e, DateTime now) {
    final p = EventRules.progressIn(g, e);
    if (p == null) return const Center(child: CircularProgressIndicator());
    String fmt(double v) => Economy.format(v, g);
    final rate = EventRules.automatedRate(e, p);
    return ListView(
      key: const Key('event-list'),
      // Edge to edge: the last goal scrolls clear of the navigation bar.
      padding:
          const EdgeInsets.all(12) +
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      children: [
        // The place it is held in, with what has been made and the time.
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF3A2456), Color(0xFF8A4A7A)],
                    ),
                  ),
                  child: switch (e.host) {
                    IslandId.sleepsea => const PlaceBackdrop(
                      name: 'sleepsea',
                      come: 1,
                    ),
                    IslandId.stargarden => const PlaceBackdrop(
                      name: 'stargarden',
                      come: 1,
                    ),
                    IslandId.dunes => const Plate('dunes_home'),
                    null => null,
                  },
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0x332F2468),
                        const Color(0xFF2F2468).withValues(alpha: 0.88),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: HudPill(
                        edge: _tone(e),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 18,
                              color: _tone(e),
                            ),
                            const SizedBox(width: 5),
                            Txt(
                              formatLongDuration(EventRules.timeLeft(now, g)),
                              key: const Key('event-time-left'),
                              style: baloo(15, weight: 800),
                            ),
                          ],
                        ),
                      ),
                    ),
                    GameIcon(e.icon, size: 96),
                    const SizedBox(height: 4),
                    Txt(
                      '${fmt(p.currency)} ${e.currency}',
                      key: const Key('event-currency'),
                      textAlign: TextAlign.center,
                      style: baloo(24, weight: 800, color: _tone(e)),
                    ),
                    Txt(
                      tr('{0}/s', [fmt(rate)]),
                      style: baloo(15, weight: 700),
                    ),
                    if (EventRules.hostGift(g, e) > 0)
                      Txt(
                        tr('Every goal: +{0} {1}', [
                          fmt(EventRules.hostGift(g, e)),
                          switch (e.host!) {
                            IslandId.sleepsea => tr('deepglow'),
                            IslandId.stargarden => tr('stardust'),
                            IslandId.dunes => tr('glimmer sand'),
                          },
                        ]),
                        key: const Key('event-host'),
                        textAlign: TextAlign.center,
                        style: baloo(14, weight: 700),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Half an hour at once; it says nothing until a helper works there.
        if (EventRules.canHaste(g, now)) ...[
          const SizedBox(height: 10),
          Center(
            child: AdGiftButton(
              id: 'event-haste',
              free: g.removeAds,
              label: tr('+{0} {1}', [
                fmt(EventRules.haste(g, now)),
                e.currency,
              ]),
              kind: AdPlacement.festivalHaste,
              onTap: ref.read(gameProvider.notifier).festivalHaste,
            ),
          ),
        ],
        const SizedBox(height: 12),
        const TileHeading('Event looms'),
        const SizedBox(height: 6),
        for (var i = 0; i < e.looms.length && i < p.looms.length; i++) ...[
          _EventLoomCard(event: e, progress: p, index: i),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        const TileHeading('Goals'),
        const SizedBox(height: 6),
        for (var k = 0; k < e.goals.length; k++) ...[
          _GoalRow(event: e, progress: p, index: k, fmt: fmt),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _EventLoomCard extends ConsumerWidget {
  const _EventLoomCard({
    required this.event,
    required this.progress,
    required this.index,
  });

  final EventDef event;
  final EventProgress progress;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.eventNow;
    final def = event.looms[index];
    final l = progress.looms[index];
    final color = Color(def.color);
    String fmt(double v) => Economy.format(v, g);
    final cost1 = EventRules.levelCost(g, index, 1, now);
    final cost10 = EventRules.levelCost(g, index, 10, now);
    final hireCost = EventRules.helperCost(event, index);
    // Says what is missing, like every other buy button (1.5).
    Widget buy(
      String k,
      String label,
      String said,
      double cost,
      VoidCallback f,
    ) => BuyButton(
      key: Key(k),
      label: label,
      semanticLabel: said,
      cost: cost,
      have: progress.currency,
      // Its own money, not the town's.
      icon: event.icon,
      format: fmt,
      onBuy: f,
    );
    final cycle = Economy.milestoneEffect(def, l.level).cycle;
    final canTap = l.owned && !l.hasHelper && !l.running;
    final cycleValue = l.hasHelper || l.running
        ? (cycle <= Balance.minCycleSeconds ? 1.0 : l.progress / cycle)
        : 0.0;
    return GlowCard(
      key: Key('event-loom-$index'),
      glow: l.hasHelper || l.running ? color : null,
      color: l.owned ? Palette.card : Palette.locked,
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            children: [
              Semantics(
                button: canTap,
                label: trn(
                  trn(
                    canTap
                        ? tr('{0} {1}', [event.verb, def.name])
                        : tr('{0}{1}', [
                            def.name,
                            l.hasHelper
                                ? tr(', run by {0}', [def.helperName])
                                : '',
                          ]),
                  ),
                ),
                child: GestureDetector(
                  key: Key('event-tap-$index'),
                  onTap: canTap ? () => c.eventTapLoom(index) : null,
                  child: Container(
                    width: 62,
                    height: 62,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: l.owned ? 0.35 : 0.12),
                      border: Border.all(color: color, width: 2),
                    ),
                    child: GameIcon(def.icon, size: 46),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(
                      l.owned
                          ? tr('{0}  Lv {1}', [def.name, l.level])
                          : def.name,
                      key: Key('event-level-$index'),
                      style: baloo(15, weight: 700),
                    ),
                    Txt(
                      !l.owned
                          ? tr('{0} it for {1} {2}', [
                              event.first,
                              fmt(cost1),
                              event.currency,
                            ])
                          : l.hasHelper
                          ? tr('{0} {1} {2}/s', [
                              def.helperName,
                              event.verbs,
                              fmt(EventRules.rate(event, l, index)),
                            ])
                          : tr('{0} a tap{1}', [
                              fmt(EventRules.payoutPerCycle(event, l, index)),
                              canTap ? ' · tap it' : '',
                            ]),
                      style: baloo(14, color: Palette.textDim),
                    ),
                    const SizedBox(height: 3),
                    SoftBar(value: cycleValue, color: Palette.windowGlow),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            runSpacing: 6,
            children: [
              buy(
                'event-buy-$index',
                l.owned ? '+1' : event.first,
                tr('Buy a level of {0}', [def.name]),
                cost1,
                () => c.eventBuyLevels(index, 1),
              ),
              if (l.owned)
                buy(
                  'event-buy10-$index',
                  '+10',
                  tr('Buy ten levels of {0}', [def.name]),
                  cost10,
                  () => c.eventBuyLevels(index, 10),
                ),
              if (l.owned && !l.hasHelper)
                buy(
                  'event-hire-$index',
                  tr('Hire {0}', [def.helperName]),
                  tr('Hire {0}', [def.helperName]),
                  hireCost,
                  () => c.eventHireHelper(index),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.event,
    required this.progress,
    required this.index,
    required this.fmt,
  });

  final EventDef event;
  final EventProgress progress;
  final int index;
  final String Function(double) fmt;

  @override
  Widget build(BuildContext context) {
    final goal = event.goals[index];
    final reached = index < progress.goalsReached;
    final current = index == progress.goalsReached;
    final value = (progress.earned / goal.target).clamp(0.0, 1.0);
    return Opacity(
      opacity: reached || current ? 1 : 0.6,
      child: GlowCard(
        key: Key('event-goal-$index'),
        glow: current ? _tone(event) : null,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: reached ? _tone(event) : Palette.cardHigh,
              ),
              child: reached
                  ? const Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: Palette.skyTop,
                    )
                  : Txt('${index + 1}', style: baloo(14, weight: 800)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Txt(
                    tr('{0} {1} {2}', [
                      event.verb,
                      fmt(goal.target),
                      event.currency,
                    ]),
                    style: baloo(14, weight: 700),
                  ),
                  if (current) ...[
                    const SizedBox(height: 3),
                    SoftBar(value: value, color: _tone(event)),
                  ],
                  const SizedBox(height: 4),
                  RewardChips(goal.reward, dim: reached),
                  if (event.keepsakeAt == index + 1)
                    Row(
                      key: const Key('event-keepsake'),
                      children: [
                        const IslandPic('opening_lantern', height: 58),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Txt(
                            'A lantern for your town square, for first-nighters only',
                            style: baloo(14, weight: 700),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            if (reached)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Txt(
                  'Claimed',
                  key: Key('event-goal-done-$index'),
                  style: baloo(14, weight: 700, color: _tone(event)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
