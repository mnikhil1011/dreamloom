import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/stations.dart';
import '../../../config/towns.dart';
import '../../../game/engine/economy.dart';
import '../../../game/engine/engine.dart';
import '../../home/station_cards.dart';
import '../../home/station_pictures.dart';
import '../../islands/island_art.dart';
import '../../widgets/bounce.dart';
import '../../widgets/common.dart';
import '../../widgets/content_widgets.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../../home/calm.dart';
import '../cards_sheet.dart';
import 'upgrades_tab.dart' show tabPadding;

/// Everyone who works for the town: a portrait each.
class HelpersTab extends ConsumerWidget {
  const HelpersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final found = Towns.allLooms
        .where((l) => HelperCards.of(g, l.id).level > 0)
        .length;
    return ListView(
      key: const Key('helpers-list'),
      padding: tabPadding(context),
      children: [
        // The album lies on top.
        if (Calm.cards(g, c.now))
          Semantics(
            button: true,
            child: Bounce(
              key: const Key('open-album'),
              onTap: () {
                c.logJournal('cards');
                showGameSheet<void>(context, (_) => const CardsSheet());
              },
              child: TileCard(
                accent: const Color(0xFFFF9FC8),
                child: ShortWords(
                  child: Row(
                    children: [
                      const IslandPic('menu_cards', height: 56),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Txt('Card album', style: baloo(17, weight: 800)),
                            const SizedBox(height: 4),
                            SoftBar(
                              value: found / Towns.allLooms.length,
                              color: const Color(0xFFFF9FC8),
                              height: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Txt(
                        '$found/${Towns.allLooms.length}',
                        style: baloo(16, weight: 800).tabular,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const TileHeading('Helpers'),
        TileGrid(
          children: [
            for (final id in keeperStations)
              if (StationRules.isOpen(g, id)) KeeperTile(station: id),
          ],
        ),
        const TileHeading('Loom helpers'),
        TileGrid(
          children: [for (var i = 0; i < g.looms.length; i++) HelperTile(i)],
        ),
      ],
    );
  }
}

/// A loom's helper: hire, then the card's level.
class HelperTile extends ConsumerWidget {
  const HelperTile(this.i, {super.key});

  final int i;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final def = Engine.loomDef(g, i);
    final loom = g.looms[i];
    final info = CardInfo(g, def.id);
    final rc = rarityColor(info.rarity);
    final hire = loom.hasHelper
        ? null
        : BuyButton(
            key: Key('hire-$i'),
            label: 'Hire',
            semanticLabel: tr('Hire {0}', [def.helperName]),
            cost: Economy.helperCostFor(g, i),
            have: g.dreamlight,
            format: (v) => Economy.format(v, g),
            lockedText: loom.owned && UnlockRules.isOpen(g, 'loom_helper')
                ? null
                : 'Not yet',
            onBuy: () => c.hireHelper(i),
          );
    final level = info.canLevel
        ? PopButton(
            key: Key('card-up-$i'),
            color: rc,
            semanticLabel: info.promote
                ? tr('Promote {0}', [def.helperName])
                : tr('Level up {0}', [def.helperName]),
            onPressed: () => c.levelUpCard(def.id),
            child: Txt(info.promote ? 'Promote' : 'Level up'),
          )
        : null;
    return PicTile(
      key: Key('helper-$i'),
      picture: HelperPortrait(
        color: Color(def.color),
        size: 84,
        golden: Engine.hasGoldenNightcaps(g),
        silhouette: !loom.owned,
      ),
      accent: info.found ? rc : Color(def.color),
      lit: info.canLevel || hire?.state == BuyState.ready,
      name: def.helperName,
      line: loom.owned ? def.title : tr('Build the {0} first', [def.title]),
      tag: info.found ? tr('Lv {0}', [info.card.level]) : null,
      tagKey: Key('card-level-$i'),
      corner: loom.owned ? ShowOnMap(station: StationRef.loom(i)) : null,
      extra: [
        if (info.found) ...[
          const SizedBox(height: 3),
          Center(child: RarityBadge(info.rarity, compact: true)),
          const SizedBox(height: 5),
          SoftBar(value: info.copiesValue, color: rc, height: 6),
          const SizedBox(height: 2),
          Txt(
            '${info.copiesText} · ${info.bonusText(g)}',
            key: Key('card-copies-$i'),
            textAlign: TextAlign.center,
            style: baloo(14, color: Palette.textDim, height: 1.15),
          ),
        ],
      ],
      button: switch ((hire, level)) {
        (null, null) => const Icon(
          Icons.check_circle_rounded,
          color: Palette.moonGold,
          size: 28,
        ),
        (final h?, final l?) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [h, const SizedBox(height: 8), l],
        ),
        (final h, final l) => h ?? l,
      },
    );
  }
}

/// A station keeper: hire, then train.
class KeeperTile extends ConsumerWidget {
  const KeeperTile({super.key, required this.station});

  final StationId station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final id = station;
    final st = g.station(id);
    final name = Stations.keeperName[id] ?? 'Helper';
    final where = stationName(g, StationRef(id));
    final cost = st.keeper
        ? StationRules.trainCost(g, id)
        : StationRules.keeperCost(g, id);
    final available = st.keeper || StationRules.keeperAvailable(g, id);
    final buy = BuyButton(
      key: Key('keeper-${st.keeper ? 'train' : 'hire'}-${id.name}'),
      // Training makes the well and the Post faster: say by how much.
      label: !st.keeper
          ? 'Hire'
          : cost != null && (id == StationId.well || id == StationId.post)
          ? tr('Train: x{0}', [Stations.keeperLevelBonus])
          : 'Train',
      semanticLabel: tr('{0} the {1}', [st.keeper ? 'Train' : 'Hire', name]),
      cost: st.keeper ? cost : cost ?? 0,
      have: g.dreamlight,
      format: (v) => Economy.format(v, g),
      lockedText: available && (st.keeper || cost != null) ? null : 'Not yet',
      onBuy: () => st.keeper ? c.trainKeeper(id) : c.hireKeeper(id),
    );
    return PicTile(
      key: Key('keeper-${id.name}'),
      picture: IslandPic(
        keeperPicture(id, st.keeperLevel),
        height: 104,
        silhouette: !available,
      ),
      height: 104,
      accent: st.keeper ? Palette.aurora[0] : Palette.moonGold,
      lit: buy.state == BuyState.ready,
      name: name,
      // What they do; the map button in the corner shows where.
      line: Stations.keeperWork[id] ?? where,
      lineKey: Key('keeper-work-${id.name}'),
      tag: st.keeper ? tr('Lv {0}', [st.keeperLevel]) : null,
      corner: ShowOnMap(station: StationRef(id)),
      button: buy,
    );
  }
}
