import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/balance.dart';
import '../../../config/content.dart';
import '../../../config/islands.dart';
import '../../../config/night_pass.dart';
import '../../../config/packs.dart';
import '../../../core/number_format.dart';
import '../../../game/model/game_state.dart';
import '../../../game/engine/economy.dart';
import '../../../game/engine/engine.dart';
import '../../../game/engine/launch.dart';
import '../../islands/island_art.dart';
import '../../islands/pack_look.dart';
import '../../islands/island_parts.dart' show Purse;
import '../../shop/get_sheet.dart';
import '../../shop/gifts.dart';
import '../../widgets/card_odds.dart';
import '../../widgets/common.dart';
import '../../widgets/prices_note.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../dialogs.dart';
import '../night_pass_sheet.dart';
import 'upgrades_tab.dart' show tabPadding;

class ShopTab extends ConsumerStatefulWidget {
  const ShopTab({super.key});

  /// How long prices may take before the shop says the store is
  /// unavailable (offline, or no Play Store).
  static const Duration storeTimeout = GetSheet.storeTimeout;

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

  /// The Night Pass, first of all (1.9.1): what it is, in a glance.
  Widget _passBanner(GameState g, String Function(String) price) {
    final now = ref.read(gameProvider.notifier).now;
    final offers = PassRules.offers(g, now);
    final next = PassRules.sellsNext(g, now);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TileCard(
        key: const Key('product-night_pass'),
        lit: true,
        accent: const Color(0xFF8F7BFF),
        child: ShortWords(
          max: 1.25,
          child: Row(
            children: [
              // With large text the words need its room.
              if (MediaQuery.textScalerOf(context).scale(14) < 17) ...[
                const IslandPic('menu_pass', height: 84),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt('Night Pass', style: baloo(18, weight: 800)),
                    Txt(
                      next
                          ? 'For the next season'
                          : offers.contains(NightPass.productId)
                          ? '30 gifts in 30 days'
                          : 'Midnight: more gifts',
                      style: baloo(15, weight: 700, color: Palette.moonGold),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PopButton(
                key: const Key('see-night_pass'),
                semanticLabel: offers.isEmpty
                    ? tr('Look at {0}', [tr('Night Pass')])
                    : tr('Look at {0}, {1}', [
                        tr('Night Pass'),
                        price(offers.first),
                      ]),
                onPressed: () => NightPassSheet.open(context),
                child: Txt(
                  offers.isNotEmpty
                      ? price(offers.first)
                      : next
                      ? 'Paid'
                      : 'Owned',
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    final storeDown =
        (_timedOut || model.storeDown) &&
        model.products.isEmpty &&
        !StorePrice.planned(model);
    String price(String id) =>
        StorePrice.of(model, id) ?? (storeDown ? '—' : '…');
    final pending = model.pendingProducts;

    Widget product(
      String id,
      String title,
      String picture, {
      String? detail,
      bool owned = false,
      bool best = false,
      Color accent = Palette.moonGold,
    }) => PicTile(
      key: Key('product-$id'),
      picture: IslandPic(picture, height: 92),
      height: 92,
      name: title,
      line: detail,
      accent: accent,
      lit: best,
      tag: best ? 'Best value' : null,
      button: owned
          ? Txt('Owned', style: baloo(16, weight: 800, color: Palette.moonGold))
          : pending.contains(id)
          ? Txt('Waiting…', style: baloo(14, color: Palette.textDim))
          : PopButton(
              key: Key('buy-$id'),
              semanticLabel: tr('Buy {0} for {1}', [title, price(id)]),
              // No price from Play yet: the button waits, so the price
              // always shows before a purchase.
              onPressed: StorePrice.ready(model, id)
                  ? () => c.buyProduct(id)
                  : null,
              child: Txt(price(id)),
            ),
    );

    Widget spend(
      String key,
      String title,
      String detail,
      String picture,
      VoidCallback? onPressed, {
      Widget? button,
      int? stars,
      bool full = false,
      String fullText = 'Full',
      Color accent = const Color(0xFF6FB8FF),
    }) => PicTile(
      key: Key(key),
      picture: IslandPic(picture, height: 84),
      height: 84,
      name: title,
      line: detail,
      accent: accent,
      button: stars != null
          ? BuyButton(
              key: Key('$key-go'),
              label: '',
              semanticLabel: title,
              cost: stars.toDouble(),
              have: g.stars.toDouble(),
              format: (v) => formatNumber(v),
              icon: 'cur_star',
              lockedText: full ? fullText : null,
              onBuy: onPressed ?? () {},
            )
          : PopButton(
              key: Key('$key-go'),
              semanticLabel: title,
              onPressed: onPressed,
              child: button ?? const SizedBox.shrink(),
            ),
    );

    final canBoost = Engine.canAddBoost(g, now);
    String fmt(double v) => Economy.format(v, g);

    return ListView(
      key: const Key('shop-list'),
      padding: tabPadding(context),
      children: [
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
        if (StorePrice.planned(model)) const TestPricesNote(),
        const TileHeading('Free'),
        const GiftGrid(),
        if (Engine.starterPackOffered(g, now))
          _StarterPack(
            price: price('starter_pack'),
            left: Duration(
              milliseconds:
                  g.starterPackDeadlineMs! - now.millisecondsSinceEpoch,
            ),
            pending: pending.contains('starter_pack'),
            onBuy: StorePrice.ready(model, 'starter_pack')
                ? () => c.buyProduct('starter_pack')
                : null,
          ),
        for (final id in IslandId.values)
          if (LaunchRules.packOffered(g, id, now))
            _IslandPack(
              id: id,
              money: LaunchRules.packMoney(g, id),
              price: price(IslandPacks.ids[id]!),
              left: Duration(
                milliseconds:
                    g.launch.packUntil[id]! - now.millisecondsSinceEpoch,
              ),
              pending: pending.contains(IslandPacks.ids[id]),
              onBuy: StorePrice.ready(model, IslandPacks.ids[id]!)
                  ? () => c.buyProduct(IslandPacks.ids[id]!)
                  : null,
            ),
        if (MarketRules.stalls(g, now) case final stalls
            when stalls.isNotEmpty) ...[
          const TileHeading('Dream Market, only today'),
          TileGrid(
            children: [
              for (final d in stalls)
                PicTile(
                  key: Key('market-${d.id}'),
                  picture: IslandPic(d.picture, height: 84),
                  height: 84,
                  name: d.name,
                  accent: Palette.moonGold,
                  lit:
                      !MarketRules.taken(g, d, now) &&
                      g.dreamlight >= MarketRules.price(g, d),
                  button: BuyButton(
                    key: Key('market-buy-${d.id}'),
                    label: '',
                    semanticLabel: d.name,
                    cost: MarketRules.price(g, d),
                    have: g.dreamlight,
                    format: fmt,
                    lockedText: MarketRules.taken(g, d, now) ? 'Yours!' : null,
                    onBuy: () => c.buyAtMarket(d),
                  ),
                ),
            ],
          ),
        ],
        // Opens the pass itself: all its gifts are seen, and the odds of
        // its cards, before it is bought there.
        if (PassRules.running(g)) _passBanner(g, price),
        TileHeading(
          'Gems',
          trailing: Purse(
            items: [('cur_star', formatNumber(g.stars.toDouble()))],
          ),
        ),
        // The card about it is far up by now.
        if (storeDown) const PricesNote(),
        GemPacks(down: storeDown),
        const TileHeading('Dreamlight for gems'),
        const LightBags(),
        const TileHeading('Treasures'),
        TileGrid(
          children: [
            spend(
              'boost-stars',
              tr('2x for {0} h', [Balance.boostHours.toInt()]),
              canBoost
                  ? tr('Stacks to {0} h', [Balance.boostMaxHours.toInt()])
                  : 'Boost is full',
              'menu_boost',
              () async {
                if (await confirmSpend(
                  context,
                  ref,
                  what: tr('2x boost for {0} hours', [
                    Balance.boostHours.toInt(),
                  ]),
                  price: tr('{0} gems', [Balance.boostStarCost]),
                  big: Balance.boostStarCost >= Balance.confirmStars,
                )) {
                  c.boostWithStars();
                }
              },
              stars: Balance.boostStarCost,
              full: !canBoost,
            ),
            product(
              'golden_loom',
              'Golden loom',
              'menu_loom',
              detail: '2x income, forever',
              owned: g.goldenLoom,
            ),
          ],
        ),
        _DreamJarCard(
          price: price(DreamJar.productId),
          loaded: StorePrice.ready(model, DreamJar.productId),
          pending: pending.contains(DreamJar.productId),
        ),
        const SizedBox(height: 8),
        TileGrid(
          children: [
            product(
              'remove_ads',
              'Remove ads',
              'menu_noads',
              detail: 'Ad rewards at once',
              owned: g.removeAds,
              accent: const Color(0xFFFF9F6B),
            ),
            const SizedBox(),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            key: const Key('restore'),
            onPressed: c.restorePurchases,
            child: Txt('Restore purchases', style: baloo(14)),
          ),
        ),
      ],
    );
  }
}

/// The one offer with an end: a banner at the top while it lasts.
class _StarterPack extends StatelessWidget {
  const _StarterPack({
    required this.price,
    required this.left,
    required this.pending,
    required this.onBuy,
  });

  final String price;
  final Duration left;
  final bool pending;
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) => TileCard(
    key: const Key('product-starter_pack'),
    lit: true,
    child: ShortWords(
      max: 1.25,
      child: Row(
        children: [
          const IslandPic('menu_gift', height: 84),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt('Starter pack', style: baloo(18, weight: 800)),
                Txt(
                  tr('{0} gems + 2x for {1} h', [
                    Balance.starterPackStars,
                    Balance.starterPackBoostHours.toInt(),
                  ]),
                  style: baloo(15, weight: 700, color: Palette.moonGold),
                ),
                Txt(
                  tr('Ends in {0}', [formatDuration(left)]),
                  style: baloo(14, color: Palette.textDim),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (pending)
            Txt('Waiting…', style: baloo(14, color: Palette.textDim))
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // What its gems and hours of 2x cost one by one.
                if (price.startsWith('₹'))
                  Txt(
                    '₹399',
                    key: const Key('starter-worth'),
                    semanticsLabel: tr('Worth {0}', ['₹399']),
                    style: baloo(
                      16,
                      weight: 700,
                      color: Palette.textDim,
                    ).copyWith(decoration: TextDecoration.lineThrough),
                  )
                else
                  Txt(
                    '4x value',
                    key: const Key('starter-worth'),
                    style: baloo(14, weight: 700, color: Palette.moonGold),
                  ),
                PopButton(
                  key: const Key('buy-starter_pack'),
                  semanticLabel: tr('Buy {0} for {1}', [
                    tr('Starter pack'),
                    price,
                  ]),
                  onPressed: onBuy,
                  child: Txt(price),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

/// What an island's pack holds, for the two days after the first arrival.
class _IslandPack extends StatelessWidget {
  const _IslandPack({
    required this.id,
    required this.money,
    required this.price,
    required this.left,
    required this.pending,
    required this.onBuy,
  });

  final IslandId id;
  final double money;
  final String price;
  final Duration left;
  final bool pending;
  final VoidCallback? onBuy;

  static const _art = {
    IslandId.sleepsea: ('dream_boat', 'cur_deepglow'),
    IslandId.stargarden: ('ondo', 'cur_stardust'),
    IslandId.dunes: ('dune_caravan', 'cur_glimmer'),
  };

  @override
  Widget build(BuildContext context) {
    final (picture, coin) = _art[id]!;
    final product = IslandPacks.ids[id]!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TileCard(
        key: Key('product-$product'),
        lit: true,
        accent: Color(Islands.of(id).color),
        child: ShortWords(
          max: 1.25,
          child: Row(
            children: [
              SizedBox(
                width: 92,
                height: 92,
                child: FittedBox(
                  child: PackLook.preview(id, IslandPic(picture, height: 92)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(
                      IslandPacks.names[id]!,
                      style: baloo(18, weight: 800, height: 1.15),
                    ),
                    Row(
                      children: [
                        GameIcon(coin, size: 18),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Txt(
                            tr('{0} + 2x for {1}\u00a0h', [
                              formatNumber(money),
                              IslandPacks.boostHours.toInt(),
                            ]),
                            style: baloo(
                              15,
                              weight: 700,
                              color: Palette.moonGold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Txt(
                      IslandPacks.looks[id]!,
                      style: baloo(14, weight: 600, height: 1.2),
                    ),
                    Txt(
                      tr('Ends in {0}', [formatDuration(left)]),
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
                  key: Key('buy-$product'),
                  semanticLabel: tr('Buy {0} for {1}', [
                    tr(IslandPacks.names[id]!),
                    price,
                  ]),
                  onPressed: onBuy,
                  child: Txt(price),
                ),
            ],
          ),
        ),
      ),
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

/// The dream jar: fills with gems as you play; full, it can be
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
    final odds = cardOdds(g);
    return GlowCard(
      key: const Key('dream-jar'),
      glow: canOpen ? Palette.moonGold : null,
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 74,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // The stars inside rise with the fill.
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 6,
                  child: Container(
                    height: 54 * fill,
                    decoration: BoxDecoration(
                      color: Palette.moonGold.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const Positioned.fill(child: GameIcon('dream_jar', size: 74)),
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
                  tr('{0} / {1} gems inside{2}', [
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
                Txt(
                  canOpen
                      ? 'Open it for every gem inside plus 1 rare helper card.'
                      : 'It fills while you play. Open it when it is full.',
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
              child: canOpen ? Txt(price) : Txt('${(fill * 100).floor()}%'),
            ),
        ],
      ),
    );
  }
}
