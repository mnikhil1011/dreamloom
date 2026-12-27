import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/dunes.dart';
import '../../../config/folk.dart';
import '../../../config/islands.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/dunes.dart';
import '../../../game/engine/seeded.dart';
import '../../../game/engine/trade.dart';
import '../../../game/model/dunes_state.dart';
import '../../widgets/common.dart';
import '../../widgets/fly.dart';
import '../../widgets/idle.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../folk_bubble.dart';
import '../landmark.dart';
import '../sea/sea_parts.dart';
import 'dunes_parts.dart';
import 'route_planner.dart';

/// Where everything stands on the Dunes' map, for a width: the market at
/// the bottom, the rings above it, each in two rows of oases.
class DuneMap {
  DuneMap(
    this.width, {
    required this.shown,
    this.textScale = 1,
    this.head = 0,
    this.foot = 0,
    this.homeMax = 330,
  }) : cell = (width * 0.27).clamp(80.0, 150.0);

  final double width;

  /// Rings drawn: those the stars reach, and one in the mist.
  final int shown;
  final double textScale;

  /// Room above and below for the sky and for the buttons, which lie over
  /// the map.
  final double head;
  final double foot;

  /// How wide an oasis is.
  final double cell;

  double get tag => 14 * 1.25 * math.min(textScale, 1.3) + 4;
  double get picture => cell * 0.87;
  double get row => picture + tag + 6;
  double get title => 14 * 1.4 * textScale + 14;
  double get ring => row * 2 + title;

  /// The hill that breathes, above the last ring.
  double get top => shown >= Dunes.rings ? cell * 1.5 : 16;
  double get home =>
      math.min((width * 0.72).clamp(210.0, 330.0), math.max(150, homeMax));

  /// On a short screen the market makes room for the nearest oases.
  final double homeMax;
  double get height => head + top + shown * ring + home + foot;

  double ringTop(int r) => head + top + (shown - 1 - r) * ring;

  static final List<int> _place = [
    for (var i = 0; i < Dunes.oases.length; i++)
      [
        for (var k = 0; k < i; k++)
          if (Dunes.oases[k].ring == Dunes.oases[i].ring) k,
      ].length,
  ];

  /// The middle of oasis [o]'s cell.
  Offset spot(int o) {
    final def = Dunes.oases[o];
    if (o == Dunes.sleepingDune) return Offset(width / 2, head + top * 0.5);
    final lower = _place[o] < 3;
    final half = cell / 2;
    return Offset(
      (def.x * width).clamp(half, width - half),
      ringTop(def.ring) + title + (lower ? row * 1.5 : row * 0.5),
    );
  }

  /// Where the ground of ring [r] (-1: the market) begins, and its picture.
  Rect strip(int r) {
    final high = r < 0
        ? math.max(width * 1.25, (home + foot) * 1.3)
        : math.max(width / 1.2, ring * 1.6);
    final crest = r < 0 ? 0.17 : 0.13;
    final from = r < 0 ? height - foot - home : ringTop(r);
    return Rect.fromLTWH(0, from - high * crest, width, high);
  }

  Offset get gate => Offset(width * 0.5, height - foot - home * 0.30);

  /// The post by the market where the Lantern Road begins.
  Offset get medal {
    final s = strip(-1);
    return Offset(width * 0.345, s.top + s.height * 0.245 - 46);
  }

  /// The Lantern Road (1.9): it winds from the market up between the
  /// oases, one lantern a level, first on one side and then on the other.
  late final List<LandmarkLight> lanterns = () {
    final from = medal.dy - 34;
    final rows = ((from - head - top) / 24).floor().clamp(4, 15);
    return [
      for (var i = 0; i < rows * 2; i++)
        LandmarkLight(
          Offset(
            width * ((i < rows ? 0.333 : 0.667) + 0.02 * math.sin(i * 0.9)),
            from - (i % rows) * (from - head - top) / rows,
          ),
          color: const Color(0xFFFFE9B8),
          pole: 3.2,
        ),
    ];
  }();

