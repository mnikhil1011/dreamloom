import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/offers.dart';
import '../home/calm.dart';
import '../screens/dialogs.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';
import 'get_sheet.dart';
import 'gifts.dart';

/// A price just out of reach (1.9.1): what is missing, and the ways to have
/// it now: gems for exactly that much, an ad, or a short wait.
class ShortSheet extends ConsumerStatefulWidget {
  const ShortSheet({
    super.key,
    required this.cost,
    required this.gems,
    this.what = '',
  });

  final double cost;

  /// The price is in gems, not in dreamlight.
  final bool gems;

  /// What it is for, already in the player's language.
  final String what;

  /// Opens from a [BuyButton]; [onBuy] completes the purchase.
  static Future<void> open(
    BuildContext context, {
    required double cost,
    required bool gems,
    String what = '',
    VoidCallback? onBuy,
  }) async {
    final ProviderContainer box;
    try {
      box = ProviderScope.containerOf(context, listen: false);
    } on StateError {
      return;
    }
    final g = box.read(gameProvider).game;
    // Luma is teaching: nothing is sold yet.
    if (g == null || Calm.learning(g)) return;
    final yes = await showGameDialog<bool>(
      context,
      (_) => ShortSheet(cost: cost, gems: gems, what: what),
    );
    if (yes ?? false) onBuy?.call();
  }

  @override
  ConsumerState<ShortSheet> createState() => _ShortSheetState();
}

class _ShortSheetState extends ConsumerState<ShortSheet> {
  void _done() {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _watch() async {
    if (await ref.read(gameProvider.notifier).fillWithAd(widget.cost) &&
        mounted) {
      _done();
    }
  }

  Future<void> _fill(int gems) async {
    final c = ref.read(gameProvider.notifier);
    if (gems > c.game.stars) return GetSheet.open(context);
    final ok = await confirmSpend(
      context,
      ref,
      what: tr('Get the missing dreamlight now.'),
      price: tr('{0} gems', [gems]),
      big: gems >= Balance.confirmStars,
    );
    if (ok && mounted && c.fillLight(widget.cost, agreed: gems)) _done();
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final have = widget.gems ? g.stars.toDouble() : g.dreamlight;
    final missing = widget.cost - have;
    final enough = missing <= 0;
    final income = Engine.stationRates(g, now, automatedOnly: true).income;
    final wait = income > 0 ? missing / income : double.infinity;
    final cost = widget.gems ? null : LightRules.shortGems(g, widget.cost, now);
    // Gems are short: the free ones. Dreamlight: an ad pays the rest when
    // only a little is missing, or brings what it can.
    final fills = !widget.gems && OfferRules.canFill(g, widget.cost, now);
    final gift = GiftView.of(g, now, widget.gems ? Gift.gems : Gift.light);
    String amount(double v) => widget.gems
        ? formatNumber(v.ceilToDouble())
        : Economy.format(v.ceilToDouble(), g);

    Widget line(String key, Widget child, VoidCallback? onTap, Color color) =>
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: PopButton(
            key: Key(key),
            minWidth: 240,
            maxWidth: 340,
            color: color,
            onPressed: onTap,
            child: child,
          ),
        );
    Widget words(String text) =>
        Txt(text, style: baloo(17, weight: 800, color: Palette.skyTop));

    return GameDialog(
      key: const Key('short-sheet'),
      title: enough ? 'Now you can!' : 'Almost there!',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.what.isNotEmpty)
            Txt(
              widget.what,
              textAlign: TextAlign.center,
              style: baloo(16, weight: 700),
            ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameIcon(widget.gems ? 'cur_star' : 'cur_dreamlight', size: 32),
              const SizedBox(width: 6),
              Flexible(
                child: Txt(
                  enough
                      ? amount(widget.cost)
                      : tr('Need {0} more', [amount(missing)]),
                  key: const Key('short-missing'),
                  style: baloo(20, weight: 800, color: Palette.moonGold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // A width of its own: an empty bar has none the dialog could ask.
          SizedBox(
            width: 260,
            child: SoftBar(value: have / widget.cost, height: 12),
          ),
          if (enough)
            line('short-buy', words('Buy it now'), _done, Palette.moonGold)
          else ...[
            if (cost != null)
              line(
                'short-gems',
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    words(tr('Finish with {0}', [formatNumber(cost * 1.0)])),
                    const SizedBox(width: 4),
                    const GameIcon('cur_star', size: 22),
                  ],
                ),
                () => unawaited(_fill(cost)),
                Palette.gem,
              ),
            if (widget.gems)
              line(
                'short-shop',
                words('Get gems'),
                () => unawaited(GetSheet.open(context)),
                Palette.gem,
              ),
            if (fills || gift.can)
              line(
                'short-ad',
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!g.removeAds) ...[
                      const Icon(
                        Icons.play_circle_fill_rounded,
                        size: 22,
                        color: Palette.skyTop,
                      ),
                      const SizedBox(width: 6),
                    ],
                    words(
                      fills
                          ? tr(
                              g.removeAds
                                  ? 'The rest for free'
                                  : 'Watch ad: the rest for free',
                            )
                          : widget.gems
                          ? '+${gift.title}'
                          : '${tr(g.removeAds ? 'Take it' : 'Watch ad')}: '
                                '${gift.title}',
                    ),
                  ],
                ),
                () => unawaited(fills ? _watch() : GiftView.take(c, gift.gift)),
                Palette.aurora[0],
              ),
            if (!widget.gems && wait.isFinite) ...[
              const SizedBox(height: 10),
              Txt(
                tr('Or wait {0}', [
                  formatDuration(
                    Duration(seconds: wait.clamp(1, 8640000).ceil()),
                  ),
                ]),
                key: const Key('short-wait'),
                style: baloo(15, weight: 600, color: Palette.textDim),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// How a [BuyButton] with [icon] helps when its price is out of reach; null
/// for money that no gem buys (the islands', an event's).
bool? shortKind(String icon) => switch (icon) {
  'cur_dreamlight' => false,
  'cur_star' => true,
  _ => null,
};
