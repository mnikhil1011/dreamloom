import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../config/content.dart';
import '../../config/dawn_ranks.dart';
import '../../config/moon_tree.dart';
import '../../config/towns.dart';
import '../widgets/commission_card.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../../config/stations.dart';
import '../home/station_cards.dart';
import 'cards_sheet.dart';
import 'dialogs.dart';
import 'event_screen.dart';
import 'moon_tree_screen.dart';
import '../../ui/widgets/txt.dart';

// -------------------------------------------------------------- Upgrades

class _UpgradeItem {
  _UpgradeItem({
    required this.key,
    required this.title,
    required this.effect,
    required this.cost,
    required this.affordable,
    required this.onBuy,
    this.icon,
    this.locked = false,
    this.lockedReason,
  });

  final String key;
  final String title;
  final String effect;
  final double cost;
  final bool affordable;
  final VoidCallback onBuy;
  final String? icon;
  final bool locked;
  final String? lockedReason;
}

class UpgradesTab extends ConsumerWidget {
  const UpgradesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    String fmt(double v) => Economy.format(v, g);
    final items = <_UpgradeItem>[];
    for (var i = 0; i < g.looms.length; i++) {
      final def = Engine.loomDef(g, i);
      final cost = Engine.loomUpgradeCost(g, i);
      if (cost == null) continue;
      final loom = g.looms[i];
      items.add(
        _UpgradeItem(
          key: 'up-$i',
          title: tr('{0} boost {1}', [def.title, 'I' * (loom.upgrades + 1)]),
          effect:
              'x${Balance.loomUpgradeMultiplier.toInt()} ${def.name.toLowerCase()}',
          cost: cost,
          affordable: Engine.canBuyLoomUpgrade(g, i),
          onBuy: () => c.buyLoomUpgrade(i),
          icon: def.icon,
          locked: !loom.owned,
          lockedReason: tr('Build the {0} first', [def.title]),
        ),
      );
    }
    final globalCost = Engine.globalUpgradeCost(g);
    if (globalCost != null) {
      final need = Balance.globalUpgradeLevels[g.globalUpgrades];
      items.add(
        _UpgradeItem(
          key: 'up-global',
          title: tr('Moonlit looms {0}', ['I' * (g.globalUpgrades + 1)]),
          effect: tr('x{0} every loom', [
            Balance.globalUpgradeMultiplier.toInt(),
          ]),
          cost: globalCost,
          affordable:
              Engine.globalUpgradeUnlocked(g) && g.dreamlight >= globalCost,
          onBuy: c.buyGlobalUpgrade,
          icon: 'cur_moonstone',
          locked: !Engine.globalUpgradeUnlocked(g),
          lockedReason: tr('All looms to level {0}', [need]),
        ),
      );
    }
    final capCost = Engine.offlineCapUpgradeCost(g);
    if (capCost != null) {
      final hours = Economy.offlineCapSeconds(g) / 3600;
      items.add(
        _UpgradeItem(
          key: 'up-offline',
          title: 'Deeper sleep',
          effect: tr('Town dreams for {0} h while you’re away (now {1} h)', [
            (hours + Balance.offlineCapStepHours).toInt(),
            hours.toInt(),
          ]),
          cost: capCost,
          affordable: g.dreamlight >= capCost,
          onBuy: c.buyOfflineCapUpgrade,
          icon: 'cur_dreamlight',
        ),
      );
    }
    // Affordable first, then the rest by cost, locked last.
    int rank(_UpgradeItem u) => u.locked ? 2 : (u.affordable ? 0 : 1);
    items.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : a.cost.compareTo(b.cost);
    });
    // The boost a station card pointed at comes first.
    final focus = ref.watch(boostFocusProvider);
    final focused = items.where((u) => u.key == focus).firstOrNull;
    if (focused != null) items.remove(focused);
    Widget item(_UpgradeItem u) => Opacity(
      opacity: u.locked ? 0.75 : 1,
      child: GlowCard(
        key: Key(u.key),
        glow: u.key == focus ? Palette.moonGold : null,
        child: Row(
          children: [
            if (u.icon != null) GameIcon(u.icon!, size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Txt(u.title, style: baloo(15, weight: 700)),
                  Txt(
                    u.locked ? u.lockedReason ?? '' : u.effect,
                    style: baloo(14, color: Palette.textDim),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            BuyButton(
              key: Key('${u.key}-buy'),
              label: 'Boost',
              semanticLabel: tr('Buy {0}', [u.title]),
              cost: u.cost,
              have: g.dreamlight,
              format: fmt,
              lockedText: u.locked ? 'Locked' : null,
              onBuy: u.onBuy,
            ),
          ],
        ),
      ),
    );
    final stations = [
      for (final id in const [
        StationId.well,
        StationId.post,
        StationId.lantern,
        StationId.boulevard,
        StationId.market,
        StationId.library,
        StationId.edge,
      ])
        if (StationRules.isOpen(g, id)) id,
    ];
    return ListView(
      key: const Key('upgrades-list'),
      padding: const EdgeInsets.all(12),
      children: [
        const TabHeader(
          'Building levels, and one-time boosts that multiply a loom.',
        ),
        if (focused != null) ...[
          item(focused),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const Key('boost-focus-clear'),
              onPressed: () => ref.read(boostFocusProvider.notifier).clear(),
              child: Txt('Show everything in order', style: baloo(14)),
            ),
          ),
        ],
        // Town orders sit at the top: they ask for the levels below.
        const CommissionPanel(),
        const _Section('Buildings'),
        for (final id in stations) ...[
          StationRow(station: StationRef(id)),
          const SizedBox(height: 8),
        ],
        for (var i = 0; i < g.looms.length; i++)
          if (g.looms[i].owned) ...[
            StationRow(station: StationRef.loom(i)),
            const SizedBox(height: 8),
          ],
        const _Section('Boosts'),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Txt(
              'Every boost is yours. Time for Dawn!',
              style: baloo(14, color: Palette.textDim),
            ),
          ),
        for (final u in items) ...[item(u), const SizedBox(height: 8)],
      ],
    );
  }
}