  /// Where a storm blows.
  Offset storm(int ring, {required bool west}) =>
      Offset(width * (west ? 0.2 : 0.8), ringTop(ring) + title + row);

  /// What it leaves lies beside the ring's name, over no oasis.
  Offset find(int ring, {required bool west}) =>
      Offset(west ? 36 : width - 36, ringTop(ring) + title * 0.4);

  /// The way of a caravan, 0 (leaving) to 1 (home).
  Offset way(int a, int b, double part) {
    final stops = [gate, spot(a), spot(b), gate];
    final len = [
      for (var i = 0; i < 3; i++) (stops[i + 1] - stops[i]).distance,
    ];
    var left = part.clamp(0.0, 1.0) * len.fold(0.0, (x, y) => x + y);
    for (var i = 0; i < 3; i++) {
      if (left <= len[i] || i == 2) {
        return Offset.lerp(
          stops[i],
          stops[i + 1],
          len[i] == 0 ? 1 : (left / len[i]).clamp(0.0, 1.0),
        )!;
      }
      left -= len[i];
    }
    return gate;
  }
}

/// The Dunes' map: it scrolls from the market up to the violet sky. Tap
/// two oases to plan a route.
class DunesScene extends ConsumerStatefulWidget {
  const DunesScene({
    super.key,
    required this.draft,
    required this.onOasis,
    required this.onFind,
    required this.onMarket,
    required this.onGlass,
    required this.onGrain,
  });

  final RouteDraft? draft;
  final ValueChanged<int> onOasis;
  final VoidCallback onFind;
  final VoidCallback onMarket;
  final VoidCallback onGlass;
  final VoidCallback onGrain;

  @override
  ConsumerState<DunesScene> createState() => DunesSceneState();
}

