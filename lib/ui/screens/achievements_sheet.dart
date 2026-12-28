import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/content.dart' show Reward;
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/fly.dart';
import '../widgets/tiles.dart';
import '../../ui/widgets/txt.dart';

/// Where an achievement is listed.
enum AchievementCategory {
  looms('Looms and levels', 'menu_loom'),
  helpers('Helpers and cards', 'menu_friends'),
  town('Town and builders', 'menu_rank'),
  life('Night life', 'moments/moment_falling_star'),
  wonders('Wonders', 'menu_rare'),
  islands('Islands', 'dream_boat');

  const AchievementCategory(this.label, this.picture);

  final String label;

  /// The islands picture of it.
  final String picture;

  static AchievementCategory of(AchievementKind k) => switch (k) {
    AchievementKind.ownLoom ||
    AchievementKind.anyLoomLevel ||
    AchievementKind.allLoomsLevel ||
    AchievementKind.totalLevels ||
    AchievementKind.townLoomsOwned ||
    AchievementKind.townBestLevel ||
    AchievementKind.upgradesBought ||
    AchievementKind.stationLevels ||
    AchievementKind.woven => looms,
    AchievementKind.helpers ||
    AchievementKind.helpersHired ||
    AchievementKind.cardLevels ||
    AchievementKind.helpersOfRarity ||
    AchievementKind.skillsUsed ||
    AchievementKind.companionLevels => helpers,
    AchievementKind.townLevel ||
    AchievementKind.moonstones ||
    AchievementKind.townsUnlocked ||
    AchievementKind.townNights ||
    AchievementKind.shardsEarned ||
    AchievementKind.skillNodes ||
    AchievementKind.moonRanks ||
    AchievementKind.researchDone => town,
    AchievementKind.taps ||
    AchievementKind.nightmares ||
    AchievementKind.chestStreak ||
    AchievementKind.chestsClaimed ||
    AchievementKind.missionsDone ||
    AchievementKind.commissionsDone ||
    AchievementKind.totalEarned ||
    AchievementKind.chestRun ||
    AchievementKind.weeklyChests ||
    AchievementKind.perfectSpins => life,
    AchievementKind.rareDreams ||
    AchievementKind.setsComplete ||
    AchievementKind.lucidCaught ||
    AchievementKind.jarsOpened ||
    AchievementKind.highTides ||
    AchievementKind.eventGoals ||
    AchievementKind.luckySpins ||
    AchievementKind.momentsCaught ||
    AchievementKind.lanternsLit => wonders,
    AchievementKind.islandsSeen ||
    AchievementKind.seaDives ||
    AchievementKind.deepRecords ||
    AchievementKind.sunkenDreams ||
    AchievementKind.starHarvests ||
    AchievementKind.starKinds ||
    AchievementKind.constellations ||
    AchievementKind.starLooms ||
    AchievementKind.oases ||
    AchievementKind.caravanLoads ||
    AchievementKind.contracts ||
    AchievementKind.stormFinds ||
    AchievementKind.wishes => islands,
  };
}

/// A ladder of tiered achievements (or a single classic one).
class AchievementGroup {
  AchievementGroup(this.key, this.rungs);

  final String key;
  final List<AchievementDef> rungs;

  AchievementCategory get category => AchievementCategory.of(rungs.first.kind);

  /// Achievements grouped into ladders, in list order. Built once.
  static final List<AchievementGroup> all = () {
    final classic = {for (final a in Balance.classicAchievements) a.id};
    final byKey = <String, List<AchievementDef>>{};
    for (final a in Balance.achievements) {
      final key = classic.contains(a.id)
          ? a.id
          : a.id.replaceFirst(RegExp(r'_\d+$'), '');
      byKey.putIfAbsent(key, () => []).add(a);
    }
    return [for (final e in byKey.entries) AchievementGroup(e.key, e.value)];
  }();
}

enum _Filter { all, ready, done }

/// The achievements, grouped by category with each ladder shown as its
/// current rung; filters for ready-to-claim and done. Lazy list.
class AchievementsSheet extends ConsumerStatefulWidget {
  const AchievementsSheet({super.key});

  @override
  ConsumerState<AchievementsSheet> createState() => _AchievementsSheetState();
}

