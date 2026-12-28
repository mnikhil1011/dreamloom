import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/offers.dart';
import '../../game/engine/sleepsea.dart';
import '../../game/engine/dunes.dart';
import '../../game/engine/stargarden.dart';
import '../../game/model/game_state.dart';
import '../../config/balance.dart';
import '../../config/stations.dart';
import '../islands/island_art.dart';
import 'station_pictures.dart';
import '../widgets/common.dart';
import '../world/crew.dart';
import '../world/world_camera.dart';
import 'home_controller.dart';
import 'town_map.dart';
import '../../ui/widgets/txt.dart';

/// Welcome back as a show: the camera sweeps over the Moon Well, the
/// looms and the Dream Post while their totals float up, then returns
/// home. The Collect card waits at the bottom from the first moment.
class WelcomeShowHost extends ConsumerStatefulWidget {
  const WelcomeShowHost({super.key, required this.home, required this.pop});

  final HomeController home;

  /// Floats a number up from a world point (the world home's pops).
  final void Function(String text, WorldPoint at, {bool big}) pop;

  @override
  ConsumerState<WelcomeShowHost> createState() => _WelcomeShowHostState();
}

class _WelcomeShowHostState extends ConsumerState<WelcomeShowHost> {
  final _timers = <Timer>[];
  OfflineReport? _shown;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final r = ref.read(gameProvider).welcomeBack;
      if (r != null && mounted) _start(r);
    });
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  void _start(OfflineReport r) {
    if (identical(_shown, r)) return;
    _shown = r;
    final home = widget.home;
    home.select(null);
    final g = ref.read(gameProvider).game!;
    final stops = <(WorldPoint, String, bool)>[
      (TownMap.well, 'Moonlight kept flowing', false),
      (
        TownMap.loomPlots.first,
        r.woven >= 1
            ? tr('+{0} dreams spun', [formatNumber(r.woven)])
            : 'The looms kept spinning',
        false,
      ),
      (
        TownMap.post,
        tr('+{0} dreamlight', [Economy.format(r.earned, g)]),
        true,
      ),
    ];
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!home.animate || reduce) {
      for (final (p, text, big) in stops) {
        widget.pop(text, WorldPoint(p.x, p.z, 1.6), big: big);
      }
      return;
    }
    for (var i = 0; i < stops.length; i++) {
      final (p, text, big) = stops[i];
      _timers.add(
        Timer(Duration(milliseconds: 900 * i), () {
          if (!mounted) return;
          home.flyTo(
            p,
            zoom: 1.15,
            duration: const Duration(milliseconds: 750),
          );
          _timers.add(
            Timer(const Duration(milliseconds: 600), () {
              if (mounted) {
                widget.pop(text, WorldPoint(p.x, p.z, 1.6), big: big);
              }
            }),
          );
        }),
      );
    }
    _timers.add(
      Timer(const Duration(milliseconds: 3000), () {
        if (mounted) home.flyTo(TownMap.home, zoom: 1);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = ref.watch(gameProvider.select((m) => m.welcomeBack));
    ref.listen(gameProvider.select((m) => m.welcomeBack), (prev, next) {
      if (next != null && prev == null) _start(next);
      if (next == null) _shown = null;
    });
    // On an island its page shows the card instead.
    final away = ref.watch(
      gameProvider.select((m) => m.game!.islands.place != null),
    );
    if (report == null || away) return const SizedBox.shrink();
    // Over the map's lower part, clear of the system bars; big text or
    // a short landscape screen scrolls the card rather than overflowing.
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, box) => Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 520,
                maxHeight: math.max(120, box.maxHeight * 0.7 - 14),
              ),
              child: WelcomeBackCard(report: report),
            ),
          ),
        ),
      ),
    );
  }
}

/// Everyone who worked meanwhile hops in, one after the other (1.8): the
/// morning is about them, not about numbers.
class HelperParade extends StatelessWidget {
  const HelperParade({super.key, required this.game});

  final GameState game;

  static List<String> who(GameState g) => [
    for (final id in StationId.values)
      if (g.station(id).keeper) keeperPicture(id, g.station(id).keeperLevel),
    for (final (i, l) in g.looms.indexed)
      if (l.hasHelper) _folk[i % _folk.length],
  ];

  static const _folk = [
    'folk/villager_mint_idle',
    'folk/villager_pink_idle',
    'folk/villager_lavender_idle',
    'folk/villager_blue_idle',
  ];

