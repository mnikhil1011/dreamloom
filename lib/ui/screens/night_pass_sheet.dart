import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../config/night_pass.dart';
import '../../config/towns.dart';
import '../../config/offers.dart';
import '../../game/engine/launch.dart';
import '../../game/engine/offers.dart';
import '../../game/model/launch_state.dart';
import '../islands/island_art.dart';
import '../widgets/card_odds.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/fly.dart';
import '../widgets/tiles.dart';
import '../shop/get_sheet.dart';
import '../shop/gifts.dart';
import '../widgets/prices_note.dart';
import '../widgets/txt.dart';

/// The Night Pass: a path of 30 rewards to walk along, one tap to take
/// everything reached. Everybody walks it; the first row of gifts is for
/// the season's Night Pass, the second for the Midnight Pass.
class NightPassSheet extends ConsumerWidget {
  const NightPassSheet({super.key});

  /// Its pictures, loaded before it opens (home_screen.dart).
  static const List<(String, double)> pics = [
    ('menu_pass', 62),
    ('menu_pass', 42),
    ('menu_cards', 64),
    ('menu_gems_0', 64),
    ('menu_gems_1', 64),
    ('menu_gems_3', 42),
    ('menu_missions', 26),
    ('menu_chest', 26),
    ('dream_boat', 26),
  ];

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
    return Column(
      key: const Key('pass-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Night Pass'),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _Hero(
                    reached: reached,
                    into: into,
                    all: all,
                    left: left,
                  ),
                ),
                const SizedBox(height: 10),
                _Track(pass: p),
                const SizedBox(height: 10),
                if (OfferRules.canPass(g, c.now)) ...[
                  PopButton(
                    key: const Key('pass-ad'),
                    maxWidth: 320,
                    color: Palette.aurora[0],
                    onPressed: () => unawaited(c.passPointsWithAd()),
                    child: WatchLabel(
                      free: g.removeAds,
                      text: tr(
                        g.removeAds
                            ? '+{0} points, free'
                            : 'Watch ad: +{0} points',
                        [Offers.passPoints],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (PassRules.offers(g, c.now).isNotEmpty)
                  _Offers(pass: p, left: left)
                else if (PassRules.sellsNext(g, c.now))
                  _NextPaid(left),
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
              ],
            ),
          ),
        ),
        if (p.bought)
          ClaimButton(
            key: const Key('pass-claim-all'),
            semanticLabel: 'Take every reward you have reached',
            stars: waiting.stars,
            shards: waiting.shards,
            onPressed: PassRules.ready(g) == 0
                ? null
                : () {
                    final got = c.claimPass();
                    if (got.isEmpty) return;
                    unawaited(
                      showGameDialog<void>(context, (_) => _GotCards(got)),
                    );
                  },
            child: Txt(
              PassRules.ready(g) == 0 ? 'Nothing to take yet' : 'Take all',
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// Once when a season begins, and once near its end for whoever has the
/// pass: one glance, and away with a tap.
class PassCardDialog extends ConsumerWidget {
  const PassCardDialog({super.key, required this.hint});

  final String hint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final p = g.launch.pass;
    final ends = hint.startsWith('pass-end');
    return GameDialog(
      key: const Key('pass-card'),
      title: 'Night Pass',
      centreActions: true,
      onClose: () => c.markHint(hint),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IslandPic('menu_pass', height: 96),
          const SizedBox(height: 8),
          Txt(
            ends
                ? tr('{0} left', [
                    formatLongDuration(
                      Duration(
                        milliseconds:
                            PassRules.endMs(p) - c.now.millisecondsSinceEpoch,
                      ),
                    ),
                  ])
                : '30 gifts in 30 days',
            textAlign: TextAlign.center,
            style: baloo(20, weight: 800, color: Palette.moonGold),
          ),
          if (ends)
            Txt(
              tr('{0} more gifts to reach', [
                NightPass.steps - PassRules.reached(p),
              ]),
              textAlign: TextAlign.center,
              style: baloo(16, weight: 700),
            ),
        ],
      ),
      actions: [
        PopButton(
          key: const Key('pass-card-see'),
          onPressed: () {
            final nav = Navigator.of(context)..pop();
            c.markHint(hint);
            unawaited(NightPassSheet.open(nav.context));
          },
          child: const Txt('See the gifts'),
        ),
      ],
    );
  }
}

/// The night the pass is about: the ticket under the moon, how long it
/// lasts, and the way to the next gift.
class _Hero extends StatelessWidget {
  const _Hero({
    required this.reached,
    required this.into,
    required this.all,
    required this.left,
  });