sealed class _Item {}

class _Header extends _Item {
  _Header(this.category, this.done, this.total);

  final AchievementCategory category;
  final int done;
  final int total;
}

class _Row extends _Item {
  _Row(this.a, {this.rung, this.rungs});

  final AchievementDef a;
  final int? rung;
  final int? rungs;
}

class _AchievementsSheetState extends ConsumerState<AchievementsSheet> {
  _Filter _filter = _Filter.all;

  List<_Item> _items(GameState g, Set<String> ready) {
    final out = <_Item>[];
    for (final cat in AchievementCategory.values) {
      final groups = AchievementGroup.all.where(
        (x) => x.category == cat && AchievementRules.shows(g, x.rungs.first),
      );
      final rows = <_Item>[];
      var done = 0;
      var total = 0;
      for (final grp in groups) {
        total += grp.rungs.length;
        done += grp.rungs
            .where((a) => g.claimedAchievements.contains(a.id))
            .length;
        switch (_filter) {
          case _Filter.all:
            // The first rung not yet claimed, else the top one.
            var k = grp.rungs.indexWhere(
              (a) => !g.claimedAchievements.contains(a.id),
            );
            if (k < 0) k = grp.rungs.length - 1;
            rows.add(
              _Row(
                grp.rungs[k],
                rung: grp.rungs.length > 1 ? k + 1 : null,
                rungs: grp.rungs.length > 1 ? grp.rungs.length : null,
              ),
            );
          case _Filter.ready:
            rows.addAll([
              for (final a in grp.rungs)
                if (ready.contains(a.id)) _Row(a),
            ]);
          case _Filter.done:
            rows.addAll([
              for (final a in grp.rungs)
                if (g.claimedAchievements.contains(a.id)) _Row(a),
            ]);
        }
      }
      if (rows.isEmpty) continue;
      if (_filter == _Filter.all) {
        // Ready first, then in progress, then finished ladders.
        int rank(_Item i) {
          final a = (i as _Row).a;
          if (ready.contains(a.id)) return 0;
          return g.claimedAchievements.contains(a.id) ? 2 : 1;
        }

        rows.sort((a, b) => rank(a).compareTo(rank(b)));
      }
      out
        ..add(_Header(cat, done, total))
        ..addAll(rows);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final ready = {for (final a in Engine.claimableAchievements(g)) a.id};
    final total = AchievementRules.shownCount(g);
    final done = g.claimedAchievements.length;
    final items = _items(g, ready);
    Widget chip(_Filter f, String label) => ChoiceChip(
      key: Key('ach-filter-${f.name}'),
      label: Txt(label),
      selected: _filter == f,
      onSelected: (_) => setState(() => _filter = f),
      selectedColor: Palette.moonGold.withValues(alpha: 0.35),
      labelStyle: baloo(14, weight: 700),
      showCheckmark: false,
    );
    // The summary and filters scroll with the list, so a big font on a
    // small phone never squeezes the list out of the sheet.
    final header = Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(
                      tr('{0} of {1} done', [done, total]),
                      key: const Key('ach-summary'),
                      style: baloo(14, color: Palette.textDim),
                    ),
                    const SizedBox(height: 4),
                    SoftBar(value: done / total),
                  ],
                ),
              ),
              if (ready.length > 1) ...[
                const SizedBox(width: 8),
                PopButton(
                  key: const Key('ach-claim-all'),
                  minWidth: 72,
                  semanticLabel: tr('Claim all {0} achievements', [
                    ready.length,
                  ]),
                  onPressed: () {
                    flyToCounter(
                      context,
                      icon: 'cur_star',
                      from: MediaQuery.sizeOf(context).center(Offset.zero),
                      count: 12,
                    );
                    c.claimAllAchievements();
                  },
                  child: Txt(tr('Claim all {0}', [ready.length])),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              chip(_Filter.all, 'All'),
              chip(_Filter.ready, tr('Ready ({0})', [ready.length])),
              chip(_Filter.done, tr('Done ({0})', [done])),
            ],
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Txt(
                _filter == _Filter.ready
                    ? 'Nothing to claim yet. Keep dreaming!'
                    : 'None yet.',
                style: baloo(14, color: Palette.textDim),
              ),
            ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle(
          'Achievements',
          picture: IslandPic('menu_trophy', height: 64),
        ),
        Flexible(
          child: ListView.builder(
            key: const Key('achievements-list'),
            shrinkWrap: true,
            itemCount: items.length + 1,
            itemBuilder: (context, i) => i == 0
                ? header
                : switch (items[i - 1]) {
                    final _Header h => _HeaderTile(h),
                    final _Row r => Padding(
                      padding: const EdgeInsets.only(bottom: 6, right: 8),
                      child: _AchievementTile(
                        a: r.a,
                        rung: r.rung,
                        rungs: r.rungs,
                        claimed: g.claimedAchievements.contains(r.a.id),
                        done:
                            ready.contains(r.a.id) ||
                            g.claimedAchievements.contains(r.a.id),
                        progress: Engine.achievementProgress(g, r.a),
                        onClaim: () => c.claimAchievement(r.a.id),
                      ),
                    ),
                  },
          ),
        ),
      ],
    );
  }
}