class DunesSceneState extends ConsumerState<DunesScene>
    with SingleTickerProviderStateMixin {
  final _pace = IdlePace();
  late final Ticker _ticker = createTicker((d) {
    if (!_pace.skip(d)) _time.value = d.inMicroseconds / 1e6;
  });
  final ValueNotifier<double> _time = ValueNotifier(0);
  final ScrollController _scroll = ScrollController();
  final List<String> _floats = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still && _ticker.isActive) _ticker.stop();
    if (!still && !_ticker.isActive) unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The buttons are higher while a route is planned.
  static const double _foot = 150;
  static const double _planFoot = 250;

  @override
  void didUpdateWidget(DunesScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    final was = oldWidget.draft != null;
    final now = widget.draft != null;
    // The room below changes, the dunes in sight stay where they are.
    if (was != now && _scroll.hasClients) {
      final by = now ? _planFoot - _foot : _foot - _planFoot;
      final p = _scroll.position;
      p.correctBy(math.max(by, -p.pixels));
    }
  }

  /// "+1.2K glimmer sand" floats up over the map.
  void earned(String words) {
    if (!mounted) return;
    setState(() {
      _floats.add('+$words');
      if (_floats.length > 3) _floats.removeAt(0);
    });
    final box = context.findRenderObject()! as RenderBox;
    flyToCounter(
      context,
      icon: 'cur_glimmer',
      from: box.localToGlobal(
        Offset(box.size.width * 0.3, box.size.height * 0.62),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final (lit, fleet, storm, find, lamps) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        final s = DunesRules.of(g);
        final st = DunesRules.storm(s, c.now);
        return (
          DunesRules.ringsLit(g),
          s.caravans.length,
          st == null ? null : (st.ring, st.west, st.blows),
          DunesRules.findWaits(s, c.now),
          TradeRules.level(g, IslandId.dunes),
        );
      }),
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxHeight < 30) return const SizedBox.shrink();
        // The sky stays: new dunes come up from under it.
        final sky = math.min(box.maxWidth * 0.75, box.maxHeight * 0.34);
        final map = DuneMap(
          box.maxWidth,
          homeMax: box.maxHeight * 0.32,
          head: sky * 0.8,
          foot: math.min(
            box.maxHeight * 0.55,
            widget.draft == null ? _foot : _planFoot,
          ),
          shown: math.min(Dunes.rings, lit + 1),
          textScale: MediaQuery.textScalerOf(context).scale(14) / 14,
        );
        return ColoredBox(
          color: const Color(0xFFD9785E),
          child: Stack(
            fit: StackFit.expand,
            children: [
              SingleChildScrollView(
                key: const Key('dunes-map'),
                controller: _scroll,
                reverse: true,
                child: SizedBox(
                  height: math.max(map.height, box.maxHeight),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      height: map.height,
                      width: map.width,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (var r = map.shown - 1; r >= -1; r--)
                            Positioned.fromRect(
                              rect: map.strip(r),
                              child: RepaintBoundary(
                                child: _Plate(r < 0 ? 'home' : '$r'),
                              ),
                            ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: _Roads(map: map, draft: widget.draft),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: LandmarkLightsPainter(
                                    _time,
                                    lights: map.lanterns,
                                    level: lamps,
                                    unit: map.width * 0.0125,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          for (var r = 0; r < map.shown; r++)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: map.ringTop(r),
                              height: map.title,
                              child: _RingTitle(ring: r, lit: r < lit),
                            ),
                          for (var o = 0; o < Dunes.oases.length; o++)
                            if (o != Dunes.sleepingDune &&
                                Dunes.oases[o].ring < map.shown)
                              _at(
                                map.spot(o),
                                map.cell,
                                map.row,
                                _Oasis(
                                  oasis: o,
                                  map: map,
                                  picked: widget.draft?.has(o) ?? false,
                                  onTap: () => widget.onOasis(o),
                                ),
                              ),
                          if (map.shown == Dunes.rings)
                            _at(
                              map.spot(Dunes.sleepingDune),
                              map.cell * 1.6,
                              map.top,
                              _SleepingDune(map: map, onTap: widget.onGrain),
                            ),
                          ..._home(map),
                          for (var i = 0; i < fleet; i++)
                            _Caravan(index: i, map: map, time: _time),
                          Positioned(
                            left: map.medal.dx - LandmarkMedal.size / 2,
                            top: map.medal.dy - LandmarkMedal.size / 2,
                            child: const LandmarkMedal(IslandId.dunes),
                          ),
                          if (storm case (final ring, final west, true)
                              when ring < map.shown)
                            _at(
                              map.storm(ring, west: west),
                              map.cell * 1.5,
                              map.cell * 1.5,
                              IgnorePointer(
                                child: _Sway(
                                  time: _time,
                                  child: Opacity(
                                    opacity: 0.88,
                                    child: SeaPic(
                                      'sandstorm',
                                      width: map.cell * 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (storm case (final ring, final west, _)
                              when find && ring < map.shown)
                            _at(
                              map.find(ring, west: west),
                              64,
                              64,
                              _spot(
                                'dunes-find',
                                'Something glints in the sand',
                                widget.onFind,
                                const SeaPic('dune_find', width: 62),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: sky,
                child: const IgnorePointer(
                  child: RepaintBoundary(child: _Plate('sky')),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: SandPainter(_time, sky: sky)),
                  ),
                ),
              ),
              for (final f in _floats)
                _Floating(
                  key: ObjectKey(f),
                  text: f,
                  onDone: () => setState(() => _floats.remove(f)),
                ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _home(DuneMap map) {
    final h = map.home;
    final foot = map.foot;
    return [
      Positioned(
        left: map.width * 0.02,
        bottom: foot + 4,
        child: _spot(
          'dunes-market',
          'The Sandglass Market',
          widget.onMarket,
          SeaPic('dune_market', width: math.min(map.width * 0.52, h * 0.9)),
        ),
      ),
      Positioned(
        right: map.width * 0.03,
        bottom: foot + 6,
        child: _Glass(map: map, onTap: widget.onGlass),
      ),
      Positioned(
        left: map.width * 0.53,
        bottom: foot + 8,
        child: _spot(
          'dunes-grain',
          'Grain',
          widget.onGrain,
          SeaPic('grain', width: map.width * 0.17),
        ),
      ),
      for (final (i, k) in keepsakesAt(ref, IslandId.dunes).indexed)
        Keepsake(
          k,
          foot: Offset(
            map.width * (i == 0 ? 0.47 : 0.66),
            map.height - foot - h * (i == 0 ? 0.66 : 0.72),
          ),
          height: h * 0.26,
        ),
      Positioned(
        left: map.width * 0.585 - FolkBubble.size / 2,
        bottom: foot + 8 + map.width * 0.30,
        child: const FolkBubble(Folk.grain),
      ),
    ];
  }

  static Widget _at(Offset middle, double w, double h, Widget child) =>
      Positioned(
        left: middle.dx - w / 2,
        top: middle.dy - h / 2,
        width: w,
        height: h,
        child: child,
      );
}

Widget _spot(String key, String label, VoidCallback onTap, Widget child) =>
    Semantics(
      button: true,
      label: tr(label),
      child: GestureDetector(
        key: Key(key),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: child,
        ),
      ),
    );

/// The Great Hourglass and the minutes in it.
class _Glass extends ConsumerWidget {
  const _Glass({required this.map, required this.onTap});
  final DuneMap map;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (level, minutes, full) = ref.watch(
      gameProvider.select((m) {
        final s = DunesRules.of(m.game!);
        final part = s.bank / DunesRules.bankCap(s);
        return ((part * 4).floor().clamp(0, 4), s.bank.floor(), part >= 1);
      }),
    );
    final w = math.min(map.width * 0.30, map.home * 0.56);
    return Semantics(
      button: true,
      label: tr('The Great Hourglass: {0} minutes saved', [minutes]),
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('dunes-glass'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: w,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SeaPic('great_glass_$level', width: w),
              _Tag(
                text: full ? 'Full!' : tr('{0} min', [minutes]),
                bright: full,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, this.bright = false, this.icon});
  final String text;
  final bool bright;
  final Widget? icon;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: bright ? Palette.moonGold : const Color(0xE62B2060),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[icon!, const SizedBox(width: 3)],
          Txt(
            text,
            style: baloo(
              14,
              weight: 700,
              height: 1.25,
              color: bright ? Palette.skyTop : Palette.text,
            ).tabular,
          ),
        ],
      ),
    ),
  );
}

class _RingTitle extends StatelessWidget {
  const _RingTitle({required this.ring, required this.lit});
  final int ring;
  final bool lit;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Semantics(
          label: lit
              ? null
              : tr('{0}: finish {1} constellations', [
                  tr(Dunes.ringNames[ring]),
                  Dunes.ringStars[ring],
                ]),
          excludeSemantics: !lit,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0x802B2060),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Txt(
                  Dunes.ringNames[ring],
                  style: baloo(15, weight: 800, color: Palette.text),
                ),
                if (!lit) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.lock_rounded, size: 14, color: Palette.text),
                  const SizedBox(width: 3),
                  const IslandPic('star_0', height: 18),
                  Txt(
                    '${Dunes.ringStars[ring]}',
                    style: baloo(15, weight: 800, color: Palette.moonGold),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// One oasis. It watches only itself.
class _Oasis extends ConsumerWidget {
  const _Oasis({
    required this.oasis,
    required this.map,
    required this.picked,
    required this.onTap,
  });

  final int oasis;
  final DuneMap map;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final v = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        final s = DunesRules.of(g);
        final open = s.opened.contains(oasis);
        final fill = DunesRules.fill(s, oasis, c.now);
        return (
          open: open,
          block: open ? SpringBlock.none : DunesRules.block(g, oasis),
          fill: (fill * 40).floor() / 40,
          left: fill >= 1
              ? ''
              : formatDuration(DunesRules.fullIn(s, oasis, c.now)),
          storm: open && DunesRules.inStorm(s, oasis, c.now),
          wanted:
              open && DunesRules.wanted(s, c.now) == Dunes.oases[oasis].good,
        );
      }),
    );
    // Nobody knows of it yet.
    if (!v.open && v.block == SpringBlock.buried) {
      return const SizedBox.shrink();
    }
    final def = Dunes.oases[oasis];
    final name = tr(def.name);
    final cost = formatNumber(Dunes.openCost[oasis]);
    final far = v.block == SpringBlock.stars || v.block == SpringBlock.road;
    return Semantics(
      button: true,
      selected: picked,
      label: v.open
          ? v.fill >= 1
                ? tr('{0}: full of {1}', [
                    name,
                    tr(Dunes.goods[def.good.index].one),
                  ])
                : tr('{0}: full in {1}', [name, v.left])
          : far
          ? tr('{0}: too far for now', [name])
          : tr('{0}: opens for {1} glimmer sand', [name, cost]),
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('oasis-$oasis'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              height: map.picture,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  if (picked)
                    Container(
                      width: map.cell,
                      height: map.cell * 0.5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.all(
                          Radius.elliptical(map.cell / 2, map.cell / 4),
                        ),
                        border: Border.all(color: Palette.moonGold, width: 4),
                        color: Palette.moonGold.withValues(alpha: 0.35),
                      ),
                    ),
                  Opacity(
                    opacity: v.open
                        ? 1
                        : far
                        ? 0.55
                        : 0.6,
                    child: IslandPic(
                      oasisPic(oasis),
                      height: map.picture,
                      silhouette: far,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: map.tag,
              child: v.open
                  ? _Tag(
                      text: v.storm
                          ? 'Storm'
                          : v.fill >= 1
                          ? 'Full'
                          : v.left,
                      bright: v.wanted && v.fill >= 1 && !v.storm,
                      icon: IslandPic(goodPic(def.good), height: 17),
                    )
                  : far
                  ? const _Tag(
                      text: '?',
                      icon: Icon(
                        Icons.lock_rounded,
                        size: 14,
                        color: Palette.text,
                      ),
                    )
                  : _Tag(
                      text: cost,
                      bright: v.block == SpringBlock.none,
                      icon: const GameIcon('cur_glimmer', size: 16),
                    ),
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

/// The hill that breathes: only a shape until every clue is found.
class _SleepingDune extends ConsumerWidget {
  const _SleepingDune({required this.map, required this.onTap});
  final DuneMap map;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (known, awake) = ref.watch(
      gameProvider.select((m) {
        final s = DunesRules.of(m.game!);
        return (DunesRules.dunesKnown(s) || s.awake, s.awake);
      }),
    );
    return _spot(
      'dunes-sandman',
      awake
          ? 'The Sandman, wide awake'
          : known
          ? 'The Sleeping Dune'
          : 'A hill that seems to breathe',
      onTap,
      Align(
        alignment: Alignment.bottomCenter,
        child: IslandPic(
          awake ? 'sandman_awake' : 'sandman_asleep',
          height: map.top * (awake ? 0.98 : 0.8),
          silhouette: !known,
        ),
      ),
    );
  }
}

/// A caravan on its way, or waiting by the market with its load.
class _Caravan extends ConsumerWidget {
  const _Caravan({required this.index, required this.map, required this.time});

  final int index;
  final DuneMap map;
  final ValueNotifier<double> time;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final (van, loads, _) = ref.watch(
      gameProvider.select((m) {
        final s = DunesRules.of(m.game!);
        if (index >= s.caravans.length) return (Caravan.idle, 0, 0);
        return (
          s.caravans[index],
          DunesRules.waitingLoads(s, index, c.now),
          // Without animation it still moves on, once a second.
          still ? c.now.millisecondsSinceEpoch ~/ 1000 : 0,
        );
      }),
    );
    final size = map.cell * 0.62;
    final picture = SeaPic('dune_caravan', width: size);
    final tag = loads == 0
        ? null
        : _Tag(
            text: loads == 1 ? '1 load' : tr('{0} loads', [loads]),
            bright: true,
          );
    // Those at home stand in a row before the market.
    final home = Offset(
      map.width * (0.10 + 0.17 * index) + size * 0.3,
      map.height - map.foot - map.home * 0.80 + (index.isOdd ? 12 : 0),
    );
    Widget place(double t) {
      var at = home;
      var back = false;
      if (van.out && van.hasRoute) {
        final part =
            (c.now.millisecondsSinceEpoch - van.startMs) /
            math.max(1, van.tripMs);
        if (part < 1) {
          at = map.way(van.a!, van.b!, part);
          final next = map.way(van.a!, van.b!, part + 0.004);
          back = next.dx < at.dx;
          at += Offset(0, math.sin(t * 6 + index) * 1.2);
        }
      }
      return Transform.translate(
        offset: at - Offset(size / 2, size * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ?tag,
            Transform.flip(flipX: back, child: picture),
          ],
        ),
      );
    }

    return Positioned(
      left: 0,
      top: 0,
      child: IgnorePointer(
        child: van.out && !still
            ? ValueListenableBuilder<double>(
                valueListenable: time,
                builder: (_, t, _) => place(t),
              )
            : place(0),
      ),
    );
  }
}

class _Sway extends StatelessWidget {
  const _Sway({required this.time, required this.child});
  final ValueNotifier<double> time;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: time,
    child: RepaintBoundary(child: child),
    builder: (_, t, child) => Transform.translate(
      offset: Offset(math.sin(t * 1.1) * 12, 0),
      child: Transform.rotate(angle: math.sin(t * 2.3) * 0.05, child: child),
    ),
  );
}

class _Roads extends ConsumerWidget {
  const _Roads({required this.map, required this.draft});
  final DuneMap map;
  final RouteDraft? draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // As text: the same routes don't repaint.
    final routes = ref.watch(
      gameProvider.select(
        (m) => [
          for (final v in DunesRules.of(m.game!).caravans)
            if (v.hasRoute && v.out) '${v.a}-${v.b}',
        ].join(','),
      ),
    );
    return RepaintBoundary(
      child: CustomPaint(
        painter: RoadPainter(map, [
          for (final r in routes.split(','))
            if (r.isNotEmpty)
              (int.parse(r.split('-')[0]), int.parse(r.split('-')[1])),
        ], draft),
      ),
    );
  }
}

/// The caravans' tracks: soft dots in the sand; the planned one is gold.
class RoadPainter extends CustomPainter {
  RoadPainter(this.map, this.routes, this.draft);
  final DuneMap map;
  final List<(int, int)> routes;
  final RouteDraft? draft;

  void _dots(Canvas canvas, List<Offset> stops, Paint paint, double r) {
    for (var i = 0; i + 1 < stops.length; i++) {
      final n = ((stops[i + 1] - stops[i]).distance / 13).floor();
      for (var k = 1; k < n; k++) {
        canvas.drawCircle(
          Offset.lerp(stops[i], stops[i + 1], k / n)!,
          r,
          paint,
        );
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final soft = Paint()..color = const Color(0x997A5A8A);
    for (final (a, b) in routes) {
      _dots(canvas, [map.gate, map.spot(a), map.spot(b), map.gate], soft, 2.2);
    }
    final d = draft;
    if (d?.a != null) {
      _dots(
        canvas,
        [
          map.gate,
          map.spot(d!.a!),
          if (d.b != null) ...[map.spot(d.b!), map.gate],
        ],
        Paint()..color = Palette.moonGold,
        3.4,
      );
    }
  }

  @override
  bool shouldRepaint(RoadPainter old) =>
      old.map.width != map.width ||
      old.map.shown != map.shown ||
      old.map.height != map.height ||
      old.routes.join() != routes.join() ||
      old.draft?.a != draft?.a ||
      old.draft?.b != draft?.b;
}

/// One painted strip of the desert.
class _Plate extends StatelessWidget {
  const _Plate(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Image.asset(
      'assets/scenery/dunes_$name.webp',
      width: box.maxWidth,
      height: box.maxHeight,
      fit: BoxFit.fill,
      cacheWidth: (box.maxWidth * MediaQuery.devicePixelRatioOf(context))
          .ceil()
          .clamp(1, 1000),
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    ),
  );
}

/// Sand that the wind carries over the dunes, grains that glint in the low
/// sun, and a few birds far away.
class SandPainter extends CustomPainter {
  SandPainter(this.time, {required this.sky}) : super(repaint: time);

  final ValueNotifier<double> time;

  /// How high the sky is.
  final double sky;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    final h = size.height;
    final p = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final part =
          (Seeded.unit(61, i, 1) + t * (0.05 + 0.05 * Seeded.unit(61, i, 2))) %
          1;
      final y =
          sky + (h - sky) * Seeded.unit(61, i, 3) + math.sin(part * 9 + i) * 9;
      final x = w * (part * 1.4 - 0.2);
      final a = math.sin(part * math.pi);
      p
        ..color = const Color(0xFFFFE9C4).withValues(alpha: 0.26 * a)
        ..strokeWidth = 1.2 + 1.4 * Seeded.unit(61, i, 4);
      canvas.drawLine(
        Offset(x, y),
        Offset(x + 26 + 40 * Seeded.unit(61, i, 5), y - 3),
        p,
      );
    }
    for (var i = 0; i < 18; i++) {
      final a = math.max(0, math.sin(t * 1.4 + i * 2.3)).toDouble();
      p.color = const Color(0xFFFFF3CF).withValues(alpha: 0.9 * a * a);
      final c = Offset(
        w * Seeded.unit(62, i, 1),
        sky + (h - sky) * Seeded.unit(62, i, 2),
      );
      canvas
        ..drawRect(Rect.fromCenter(center: c, width: 7 * a, height: 1), p)
        ..drawRect(Rect.fromCenter(center: c, width: 1, height: 7 * a), p);
    }
    final wing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xB35A2F6E);
    for (var i = 0; i < 5; i++) {
      final x = w * (((t * 0.012 + 0.5) % 1.3) - 0.15) - (i - 2).abs() * 11;
      final y = sky * 0.46 + (i - 2) * 6 + math.sin(t * 0.6) * 4;
      final up = 2.5 + 2.5 * math.sin(t * 5 + i);
      canvas.drawPath(
        Path()
          ..moveTo(x - 6, y - up)
          ..quadraticBezierTo(x - 2, y - 1, x, y)
          ..quadraticBezierTo(x + 2, y - 1, x + 6, y - up),
        wing,
      );
    }
  }

  @override
  bool shouldRepaint(SandPainter old) => old.time != time || old.sky != sky;
}

class _Floating extends StatelessWidget {
  const _Floating({super.key, required this.text, required this.onDone});

  final String text;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1500),
    onEnd: onDone,
    builder: (_, t, child) => Positioned(
      left: 12,
      right: 12,
      bottom: 190 + 60 * Curves.easeOut.transform(t),
      child: IgnorePointer(
        child: Opacity(opacity: t < 0.7 ? 1 : (1 - t) / 0.3, child: child),
      ),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: baloo(20, weight: 800, color: Palette.moonGold).copyWith(
          shadows: const [Shadow(color: Color(0xE62B2060), blurRadius: 7)],
        ),
      ),
    ),
  );
}
