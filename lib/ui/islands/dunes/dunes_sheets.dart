import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/dunes.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/dunes.dart';
import '../../../game/engine/stargarden.dart';
import '../../../game/model/dunes_state.dart';
import '../../widgets/common.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';
import 'dunes_parts.dart';

const _green = Color(0xFF9FE8B8);
const _soft = Color(0xFFFFB08A);

/// One oasis: what it makes, how full it is, or what opens it.
class OasisSheet extends ConsumerWidget {
  const OasisSheet({super.key, required this.oasis});

  final int oasis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = DunesRules.of(g);
    final def = Dunes.oases[oasis];
    final good = Dunes.goods[def.good.index];
    final open = s.opened.contains(oasis);
    final block = DunesRules.block(g, oasis);
    final far =
        !open && (block == SpringBlock.stars || block == SpringBlock.road);
    final price = DunesRules.price(s, def.good, c.now);
    return IslandSheet(
      id: 'oasis',
      title: def.name,
      help: 'caravans',
      purse: const DunesPurse(),
      children: [
        Center(child: IslandPic(oasisPic(oasis), height: 130, silhouette: far)),
        const SizedBox(height: 6),
        DuneRow(
          picture: goodPic(def.good),
          height: 38,
          title: good.name,
          accent: price >= 1 ? _green : _soft,
          lines: [
            if (def.good == Good.sleep)
              tr('Up to {0} a load. Not sold: other places need it.', [
                Dunes.stopSleep[def.ring],
              ])
            else
              tr('Sells for x{0} right now', [formatRate(price)]),
          ],
        ),
        if (open) ...[
          SoftBar(
            value: DunesRules.fill(s, oasis, c.now),
            color: duneGold,
            height: 10,
          ),
          const SizedBox(height: 4),
          Txt(
            DunesRules.fill(s, oasis, c.now) >= 1
                ? 'Full: the next caravan takes it all.'
                : tr('Full again in {0}', [
                    formatDuration(DunesRules.fullIn(s, oasis, c.now)),
                  ]),
            style: baloo(14, color: Palette.textDim),
          ),
          if (def.clue != null) ...[
            const IslandHeading('A clue to the Sandman'),
            Txt('“${tr(def.clue!)}”', style: baloo(15)),
          ],
        ] else ...[
          Txt(switch (block) {
            SpringBlock.stars => tr(
              'No road leads there yet. Finish {0} constellations in the '
              'Stargarden to light the way. You have {1}.',
              [
                Dunes.ringStars[def.ring],
                GardenRules.finishedCount(g.islands.garden),
              ],
            ),
            SpringBlock.road => tr('Open two oases of {0} first.', [
              tr(Dunes.ringNames[def.ring - 1]),
            ]),
            _ => 'Open it, and caravans can stop there.',
          }, style: baloo(15)),
          const SizedBox(height: 10),
          if (!far)
            Center(
              child: BuyButton(
                key: const Key('oasis-open'),
                label: 'Open',
                cost: Dunes.openCost[oasis],
                have: s.sand,
                icon: 'cur_glimmer',
                color: duneGold,
                format: formatNumber,
                semanticLabel: tr('Open {0}', [tr(def.name)]),
                onBuy: () {
                  if (c.openOasis(oasis)) Navigator.of(context).pop();
                },
              ),
            ),
        ],
      ],
    );
  }
}

/// The Sandglass Market: today's prices, contracts and what waits.
class MarketSheet extends ConsumerWidget {
  const MarketSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = DunesRules.of(g);
    final wanted = DunesRules.wanted(s, c.now);
    final waiting = DunesRules.waitingLoad(s, c.now);
    return IslandSheet(
      id: 'market',
      title: 'Sandglass Market',
      help: 'prices',
      purse: const DunesPurse(),
      children: [
        if (waiting.loads > 0) ...[
          Txt(
            tr('Waiting: {0}', [loadWords(waiting)]),
            style: baloo(15, weight: 700),
          ),
          const SizedBox(height: 4),
          WideButton(
            key: const Key('market-sell'),
            color: Palette.moonGold,
            text: waiting.loads == 1
                ? 'Sell the load'
                : tr('Sell {0} loads', [waiting.loads]),
            onPressed: c.sellLoads,
          ),
        ],
        IslandHeading(
          tr('Prices, for {0} more', [
            formatDuration(DunesRules.pricesFor(s, c.now)),
          ]),
        ),
        for (final good in Good.values)
          if (good != Good.sleep)
            () {
              final p = DunesRules.price(s, good, c.now);
              return DuneRow(
                key: Key('price-${good.name}'),
                picture: goodPic(good),
                height: 36,
                title: Dunes.goods[good.index].name,
                accent: p > 1
                    ? _green
                    : p < 1
                    ? _soft
                    : Palette.textDim,
                lines: [
                  if (good == wanted)
                    tr('Everybody wants it: x{0}', [formatRate(p)])
                  else
                    tr(
                      p > 1
                          ? 'High: x{0}'
                          : p < 1
                          ? 'Low: x{0}'
                          : 'Fair: x{0}',
                      [formatRate(p)],
                    ),
                ],
              );
            }(),
        const IslandHeading('Contracts'),
        for (final (i, k) in s.contracts.indexed)
          if (k != null) _Contract(slot: i, contract: k),
      ],
    );
  }
}