class _HeaderTile extends StatelessWidget {
  const _HeaderTile(this.h);

  final _Header h;

  @override
  Widget build(BuildContext context) => Padding(
    key: Key('ach-cat-${h.category.name}'),
    padding: const EdgeInsets.fromLTRB(2, 10, 8, 6),
    child: Row(
      children: [
        IslandPic(h.category.picture, height: 28),
        const SizedBox(width: 6),
        Expanded(
          child: Txt(
            h.category.label,
            style: baloo(15, weight: 800, color: Palette.moonGold),
          ),
        ),
        Txt('${h.done}/${h.total}', style: baloo(14, color: Palette.textDim)),
      ],
    ),
  );
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({
    required this.a,
    required this.claimed,
    required this.done,
    required this.progress,
    required this.onClaim,
    this.rung,
    this.rungs,
  });

  final AchievementDef a;
  final bool claimed;
  final bool done;
  final double progress;
  final VoidCallback onClaim;
  final int? rung;
  final int? rungs;

  @override
  Widget build(BuildContext context) {
    final value = (progress / a.target).clamp(0.0, 1.0);
    return QuestCard(
      key: Key('ach-${a.id}'),
      picture: IslandPic(AchievementCategory.of(a.kind).picture, height: 60),
      title: a.title,
      line: Engine.achievementText(a),
      value: value,
      lit: done && !claimed,
      reward: rung != null && rungs != null
          ? _RungDots(rung: rung!, rungs: rungs!, claimed: claimed)
          : null,
      trailing: claimed
          ? const DoneTick()
          : ClaimButton(
              key: Key('claim-${a.id}'),
              semanticLabel: tr('Claim {0}', [
                rewardText(Reward(stars: a.stars, shards: a.shards)),
              ]),
              stars: a.stars,
              shards: a.shards,
              onPressed: done ? onClaim : null,
              child: Text.rich(
                TextSpan(
                  children: [
                    // Most pay shards alone (1.9.1).
                    if (a.stars > 0) ...[
                      TextSpan(text: '${a.stars} '),
                      iconSpan('cur_star', size: 18),
                    ],
                    if (a.shards > 0) ...[
                      TextSpan(text: '${a.stars > 0 ? '\n' : ''}${a.shards} '),
                      iconSpan('cur_shard', size: 18),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

/// "Tier 3 of 13" with a dot per rung.
class _RungDots extends StatelessWidget {
  const _RungDots({
    required this.rung,
    required this.rungs,
    required this.claimed,
  });

  final int rung;
  final int rungs;
  final bool claimed;

  @override
  // A Wrap, not a Row: with big text the dots move under the label.
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 3,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Txt(
        tr('Tier {0} of {1}', [rung, rungs]),
        style: baloo(14, color: Palette.textDim),
      ),
      Wrap(
        spacing: 3,
        runSpacing: 3,
        children: [
          for (var k = 1; k <= rungs; k++)
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: k < rung || (k == rung && claimed)
                    ? Palette.moonGold
                    : const Color(0x44FFFFFF),
              ),
            ),
        ],
      ),
    ],
  );
}
