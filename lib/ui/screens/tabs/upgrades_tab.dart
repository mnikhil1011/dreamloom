import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/balance.dart';
import '../../../config/stations.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/economy.dart';
import '../../../game/engine/engine.dart';
import '../../home/station_cards.dart';
import '../../home/station_pictures.dart';
import '../../islands/island_art.dart';
import '../../widgets/commission_card.dart';
import '../../widgets/common.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';

/// Room round a tab's list; the last row clears the dock.
EdgeInsets tabPadding(BuildContext context) =>
    EdgeInsets.fromLTRB(12, 6, 12, 16 + MediaQuery.paddingOf(context).bottom);

class _UpgradeItem {
  _UpgradeItem({
    required this.key,
    required this.title,
    required this.effect,
    required this.cost,
    required this.affordable,
    required this.onBuy,
    required this.picture,
    this.locked = false,
    this.lockedReason,
  });

  final String key;
  final String title;
  final String effect;
  final double cost;
  final bool affordable;
  final VoidCallback onBuy;
  final Widget picture;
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
          effect: tr('x{0} dreams', [Balance.loomUpgradeMultiplier.toInt()]),
          cost: cost,
          affordable: Engine.canBuyLoomUpgrade(g, i),
          onBuy: () => c.buyLoomUpgrade(i),
          picture: Medal(
            size: 72,
            color: Color(def.color),
            child: GameIcon(def.icon, size: 46),
          ),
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
          picture: const IslandPic('menu_boost', height: 78),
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
          effect: tr('{0} h → {1} h away', [
            hours.toInt(),
            (hours + Balance.offlineCapStepHours).toInt(),
          ]),
          cost: capCost,
          affordable: g.dreamlight >= capCost,
          onBuy: c.buyOfflineCapUpgrade,
          picture: const IslandPic('hill/luma_perch', height: 78),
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
      opacity: u.locked ? 0.7 : 1,
      child: PicTile(
        key: Key(u.key),
        picture: u.picture,
        name: u.title,
        line: u.locked ? u.lockedReason ?? '' : u.effect,
        lineColor: u.locked ? Palette.textDim : Palette.windowGlow,
        lit: u.key == focus || u.affordable && !u.locked,
        button: BuyButton(
          key: Key('${u.key}-buy'),
          label: '',
          semanticLabel: tr('Buy {0}', [u.title]),
          cost: u.cost,
          have: g.dreamlight,
          format: fmt,
          lockedText: u.locked ? 'Locked' : null,
          onBuy: u.onBuy,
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
    final best = GoalRules.bestBuy(g, c.now);
    final all = [
      for (final id in stations) StationRef(id),
      for (var i = 0; i < g.looms.length; i++)
        if (g.looms[i].owned) StationRef.loom(i),
    ];
    final places = [
      ...all.where((r) => r.spriteId == best),
      ...all.where((r) => r.spriteId != best),
    ];
    return ListView(
      key: const Key('upgrades-list'),
      padding: tabPadding(context),
      children: [
        if (focused != null) ...[
          TileGrid(children: [item(focused)]),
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
        const TileHeading('Buildings'),
        TileGrid(
          children: [
            // What is worth buying now comes first (1.8).
            for (final r in places)
              StationTile(
                key: ValueKey('tile-${r.spriteId}'),
                station: r,
                best: r.spriteId == best,
              ),
          ],
        ),
        const TileHeading('Boosts'),
        if (items.isEmpty && focused == null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Txt(
              'Every boost is yours. Time for Dawn!',
              style: baloo(14, color: Palette.textDim),
            ),
          ),
        TileGrid(children: [for (final u in items) item(u)]),
      ],
    );
  }
}

/// One station: its building as it looks now, its level and the price of
/// the next one. The picture opens its card.
class StationTile extends ConsumerWidget {
  const StationTile({super.key, required this.station, this.best = false});

  /// Worth buying now, before the others.
  final bool best;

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
    final buy = BuyButton(
      key: Key('station-up-${r.spriteId}'),
      label: '',
      semanticLabel: tr('Upgrade the {0}', [stationName(g, r)]),
      cost: cost,
      have: g.dreamlight,
      format: (v) => Economy.format(v, g),
      onBuy: () =>
          isLoom ? c.buyLoom(r.loom, mode: BuyMode.x1) : c.upgradeStation(id),
    );
    return PicTile(
      tapKey: Key('station-row-${r.spriteId}'),
      onTap: () {
        ref.read(gameProvider.notifier).markHint(NewTag.hint(r.spriteId));
        showGameSheet<void>(
          context,
          (ctx) =>
              StationCard(selected: r, onClose: () => Navigator.of(ctx).pop()),
        );
      },
      picture: IslandPic(stationPicture(g, r), height: 88),
      height: 88,
      name: stationName(g, r),
      tag: tr('Lv {0}', [formatCount(level)]),
      accent: bottleneck
          ? const Color(0xFFFFB454)
          : isLoom
          ? Color(Engine.loomDef(g, r.loom).color)
          : Palette.moonGold,
      lit: buy.state == BuyState.ready,
      line: best
          ? 'Best buy now!'
          : bottleneck
          ? 'Slowing the flow'
          : null,
      lineColor: best ? Palette.moonGold : const Color(0xFFFFB454),
      extra: [
        if (NewTag.show(g, r.spriteId, level)) const Center(child: NewTag()),
      ],
      corner: ShowOnMap(station: r),
      button: buy,
    );
  }
}