class _Contract extends ConsumerWidget {
  const _Contract({required this.slot, required this.contract});

  final int slot;
  final DuneContract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final k = contract;
    if (!DunesRules.contractHere(k, c.now)) {
      final left = Duration(
        milliseconds: k.startMs - c.now.millisecondsSinceEpoch,
      );
      return Padding(
        key: Key('contract-$slot'),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            const Icon(Icons.schedule_rounded, color: Palette.textDim),
            const SizedBox(width: 10),
            Expanded(
              child: Txt(
                tr('The next order comes in {0}', [formatDuration(left)]),
                style: baloo(15, color: Palette.textDim),
              ),
            ),
          ],
        ),
      );
    }
    final ends = Duration(
      milliseconds: math.max(
        0,
        k.startMs +
            Dunes.contractHours * 3600000 -
            c.now.millisecondsSinceEpoch,
      ),
    );
    return DuneRow(
      key: Key('contract-$slot'),
      picture: goodPic(k.good),
      height: 40,
      title: tr('{0} stops of {1}', [
        k.need,
        tr(Dunes.goods[k.good.index].one),
      ]),
      accent: k.done ? _green : null,
      lines: [
        k.done
            ? 'All here!'
            : tr('{0} of {1} brought · {2} left', [
                k.have,
                k.need,
                formatDuration(ends),
              ]),
        tr('Pays {0} glimmer sand and {1} stars', [
          formatNumber(DunesRules.contractSand(g, k)),
          Dunes.contractStars,
        ]),
      ],
      trailing: k.done
          ? PopButton(
              key: Key('contract-claim-$slot'),
              minWidth: 72,
              semanticLabel: 'Claim the reward',
              onPressed: () => c.claimContract(slot),
              child: const Txt('Claim'),
            )
          : null,
    );
  }
}

/// The yard: the caravans, everything glimmer sand buys, the crew and the
/// friends of the sands.
class YardSheet extends ConsumerWidget {
  const YardSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = DunesRules.of(g);
    final masters = s.level(DuneUpgrade.masters);
    final keepers = s.level(DuneUpgrade.keepers);
    return IslandSheet(
      id: 'yard',
      title: 'Caravan yard',
      help: 'masters',
      purse: const DunesPurse(),
      children: [
        for (final (i, v) in s.caravans.indexed)
          DuneRow(
            key: Key('caravan-$i'),
            picture: 'dune_caravan',
            height: 34,
            title: DunesRules.mastered(s, i)
                ? tr('{0}’s caravan', [Dunes.masters[i].name])
                : tr('Caravan {0}', [i + 1]),
            lines: [
              if (v.hasRoute)
                '${tr(Dunes.oases[v.a!].name)} → ${tr(Dunes.oases[v.b!].name)}',
              if (!v.out)
                tr('At home')
              else if (DunesRules.back(s, i, c.now))
                tr('Back with a load')
              else
                tr('Home in {0}', [
                  formatDuration(DunesRules.tripLeft(v, c.now)),
                ]),
              if (DunesRules.mastered(s, i))
                tr('{0} of {1} loads waiting', [
                  DunesRules.waitingLoads(s, i, c.now),
                  DunesRules.yardCap(s),
                ]),
            ],
          ),
        const IslandHeading('What glimmer sand buys'),
        TileGrid(
          children: [for (final u in DuneUpgrade.values) DuneUpgradeRow(u)],
        ),
        if (masters + keepers > 0) const IslandHeading('The crew'),
        for (var i = 0; i < masters; i++)
          CrewCard(
            key: Key('duner-$i'),
            id: Dunes.masters[i].id,
            name: Dunes.masters[i].name,
            picture: 'duner_$i',
            levelKey: Key('duner-level-$i'),
            effect: (level) => tr('{0}% more in every load', [
              (Dunes.crewStep * (level - 1) * 100).round().clamp(0, 999),
            ]),
            line: tr('Leads caravan {0}', [i + 1]),
          ),
        for (var i = 0; i < keepers; i++)
          CrewCard(
            key: Key('duner-${i + 4}'),
            id: Dunes.keepers[i].id,
            name: Dunes.keepers[i].name,
            picture: 'duner_${i + 4}',
            levelKey: Key('duner-level-${i + 4}'),
            effect: (level) => tr('{0}% more in every load', [
              (Dunes.crewStep * (level - 1) * 100).round().clamp(0, 999),
            ]),
            line: 'Looks after the wells',
          ),
        const IslandHeading('Friends of the sands'),
        for (var i = 0; i < Dunes.friends.length; i++)
          DuneFriendTile(index: i, state: s),
      ],
    );
  }
}

