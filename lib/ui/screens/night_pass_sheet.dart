import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../config/night_pass.dart';
import '../../game/engine/launch.dart';
import '../../game/model/launch_state.dart';
import '../islands/island_art.dart';
import '../widgets/card_odds.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/fly.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';

/// The Night Pass: a path of 30 rewards to walk along, one tap to take
/// everything reached. Everybody walks it; the gifts are for those who
/// bought the season's pass.
class NightPassSheet extends ConsumerWidget {
  const NightPassSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const NightPassSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final p = g.launch.pass;
    if (p.season == 0) {
      return const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle('Night Pass', picture: IslandPic('menu_pass', height: 64)),
          Txt('It starts once the town is up and running.'),
        ],
      );
    }
    final reached = PassRules.reached(p);
    final all = reached >= NightPass.steps;
    final into = p.points - reached * NightPass.stepPoints;
    final left = Duration(
      milliseconds: PassRules.endMs(p) - c.now.millisecondsSinceEpoch,
    );
    final waiting = PassRules.waiting(g);
    final model = ref.watch(gameProvider);
    final price = model.products[NightPass.productId]?.price;
    return Column(
      key: const Key('pass-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetTitle(
          'Night Pass',
          picture: const IslandPic('menu_pass', height: 64),
          purse: Txt(
            tr('Ends in {0}', [formatLongDuration(left)]),
            key: const Key('pass-left'),
            style: baloo(14, color: Palette.textDim),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 6),
                Row(
                  children: [
                    Medal(
                      color: Palette.moonGold,
                      size: 44,
                      child: Txt(
                        '$reached',
                        textScaler: TextScaler.noScaling,
                        key: const Key('pass-step'),
                        style: baloo(19, weight: 800),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Txt(
                            all
                                ? 'Every step reached!'
                                : tr('{0} / {1} to step {2}', [
                                    into,
                                    NightPass.stepPoints,
                                    reached + 1,
                                  ]),
                            style: baloo(15, weight: 700),
                          ),
                          const SizedBox(height: 3),
                          SoftBar(
                            value: all ? 1 : into / NightPass.stepPoints,
                            height: 10,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _Track(pass: p),
                const SizedBox(height: 10),
                const Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 14,
                  runSpacing: 4,
                  children: [
                    _Earns(
                      'menu_missions',
                      'Daily mission',
                      NightPass.perDaily,
                    ),
                    _Earns('menu_chest', 'Weekly mission', NightPass.perWeekly),
                    _Earns(
                      'dream_boat',
                      'Dive, harvest, caravan',
                      NightPass.perIsland,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (!p.bought) _Offer(reached: reached),
              ],
            ),
          ),
        ),
        if (!p.bought)
          model.pendingProducts.contains(NightPass.productId)
              ? Txt('Waiting…', style: baloo(15, color: Palette.textDim))
              : PopButton(
                  key: const Key('buy-night_pass'),
                  minWidth: 220,
                  semanticLabel: tr('Buy {0} for {1}', [
                    tr('Night Pass'),
                    price ?? '…',
                  ]),
                  // No price from Play yet: the button waits.
                  onPressed: price == null
                      ? null
                      : () => c.buyProduct(NightPass.productId),
                  child: Txt(
                    price == null
                        ? 'Store unavailable'
                        : tr('Get the pass, {0}', [price]),
                  ),
                )
        else
          ClaimButton(
            key: const Key('pass-claim-all'),
            semanticLabel: 'Take every reward you have reached',
            stars: waiting.stars,
            shards: waiting.shards,
            onPressed: PassRules.ready(g) == 0 ? null : c.claimPass,
            child: Txt(
              PassRules.ready(g) == 0 ? 'Nothing to take yet' : 'Take all',
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// What the season's pass holds, before it is bought.
class _Offer extends ConsumerWidget {
  const _Offer({required this.reached});
  final int reached;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final all = NightPass.all;
    return Column(
      key: const Key('pass-offer'),
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 4,
          children: [
            for (final (icon, n) in [
              (const GameIcon('cur_star', size: 20), all.stars),
              (const GameIcon('cur_shard', size: 20), all.shards),
              (const Icon(Icons.style_rounded, size: 20), all.cards),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  icon,
                  const SizedBox(width: 4),
                  Txt('$n', style: baloo(18, weight: 800)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 4),
        Txt(
          reached > 0
              ? tr('All 30 gifts for this season. {0} are yours at once.', [
                  reached,
                ])
              : 'All 30 gifts for this season, one with every step.',
          textAlign: TextAlign.center,
          style: baloo(15, weight: 600),
        ),
        Txt(
          'One payment. It does not renew.',
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim),
        ),
        Txt(
          cardOdds(g),
          key: const Key('pass-odds'),
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

class _Earns extends StatelessWidget {
  const _Earns(this.picture, this.what, this.points);

  final String picture;
  final String what;
  final int points;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 26,
        height: 26,
        child: FittedBox(child: IslandPic(picture, height: 26)),
      ),
      const SizedBox(width: 5),
      Flexible(
        child: Txt(
          tr('{0} +{1}', [tr(what), points]),
          style: baloo(14, weight: 600),
        ),
      ),
    ],
  );
}

/// The steps in a row, opened at the one the player is on.
class _Track extends StatefulWidget {
  const _Track({required this.pass});
  final PassState pass;

  static const double tile = 96;

  @override
  State<_Track> createState() => _TrackState();
}

class _TrackState extends State<_Track> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: _Track.tile * (_first() - 1).clamp(0, 27).toDouble(),
  );

  /// The first step not taken yet, seen with the one before it.
  int _first() {
    for (var i = 1; i <= NightPass.steps; i++) {
      if (!widget.pass.taken.contains(i)) return i - 1;
    }
    return NightPass.steps;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: SizedBox(
      height: 178,
      child: ListView.builder(
        key: const Key('pass-track'),
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        itemExtent: _Track.tile,
        itemCount: NightPass.steps,
        itemBuilder: (_, i) => Column(
          children: [
            _Post(step: i + 1, pass: widget.pass),
            Expanded(
              child: _Gift(step: i + 1, pass: widget.pass),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The step's number on the line that joins them all.
class _Post extends StatelessWidget {
  const _Post({required this.step, required this.pass});
  final int step;
  final PassState pass;

  @override
  Widget build(BuildContext context) {
    final here = step <= PassRules.reached(pass);
    return SizedBox(
      height: 32,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              for (final on in [here, step < PassRules.reached(pass)])
                Expanded(
                  child: Container(
                    height: 6,
                    color: on ? Palette.moonGold : Palette.cardHigh,
                  ),
                ),
            ],
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 32),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: here ? Palette.moonGold : Palette.cardHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Txt(
              '$step',
              textAlign: TextAlign.center,
              style: baloo(
                15,
                weight: 800,
                color: here ? Palette.skyTop : Palette.textDim,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Gift extends ConsumerWidget {
  const _Gift({required this.step, required this.pass});
  final int step;
  final PassState pass;

  static String _picture(Reward r) => r.cards > 0
      ? 'menu_cards'
      : r.stars >= 15
      ? 'menu_stars_1'
      : r.stars > 0
      ? 'menu_stars_0'
      : 'menu_tree';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = NightPass.gift(step);
    final taken = pass.taken.contains(step);
    final ready = PassRules.canClaim(pass, step);
    final big = step % 5 == 0;
    final parts = [
      if (r.stars > 0) ('cur_star', '${r.stars}'),
      if (r.shards > 0) ('cur_shard', '${r.shards}'),
    ];
    return Semantics(
      button: ready,
      container: true,
      label: tr('Step {0}', [step]),
      child: GestureDetector(
        key: Key('pass-$step'),
        behavior: HitTestBehavior.opaque,
        onTap: !ready
            ? null
            : () {
                flyReward(context, stars: r.stars, shards: r.shards);
                ref.read(gameProvider.notifier).claimPass(step: step);
              },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
          child: Opacity(
            opacity: taken ? 0.55 : 1,
            child: TileCard(
              lit: ready,
              accent: big ? Palette.moonGold : const Color(0xFF8F7BFF),
              padding: const EdgeInsets.fromLTRB(3, 6, 3, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        FittedBox(
                          child: r.shards > 0 && r.cards == 0 && r.stars == 0
                              ? const GameIcon('cur_shard', size: 56)
                              : IslandPic(_picture(r), height: 64),
                        ),
                        if (taken) const DoneTick(),
                        if (!pass.bought && !taken)
                          const Align(
                            alignment: Alignment.topRight,
                            child: Icon(
                              Icons.lock_rounded,
                              size: 16,
                              color: Palette.textDim,
                            ),
                          ),
                      ],
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (icon, n) in parts) ...[
                          GameIcon(icon, size: 16),
                          const SizedBox(width: 2),
                          Txt(n, style: baloo(15, weight: 800)),
                          const SizedBox(width: 4),
                        ],
                        if (r.cards > 0) ...[
                          Icon(
                            Icons.style_rounded,
                            size: 16,
                            color: rarityColor(r.cardRarity),
                          ),
                          const SizedBox(width: 2),
                          Txt(
                            '${r.cards}',
                            style: baloo(
                              15,
                              weight: 800,
                              color: rarityColor(r.cardRarity),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