  @override
  Widget build(BuildContext context) {
    final all = who(game);
    if (all.isEmpty) return const SizedBox.shrink();
    final still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          final n = all.length.clamp(1, 8);
          final w = (box.maxWidth / n).clamp(0.0, 46.0);
          return Row(
            key: const Key('welcome-parade'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < n; i++)
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: still ? 1 : 0, end: 1),
                  duration: Duration(milliseconds: still ? 0 : 500 + 160 * i),
                  builder: (context, t, child) {
                    // Each waits for their turn, then hops in.
                    final own = still
                        ? 1.0
                        : ((t * (500 + 160 * i) - 160 * i) / 500).clamp(
                            0.0,
                            1.0,
                          );
                    return Transform.translate(
                      offset: Offset(0, -26 * math.sin(own * math.pi)),
                      child: Opacity(opacity: own, child: child),
                    );
                  },
                  child: SizedBox(
                    width: w,
                    height: 52,
                    child: IslandPic(all[i], height: 48),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A number that counts up from nothing, for good news.
class CountUp extends StatelessWidget {
  const CountUp(
    this.value, {
    super.key,
    required this.format,
    required this.style,
  });

  final double value;
  final String Function(double) format;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1 : 0, end: 1),
      duration: Duration(milliseconds: still ? 0 : 1500),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => Semantics(
        label: format(value),
        excludeSemantics: true,
        child: Txt(format(t >= 1 ? value : value * t), style: style),
      ),
    );
  }
}

/// The card: how long, how much, and Collect / Collect x2.
class WelcomeBackCard extends ConsumerStatefulWidget {
  const WelcomeBackCard({super.key, required this.report});

  final OfflineReport report;

  /// More lines than this about who made what are folded away.
  static const int fewLines = 3;

  @override
  ConsumerState<WelcomeBackCard> createState() => _WelcomeBackCardState();
}

class _WelcomeBackCardState extends ConsumerState<WelcomeBackCard> {
  bool _open = false;

  OfflineReport get report => widget.report;

