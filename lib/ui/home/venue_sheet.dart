import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/venues.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'town_map.dart';

/// A place people visit (1.8): build it, pick a show by its picture, make
/// it bigger.
class VenueSheet extends ConsumerWidget {
  const VenueSheet({super.key, required this.venue});

  final VenueDef venue;

  static Future<void> open(BuildContext context, VenueDef d) =>
      showGameSheet<void>(context, (_) => VenueSheet(venue: d));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final v = g.venues.venue(venue.id);
    final built = v.level > 0;
    return SingleChildScrollView(
      key: const Key('venue-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle(venue.name),
          IslandPic(
            'venues/${TownMap.venueSprite(venue, built ? v.level : 1, built ? null : 0)}',
            height: built ? 120 : 170,
          ),
          const SizedBox(height: 6),
          if (!built)
            Txt(
              'Put on shows. Sleepers pay in dreamlight!',
              textAlign: TextAlign.center,
              style: baloo(16, weight: 700),
            )
          else
            for (final (i, s) in venue.shows.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _ShowRow(venue: venue, index: i, show: s),
              ),
          const SizedBox(height: 14),
          BuyButton(
            key: const Key('venue-buy'),
            minWidth: 200,
            maxWidth: 280,
            label: built ? tr('Upgrade: shows pay +10%') : 'Build',
            cost: VenueRules.cost(g, venue),
            have: g.dreamlight,
            format: (x) => Economy.format(x, g),
            onBuy: () {
              if (!c.buildVenue(venue) || built) return;
              // Straight to it: the new building, ready to open.
              Navigator.of(context).pop();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _ShowRow extends ConsumerWidget {
  const _ShowRow({
    required this.venue,
    required this.index,
    required this.show,
  });

  final VenueDef venue;
  final int index;
  final ShowDef show;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final v = g.venues.venue(venue.id);
    final open = v.level >= show.level;
    final on = v.playing && v.show == index;
    return TileCard(
      lit: open,
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: IslandPic(
              'props/${show.icon}',
              height: 54,
              silhouette: !open,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(show.name, style: baloo(16, weight: 800)),
                if (open)
                  Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const GameIcon('cur_dreamlight', size: 16),
                          const SizedBox(width: 3),
                          Txt(
                            '+${Economy.format(VenueRules.pay(g, venue, index, c.now), g)}',
                            style: baloo(
                              15,
                              weight: 800,
                              color: Palette.moonGold,
                            ),
                          ),
                        ],
                      ),
                      Txt(
                        formatDuration(Duration(seconds: show.seconds)),
                        style: baloo(14, color: Palette.textDim),
                      ),
                    ],
                  )
                else
                  Txt(
                    tr('At level {0}', [show.level]),
                    style: baloo(14, color: Palette.textDim),
                  ),
              ],
            ),
          ),
          if (open)
            PopButton(
              key: Key('show-start-$index'),
              onPressed: v.playing
                  ? null
                  : () {
                      if (c.startShow(venue, index)) Navigator.pop(context);
                    },
              child: Txt(on ? 'On now' : 'Start'),
            ),
        ],
      ),
    );
  }
}
