import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';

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
    int ready(List<Mission> l) => l.where((m) => m.done && !m.claimed).length;
    final dailyReady = ready(g.missions.daily);
    final weeklyReady = ready(g.missions.weekly);
    return DefaultTabController(
      length: 2,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetTitle('Missions'),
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
                    child: Text('Daily'),
                  ),
                ),
              ),
              Tab(
                child: CountBadge(
                  count: weeklyReady,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text('Weekly'),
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
              child: Text(
                'New ${weekly ? 'weekly' : 'daily'} missions in ${formatLongDuration(resetIn)}',
                key: Key('$prefix-reset'),
                style: baloo(12, color: Palette.textDim),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (missions.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              g.tutorialStep < GameState.tutorialDone
                  ? 'Missions start once the town is up and running.'
                  : 'The town crier is writing today’s missions…',
              textAlign: TextAlign.center,
              style: baloo(14, color: Palette.textDim),
            ),
          ),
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
                  Text(MissionRules.describe(m), style: baloo(14, weight: 700)),
                  const SizedBox(height: 4),
                  SoftBar(
                    value: value,
                    color: ready ? Palette.moonGold : Palette.aurora[0],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        '${n(m.progress.clamp(0, m.target))} / ${n(m.target)}',
                        style: baloo(11, color: Palette.textDim),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: RewardChips(
                          MissionRules.reward(g, m),
                          dim: m.claimed,
                        ),
                      ),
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
                child: const Text('Claim'),
              ),
          ],
        ),
      ),
    );
  }
}
