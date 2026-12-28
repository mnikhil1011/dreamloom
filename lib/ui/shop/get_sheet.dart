import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../config/planned_prices.dart';
import '../../config/test_tools.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../islands/island_art.dart';
import '../islands/island_parts.dart' show Purse;
import '../screens/dialogs.dart';
import '../widgets/common.dart';
import '../widgets/prices_note.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'gifts.dart';

/// What a product costs and whether its button works.
abstract final class StorePrice {
  /// A test build has no store: it shows the planned prices, and a tap says
  /// that nothing is sold yet.
  static bool planned(AppModel m) => TestTools.enabled && m.products.isEmpty;

  static String? of(AppModel m, String id) =>
      m.products[id]?.price ?? (planned(m) ? PlannedPrices.rupees[id] : null);

  static bool ready(AppModel m, String id) =>
      m.products.containsKey(id) || planned(m);
}

/// The six gem packs, for real money.
class GemPacks extends ConsumerWidget {
  const GemPacks({super.key, this.down = false});

  /// The store sent nothing for a while: no price will come.
  final bool down;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(gameProvider);
    final c = ref.read(gameProvider.notifier);
    return TileGrid(
      children: [
        for (final (i, e) in Balance.starPacks.entries.indexed)
          _pack(m, c, i, e.key, e.value),
      ],
    );
  }

  Widget _pack(AppModel m, GameController c, int i, String id, int gems) {
    final title = tr('{0} gems', [formatCount(gems)]);
    final price = StorePrice.of(m, id) ?? (down || m.storeDown ? '—' : '…');
    // The most gems for the money.
    final best = i == Balance.starPacks.length - 1;
    return PicTile(
      key: Key('product-$id'),
      picture: IslandPic('menu_gems_$i', height: 92),
      height: 92,
      name: title,
      accent: const Color(0xFFB98CFF),
      lit: best,
      tag: best ? 'Best value' : null,
      button: m.pendingProducts.contains(id)
          ? Txt('Waiting…', style: baloo(14, color: Palette.textDim))
          : PopButton(
              key: Key('buy-$id'),
              semanticLabel: tr('Buy {0} for {1}', [title, price]),
              // No price from Play yet: the button waits, so the price
              // always shows before a purchase.
              onPressed: StorePrice.ready(m, id)
                  ? () => unawaited(c.buyProduct(id))
                  : null,
              child: Txt(price),
            ),
    );
  }
}

/// Dreamlight for gems: an hour of it, eight, a day.
class LightBags extends ConsumerWidget {
  const LightBags({super.key});

  static const _pictures = ['menu_chest', 'menu_warp', 'menu_dawn'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    return TileGrid(
      children: [
        for (var i = 0; i < LightRules.bags.length; i++)
          PicTile(
            key: Key('bag-$i'),
            picture: IslandPic(_pictures[i], height: 84),
            height: 84,
            name: '+${Economy.format(LightRules.bag(g, i, c.now), g)}',
            line: tr('{0} h of dreamlight', [LightRules.bags[i].round()]),
            accent: Palette.moonGold,
            button: BuyButton(
              key: Key('bag-$i-go'),
              label: '',
              semanticLabel: tr('{0} h of dreamlight', [
                LightRules.bags[i].round(),
              ]),
              cost: LightRules.bagGems(i).toDouble(),
              have: g.stars.toDouble(),
              format: formatNumber,
              icon: 'cur_star',
              onBuy: () => unawaited(_buy(context, ref, i)),
            ),
          ),
      ],
    );
  }

  Future<void> _buy(BuildContext context, WidgetRef ref, int i) async {
    final c = ref.read(gameProvider.notifier);
    final g = ref.read(gameProvider).game!;
    final gems = LightRules.bagGems(i);
    final light = LightRules.bag(g, i, c.now);
    if (await confirmSpend(
      context,
      ref,
      what: tr('+{0} dreamlight now.', [Economy.format(light, g)]),
      price: tr('{0} gems', [gems]),
      big: gems >= Balance.confirmStars,
    )) {
      c.buyLightBag(i, shown: light);
    }
  }
}

/// Gems, and dreamlight for gems, from anywhere (1.9.1): the + in the top
/// bar and every button that is short of gems open it over the place the
/// player is at.
class GetSheet extends ConsumerStatefulWidget {
  const GetSheet({super.key, this.light = false});

  /// Dreamlight is wanted: its bags come first.
  final bool light;

  /// How long prices may take before the store counts as away.
  static const Duration storeTimeout = Duration(seconds: 8);

  static Future<void> open(BuildContext context, {bool light = false}) =>
      showGameSheet<void>(context, (_) => GetSheet(light: light));

  @override
  ConsumerState<GetSheet> createState() => _GetSheetState();
}

class _GetSheetState extends ConsumerState<GetSheet> {
  bool _late = false;
  late final Timer _wait = Timer(GetSheet.storeTimeout, () {
    if (mounted) setState(() => _late = true);
  });

  @override
  void initState() {
    super.initState();
    _wait;
  }

  @override
  void dispose() {
    _wait.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = ref.watch(gameProvider);
    final down =
        (_late || m.storeDown) && m.products.isEmpty && !StorePrice.planned(m);
    final g = m.game!;
    return Column(
      key: const Key('get-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(
          widget.light ? 'Dreamlight' : 'Gems',
          purse: Purse(items: [('cur_star', formatNumber(g.stars.toDouble()))]),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              if (widget.light) ...[
                const LightBags(),
                const TileHeading('Gems'),
              ],
              if (StorePrice.planned(m))
                const TestPricesNote()
              else if (down)
                const PricesNote(),
              GemPacks(down: down),
              const TileHeading('Free'),
              const TileGrid(children: [GiftTile(Gift.gems), SizedBox()]),
              if (!widget.light) ...[
                const TileHeading('Dreamlight for gems'),
                const LightBags(),
              ],
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }
}

/// Test builds only: why the prices do nothing yet.
class TestPricesNote extends StatelessWidget {
  const TestPricesNote({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    key: const Key('test-prices'),
    padding: const EdgeInsets.only(bottom: 8),
    child: Txt(
      'Test build: planned prices. Buying starts on the Play Store.',
      textAlign: TextAlign.center,
      style: baloo(14, weight: 700, color: Palette.moonGold),
    ),
  );
}
