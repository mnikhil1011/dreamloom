import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/growth.dart';
import '../../config/offers.dart';
import '../../config/stations.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/offers.dart';
import '../../game/model/game_state.dart';
import '../islands/island_art.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';

/// What an ad can be watched for whenever the player likes (1.9.1). Always
/// their own choice, always with what it gives on it.
enum Gift { light, boost, gems, builder, rush, cards }

/// What a [Gift] is worth right now, and whether it can be had.
@immutable
class GiftView {
  const GiftView(this.gift, this.title, this.line, this.picture, this.can);

  final Gift gift;

  /// Already in the player's language.
  final String title;
  final String line;
  final String picture;
  final bool can;

  /// The builder's job an ad helps most: the one with the longest wait.
  static BuildJob? job(GameState g, DateTime now) {
    BuildJob? best;
    for (final j in g.growth.jobs) {
      if (GrowthRules.canCut(g, j.id, now) &&
          (best == null ||
              GrowthRules.left(j, now) > GrowthRules.left(best, now))) {
        best = j;
      }
    }
    return best;
  }

  /// The slowest building, if it can be hurried.
  static StationId? slow(GameState g, DateTime now) {
    final id = Engine.stationRates(TapRules.still(g), now).bottleneck;
    return OfferRules.canRush(g, id, now) ? id : null;
  }

  static List<GiftView> all(GameState g, DateTime now) => [
    for (final k in Gift.values)
      // Helper cards come into the game on day 3.
      if (k != Gift.cards || Engine.chestHasCards(g, now)) of(g, now, k),
  ];

  static GiftView of(GameState g, DateTime now, Gift gift) {
    // The last ad of this sitting was watched: a break first.
    final rest = OfferRules.enough(g, now);
    String line(int left, String soon) => left <= 0
        ? tr(soon)
        : rest
        ? tr('Back after a break')
        : tr('{0} left today', [left]);
    // What the day still holds: after a break it can be had again.
    int left(AdPlacement kind) => OfferRules.owed(g, now, kind);
    switch (gift) {
      case Gift.light:
        final n = left(AdPlacement.lightGift);
        final minutes = Offers.gifts[AdPlacement.lightGift]!['minutes']!;
        return GiftView(
          gift,
          '+${Economy.format(OfferRules.income(g, minutes, now), g)}',
          n > 0 && !rest
              ? tr('Dreamlight, {0} left', [n])
              : line(n, 'More tomorrow'),
          'menu_dawn',
          OfferRules.canAsk(g, AdPlacement.lightGift, now),
        );
      case Gift.boost:
        final n = OfferRules.boostsLeft(g, now);
        final fits = Engine.canAddBoost(g, now);
        return GiftView(
          gift,
          tr('2x for {0} h', [
            Engine.boostHoursFor(g, Balance.boostHours).round(),
          ]),
          fits ? line(n, 'More tomorrow') : tr('Boost is full'),
          'menu_boost',
          fits && n > 0 && !rest,
        );
      case Gift.gems:
        final n = Engine.freeStarAdsLeft(g, now);
        return GiftView(
          gift,
          tr('{0} gems', [Balance.freeStarsPerAd]),
          line(n, 'More tomorrow'),
          'menu_film',
          n > 0 && !rest,
        );
      case Gift.builder:
        final j = job(g, now);
        final ends =
            j != null &&
            GrowthRules.left(j, now).inSeconds <= Builders.adSeconds;
        return GiftView(
          gift,
          tr('Faster builder'),
          j == null
              ? tr(
                  g.growth.jobs.isEmpty
                      ? 'Nobody is building'
                      : 'More tomorrow',
                )
              : rest
              ? tr('Back after a break')
              : ends
              ? tr('Finish now!')
              : tr('{0} min less', [(Builders.adSeconds / 60).round()]),
          'menu_build',
          j != null && !rest,
        );
      case Gift.rush:
        final id = slow(g, now);
        final mult = Pipeline.skillMultiplier(g);
        return GiftView(
          gift,
          tr('Slowest building x{0}', [mult.round()]),
          id == null
              ? tr(rest ? 'Back after a break' : 'Back soon')
              : tr('For {0} min', [(Pipeline.skillSeconds(g) / 60).round()]),
          'menu_upgrade',
          id != null,
        );
      case Gift.cards:
        final n = left(AdPlacement.cardGift);
        return GiftView(
          gift,
          tr('{0} helper cards', [
            Offers.gifts[AdPlacement.cardGift]!['cards']!.round(),
          ]),
          line(n, 'More tomorrow'),
          'menu_cards',
          OfferRules.canAsk(g, AdPlacement.cardGift, now),
        );
    }
  }

