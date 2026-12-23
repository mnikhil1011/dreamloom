import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/dunes.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/dune_goals.dart';
import '../../../game/engine/dunes.dart';
import '../../home/resources.dart';
import '../../widgets/common.dart';
import '../../widgets/pulse.dart';
import '../../widgets/txt.dart';
import '../island_parts.dart';
import '../world_map.dart';
import 'dunes_parts.dart';
import 'dunes_scene.dart';
import 'dunes_sheets.dart';
import 'grain_sheet.dart';
import 'hourglass_sheet.dart';
import 'route_planner.dart';

/// The Hourglass Dunes (1.6), inside the frame every island shares: money
/// and Grain's next step on top, the map in the middle; below it one big
/// button and five places, or the route being planned.
class DunesPage extends ConsumerStatefulWidget {
  const DunesPage({super.key});

  @override
  ConsumerState<DunesPage> createState() => _DunesPageState();
}

class _DunesPageState extends ConsumerState<DunesPage> {
  final GlobalKey<DunesSceneState> _scene = GlobalKey();

  /// The route being planned: its stops so far, or null.
  RouteDraft? _draft;

  void _sheet(Widget sheet) =>
      unawaited(showGameSheet<void>(context, (_) => sheet));

  void _tapOasis(int o) {
    final g = ref.read(gameProvider).game!;
    if (!DunesRules.of(g).opened.contains(o)) {
      _sheet(OasisSheet(oasis: o));
      return;
    }
    setState(() => _draft = (_draft ?? const RouteDraft()).tap(o));
    if (_draft!.isEmpty) setState(() => _draft = null);
  }

  void _plan() {
    final c = ref.read(gameProvider.notifier);
    final best = DunesRules.bestRoute(c.game, c.now);
    setState(() => _draft = RouteDraft(a: best?.$1, b: best?.$2));
  }

  void _sell() {
    final load = ref.read(gameProvider.notifier).sellLoads();
    if (load != null) _scene.currentState?.earned(loadWords(load));
  }

  void _dig() {
    final found = ref.read(gameProvider.notifier).digFind();
    if (found == null) return;
    unawaited(
      showGameDialog<void>(
        context,
        (_) => FindDialog(sand: found.sand, oasis: found.oasis),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('dunes-page'),
    children: [
      ReadableWidth(
        child: ShrinkToFit(
          maxFraction: 0.24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            // The map needs the room while a route is planned.
            children: [const _Money(), if (_draft == null) const _GoalStrip()],
          ),
        ),
      ),
      Expanded(
        child: ReadableWidth(
          child: DunesScene(
            key: _scene,
            draft: _draft,
            onOasis: _tapOasis,
            onFind: _dig,
            onMarket: () => _sheet(const MarketSheet()),
            onGlass: () => _sheet(const HourglassSheet()),
            onGrain: () => _sheet(const GrainSheet()),
          ),
        ),
      ),
      ReadableWidth(
        child: ShrinkToFit(
          maxFraction: MediaQuery.sizeOf(context).height < 500 ? 0.42 : 0.55,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            child: _draft != null
                ? RoutePlanner(
                    draft: _draft!,
                    onChange: (d) => setState(() => _draft = d),
                    onOasis: (o) => _sheet(OasisSheet(oasis: o)),
                    onDone: () => setState(() => _draft = null),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _MainButton(
                              onSell: _sell,
                              onDig: _dig,
                              onPlan: _plan,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: IslandsButton(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _Nav(open: _sheet),
                    ],
                  ),
          ),
        ),
      ),
    ],
  );
}

class _Money extends ConsumerWidget {
  const _Money();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (sand, sleep, bank) = ref.watch(
      gameProvider.select((m) {
        final s = DunesRules.of(m.game!);
        return (formatNumber(s.sand), formatCount(s.sleep), s.bank.floor());
      }),
    );
    return MoneyRow(
      children: [
        MoneyChip(
          key: const Key('dunes-sand'),
          icon: 'cur_glimmer',
          text: sand,
          say: tr('{0} glimmer sand', [sand]),
          onTap: () => ResourceSheet.open(context, Resource.glimmer),
        ),
        MoneyChip(
          key: const Key('dunes-sleep'),
          icon: 'cur_sleep_sand',
          text: sleep,
          say: tr('{0} sleep sand', [sleep]),
          onTap: () => ResourceSheet.open(context, Resource.sleepSand),
        ),
        MoneyChip(
          key: const Key('dunes-time'),
          icon: 'cur_time',
          text: tr('{0} min', [bank]),
          say: tr('{0} saved minutes', [bank]),
          onTap: () => ResourceSheet.open(context, Resource.bankedTime),
        ),
      ],
    );
  }
}

