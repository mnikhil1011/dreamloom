import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/events.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/ui_zoom.dart';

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
    final e = Engine.activeEvent(now);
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
                child: Text(
                  '${next.name} begins in ${formatLongDuration(wait)}',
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
                colors: [Color(0xFF5A2E6E), Color(0xFF2B2560)],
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
                      Text(e.name, style: baloo(16, weight: 800)),
                      Text(
                        'Goals $reached/${e.goals.length} · ends in ${formatLongDuration(EventRules.timeLeft(now))}',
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

/// The event's own little town: its looms (tap, buy levels, hire), the
/// goal ladder with rewards, and the time left. Every goal can be reached
/// by playing; nothing here costs money.
class EventScreen extends ConsumerStatefulWidget {
  const EventScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const UiZoom(child: EventScreen())),
  );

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
    final e = Engine.activeEvent(now);
    if (e != null) _last = e;
    return Scaffold(
      key: const Key('event-screen'),
      backgroundColor: Palette.skyTop,
      appBar: AppBar(
        backgroundColor: const Color(0xFF3A2456),
        foregroundColor: Palette.text,
        title: Text(e?.name ?? 'Festival', style: baloo(20, weight: 800)),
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
                    child: Text(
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
        Text(e.blurb, style: baloo(14, color: Palette.textDim)),
        const SizedBox(height: 10),
        GlowCard(
          glow: _tone(e),
          child: Row(
            children: [
              GameIcon(e.icon, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${fmt(p.currency)} ${e.currency}',
                      key: const Key('event-currency'),
                      style: baloo(20, weight: 800, color: _tone(e)),
                    ),
                    Text(
                      '${fmt(rate)}/s · ${fmt(p.earned)} in all',
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Ends in', style: baloo(14, color: Palette.textDim)),
                  Text(
                    formatLongDuration(EventRules.timeLeft(now)),
                    key: const Key('event-time-left'),
                    style: baloo(14, weight: 800),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('Event looms', style: baloo(17, weight: 800)),
        const SizedBox(height: 6),
        for (var i = 0; i < e.looms.length && i < p.looms.length; i++) ...[
          _EventLoomCard(event: e, progress: p, index: i),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Text('Goals', style: baloo(17, weight: 800)),
        Text(
          'Goals pay out the moment you reach them. All of them can be '
          'reached by playing.',
          style: baloo(14, color: Palette.textDim),
        ),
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
                label: canTap
                    ? 'Launch ${def.name}'
                    : '${def.name}${l.hasHelper ? ', run by ${def.helperName}' : ''}',
                child: GestureDetector(
                  key: Key('event-tap-$index'),
                  onTap: canTap ? () => c.eventTapLoom(index) : null,
                  child: Container(
                    width: 50,
                    height: 50,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: l.owned ? 0.35 : 0.12),
                      border: Border.all(color: color, width: 2),
                    ),
                    child: GameIcon(def.icon, size: 34),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.owned ? '${def.name}  Lv ${l.level}' : def.name,
                      key: Key('event-level-$index'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: baloo(15, weight: 700),
                    ),
                    Text(
                      !l.owned
                          ? 'Light it for ${fmt(cost1)} ${event.currency}'
                          : l.hasHelper
                          ? '${def.helperName} launches ${fmt(EventRules.rate(event, l, index))}/s'
                          : '${fmt(EventRules.payoutPerCycle(event, l, index))} per launch${canTap ? ' · tap to launch' : ''}',
                      maxLines: 2,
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
              PopButton(
                key: Key('event-buy-$index'),
                minWidth: 72,
                semanticLabel: 'Buy a level of ${def.name}',
                onPressed: cost1 <= progress.currency
                    ? () => c.eventBuyLevels(index, 1)
                    : null,
                child: Text('${l.owned ? '+1' : 'Light'}\n${fmt(cost1)}'),
              ),
              if (l.owned)
                PopButton(
                  key: Key('event-buy10-$index'),
                  minWidth: 72,
                  semanticLabel: 'Buy ten levels of ${def.name}',
                  onPressed: cost10 <= progress.currency
                      ? () => c.eventBuyLevels(index, 10)
                      : null,
                  child: Text('+10\n${fmt(cost10)}'),
                ),
              if (l.owned && !l.hasHelper)
                PopButton(
                  key: Key('event-hire-$index'),
                  minWidth: 72,
                  color: color,
                  semanticLabel: 'Hire ${def.helperName}',
                  onPressed: hireCost <= progress.currency
                      ? () => c.eventHireHelper(index)
                      : null,
                  child: Text('Hire\n${fmt(hireCost)}'),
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
                  : Text('${index + 1}', style: baloo(14, weight: 800)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${event.verb} ${fmt(goal.target)} ${event.currency}',
                    style: baloo(14, weight: 700),
                  ),
                  if (current) ...[
                    const SizedBox(height: 3),
                    SoftBar(value: value, color: _tone(event)),
                  ],
                  const SizedBox(height: 4),
                  RewardChips(goal.reward, dim: reached),
                ],
              ),
            ),
            if (reached)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text(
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