  AdPlacement get placement => switch (gift) {
    Gift.light => AdPlacement.lightGift,
    Gift.boost => AdPlacement.boost,
    Gift.gems => AdPlacement.freeStars,
    Gift.builder => AdPlacement.buildCut,
    Gift.rush => AdPlacement.rush,
    Gift.cards => AdPlacement.cardGift,
  };

  static Future<void> take(GameController c, Gift gift) async {
    final g = c.game;
    switch (gift) {
      case Gift.light:
        await c.askGift(AdPlacement.lightGift);
      case Gift.boost:
        await c.boostWithAd();
      case Gift.gems:
        await c.freeStarsWithAd();
      case Gift.builder:
        final j = job(g, c.now);
        if (j != null) await c.cutBuildWithAd(j.id);
      case Gift.rush:
        final id = slow(g, c.now);
        if (id != null) await c.rush(id);
      case Gift.cards:
        await c.askGift(AdPlacement.cardGift);
    }
  }
}

/// A film sign and "Watch ad"; with Remove ads, just "Take it".
class WatchLabel extends StatelessWidget {
  const WatchLabel({super.key, required this.free, this.text = 'Watch ad'});

  final bool free;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (!free) ...[
        const Icon(Icons.play_circle_fill_rounded, size: 20),
        const SizedBox(width: 5),
      ],
      Txt(free && text == 'Watch ad' ? 'Take it' : text),
    ],
  );
}

/// One gift as a card with its button.
class GiftTile extends ConsumerWidget {
  const GiftTile(this.gift, {super.key});

  final Gift gift;

  /// The keys the shop's two old ones had, and theirs alike.
  static String id(Gift g) => switch (g) {
    Gift.boost => 'boost-ad',
    Gift.gems => 'stars-ad',
    _ => '${g.name}-ad',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final v = GiftView.of(g, c.now, gift);
    return PicTile(
      key: Key(id(gift)),
      picture: IslandPic(v.picture, height: 84),
      height: 84,
      name: v.title,
      line: v.line,
      accent: Palette.aurora[0],
      lit: v.can,
      button: PopButton(
        key: Key('${id(gift)}-go'),
        color: Palette.aurora[0],
        semanticLabel: '${v.title}: ${v.line}',
        onPressed: v.can ? () => unawaited(GiftView.take(c, gift)) : null,
        child: WatchLabel(free: g.removeAds),
      ),
    );
  }
}

/// All gifts, in the Shop and on their own page.
class GiftGrid extends ConsumerWidget {
  const GiftGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(
      gameProvider.select(
        (m) =>
            Engine.chestHasCards(m.game!, ref.read(gameProvider.notifier).now),
      ),
    );
    return TileGrid(
      children: [
        for (final k in Gift.values)
          if (k != Gift.cards || cards) GiftTile(k),
      ],
    );
  }
}

/// The page behind the "Gifts" button on the map.
class GiftsSheet extends StatelessWidget {
  const GiftsSheet({super.key});

  static const pics = [
    ('menu_dawn', 84.0),
    ('menu_boost', 84.0),
    ('menu_film', 84.0),
    ('menu_build', 84.0),
    ('menu_upgrade', 84.0),
    ('menu_cards', 84.0),
  ];

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const GiftsSheet());

  @override
  Widget build(BuildContext context) => const Column(
    key: Key('gifts-sheet'),
    mainAxisSize: MainAxisSize.min,
    children: [
      SheetTitle('Free gifts'),
      Flexible(
        child: SingleChildScrollView(
          child: Column(children: [GiftGrid(), SizedBox(height: 12)]),
        ),
      ),
    ],
  );
}