class _GoalStrip extends ConsumerWidget {
  const _GoalStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (index, ready, sand) = ref.watch(
      gameProvider.select((m) {
        final s = DunesRules.of(m.game!);
        return (
          s.goal,
          DuneGoals.ready(s),
          formatNumber(DuneGoals.sand(m.game!)),
        );
      }),
    );
    if (index >= DuneGoals.all.length) return const SizedBox.shrink();
    final goal = DuneGoals.all[index];
    return GuideStrip(
      id: 'dunes',
      picture: 'grain',
      title: 'Grain’s next step',
      text: goal.text,
      ready: ready,
      accent: duneGold,
      rewards: [
        if (sand != '0') ('cur_glimmer', sand),
        if (goal.stars > 0) ('cur_star', '${goal.stars}'),
      ],
      onClaim: ref.read(gameProvider.notifier).claimDuneGoal,
    );
  }
}

/// The one big button: sell, look where a storm passed, send again, plan,
/// or say when the next caravan is home.
class _MainButton extends ConsumerWidget {
  const _MainButton({
    required this.onSell,
    required this.onDig,
    required this.onPlan,
  });

  final VoidCallback onSell;
  final VoidCallback onDig;
  final VoidCallback onPlan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (loads, find, again, free, next, first) = ref.watch(
      gameProvider.select((m) {
        final s = DunesRules.of(m.game!);
        Duration? next;
        for (final v in s.caravans) {
          if (!v.out) continue;
          final left = DunesRules.tripLeft(v, c.now);
          if (left > Duration.zero && (next == null || left < next)) {
            next = left;
          }
        }
        return (
          DunesRules.allWaiting(s, c.now),
          DunesRules.findWaits(s, c.now),
          DunesRules.canRepeat(s).length,
          DunesRules.freeCaravan(s) != null,
          next == null ? null : formatDuration(next),
          s.loads == 0,
        );
      }),
    );
    final (String text, VoidCallback? go, Color color) = loads > 0
        ? (
            loads == 1 ? 'Sell the load' : tr('Sell {0} loads', [loads]),
            onSell,
            Palette.moonGold,
          )
        : find
        ? ('Dig where the storm passed', onDig, Palette.moonGold)
        : again > 0
        ? (
            again == 1
                ? 'Send the caravan again'
                : tr('Send {0} caravans again', [again]),
            c.repeatRoutes,
            duneGold,
          )
        : free
        ? ('Plan a route', onPlan, duneGold)
        : (tr('Next caravan home in {0}', [next ?? '']), null, duneGold);
    return PulseRing(
      active: first && go != null,
      circle: false,
      child: WideButton(
        key: const Key('dunes-main'),
        color: color,
        text: text,
        onPressed: go,
      ),
    );
  }
}

class _Nav extends ConsumerWidget {
  const _Nav({required this.open});
  final ValueChanged<Widget> open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (market, yard, glass, sleep, grain) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        final s = DunesRules.of(g);
        bool can(int? cost) => cost != null && s.sleep >= cost;
        return (
          s.contracts.where((c) => c?.done ?? false).length,
          dunesAffordable(s),
          s.bank >= DunesRules.bankCap(s) ? 1 : 0,
          [
            for (final l in Lull.values)
              if (lullOpen(g, l) && can(DunesRules.lullCost(g, l))) l,
          ].length,
          (DunesRules.weekDone(s) && !s.weekPaid ? 1 : 0) +
              (DunesRules.canWake(s) ? 1 : 0),
        );
      }),
    );
    return IslandNav(
      island: 'dunes',
      items: [
        NavItem(
          'market',
          'Market',
          Icons.storefront_rounded,
          market,
          () => open(const MarketSheet()),
        ),
        NavItem(
          'yard',
          'Yard',
          Icons.sailing_rounded,
          yard,
          () => open(const YardSheet()),
        ),
        NavItem(
          'glass',
          'Hourglass',
          Icons.hourglass_bottom_rounded,
          glass,
          () => open(const HourglassSheet()),
        ),
        NavItem(
          'sleep',
          'Sleep sand',
          Icons.bedtime_rounded,
          sleep,
          () => open(const SleepSandSheet()),
        ),
        NavItem(
          'grain',
          'Grain',
          Icons.search_rounded,
          grain,
          () => open(const GrainSheet()),
        ),
      ],
    );
  }
}
