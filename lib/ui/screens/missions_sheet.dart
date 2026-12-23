import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../../ui/widgets/txt.dart';

/// Daily and weekly missions: progress, rewards, claim, and when they
/// reset. Refreshes the missions when it opens (a new day may have begun).
class MissionsSheet extends ConsumerStatefulWidget {
  const MissionsSheet({super.key});

  @override
  ConsumerState<MissionsSheet> createState() => _MissionsSheetState();
}

class _MissionsSheetState extends ConsumerState<MissionsSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(gameProvider.notifier).refreshMissions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final dailyReady = Claimables.dailyClaimable(g);
    final weeklyReady = Claimables.weeklyClaimable(g);
    return DefaultTabController(
      length: 2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetTitle('Missions', help: 'missions'),
          TabBar(
            key: const Key('mission-tabs'),
            indicatorColor: Palette.moonGold,
            labelColor: Palette.moonGold,
            unselectedLabelColor: Palette.textDim,
            labelStyle: baloo(14, weight: 700),
            tabs: [
              Tab(
                child: CountBadge(
                  count: dailyReady,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Txt('Daily'),
                  ),
                ),
              ),
              Tab(
                child: CountBadge(
                  count: weeklyReady,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Txt('Weekly'),
                  ),
                ),
              ),
            ],
          ),
          Flexible(
            child: SizedBox(
              height: 520,
              child: TabBarView(
                children: [
                  _MissionList(
                    weekly: false,
                    missions: g.missions.daily,
                    resetIn: untilNextDay(now),
                  ),
                  _MissionList(
                    weekly: true,
                    missions: g.missions.weekly,
                    resetIn: untilNextWeek(now),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionList extends ConsumerWidget {
  const _MissionList({
    required this.weekly,
    required this.missions,
    required this.resetIn,
  });

  final bool weekly;
  final List<Mission> missions;
  final Duration resetIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final prefix = weekly ? 'weekly' : 'daily';
    return ListView(
      key: Key('$prefix-missions'),
      padding: const EdgeInsets.only(top: 8, right: 8),
      children: [
        Row(
          children: [
            const Icon(
              Icons.schedule_rounded,
              size: 16,
              color: Palette.textDim,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Txt(
                tr('New {0} missions in {1}', [
                  weekly ? 'weekly' : 'daily',
                  formatLongDuration(resetIn),
                ]),
                key: Key('$prefix-reset'),
                style: baloo(14, color: Palette.textDim),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (missions.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Txt(
              g.tutorialStep < GameState.tutorialDone
                  ? 'Missions start once the town is up and running.'
                  : 'The town crier is writing today’s missions…',
              textAlign: TextAlign.center,
              style: baloo(14, color: Palette.textDim),
            ),
          ),
        if (missions.isNotEmpty) ...[
          weekly ? const _WeeklyChest() : const _DailyBonus(),
          const SizedBox(height: 8),
        ],
        for (var i = 0; i < missions.length; i++) ...[
          _MissionCard(
            key: Key('$prefix-mission-$i'),
            mission: missions[i],
            claimKey: '$prefix-claim-$i',
            onClaim: () => c.claimMission(weekly: weekly, index: i),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// The extra for finishing all of today's missions.
class _DailyBonus extends ConsumerWidget {
  const _DailyBonus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final daily = g.missions.daily;
    final done = daily.where((m) => m.claimed).length;
    final paid = g.missions.dailyBonus;
    final ready = MissionRules.dailyBonusReady(g);
    return GlowCard(
      key: const Key('daily-bonus'),
      glow: ready ? Palette.moonGold : null,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  tr('Finish all {0} for a bonus', [daily.length]),
                  style: baloo(14, weight: 700),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Txt(
                      '$done / ${daily.length}',
                      style: baloo(14, color: Palette.textDim),
                    ),
                    RewardChips(MissionPool.dailyBonus, dim: paid),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (paid)
            const Icon(Icons.check_circle_rounded, color: Palette.moonGold)
          else
            PopButton(
              key: const Key('daily-bonus-claim'),
              minWidth: 72,
              semanticLabel: 'Claim the bonus for finishing every mission',
              onPressed: ready
                  ? ref.read(gameProvider.notifier).claimDailyBonus
                  : null,
              child: const Txt('Claim'),
            ),
        ],
      ),
    );
  }
}

/// The weekly chest: five steps, one for each weekly mission claimed.
class _WeeklyChest extends ConsumerWidget {
  const _WeeklyChest();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final steps = MissionPool.weeklyChest;
    final opened = g.missions.chestSteps;
    final earned = MissionRules.chestStepsEarned(g);
    final ready = MissionRules.chestStepsReady(g) > 0;
    final all = opened >= steps.length;
    final next = steps[opened.clamp(0, steps.length - 1)];
    return GlowCard(
      key: const Key('weekly-chest'),
      glow: ready ? Palette.moonGold : null,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Txt(
            all
                ? tr('Weekly chest: all {0} steps open', [steps.length])
                : tr('Weekly chest: step {0} of {1}', [
                    opened + 1,
                    steps.length,
                  ]),
            style: baloo(14, weight: 700),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: SoftBar(
                    value: i < earned ? 1 : 0,
                    height: 8,
                    color: i < opened ? Palette.aurora[0] : Palette.moonGold,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: all
                    ? Txt(
                        'A new chest comes on Monday.',
                        style: baloo(14, color: Palette.textDim),
                      )
                    : Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          RewardChips(next.reward),
                          if (next.essence > 0)
                            Txt(
                              tr('+ companion treat ({0} essence)', [
                                next.essence.toInt(),
                              ]),
                              style: baloo(14, weight: 700),
                            ),
                        ],
                      ),
              ),
              if (!all) ...[
                const SizedBox(width: 8),
                PopButton(
                  key: const Key('weekly-chest-open'),
                  minWidth: 72,
                  semanticLabel: 'Open the next step of the weekly chest',
                  onPressed: ready
                      ? ref.read(gameProvider.notifier).openWeeklyChest
                      : null,
                  child: const Txt('Open'),
                ),
              ],
            ],
          ),
          if (!all && !ready)
            Txt(
              'Claim a weekly mission to open it.',
              style: baloo(14, color: Palette.textDim),
            ),
        ],
      ),
    );
  }
}

class _MissionCard extends ConsumerWidget {
  const _MissionCard({
    super.key,
    required this.mission,
    required this.claimKey,
    required this.onClaim,
  });

  final Mission mission;
  final String claimKey;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final m = mission;
    final ready = m.done && !m.claimed;
    final value = m.target <= 0 ? 1.0 : (m.progress / m.target).clamp(0.0, 1.0);
    String n(double v) => v >= 1e6 ? formatNumber(v) : v.floor().toString();
    return Opacity(
      opacity: m.claimed ? 0.6 : 1,
      child: GlowCard(
        glow: ready ? Palette.moonGold : null,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Txt(MissionRules.describe(m), style: baloo(14, weight: 700)),
                  const SizedBox(height: 4),
                  SoftBar(
                    value: value,
                    color: ready ? Palette.moonGold : Palette.aurora[0],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Txt(
                        '${n(m.progress.clamp(0, m.target))} / ${n(m.target)}',
                        style: baloo(14, color: Palette.textDim),
                      ),
                      RewardChips(MissionRules.reward(g, m), dim: m.claimed),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (m.claimed)
              const Icon(Icons.check_circle_rounded, color: Palette.moonGold)
            else
              PopButton(
                key: Key(claimKey),
                minWidth: 72,
                semanticLabel: 'Claim mission reward',
                onPressed: ready ? onClaim : null,
                child: const Txt('Claim'),
              ),
          ],
        ),
      ),
    );
  }
}