/// One line on what a tab is for (1.5).
class TabHeader extends StatelessWidget {
  const TabHeader(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('tab-header'),
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Txt(text, style: baloo(15, weight: 600)),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
    child: Txt(title, style: baloo(17, weight: 800, color: Palette.moonGold)),
  );
}

/// One station in the Upgrades list: level, an x1 upgrade, and its full
/// card on tap.
class StationRow extends ConsumerWidget {
  const StationRow({super.key, required this.station});

  final StationRef station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final r = station;
    final id = r.station;
    final isLoom = id == StationId.looms;
    final level = isLoom ? g.looms[r.loom].level : StationRules.level(g, id);
    final cost = isLoom
        ? Engine.costFor(g, r.loom, BuyMode.x1)
        : StationRules.levelCost(g, id);
    final bottleneck =
        Pipeline.postOpen(g) &&
        Engine.stationRates(g, c.now).bottleneck == id &&
        flowStations.contains(id);
    // The name opens the full card; the button beside it buys a level
    // (two separate targets, side by side).
    return GlowCard(
      glow: bottleneck ? const Color(0xFFFFB454) : null,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              child: GestureDetector(
                key: Key('station-row-${r.spriteId}'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  ref
                      .read(gameProvider.notifier)
                      .markHint(NewTag.hint(r.spriteId));
                  showGameSheet<void>(
                    context,
                    (ctx) => StationCard(
                      selected: r,
                      onClose: () => Navigator.of(ctx).pop(),
                    ),
                  );
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Txt(
                        tr('{0} · Lv {1}', [stationName(g, r), level]),
                        style: baloo(15, weight: 700),
                      ),
                      if (NewTag.show(g, r.spriteId, level)) const NewTag(),
                      Txt(
                        bottleneck
                            ? 'Slowing the flow: upgrade it!'
                            : isLoom
                            ? tr('Spins {0}', [
                                Engine.loomDef(g, r.loom).name.toLowerCase(),
                              ])
                            : 'Tap for its card',
                        style: baloo(
                          12,
                          color: bottleneck
                              ? const Color(0xFFFFB454)
                              : Palette.textDim,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ShowOnMap(station: r),
          BuyButton(
            key: Key('station-up-${r.spriteId}'),
            label: 'Upgrade',
            semanticLabel: tr('Upgrade the {0}', [stationName(g, r)]),
            cost: cost,
            have: g.dreamlight,
            format: (v) => Economy.format(v, g),
            onBuy: () => isLoom
                ? c.buyLoom(r.loom, mode: BuyMode.x1)
                : c.upgradeStation(id),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- Helpers

class HelpersTab extends ConsumerWidget {
  const HelpersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final golden = Engine.hasGoldenNightcaps(g);
    final keepers = [
      for (final id in keeperStations)
        if (StationRules.isOpen(g, id)) id,
    ];
    return ListView.separated(
      key: const Key('helpers-list'),
      padding: const EdgeInsets.all(12),
      itemCount: g.looms.length + 1 + keepers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, row) {
        if (row > 0 && row <= keepers.length) {
          return KeeperRow(station: keepers[row - 1]);
        }
        if (row > keepers.length) row -= keepers.length;
        if (row == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const TabHeader(
                'Helpers spin a loom and keepers run a building, even while '
                'you are away.',
              ),
              TextButton.icon(
                key: const Key('open-album'),
                onPressed: () {
                  c.logJournal('cards');
                  showGameSheet(context, (_) => const CardsSheet());
                },
                icon: const Icon(Icons.style_rounded, color: Palette.moonGold),
                label: Txt('Card album', style: baloo(14, weight: 700)),
              ),
            ],
          );
        }
        final i = row - 1;
        final def = Engine.loomDef(g, i);
        final loom = g.looms[i];
        final info = CardInfo(g, def.id);
        final rc = rarityColor(info.rarity);
        return GlowCard(
          key: Key('helper-$i'),
          glow: info.canLevel
              ? Palette.moonGold
              : (loom.hasHelper ? Color(def.color) : null),
          child: Row(
            children: [
              Opacity(
                opacity: loom.owned ? 1 : 0.4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: info.found
                      ? BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: rc, width: 2),
                        )
                      : null,
                  child: HelperPortrait(
                    color: Color(def.color),
                    size: 52,
                    golden: golden,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Txt(def.helperName, style: baloo(16, weight: 700)),
                        if (info.found) ...[
                          RarityBadge(info.rarity, compact: true),
                          Txt(
                            tr('Lv {0}', [info.card.level]),
                            key: Key('card-level-$i'),
                            style: baloo(14, weight: 800, color: rc),
                          ),
                        ],
                      ],
                    ),
                    Txt(
                      loom.hasHelper
                          ? tr('Runs the {0}', [def.title])
                          : loom.owned
                          ? tr('Runs the {0} for you', [def.title])
                          : tr('Build the {0} first', [def.title]),
                      style: baloo(14, color: Palette.textDim),
                    ),
                    if (info.found) ...[
                      const SizedBox(height: 4),
                      SoftBar(value: info.copiesValue, color: rc, height: 4),
                      const SizedBox(height: 2),
                      Txt(
                        '${info.copiesText} · ${info.bonusText(g)}',
                        key: Key('card-copies-$i'),
                        style: baloo(14, color: Palette.textDim),
                      ),
                    ],
                  ],
                ),
              ),
              if (loom.owned) ShowOnMap(station: StationRef.loom(i)),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loom.hasHelper)
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Palette.moonGold,
                    )
                  else
                    BuyButton(
                      key: Key('hire-$i'),
                      label: 'Hire',
                      semanticLabel: tr('Hire {0}', [def.helperName]),
                      cost: Economy.helperCostFor(g, i),
                      have: g.dreamlight,
                      format: (v) => Economy.format(v, g),
                      lockedText:
                          loom.owned && UnlockRules.isOpen(g, 'loom_helper')
                          ? null
                          : 'Not yet',
                      onBuy: () => c.hireHelper(i),
                    ),
                  if (info.canLevel) ...[
                    const SizedBox(height: 6),
                    PopButton(
                      key: Key('card-up-$i'),
                      color: rc,
                      semanticLabel: info.promote
                          ? tr('Promote {0}', [def.helperName])
                          : tr('Level up {0}', [def.helperName]),
                      onPressed: () => c.levelUpCard(def.id),
                      child: Txt(info.promote ? 'Promote' : 'Level up'),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A station keeper in the Keepers tab: hire, then train.
class KeeperRow extends ConsumerWidget {
  const KeeperRow({super.key, required this.station});

  final StationId station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final id = station;
    final st = g.station(id);
    final name = Stations.keeperName[id] ?? 'Keeper';
    final where = stationName(g, StationRef(id));
    final cost = st.keeper
        ? StationRules.trainCost(g, id)
        : StationRules.keeperCost(g, id);
    final available = st.keeper || StationRules.keeperAvailable(g, id);
    return GlowCard(
      key: Key('keeper-${id.name}'),
      glow: st.keeper ? Palette.aurora[0] : null,
      child: Row(
        children: [
          Icon(
            st.keeper ? Icons.face_retouching_natural : Icons.person_add_alt,
            color: st.keeper ? Palette.moonGold : Palette.textDim,
            size: 36,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  st.keeper ? tr('{0} · Lv {1}', [name, st.keeperLevel]) : name,
                  style: baloo(15, weight: 700),
                ),
                Txt(
                  st.keeper
                      ? tr('Runs the {0} for you', [where])
                      : available
                      ? tr('Hire to run the {0} without taps', [where])
                      : 'Not hiring yet',
                  style: baloo(14, color: Palette.textDim),
                ),
              ],
            ),
          ),
          ShowOnMap(station: StationRef(id)),
          BuyButton(
            key: Key('keeper-${st.keeper ? 'train' : 'hire'}-${id.name}'),
            label: st.keeper ? 'Train' : 'Hire',
            semanticLabel: tr('{0} the {1}', [
              st.keeper ? 'Train' : 'Hire',
              name,
            ]),
            cost: st.keeper ? cost : cost ?? 0,
            have: g.dreamlight,
            format: (v) => Economy.format(v, g),
            lockedText: available && (st.keeper || cost != null)
                ? null
                : 'Not yet',
            onBuy: () => st.keeper ? c.trainKeeper(id) : c.hireKeeper(id),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Dawn

/// One line on how each town plays.
String townTwistText(TownDef t) => switch (t.twist) {
  TownTwist.hearth => tr('Moon Tree roots: Dawns here give x{0} shards.', [
    Towns.villageShardBonus,
  ]),
  TownTwist.tides => tr(
    'Tides swing income x{0} to x{1}; catch high tide for a bonus.',
    [Towns.tideMin, Towns.tideMax],
  ),
  TownTwist.winds => 'Winds: each helper lifts the looms next to it.',
};

class DawnTab extends ConsumerStatefulWidget {
  const DawnTab({super.key});

  @override
  ConsumerState<DawnTab> createState() => _DawnTabState();
}

class _DawnTabState extends ConsumerState<DawnTab> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final gain = Economy.dawnGain(g);
    final can = Economy.canDawn(g);
    final bonus = Economy.moonstoneBonus(g);
    final bonusNow = (bonus * g.moonstones * 100).round();
    final bonusAfter = (bonus * (g.moonstones + gain) * 100).round();
    final nextNeeded = g.moonstones + Balance.dawnMinGain;
    final earnedNeeded =
        Economy.earnedForMoonstones(nextNeeded.toDouble()) - g.totalEarned;
    final open = Engine.dawnTowns(g);
    var town = _picked ?? g.town;
    if (!open.contains(town)) town = open.isEmpty ? 0 : open.first;
    final shards = Engine.shardsForDawn(g, now);
    final village = g.townDef.twist == TownTwist.hearth;
    return ListView(
      key: const Key('dawn-tab'),
      padding: const EdgeInsets.all(16),
      children: [
        const TabHeader(
          'End the night for moonstones: every night after earns more.',
        ),
        const EventBanner(),
        const Center(child: GameIcon('cur_moonstone', size: 72)),
        const SizedBox(height: 8),
        Txt(
          tr('Moonstones: {0}', [formatNumber(g.moonstones.toDouble())]),
          key: const Key('moonstones'),
          textAlign: TextAlign.center,
          style: baloo(22, weight: 800),
        ),
        Txt(
          tr('Each adds {0}% to all earnings, forever. Now +{1}%.', [
            (bonus * 100).round(),
            formatCount(bonusNow),
          ]),
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 16),
        GlowCard(
          glow: can ? Palette.moonGold : null,
          child: Column(
            children: [
              Txt('A Dawn now adds', style: baloo(14, color: Palette.textDim)),
              Txt(
                tr('+{0} moonstones', [formatCount(gain)]),
                key: const Key('dawn-gain'),
                style: baloo(26, weight: 800, color: Palette.moonGold),
              ),
              Txt(
                tr('New bonus: +{0}%', [formatCount(bonusAfter)]),
                style: baloo(14),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShardAmount(
                    shards,
                    size: 18,
                    textKey: const Key('dawn-shards'),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Txt(
                      village
                          ? tr('shards (Village x{0} included)', [
                              Towns.villageShardBonus,
                            ])
                          : 'shards for the Moon Tree',
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ),
                ],
              ),
              Txt(
                tr('1 shard per {0} minutes of night, up to {1} minutes.', [
                  Shards.dawnMinutesPerShard.round(),
                  Shards.dawnMinutesCap.round(),
                ]),
                textAlign: TextAlign.center,
                style: baloo(14, color: Palette.textDim),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Txt(
                  'Spend the next night in',
                  style: baloo(14, weight: 700),
                ),
              ),
              const SizedBox(height: 6),
              for (var t = 0; t < Towns.all.length; t++) ...[
                _TownChoice(
                  town: t,
                  selected: t == town,
                  unlocked: open.contains(t),
                  onTap: () => setState(() => _picked = t),
                ),
                const SizedBox(height: 6),
              ],
              const SizedBox(height: 6),
              PopButton(
                key: const Key('dawn-button'),
                semanticLabel: 'End the night',
                maxWidth: 220,
                onPressed: can
                    ? () => confirmDawn(context, ref, town: town)
                    : null,
                child: const Txt('End the night'),
              ),
              const SizedBox(height: 8),
              Txt(
                can
                    ? 'Looms, helpers and upgrades reset. Moonstones, shards, cards, stars and purchases stay.'
                    : tr(
                        'Earn {0} more dreamlight to light the dawn (needs {1} or more).',
                        [Economy.format(earnedNeeded, g), Balance.dawnMinGain],
                      ),
                textAlign: TextAlign.center,
                style: baloo(14, color: Palette.textDim),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (SkillRules.treeOpen(g))
          GlowCard(
            glow: Claimables.of(g).skillReady ? Palette.aurora[1] : null,
            child: Row(
              children: [
                Icon(Icons.park_rounded, color: Palette.aurora[1], size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Txt('Moon Tree', style: baloo(16, weight: 800)),
                      Txt(
                        tr('{0} of {1} grown · {2} shards', [
                          g.skills.length,
                          MoonTree.nodes.length,
                          formatCount(g.shards),
                        ]),
                        style: baloo(14, color: Palette.textDim),
                      ),
                    ],
                  ),
                ),
                PopButton(
                  key: const Key('open-tree'),
                  minWidth: 72,
                  color: Palette.aurora[1],
                  semanticLabel: 'Open the Moon Tree',
                  onPressed: () => MoonTreeScreen.open(context),
                  child: const Txt('Open'),
                ),
              ],
            ),
          )
        else
          Txt(
            'After your first Dawn the Moon Tree opens: spend dream shards on perks that last forever.',
            textAlign: TextAlign.center,
            style: baloo(14, color: Palette.textDim),
          ),
        const SizedBox(height: 12),
        _DawnRankCard(dawns: g.dawnCount),
      ],
    );
  }
}

/// The player's Dawn rank: ten Dawns each, for good.
class _DawnRankCard extends StatelessWidget {
  const _DawnRankCard({required this.dawns});

  final int dawns;

  @override
  Widget build(BuildContext context) {
    final rank = DawnRanks.rank(dawns);
    final next = DawnRanks.nextAt(dawns);
    final income = (DawnRanks.incomePerRank * 100 * rank).round();
    final hours = rank ~/ DawnRanks.hoursEvery;
    return GlowCard(
      key: const Key('dawn-rank'),
      child: Row(
        children: [
          Icon(
            Icons.military_tech_rounded,
            color: rank > 0 ? Palette.moonGold : Palette.textDim,
            size: 36,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(
                  tr('Dawn rank: {0}', [DawnRanks.name(rank)]),
                  key: const Key('dawn-rank-name'),
                  style: baloo(16, weight: 800),
                ),
                if (rank > 0)
                  Txt(
                    tr('You have +{0}% income{1}, for good.', [
                      income,
                      hours > 0 ? tr(' and +{0} h away', [hours]) : '',
                    ]),
                    style: baloo(14, color: Palette.textDim),
                  ),
                const SizedBox(height: 6),
                SoftBar(
                  value: (dawns % DawnRanks.every) / DawnRanks.every,
                  color: Palette.moonGold,
                ),
                const SizedBox(height: 4),
                Txt(
                  tr('Dawns: {0} of {1}. Next: {2}, {3}.', [
                    dawns,
                    next,
                    DawnRanks.name(rank + 1),
                    DawnRanks.gift(rank + 1),
                  ]),
                  style: baloo(14, color: Palette.textDim),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TownChoice extends ConsumerWidget {
  const _TownChoice({
    required this.town,
    required this.selected,
    required this.unlocked,
    required this.onTap,
  });

  final int town;
  final bool selected;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final def = Towns.all[town];
    final color = Color(def.looms.first.color);
    String lockText() {
      final need = TownRules.unlockDawns(g, town);
      final days = (g.lastSeenMs - g.installMs) / Duration.millisecondsPerDay;
      final parts = <String>[
        tr('Needs {0} Dawns (this one makes {1})', [need, g.dawnCount + 1]),
        if (days < def.unlockDays)
          tr('from day {0} of play', [def.unlockDays + 1]),
      ];
      final charter = MoonTree.nodes.where(
        (n) =>
            n.perk.effect == PerkEffect.townUnlockSooner &&
            n.perk.param == town,
      );
      for (final n in charter) {
        parts.add(
          g.skills.contains(n.id)
              ? tr('{0}: {1} sooner', [n.name, n.perk.value.round()])
              : tr('Moon Tree {0}: {1} Dawns sooner', [
                  n.name,
                  n.perk.value.round(),
                ]),
        );
      }
      return parts.join(' · ');
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('town-pick-$town'),
        borderRadius: BorderRadius.circular(14),
        onTap: unlocked ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: unlocked ? Palette.cardHigh : Palette.locked,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? Palette.moonGold : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              Opacity(
                opacity: unlocked ? 1 : 0.4,
                child: GameIcon(def.looms.first.icon, size: 34),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(
                      def.name + (town == g.town ? ' (now)' : ''),
                      style: baloo(
                        14,
                        weight: 800,
                        color: unlocked ? Palette.text : Palette.textDim,
                      ),
                    ),
                    Txt(
                      townTwistText(def),
                      style: baloo(
                        11,
                        color: unlocked ? color : Palette.textDim,
                      ),
                    ),
                    if (!unlocked)
                      Txt(
                        lockText(),
                        key: Key('town-lock-$town'),
                        style: baloo(14, color: Palette.textDim),
                      ),
                  ],
                ),
              ),
              Icon(
                unlocked
                    ? (selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded)
                    : Icons.lock_rounded,
                color: selected ? Palette.moonGold : Palette.textDim,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ Shop

class ShopTab extends ConsumerStatefulWidget {
  const ShopTab({super.key});

  /// How long prices may take before the shop says the store is
  /// unavailable (offline, or no Play Store).
  static const Duration storeTimeout = Duration(seconds: 8);

  @override
  ConsumerState<ShopTab> createState() => _ShopTabState();
}

class _ShopTabState extends ConsumerState<ShopTab> {
  Timer? _wait;
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  /// Gives the store another [ShopTab.storeTimeout] to send prices.
  void _arm() {
    _wait?.cancel();
    _timedOut = false;
    _wait = Timer(ShopTab.storeTimeout, () {
      if (mounted) setState(() => _timedOut = true);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(gameProvider);
    // The game clock, read on every rebuild (every tick), never cached.
    final now = ref.read(gameProvider.notifier).now;
    final g = model.game!;
    final c = ref.read(gameProvider.notifier);
    // Prices come from Play. Without them (offline, no Play Store) the
    // buttons used to say "…" for ever: after a while the shop says so.
    final storeDown = _timedOut && model.products.isEmpty;
    String price(String id) =>
        model.products[id]?.price ?? (_timedOut ? '—' : '…');
    final pending = model.pendingProducts;

    Widget product(
      String id,
      String title,
      String detail, {
      bool owned = false,
      bool best = false,
    }) => GlowCard(
      key: Key('product-$id'),
      glow: best ? Palette.moonGold : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Txt(title, style: baloo(15, weight: 700)),
                    if (best)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Palette.moonGold,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Txt(
                          'Best value',
                          style: baloo(14, weight: 700, color: Palette.skyTop),
                        ),
                      ),
                  ],
                ),
                Txt(detail, style: baloo(14, color: Palette.textDim)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (owned)
            Txt('Owned', style: baloo(14, weight: 700, color: Palette.moonGold))
          else if (pending.contains(id))
            Txt('Waiting…', style: baloo(14, color: Palette.textDim))
          else
            PopButton(
              key: Key('buy-$id'),
              semanticLabel: tr('Buy {0} for {1}', [title, price(id)]),
              // No price from Play yet: the button waits, so the price
              // always shows before a purchase.
              onPressed: model.products.containsKey(id)
                  ? () => c.buyProduct(id)
                  : null,
              child: Txt(price(id)),
            ),
        ],
      ),
    );

    Widget spend(
      String key,
      String title,
      String detail,
      Widget button,
      VoidCallback? onPressed, {
      int? stars,
      bool full = false,
    }) => GlowCard(
      key: Key(key),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(title, style: baloo(15, weight: 700)),
                Txt(detail, style: baloo(14, color: Palette.textDim)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (stars != null)
            BuyButton(
              key: Key('$key-go'),
              label: '',
              semanticLabel: title,
              cost: stars.toDouble(),
              have: g.stars.toDouble(),
              format: (v) => formatNumber(v),
              icon: 'cur_star',
              lockedText: full ? 'Full' : null,
              onBuy: onPressed ?? () {},
            )
          else
            PopButton(
              key: Key('$key-go'),
              semanticLabel: title,
              onPressed: onPressed,
              child: button,
            ),
        ],
      ),
    );

    final canBoost = Engine.canAddBoost(g, now);
    final adsLeft = Engine.freeStarAdsLeft(g, now);
    final adLabel = g.removeAds ? 'Free' : 'Watch ad';
    final warpShort =
        Engine.rewardIncome(g, now) * Balance.timeWarpShortHours * 3600;
    final warpLong =
        Engine.rewardIncome(g, now) * Balance.timeWarpLongHours * 3600;
    String fmt(double v) => Economy.format(v, g);

    return ListView(
      key: const Key('shop-list'),
      padding: const EdgeInsets.all(12),
      children: [
        const TabHeader(
          'Boosts for stars, and treasures that support the game.',
        ),
        Txt('Treasures', style: baloo(18, weight: 700)),
        const SizedBox(height: 6),
        if (storeDown) ...[
          GlowCard(
            key: const Key('store-unavailable'),
            child: Row(
              children: [
                const Icon(Icons.cloud_off_rounded, color: Palette.textDim),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Txt('Store unavailable', style: baloo(15, weight: 700)),
                      Txt(
                        'Prices could not be loaded. Check your connection '
                        'and try again.',
                        style: baloo(14, color: Palette.textDim),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                PopButton(
                  key: const Key('store-retry'),
                  semanticLabel: 'Try loading the store again',
                  onPressed: () {
                    setState(_arm);
                    ref.read(gameProvider.notifier).reloadProducts();
                  },
                  child: const Txt('Retry'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (Engine.starterPackOffered(g, now)) ...[
          product(
            'starter_pack',
            'Starter pack',
            tr('{0} stars and a {1}-hour boost. Ends in {2}', [
              Balance.starterPackStars,
              Balance.starterPackBoostHours.toInt(),
              formatDuration(
                Duration(
                  milliseconds:
                      g.starterPackDeadlineMs! - now.millisecondsSinceEpoch,
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        product(
          'remove_ads',
          'Remove ads',
          'Ad rewards arrive instantly with no ad.',
          owned: g.removeAds,
        ),
        const SizedBox(height: 8),
        product(
          'golden_loom',
          'Golden loom',
          'Permanent 2x income that survives every Dawn.',
          owned: g.goldenLoom,
        ),
        for (final e in Balance.starPacks.entries) ...[
          const SizedBox(height: 8),
          product(
            e.key,
            tr('{0} stars', [formatNumber(e.value.toDouble())]),
            'A pouch of stars.',
            best: e.key == 'stars_300',
          ),
        ],
        const SizedBox(height: 8),
        _DreamJarCard(
          price: price(DreamJar.productId),
          loaded: model.products.containsKey(DreamJar.productId),
          pending: pending.contains(DreamJar.productId),
        ),
        const SizedBox(height: 16),
        Txt('Spend stars', style: baloo(18, weight: 700)),
        const SizedBox(height: 6),
        spend(
          'boost-stars',
          tr('2x boost, {0} hours', [Balance.boostHours.toInt()]),
          canBoost
              ? tr('Doubles all earnings, even while away. Stacks to {0} h.', [
                  Balance.boostMaxHours.toInt(),
                ])
              : tr('Boost is full ({0} h).', [Balance.boostMaxHours.toInt()]),
          const SizedBox.shrink(),
          () async {
            if (await confirmSpend(
              context,
              ref,
              what: tr('2x boost for {0} hours', [Balance.boostHours.toInt()]),
              price: tr('{0} stars', [Balance.boostStarCost]),
              big: Balance.boostStarCost >= Balance.confirmStars,
            )) {
              c.boostWithStars();
            }
          },
          stars: Balance.boostStarCost,
          full: !canBoost,
        ),
        const SizedBox(height: 8),
        spend(
          'warp-short',
          'Time warp, 1 hour',
          tr('Earn {0} now.', [fmt(warpShort)]),
          const SizedBox.shrink(),
          () async {
            if (await confirmSpend(
              context,
              ref,
              what: tr('Time warp, 1 hour: earn {0} now.', [fmt(warpShort)]),
              price: tr('{0} stars', [Balance.timeWarpShortStars]),
              big: Balance.timeWarpShortStars >= Balance.confirmStars,
            )) {
              c.timeWarp(long: false);
            }
          },
          stars: Balance.timeWarpShortStars,
        ),
        const SizedBox(height: 8),
        spend(
          'warp-long',
          'Time warp, 4 hours',
          tr('Earn {0} now.', [fmt(warpLong)]),
          const SizedBox.shrink(),
          () async {
            if (await confirmSpend(
              context,
              ref,
              what: tr('Time warp, 4 hours: earn {0} now.', [fmt(warpLong)]),
              price: tr('{0} stars', [Balance.timeWarpLongStars]),
              big: Balance.timeWarpLongStars >= Balance.confirmStars,
            )) {
              c.timeWarp(long: true);
            }
          },
          stars: Balance.timeWarpLongStars,
        ),
        const SizedBox(height: 16),
        Txt('Free', style: baloo(18, weight: 700)),
        const SizedBox(height: 6),
        spend(
          'boost-ad',
          tr('2x boost, {0} hours', [Balance.boostHours.toInt()]),
          canBoost
              ? tr('Doubles all earnings for {0} hours.', [
                  Balance.boostHours.toInt(),
                ])
              : tr('Boost is full ({0} h).', [Balance.boostMaxHours.toInt()]),
          Txt(adLabel),
          canBoost ? c.boostWithAd : null,
        ),
        const SizedBox(height: 8),
        spend(
          'stars-ad',
          tr('{0} free stars', [Balance.freeStarsPerAd]),
          adsLeft > 0
              ? tr('{0} left today.', [adsLeft])
              : 'All taken. More tomorrow.',
          Txt(adLabel),
          adsLeft > 0 ? c.freeStarsWithAd : null,
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            key: const Key('restore'),
            onPressed: c.restorePurchases,
            child: Txt('Restore purchases', style: baloo(14)),
          ),
        ),
        Txt(
          'Prices are shown before you buy. The only random item is the dream '
          "jar's helper card, and its odds are on the jar.",
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim),
        ),
      ],
    );
  }
}

/// A price in stars: the amount and the star icon.
Widget starPrice(int stars) => Text.rich(
  TextSpan(
    children: [
      TextSpan(text: '$stars '),
      iconSpan('cur_star', size: 15),
    ],
  ),
);

/// The dream jar: fills with stars as you play; from 20 stars it can be
/// opened with a small purchase (stars plus a rare helper card).
class _DreamJarCard extends ConsumerWidget {
  const _DreamJarCard({
    required this.price,
    required this.loaded,
    required this.pending,
  });

  final String price;
  final bool loaded;
  final bool pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final cap = Engine.dreamJarCapacity(g);
    final canOpen = Engine.canOpenDreamJar(g);
    final fill = cap <= 0 ? 0.0 : (g.jarStars / cap).clamp(0.0, 1.0);
    final full = g.jarStars >= cap;
    // The odds of the random card, before the purchase.
    final helpers = DreamJarRules.cardHelpers(g);
    final percent = 100 / helpers.length;
    final odds = helpers.length == 1
        ? tr('The card is always for {0}.', [helpers.single])
        : tr('Card odds: {0}% each for {1}.', [
            percent == percent.roundToDouble()
                ? percent.round()
                : percent.toStringAsFixed(1),
            helpers.map(tr).join(', '),
          ]);
    return GlowCard(
      key: const Key('dream-jar'),
      glow: canOpen ? Palette.moonGold : null,
      child: Row(
        children: [
          SizedBox(
            width: 52,
            height: 60,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // The stars inside rise with the fill.
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 6,
                  child: Container(
                    height: 44 * fill,
                    decoration: BoxDecoration(
                      color: Palette.moonGold.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const Positioned.fill(child: GameIcon('dream_jar', size: 60)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt('Dream jar', style: baloo(15, weight: 700)),
                Txt(
                  tr('{0} / {1} stars inside{2}', [
                    g.jarStars,
                    cap,
                    full ? ' (full)' : '',
                  ]),
                  key: const Key('jar-stars'),
                  style: baloo(14, weight: 700, color: Palette.moonGold),
                ),
                const SizedBox(height: 3),
                SoftBar(value: fill),
                const SizedBox(height: 3),
                SoftBar(
                  key: const Key('jar-points'),
                  value: g.jarPoints / DreamJar.pointsPerStar,
                  color: Palette.windowGlow,
                  height: 3,
                ),
                const SizedBox(height: 3),
                Txt(
                  canOpen
                      ? 'Open it for every star inside plus 1 rare helper card.'
                      : tr(
                          'Fills as you spin, chase nightmares and catch lucid moments. Opens from {0} stars.',
                          [DreamJar.openMinimum],
                        ),
                  key: const Key('jar-state'),
                  style: baloo(14, color: Palette.textDim),
                ),
                const SizedBox(height: 3),
                Txt(
                  odds,
                  key: const Key('jar-odds'),
                  style: baloo(14, color: Palette.textDim),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (pending)
            Txt('Waiting…', style: baloo(14, color: Palette.textDim))
          else
            PopButton(
              key: const Key('buy-dream_jar'),
              semanticLabel: tr('Open the dream jar for {0}', [price]),
              onPressed: canOpen && loaded
                  ? ref.read(gameProvider.notifier).buyDreamJar
                  : null,
              child: canOpen
                  ? Txt(price)
                  : Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: tr('From\n{0}', [DreamJar.openMinimum]),
                          ),
                          iconSpan('cur_star', size: 14),
                        ],
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
