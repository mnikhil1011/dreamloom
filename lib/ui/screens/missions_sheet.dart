import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../widgets/common.dart';
import '../islands/island_art.dart';
import '../widgets/content_widgets.dart';
import '../widgets/fly.dart';
import '../widgets/tiles.dart';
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
          const SheetTitle(
            'Missions',
            help: 'missions',
            picture: IslandPic('menu_missions', height: 64),
          ),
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
    return QuestCard(
      key: const Key('daily-bonus'),
      picture: const IslandPic('menu_chest', height: 60),
      title: tr('Finish all {0}', [daily.length]),
      value: daily.isEmpty ? 0 : done / daily.length,
      lit: ready,
      dim: paid,
      reward: RewardChips(MissionPool.dailyBonus, dim: paid),
      trailing: paid
          ? const DoneTick()
          : ClaimButton(
              key: const Key('daily-bonus-claim'),
              semanticLabel: 'Claim the bonus for finishing every mission',
              stars: MissionPool.dailyBonus.stars,
              shards: MissionPool.dailyBonus.shards,
              onPressed: ready
                  ? ref.read(gameProvider.notifier).claimDailyBonus
                  : null,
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
    return TileCard(
      key: const Key('weekly-chest'),
      lit: ready,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Five chests in a row; the opened ones are ticked.
          Semantics(
            label: all
                ? tr('Weekly chest: all {0} steps open', [steps.length])
                : tr('Weekly chest: step {0} of {1}', [
                    opened + 1,
                    steps.length,
                  ]),
            child: Row(
              children: [
                for (var i = 0; i < steps.length; i++)
                  Expanded(
                    child: Column(
                      children: [
                        IslandPic(
                          'menu_chest',
                          height: i == opened && !all ? 46 : 34,
                          silhouette: i >= earned,
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: SoftBar(
                            value: i < earned ? 1 : 0,
                            height: 7,
                            color: i < opened
                                ? Palette.aurora[0]
                                : Palette.moonGold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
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
                ClaimButton(
                  key: const Key('weekly-chest-open'),
                  semanticLabel: 'Open the next step of the weekly chest',
                  stars: next.reward.stars,
                  shards: next.reward.shards,
                  onPressed: ready
                      ? ref.read(gameProvider.notifier).openWeeklyChest
                      : null,
                  child: const Txt('Open'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// What a mission is about, as a picture.
String missionPicture(MissionMetric? m) => switch (m) {
  MissionMetric.taps => 'showpieces/moon_well_t1',
  MissionMetric.levelsBought => 'menu_upgrade',
  MissionMetric.nightmares => 'moments/moment_nightmare_0',
  MissionMetric.helpersHired => 'menu_friends',
  MissionMetric.lucidCaught => 'moments/moment_falling_star',
  MissionMetric.commissionsDone => 'market/request_board',
  MissionMetric.chestsClaimed => 'menu_chest',
  MissionMetric.upgradesBought => 'menu_boost',
  MissionMetric.dawns => 'menu_dawn',
  MissionMetric.rareDrops => 'menu_rare',
  MissionMetric.cardLevelUps => 'menu_cards',
  MissionMetric.skillNodes => 'menu_tree',
  MissionMetric.highTides => 'harbour/harbour_lighthouse',
  MissionMetric.seaDives => 'nautilus_bell_1',
  MissionMetric.seaTrips => 'diver_0',
  MissionMetric.starHarvests => 'star_0',
  MissionMetric.starsMisted => 'rain_cloud',
  MissionMetric.gardenVisitors => 'star_moth',
  MissionMetric.caravansSent => 'dune_caravan',
  MissionMetric.loadsSold => 'dune_market',
  MissionMetric.stormFinds => 'dune_find',
  MissionMetric.anyLoomLevel => 'showpieces/loom_workshop_t2',
  MissionMetric.loomsOwned => 'showpieces/loom_workshop_t1',
  MissionMetric.nightEarned => 'menu_loom',
  MissionMetric.missionsDone || null => 'menu_missions',
};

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
    final reward = MissionRules.reward(g, m);
    return QuestCard(
      picture: IslandPic(
        missionPicture(MissionRules.template(m.templateId)?.metric),
        height: 60,
      ),
      title: MissionRules.describe(m),
      line: '${n(m.progress.clamp(0, m.target))} / ${n(m.target)}',
      value: value,
      accent: ready ? Palette.moonGold : Palette.aurora[0],
      lit: ready,
      dim: m.claimed,
      reward: RewardChips(reward, dim: m.claimed),
      trailing: m.claimed
          ? const DoneTick()
          : ready
          ? ClaimButton(
              key: Key(claimKey),
              semanticLabel: 'Claim mission reward',
              stars: reward.stars,
              shards: reward.shards,
              onPressed: onClaim,
            )
          : null,
    );
  }
}