  /// What each keeper made while the player was away.
  List<(String, String)> _made(GameState g, DateTime now) {
    final total = report.loomEarned.fold(0.0, (a, b) => a + b);
    return [
      if (g.well.keeper && report.drawn >= 1)
        ('Well-keeper', tr('{0} moonlight', [formatNumber(report.drawn)])),
      if (total > 0)
        for (var i = 0; i < g.townDef.looms.length; i++)
          if (i < report.loomEarned.length && report.loomEarned[i] > 0)
            (
              g.townDef.looms[i].helperName,
              tr('{0} dreams', [
                formatNumber(report.woven * report.loomEarned[i] / total),
              ]),
            ),
      if (g.post.keeper && report.delivered >= 1)
        ('Postmaster', tr('{0} delivered', [formatNumber(report.delivered)])),
      // One Collect for every place: the Sleepsea's share is in it.
      if (SeaRules.of(g).tank >= 1)
        ('The reef', tr('{0} deepglow', [formatNumber(SeaRules.of(g).tank)])),
      if (SeaRules.tripsBack(SeaRules.of(g), now) case final n when n > 0)
        (
          'Divers',
          n == 1 ? '1 back with pearls' : tr('{0} back with pearls', [n]),
        ),
      if (GardenRules.open(g)) ...[
        if (GardenRules.ready(GardenRules.of(g), now) case final n when n > 0)
          (
            'The Stargarden',
            n == 1 ? '1 ripe star' : tr('{0} ripe stars', [n]),
          ),
        if (GardenRules.runBack(GardenRules.of(g), now))
          ('Ondo', 'back with seeds'),
      ],
      if (DunesRules.open(g))
        if (DunesRules.waitingLoad(DunesRules.of(g), now) case final load
            when load.loads > 0)
          (
            'Caravans',
            load.sand >= 1
                ? tr('{0} glimmer sand', [formatNumber(load.sand)])
                : tr('{0} sleep sand', [load.sleep]),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final made = _made(g, c.now);
    final folds = made.length > WelcomeBackCard.fewLines;
    final away = Duration(seconds: report.awaySeconds.round());
    final capped = report.awaySeconds >= Economy.offlineCapSeconds(g);
    final short = MediaQuery.sizeOf(context).height < 640;
    Widget triple() => FilledButton(
      key: const Key('collect-x3'),
      onPressed: () => c.collectWelcomeBack(doubled: false, gems: true),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: Palette.gem,
      ),
      child: Semantics(
        label: tr('Collect x{0} for {1} gems', [
          Balance.offlineGemMultiplier.round(),
          Balance.offlineGems,
        ]),
        excludeSemantics: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Txt(
                short
                    ? 'x${Balance.offlineGemMultiplier.round()}  '
                          '${Balance.offlineGems}'
                    : tr('Collect x{0} for {1}', [
                        Balance.offlineGemMultiplier.round(),
                        Balance.offlineGems,
                      ]),
                style: baloo(16, weight: 800, color: Palette.skyTop),
              ),
              const SizedBox(width: 4),
              const GameIcon('cur_star', size: 20),
            ],
          ),
        ),
      ),
    );
    return Container(
      key: const Key('welcome-back'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF8A5AA8), Color(0xFF54429F), Color(0xFF3B2D80)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xCCFFDF9C), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x99000010), blurRadius: 18)],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The words scroll when space is short; the buttons stay.
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Clear of the X, on one line at any text size.
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 34),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Txt(
                              report.awaySeconds >= 4 * 3600 &&
                                      c.now.hour >= 4 &&
                                      c.now.hour < 12
                                  ? 'Good morning!'
                                  : 'Welcome back!',
                              style: baloo(24, weight: 800),
                            ),
                          ),
                        ),
                        HelperParade(game: g),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const GameIcon('cur_dreamlight', size: 34),
                            const SizedBox(width: 6),
                            Flexible(
                              child: CountUp(
                                report.earned,
                                format: (v) => Economy.format(v, g),
                                key: const Key('welcome-amount'),
                                style: baloo(
                                  30,
                                  weight: 800,
                                  color: Palette.moonGold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // The night jar: how full it got, and that it
                        // stops when full.
                        Row(
                          children: [
                            const IslandPic('props/${Goods.jar}', height: 34),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SoftBar(
                                key: const Key('welcome-jar'),
                                value:
                                    (report.awaySeconds /
                                            Economy.offlineCapSeconds(g))
                                        .clamp(0.0, 1.0),
                                height: 12,
                              ),
                            ),
                            if (capped) ...[
                              const SizedBox(width: 8),
                              Txt(
                                'Full!',
                                key: const Key('welcome-cap'),
                                style: baloo(
                                  16,
                                  weight: 800,
                                  color: Palette.moonGold,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (capped)
                          // One line at any text size: a second one would
                          // hide behind the buttons on a small phone.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Txt(
                              tr('The night jar holds {0} hours.', [
                                Balance.offlineHours.round(),
                              ]),
                              key: const Key('welcome-cap-text'),
                              style: baloo(14, color: Palette.textDim),
                            ),
                          )
                        else
                          Txt(
                            tr('Made in {0} away. Playing earns much more!', [
                              formatDuration(away),
                            ]),
                            key: const Key('welcome-cap-text'),
                            textAlign: TextAlign.center,
                            style: baloo(14, color: Palette.textDim),
                          ),
                        const SizedBox(height: 8),
                        if (folds)
                          TextButton.icon(
                            key: const Key('welcome-more'),
                            onPressed: () => setState(() => _open = !_open),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              foregroundColor: Palette.text,
                            ),
                            iconAlignment: IconAlignment.end,
                            icon: Icon(
                              _open
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                            ),
                            label: Txt(
                              'Who made what',
                              style: baloo(15, weight: 700),
                            ),
                          ),
                        if (!folds || _open)
                          for (final (i, (who, what)) in made.indexed)
                            Padding(
                              key: Key('welcome-keeper-$i'),
                              padding: const EdgeInsets.symmetric(vertical: 1),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Txt(
                                      who,
                                      style: baloo(14, color: Palette.textDim),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Txt(
                                      what,
                                      textAlign: TextAlign.end,
                                      style: baloo(14, weight: 700),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('collect'),
                        onPressed: () => c.collectWelcomeBack(doubled: false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Txt('Collect', style: baloo(16, weight: 800)),
                        ),
                      ),
                    ),
                    // Not after the last ad of this sitting: x2 would pay x1.
                    if (!OfferRules.enough(g, c.now)) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          key: const Key('collect-x2'),
                          onPressed: () => c.collectWelcomeBack(doubled: true),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!g.removeAds) ...[
                                  const Icon(
                                    Icons.play_circle_fill_rounded,
                                    size: 20,
                                    color: Palette.skyTop,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Txt(
                                  'Collect x2',
                                  style: baloo(
                                    16,
                                    weight: 800,
                                    color: Palette.skyTop,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    // On a short screen in the same row: the words above keep
                    // their room.
                    if (g.stars >= Balance.offlineGems && short) ...[
                      const SizedBox(width: 8),
                      Expanded(child: triple()),
                    ],
                  ],
                ),
                if (g.stars >= Balance.offlineGems && !short) ...[
                  const SizedBox(height: 8),
                  triple(),
                ],
              ],
            ),
          ),
          // The X collects it as it is, like Back: nothing is ever lost.
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              key: const Key('welcome-close'),
              tooltip: tr('Close'),
              onPressed: () => c.collectWelcomeBack(doubled: false),
              icon: const Icon(Icons.close_rounded, color: Palette.text),
            ),
          ),
        ],
      ),
    );
  }
}