  final int reached;
  final int into;
  final bool all;
  final Duration left;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.textScalerOf(context).scale(14) > 20;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A5AA8), Color(0xFF6A47A8), Color(0xFFA24C86)],
        ),
        border: Border.all(color: const Color(0x99FFEBB5), width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x55100830), blurRadius: 12)],
      ),
      child: CustomPaint(
        painter: const _NightSky(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
          child: Row(
            children: [
              if (!narrow) ...[
                const IslandPic('menu_pass', height: 62),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Txt(
                          tr('Step {0}', [reached]),
                          key: const Key('pass-step'),
                          style: baloo(23, weight: 800, height: 1.1),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          decoration: BoxDecoration(
                            color: const Color(0x73170E3D),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Txt(
                            tr('Ends in {0}', [formatLongDuration(left)]),
                            key: const Key('pass-left'),
                            style: baloo(14, weight: 700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SoftBar(
                      value: all ? 1 : into / NightPass.stepPoints,
                      height: 14,
                    ),
                    const SizedBox(height: 4),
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stars and a hill line behind the hero.
class _NightSky extends CustomPainter {
  const _NightSky();

  @override
  void paint(Canvas canvas, Size size) {
    final star = Paint();
    for (var i = 0; i < 22; i++) {
      final x = ((i * 0.381966) % 1) * size.width;
      final y = ((i * 0.27 + 0.08) % 0.8) * size.height;
      star.color = Color.fromRGBO(255, 243, 214, 0.25 + (i % 4) * 0.13);
      canvas.drawCircle(Offset(x, y), 0.8 + (i % 3) * 0.5, star);
    }
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, h)
        ..lineTo(0, h * 0.84)
        ..quadraticBezierTo(w * 0.25, h * 0.66, w * 0.5, h * 0.84)
        ..quadraticBezierTo(w * 0.78, h * 1.0, w, h * 0.74)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = const Color(0x33170E3D),
    );
  }

  @override
  bool shouldRepaint(_NightSky old) => false;
}

/// Paid ahead: when it begins.
class _NextPaid extends StatelessWidget {
  const _NextPaid(this.left);
  final Duration left;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Txt(
      tr('Your next Midnight Pass is paid. It begins in {0}.', [
        formatLongDuration(left),
      ]),
      key: const Key('pass-next-paid'),
      textAlign: TextAlign.center,
      style: baloo(15, weight: 700),
    ),
  );
}

/// Every card "Take all" brought, the best first.
class _GotCards extends StatelessWidget {
  const _GotCards(this.cards);
  final List<GotCard> cards;

  @override
  Widget build(BuildContext context) => GameDialog(
    key: const Key('got-cards'),
    title: 'Your new cards',
    centreActions: true,
    content: Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final got in cards)
          if (Towns.loomById[got.id] case final def?)
            Container(
              key: Key('got-${got.id}-${got.rarity.name}'),
              width: 104,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Palette.cardHigh,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: rarityColor(got.rarity), width: 2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HelperPortrait(color: Color(def.color), size: 60),
                  Txt(
                    def.helperName,
                    textAlign: TextAlign.center,
                    style: baloo(15, weight: 800, height: 1.2),
                  ),
                  Txt(
                    got.count > 1
                        ? tr('{0} x{1}', [
                            tr(rarityName(got.rarity)),
                            got.count,
                          ])
                        : rarityName(got.rarity),
                    textAlign: TextAlign.center,
                    style: baloo(
                      14,
                      weight: 700,
                      color: rarityColor(got.rarity),
                    ),
                  ),
                  if (got.fresh)
                    Txt(
                      'New!',
                      style: baloo(14, weight: 800, color: Palette.moonGold),
                    ),
                ],
              ),
            ),
      ],
    ),
    actions: [
      PopButton(
        key: const Key('got-cards-ok'),
        onPressed: () => Navigator.of(context).pop(),
        child: const Txt('Lovely!'),
      ),
    ],
  );
}

/// The passes that can still be bought, with all they hold.
class _Offers extends ConsumerWidget {
  const _Offers({required this.pass, required this.left});
  final PassState pass;
  final Duration left;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final offers = PassRules.offers(g, now);
    final next = PassRules.sellsNext(g, now);
    final upgrade = offers.contains(NightPass.upgradeId);
    final reached = PassRules.reached(pass);
    final night = NightPass.all;
    final midnight = NightPass.allMidnight;
    return Column(
      key: const Key('pass-offer'),
      children: [
        // Above the prices: the odds are read before anything is bought, on
        // a small screen too.
        Txt(
          cardOdds(g),
          key: const Key('pass-odds'),
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 6),
        // Said before the prices, too.
        if (next)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Txt(
              upgrade
                  ? tr('Your next Night Pass is paid. It begins in {0}.', [
                      formatLongDuration(left),
                    ])
                  : tr('For the next season, which begins in {0}.', [
                      formatLongDuration(left),
                    ]),
              key: const Key('pass-for-next'),
              textAlign: TextAlign.center,
              style: baloo(15, weight: 800, color: Palette.moonGold),
            ),
          ),
        if (ref.watch(
          gameProvider.select(
            (m) => m.storeDown && m.products.isEmpty && !StorePrice.planned(m),
          ),
        ))
          const PricesNote(),
        if (ref.watch(gameProvider.select(StorePrice.planned)))
          const TestPricesNote(),
        if (!upgrade)
          _PassCard(
            id: NightPass.productId,
            name: 'Night Pass',
            line: 'The upper row',
            holds: night,
            color: _night,
          ),
        _PassCard(
          id: upgrade ? NightPass.upgradeId : NightPass.midnightId,
          name: 'Midnight Pass',
          line: upgrade ? 'Adds the lower row' : 'Both rows',
          holds: upgrade
              ? midnight
              : Reward(
                  stars: night.stars + midnight.stars,
                  shards: night.shards + midnight.shards,
                  cards: night.cards + midnight.cards,
                ),
          color: _midnight,
        ),
        if (reached > 0 && !next)
          Txt(
            'Gifts of the steps you reached are yours at once.',
            textAlign: TextAlign.center,
            style: baloo(14, weight: 600),
          ),
        Txt(
          next
              ? 'For that season only. One payment, it does not renew.'
              : 'For this season only. One payment, it does not renew.',
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim),
        ),
        const SizedBox(height: 10),
      ],
    );
  }
}

