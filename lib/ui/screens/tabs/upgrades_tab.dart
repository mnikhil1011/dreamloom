import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/stations.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/economy.dart';
import '../../../game/engine/engine.dart';
import '../../build/build_sheet.dart';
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

class UpgradesTab extends ConsumerWidget {
  const UpgradesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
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
    final best = GoalRules.bestBuy(g, now);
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
    final job = GrowthRules.jobAt(g, r.spriteId);
    // Enough light, but the next level is a look and no builder is free.
    final ready =
        cost == null ||
        cost > g.dreamlight ||
        (isLoom
            ? Engine.canBuy(g, r.loom, BuyMode.x1)
            : StationRules.canBuyLevel(g, id));
    final buy = BuyButton(
      key: Key('station-up-${r.spriteId}'),
      label: '',
      semanticLabel: tr('Upgrade the {0}', [stationName(g, r)]),
      cost: cost,
      have: g.dreamlight,
      format: (v) => Economy.format(v, g),
      lockedText: ready ? null : 'Builders busy',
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
      accent: isLoom
          ? Color(Engine.loomDef(g, r.loom).color)
          : Palette.moonGold,
      lit: buy.state == BuyState.ready,
      line: job != null
          ? formatDuration(GrowthRules.left(job, c.now))
          : best
          ? 'Best buy now!'
          : null,
      lineColor: Palette.moonGold,
      extra: [
        if (NewTag.show(g, r.spriteId, level)) const Center(child: NewTag()),
      ],
      corner: ShowOnMap(station: r),
      button: job != null
          ? PopButton(
              key: Key('job-hurry-${r.spriteId}'),
              onPressed: () => BuildSheet.open(context, r.spriteId),
              child: const Txt('Hurry'),
            )
          : buy,
    );
  }
}