class DuneFriendTile extends StatelessWidget {
  const DuneFriendTile({super.key, required this.index, required this.state});

  final int index;
  final DunesState state;

  @override
  Widget build(BuildContext context) {
    final def = Dunes.friends[index];
    return IslandFriendTile(
      key: Key('dune-friend-${def.id}'),
      id: def.id,
      name: def.name,
      gives: def.gives,
      how: def.how,
      steps: def.steps,
      level: DunesRules.friendLevel(state, index),
      have: switch (index) {
        0 => state.loads,
        1 => state.finds,
        _ => state.flips,
      },
    );
  }
}

/// Where sleep sand goes: each step is for good.
class SleepSandSheet extends ConsumerWidget {
  const SleepSandSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final s = DunesRules.of(g);
    return IslandSheet(
      id: 'sleep',
      title: 'Sleep sand',
      help: 'sleep_sand',
      purse: const DunesPurse(),
      children: [
        Txt(
          'A pinch of it travels well. What it does for another place stays, '
          'through every Dawn.',
          style: baloo(15),
        ),
        TileGrid(
          children: [
            for (final l in Lull.values)
              if (lullOpen(g, l))
                UpgradeRow(
                  icon: switch (l) {
                    Lull.town => Icons.bedtime_rounded,
                    Lull.coral => Icons.spa_rounded,
                    Lull.crops => Icons.star_rounded,
                  },
                  accent: duneViolet,
                  name: Dunes.lulls[l]!.name,
                  level: DunesRules.lullLevel(g, l),
                  single: false,
                  what: Dunes.lulls[l]!.what,
                  now: _lull(l, DunesRules.lullLevel(g, l)),
                  next: DunesRules.lullCost(g, l) == null
                      ? null
                      : _lull(l, DunesRules.lullLevel(g, l) + 1),
                  buy: BuyButton(
                    key: Key('lull-${l.name}'),
                    label: '',
                    cost: DunesRules.lullCost(g, l)?.toDouble(),
                    have: s.sleep.toDouble(),
                    icon: 'cur_sleep_sand',
                    color: duneViolet,
                    format: formatNumber,
                    semanticLabel: Dunes.lulls[l]!.name,
                    onBuy: () => c.spreadSleep(l),
                  ),
                ),
          ],
        ),
      ],
    );
  }

  static String _lull(Lull l, int level) =>
      '+${percent(level * switch (l) {
            Lull.town => Dunes.townLull,
            Lull.coral => Dunes.coralLull,
            Lull.crops => Dunes.cropsLull,
          })}';
}

/// What a storm left behind.
class FindDialog extends StatelessWidget {
  const FindDialog({super.key, required this.sand, required this.oasis});

  final double sand;
  final int? oasis;

  @override
  Widget build(BuildContext context) => GameDialog(
    key: const Key('find-dialog'),
    title: oasis == null ? 'Dug up!' : 'A buried oasis!',
    centreActions: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IslandPic(oasis == null ? 'dune_find' : oasisPic(oasis!), height: 130),
        const SizedBox(height: 6),
        if (oasis != null)
          Txt(
            tr('The storm uncovered {0}. Caravans can stop there now.', [
              tr(Dunes.oases[oasis!].name),
            ]),
            textAlign: TextAlign.center,
            style: baloo(15, weight: 700),
          )
        else
          Txt(
            'An old chest, left in the sand long ago.',
            textAlign: TextAlign.center,
            style: baloo(15),
          ),
        const SizedBox(height: 6),
        Txt(
          [
            tr('+{0} glimmer sand', [formatNumber(sand)]),
            if (oasis != null) tr('+5 stars'),
          ].join(' · '),
          textAlign: TextAlign.center,
          style: baloo(17, weight: 800, color: Palette.moonGold),
        ),
      ],
    ),
    actions: [
      PopButton(
        key: const Key('find-ok'),
        onPressed: () => Navigator.of(context).pop(),
        child: const Txt('Lovely!'),
      ),
    ],
  );
}