const _night = Palette.sky;
const _midnight = Palette.rose;

class _PassCard extends ConsumerWidget {
  const _PassCard({
    required this.id,
    required this.name,
    required this.line,
    required this.holds,
    required this.color,
  });

  final String id;
  final String name;
  final String line;
  final Reward holds;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(gameProvider);
    final price = StorePrice.of(model, id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TileCard(
        key: Key('offer-$id'),
        lit: true,
        accent: color,
        child: ShortWords(
          max: 1.25,
          child: Row(
            children: [
              if (MediaQuery.textScalerOf(context).scale(14) < 17) ...[
                IslandPic(
                  id == NightPass.productId ? 'menu_pass' : 'menu_gems_3',
                  height: 42,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(name, style: baloo(18, weight: 800, height: 1.15)),
                    Txt(line, style: baloo(14, color: Palette.textDim)),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 10,
                      children: [
                        for (final (icon, n) in [
                          (const GameIcon('cur_star', size: 18), holds.stars),
                          (const GameIcon('cur_shard', size: 18), holds.shards),
                          (
                            const Icon(Icons.style_rounded, size: 18),
                            holds.cards,
                          ),
                        ])
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              icon,
                              const SizedBox(width: 3),
                              Txt('$n', style: baloo(16, weight: 800)),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (model.pendingProducts.contains(id))
                Txt('Waiting…', style: baloo(14, color: Palette.textDim))
              else
                PopButton(
                  key: Key('buy-$id'),
                  semanticLabel: tr('Buy {0} for {1}', [
                    tr(name),
                    price ?? '—',
                  ]),
                  // No price from Play yet: the button waits, so the price
                  // always shows before a purchase.
                  onPressed: price == null
                      ? null
                      : () => ref.read(gameProvider.notifier).buyProduct(id),
                  child: Txt(price ?? '—'),
                ),
            ],
          ),
        ),
      ),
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
      final p = widget.pass;
      if (!p.taken.contains(i) ||
          (p.midnight && !p.midnightTaken.contains(i))) {
        return i - 1;
      }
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
      height: 222,
      child: ListView.builder(
        key: const Key('pass-track'),
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        itemExtent: _Track.tile,
        itemCount: NightPass.steps,
        itemBuilder: (_, i) => Column(
          children: [
            _Post(step: i + 1, pass: widget.pass),
            for (final midnight in [false, true]) ...[
              Expanded(
                child: DecoratedBox(
                  // One long ribbon a row, in the colour of its pass.
                  decoration: BoxDecoration(
                    color: (midnight ? _midnight : _night).withValues(
                      alpha: 0.20,
                    ),
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(i == 0 ? 20 : 0),
                      right: Radius.circular(i == NightPass.steps - 1 ? 20 : 0),
                    ),
                  ),
                  child: _Gift(
                    step: i + 1,
                    pass: widget.pass,
                    midnight: midnight,
                  ),
                ),
              ),
              if (!midnight) const SizedBox(height: 6),
            ],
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
  const _Gift({required this.step, required this.pass, required this.midnight});
  final bool midnight;
  final int step;
  final PassState pass;

  static String _picture(Reward r) => r.cards > 0
      ? 'menu_cards'
      : r.stars >= 15
      ? 'menu_gems_1'
      : r.stars > 0
      ? 'menu_gems_0'
      : 'menu_tree';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = NightPass.gift(step, midnight: midnight);
    final taken = (midnight ? pass.midnightTaken : pass.taken).contains(step);
    final ready = PassRules.canClaim(pass, step, midnight: midnight);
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
        key: Key(midnight ? 'pass-midnight-$step' : 'pass-$step'),
        behavior: HitTestBehavior.opaque,
        onTap: !ready
            ? null
            : () {
                flyReward(context, stars: r.stars, shards: r.shards);
                ref
                    .read(gameProvider.notifier)
                    .claimPass(step: step, midnight: midnight);
              },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 5, 4, 7),
          child: Opacity(
            opacity: taken ? 0.55 : 1,
            child: TileCard(
              lit: ready,
              accent: big
                  ? Palette.moonGold
                  : midnight
                  ? _midnight
                  : _night,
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
                        if (!(midnight ? pass.midnight : pass.bought) && !taken)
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
