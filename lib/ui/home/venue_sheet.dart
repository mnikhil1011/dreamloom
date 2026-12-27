import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/roster.dart';
import '../../config/venues.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../build/choices_ui.dart';
import '../islands/island_art.dart';
import '../screens/collections_sheet.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'town_map.dart';

/// A place people visit (1.8): build it, pick a show by its picture, make
/// it bigger.
class VenueSheet extends ConsumerWidget {
  const VenueSheet({super.key, required this.venue});

  /// The plot; what stands there is looked up ([VenueRules.face]).
  final VenueDef venue;

  static Future<void> open(BuildContext context, VenueDef d) =>
      showGameSheet<void>(context, (_) => VenueSheet(venue: d));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final venue = VenueRules.face(g, this.venue);
    final v = g.venues.venue(venue.id);
    final built = v.level > 0;
    return SingleChildScrollView(
      key: const Key('venue-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle(venue.name),
          IslandPic(
            'venues/${TownMap.venueSprite(venue, built ? v.level : 1, 0, on: true)}',
            height: built ? 120 : 170,
          ),
          const SizedBox(height: 6),
          if (built) LevelLine(level: v.level, top: VenueRules.topLevel(venue)),
          if (!built || venue.kind != VenueKind.show)
            Txt(
              venue.line,
              textAlign: TextAlign.center,
              style: baloo(16, weight: 700),
            )
          else
            for (final (i, s) in venue.shows.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: _ShowRow(venue: venue, index: i, show: s),
              ),
          if (built && venue.kind != VenueKind.show) ...[
            const SizedBox(height: 12),
            _Gives(venue: venue),
            if (!venue.kind.steady) _NextIn(venue: venue),
            if (venue.kind == VenueKind.keepsakes) ...[
              const SizedBox(height: 10),
              PopButton(
                outline: true,
                maxWidth: 260,
                key: const Key('venue-look'),
                onPressed: () => showGameSheet<void>(
                  context,
                  (_) => const CollectionsSheet(),
                ),
                child: const Txt('See your rare dreams'),
              ),
            ],
          ],
          const SizedBox(height: 14),
          BuyButton(
            key: const Key('venue-buy'),
            minWidth: 200,
            maxWidth: 280,
            // Full: only the tick and "Max", no promise.
            label: built && VenueRules.cost(g, venue) == null
                ? ''
                : built
                ? switch (venue.kind) {
                    // Its own pay is at its best: a level still helps all.
                    VenueKind.show || VenueKind.wish || VenueKind.guests
                        when g.venues.venue(venue.id).level >
                            Venues.levelBonusMost =>
                      'Upgrade: the town earns more',
                    VenueKind.show => 'Upgrade: shows pay +5%',
                    VenueKind.wish => 'Upgrade: it pays +5%',
                    VenueKind.treat => 'Upgrade: buns last longer',
                    VenueKind.music => tr('Upgrade: +{0}% → +{1}%', [
                      VenueRules.percentText(g, venue),
                      VenueRules.percentText(
                        GrowthRules.withVenueLevel(g, venue.id),
                        venue,
                      ),
                    ]),
                    VenueKind.builds => 'Upgrade: builders work faster',
                    VenueKind.away => tr('Upgrade: {0} → {1}', [
                      VenueRules.awayShares(g).$1,
                      VenueRules.awayShares(g).$2,
                    ]),
                    VenueKind.tea => 'Upgrade: taps last longer',
                    VenueKind.guests => 'Upgrade: gifts pay +5%',
                    VenueKind.stars => 'Upgrade: gems bite sooner',
                    VenueKind.shards => 'Upgrade: shards come sooner',
                    VenueKind.keepsakes => 'Upgrade: rare dreams help more',
                    VenueKind.archive => 'Upgrade: requests help more',
                  }
                : 'Build',
            cost: VenueRules.cost(g, venue),
            have: g.dreamlight,
            format: (x) => Economy.format(x, g),
            onBuy: () {
              if (!c.buildVenue(venue) || built) return;
              // Straight to it: the new building, ready to open.
              Navigator.of(context).pop();
            },
          ),
          if (built && venue.pick.isNotEmpty) ...[
            const SizedBox(height: 10),
            ChangeButton(id: Roster.venueId(venue.id)),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// What the place gives, as a picture and a number.
class _Gives extends ConsumerWidget {
  const _Gives({required this.venue});

  final VenueDef venue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final level = g.venues.venue(venue.id).level;
    final text = switch (venue.kind) {
      VenueKind.wish =>
        '+${Economy.format(VenueRules.wishPay(g, venue, now), g)}',
      VenueKind.treat => tr('x{0} for {1}', [
        Venues.hurry,
        formatDuration(Duration(seconds: VenueRules.hurrySeconds(level))),
      ]),
      VenueKind.away => tr('{0} of your earnings while away', [
        VenueRules.awayShares(g).$1,
      ]),
      VenueKind.guests => tr('+{0} each, up to {1} wait', [
        Economy.format(
          VenueRules.wishPay(g, venue, now) /
              math.max(1, VenueRules.guests(g, venue, now)),
          g,
        ),
        Venues.rooms,
      ]),
      VenueKind.stars => '+1',
      VenueKind.shards => '+1',
      VenueKind.tea => tr('Taps last +{0}% longer', [
        VenueRules.percentText(g, venue),
      ]),
      VenueKind.builds => tr('Built {0}% sooner', [
        ((1 - VenueRules.lodge(g)) * 100).round(),
      ]),
      VenueKind.music => tr('The town earns +{0}%', [
        VenueRules.percentText(g, venue),
      ]),
      _ => '+${VenueRules.percentText(g, venue)}%',
    };
    return Row(
      key: const Key('venue-gives'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IslandPic('props/${venue.icon}', height: 46),
        const SizedBox(width: 10),
        if (switch (venue.kind) {
              VenueKind.wish || VenueKind.guests => 'cur_dreamlight',
              VenueKind.stars => 'cur_star',
              VenueKind.shards => 'cur_shard',
              _ => null,
            }
            case final icon?) ...[
          GameIcon(icon, size: 22),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Txt(
            text,
            style: baloo(22, weight: 800, color: Palette.moonGold),
          ),
        ),
      ],
    );
  }
}

/// When the next wish or fresh buns are there to take.
class _NextIn extends ConsumerWidget {
  const _NextIn({required this.venue});

  final VenueDef venue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final left = g.venues.venue(venue.id).endMs - now.millisecondsSinceEpoch;
    final text = VenueRules.ready(g, venue, now)
        ? 'Ready! Tap it in town.'
        : tr('Next in {0}', [
            formatDuration(Duration(seconds: (left / 1000).ceil())),
          ]);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Txt(
        text,
        key: const Key('venue-next'),
        textAlign: TextAlign.center,
        style: baloo(16, weight: 700).tabular,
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
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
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
                      ),
                      Txt(
                        formatDuration(Duration(seconds: show.seconds)),
                        style: baloo(14, color: Palette.textDim),
                      ),
                      if (show.rare > 0)
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: Color(0xFFB98CFF),
                          semanticLabel: 'Brings a rare dream sooner',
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
