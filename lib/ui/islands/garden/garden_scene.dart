import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/folk.dart';
import '../../../config/islands.dart';
import '../../../config/stargarden.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/seeded.dart';
import '../../../game/engine/stargarden.dart';
import '../../../game/engine/trade.dart';
import '../../../game/model/garden_state.dart';
import '../../widgets/fly.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../folk_bubble.dart';
import '../landmark.dart';
import '../scene/scenery.dart';
import '../sea/sea_parts.dart' show SeaPic;
import 'garden_parts.dart';

/// The Stargarden itself (1.6.2): a garden on a floating island under the
/// river of stars. Every bed stands on a terrace of the scenery, the
/// greenhouses at the end of its path, and Ondo swims in the sky.
class GardenScene extends ConsumerStatefulWidget {
  const GardenScene({
    super.key,
    required this.onPlot,
    required this.onGarden,
    required this.onCross,
    required this.onOndo,
    required this.onSky,
  });

  /// An empty bed, or one with nothing to do to it.
  final ValueChanged<int> onPlot;
  final VoidCallback onGarden;
  final VoidCallback onCross;
  final VoidCallback onOndo;
  final VoidCallback onSky;

  @override
  ConsumerState<GardenScene> createState() => GardenSceneState();
}

class _Float {
  _Float(this.text, this.at);
  final String text;
  final Offset at;
}

class GardenSceneState extends ConsumerState<GardenScene> {
  final List<_Float> _floats = [];
  Size _size = Size.zero;

  /// "+12 stardust" floats up where it was earned.
  void earned(double dust, [Offset? at]) {
    if (dust <= 0 || !mounted) return;
    final f = _Float(
      tr('+{0} stardust', [formatNumber(dust)]),
      at ?? Offset(_size.width / 2, _size.height * 0.6),
    );
    setState(() {
      _floats.add(f);
      if (_floats.length > 6) _floats.removeAt(0);
    });
    final box = context.findRenderObject()! as RenderBox;
    flyToCounter(context, icon: 'cur_stardust', from: box.localToGlobal(f.at));
  }

  void _tapBed(int plot, Offset global) {
    final c = ref.read(gameProvider.notifier);
    final s = GardenRules.of(c.game);
    if (s.plots[plot].stored > 0 || GardenRules.ripe(s, plot, c.now)) {
      final box = context.findRenderObject()! as RenderBox;
      earned(c.harvestStar(plot), box.globalToLocal(global));
    } else if (GardenRules.canMist(s, plot, c.now)) {
      c.mistStar(plot);
    } else {
      widget.onPlot(plot);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (plots, house, barn, cloud, crew, sky, lit) = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        return (
          s.plots.length,
          s.level(GardenUpgrade.greenhouse),
          s.level(GardenUpgrade.barn),
          s.level(GardenUpgrade.cloud),
          s.level(GardenUpgrade.gardener),
          GardenRules.finishedCount(s),
          TradeRules.level(m.game!, IslandId.stargarden),
        );
      }),
    );
    final look = house >= 6
        ? 3
        : house >= 4
        ? 2
        : house >= 2
        ? 1
        : 0;
    return LayoutBuilder(
      builder: (context, box) {
        final size = _size = Size(box.maxWidth, box.maxHeight);
        return Stack(
          fit: StackFit.expand,
          children: [
            SceneryStage(
              name: 'stargarden',
              focus: const Offset(0.5, 0.72),
              air: (t) => StarryPainter(t, done: sky),
              over: FireflyPainter.new,
              things: (v, time) => [
                // The night sky is a button of its own.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: v.size.height * 0.34,
                  child: _spot(
                    'garden-sky',
                    'The night sky',
                    widget.onSky,
                    null,
                  ),
                ),
                Positioned(
                  left: v.size.width * 0.50,
                  top: v.size.height * 0.155,
                  child: Bob(
                    time: time,
                    pace: 0.5,
                    reach: 9,
                    sway: 16,
                    child: _spot(
                      'garden-ondo',
                      'Ondo, the sky-whale',
                      widget.onOndo,
                      _OndoTag(width: v.size.width * 0.25),
                    ),
                  ),
                ),
                _building(
                  v,
                  'greenhouse',
                  'greenhouse_$look',
                  2.1,
                  'garden-house',
                  'Greenhouses',
                  widget.onGarden,
                ),
                if (barn > 0)
                  _building(
                    v,
                    'barn',
                    'star_barn',
                    1.9,
                    'garden-barn',
                    'Star barn',
                    widget.onGarden,
                  ),
                _building(
                  v,
                  'pollinator',
                  'pollinator',
                  1.7,
                  'garden-pollinator',
                  'Pollinator',
                  widget.onCross,
                ),
                for (final (i, p) in v.spots('crew').take(crew).indexed)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Stack(
                        children: [
                          StandPic(
                            'gardener_$i',
                            foot: v.at(p),
                            scale: v.unit(p) * 1.3,
                          ),
                        ],
                      ),
                    ),
                  ),
                if (cloud > 0)
                  Positioned(
                    left: v.size.width * 0.16,
                    top: v.size.height * 0.335,
                    child: IgnorePointer(
                      child: Bob(
                        time: time,
                        phase: 2,
                        pace: 0.4,
                        sway: 22,
                        child: SeaPic('rain_cloud', width: v.size.width * 0.14),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: LandmarkLightsPainter(
                          time,
                          lights: LandmarkLights.garden,
                          level: lit,
                          unit: v.size.width * 0.011,
                          scale: v.size,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: v.size.width * 0.24 - LandmarkMedal.size / 2,
                  top: v.size.height * 0.225 - LandmarkMedal.size / 2,
                  child: const LandmarkMedal(IslandId.stargarden),
                ),
                for (final (i, k) in keepsakesAt(
                  ref,
                  IslandId.stargarden,
                ).indexed)
                  Keepsake(
                    k,
                    foot: Offset(
                      v.size.width * (i == 0 ? 0.27 : 0.77),
                      v.size.height * (i == 0 ? 0.535 : 0.53),
                    ),
                    height: v.size.height * 0.095,
                  ),
                Positioned(
                  left: v.size.width * 0.50 - FolkBubble.size / 2,
                  top: math.max(
                    v.size.height * 0.235 - FolkBubble.size,
                    MediaQuery.paddingOf(context).top + 122,
                  ),
                  child: const FolkBubble(Folk.ondo),
                ),
                ..._beds(v, time, plots),
                _Visitor(time: time, area: v.size, onDust: _visited),
              ],
            ),
            for (final f in _floats)
              _Floating(
                key: ObjectKey(f),
                float: f,
                width: size.width,
                onDone: () => setState(() => _floats.remove(f)),
              ),
          ],
        );
      },
    );
  }

  /// How big a bed is: a young garden's few are bigger.
  static double bedScale(int plots) => plots <= 8
      ? 1.62
      : plots <= 14
      ? 1.42
      : 1.2;

  /// Where bed [i] of [plots] can be tapped; its foot is near the bottom.
  static Rect bedBox(SceneView v, int i, int plots) {
    final p = v.spots('plots')[i];
    final w = math.max(54.0, v.unit(p) * bedScale(plots));
    return Rect.fromLTWH(
      v.at(p).dx - w / 2,
      v.at(p).dy - w * 0.86,
      w,
      w * 1.28,
    );
  }

  /// How far a bed reaches over the left and right edge of the screen: its
  /// label stays on it. The scenery hangs over both sides alike.
  static (double, double) _hangs(SceneView v, Rect bed) {
    final over = (v.size.width - v.screen.width) / 2;
    return (
      math.max(0, over - bed.left),
      math.max(0, bed.right - (v.size.width - over)),
    );
  }

  List<Widget> _beds(SceneView v, ValueNotifier<double> time, int plots) {
    // Back to front, so a near star covers the bed behind it.
    final order = [
      for (var i = 0; i < plots; i++) i,
    ]..sort((a, b) => v.spots('plots')[a].$2.compareTo(v.spots('plots')[b].$2));
    // The middle of what the bars leave free: labels are read there first.
    final middle = Offset(v.size.width / 2, v.size.height * 0.62);
    double far(int i) => (bedBox(v, i, plots).center - middle).distance;
    final near = [for (var i = 0; i < plots; i++) i]
      ..sort((a, b) => far(a).compareTo(far(b)));
    return [
      for (final i in order)
        Positioned.fromRect(
          rect: bedBox(v, i, plots),
          child: _Bed(
            plot: i,
            near: near,
            hangs: _hangs(v, bedBox(v, i, plots)),
            time: time,
            onTap: (at) => _tapBed(i, at),
            onHold: () => widget.onPlot(i),
          ),
        ),
    ];
  }

  void _visited(double dust, Offset global) {
    final box = context.findRenderObject()! as RenderBox;
    earned(dust, box.globalToLocal(global));
  }

  Widget _building(
    SceneView v,
    String spot,
    String pic,
    double k,
    String key,
    String label,
    VoidCallback onTap,
  ) {
    final p = v.spots(spot).first;
    final scale = v.unit(p) * k;
    final box = StandPic.box(pic, v.at(p), scale);
    return Positioned.fromRect(
      rect: box,
      child: _spot(
        key,
        label,
        onTap,
        Stack(
          clipBehavior: Clip.none,
          children: [StandPic(pic, foot: v.at(p) - box.topLeft, scale: scale)],
        ),
      ),
    );
  }

  Widget _spot(String key, String label, VoidCallback onTap, Widget? child) =>
      Semantics(
        button: true,
        label: tr(label),
        child: GestureDetector(
          key: Key(key),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: child ?? const SizedBox.expand(),
          ),
        ),
      );
}

/// Ondo, with a word under them when they are away or back.
class _OndoTag extends ConsumerWidget {
  const _OndoTag({required this.width});
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (away, minutes) = ref.watch(
      gameProvider.select((m) {
        final r = GardenRules.of(m.game!).run;
        return r == null
            ? (false, 0)
            : (true, (GardenRules.runLeft(r, c.now).inSeconds / 60).ceil());
      }),
    );
    final back = away && minutes == 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Opacity(
          opacity: away && !back ? 0.45 : 1,
          child: SeaPic('ondo', width: width * (away && !back ? 0.6 : 1)),
        ),
        if (away)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: back ? Palette.moonGold : const Color(0xCC2B2060),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Txt(
              back ? 'Back!' : shortLeft(Duration(minutes: minutes)),
              style: baloo(
                14,
                weight: 700,
                height: 1.3,
                color: back ? Palette.skyTop : Palette.text,
              ),
            ),
          ),
      ],
    );
  }
}

/// One bed. It watches only itself, so a harvest redraws one bed.
class _Bed extends ConsumerWidget {
  const _Bed({
    required this.plot,
    required this.near,
    required this.hangs,
    required this.time,
    required this.onTap,
    required this.onHold,
  });

  /// More planted beds than this, and only those that need the player keep
  /// their label: 24 of them covered the stars. Of the ripe ones, one bed
  /// speaks for its family: the fullest, nearest the middle.
  static const int roomy = 14;

  final int plot;

  /// Every plot, the middle of the garden first.
  final List<int> near;
  final (double, double) hangs;
  final ValueNotifier<double> time;
  final ValueChanged<Offset> onTap;
  final VoidCallback onHold;

  int? _speaker(GardenState s, int family, DateTime now) {
    int? best;
    for (final i in near) {
      if (i >= s.plots.length) continue;
      final kind = s.plots[i].kind;
      if (kind == null || Stargarden.familyOf(kind) != family) continue;
      if (!GardenRules.ripe(s, i, now)) continue;
      if (best == null || s.plots[i].stored > s.plots[best].stored) best = i;
    }
    return best;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final v = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        if (plot >= s.plots.length) return null;
        final p = s.plots[plot];
        final crowded = s.plots.where((p) => p.kind != null).length > roomy;
        return (
          kind: p.kind,
          part: (GardenRules.progress(s, plot, c.now) * 50).floor() / 50,
          left: shortLeft(GardenRules.left(s, plot, c.now)),
          stored: p.stored,
          wet: p.misted || GardenRules.rained(s, plot),
          speaks:
              crowded &&
              p.kind != null &&
              _speaker(s, Stargarden.familyOf(p.kind!), c.now) == plot,
          crowded: crowded,
        );
      }),
    );
    if (v == null) return const SizedBox.shrink();
    final kind = v.kind;
    final ripe = kind != null && v.part >= 1;
    final ready = v.stored + (ripe ? 1 : 0);
    final name = kind == null ? '' : tr(Stargarden.nameOf(kind));
    return Semantics(
      button: true,
      label: kind == null
          ? tr('Empty plot {0}: plant a star', [plot + 1])
          : ready > 0
          ? tr('{0}: harvest {1}', [name, ready])
          : tr('{0}: ready in {1}', [name, v.left]),
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('plot-$plot'),
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => onTap(d.globalPosition),
        onLongPress: onHold,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final h = box.maxHeight;
            final scale = w * 0.98;
            final foot = Offset(w / 2, h - w * 0.42);
            final young = kind != null && v.part < 0.25 && ready == 0;
            final pic = kind == null
                ? 'bed_0'
                : young
                ? 'bed_1'
                : 'bed_3';
            // The stalk's tip, where the star sits.
            final tip = StandPic.box(pic, foot, scale).top;
            final star = w * (ready > 0 ? 0.84 : 0.36 + 0.34 * v.part);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                if (ready > 0)
                  Positioned(
                    left: -w * 0.1,
                    top: tip - w * 0.55,
                    width: w * 1.2,
                    height: w * 1.2,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [Color(0x73FFE7A3), Color(0x00FFE7A3)],
                        ),
                      ),
                    ),
                  ),
                StandPic(pic, foot: foot, scale: scale),
                if (kind == null)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: foot.dy - w * 0.36,
                    child: Icon(
                      Icons.add_circle_rounded,
                      color: Palette.text.withValues(alpha: 0.85),
                      size: w * 0.32,
                    ),
                  )
                else if (!young)
                  Positioned(
                    left: (w - star) / 2,
                    top: tip + w * 0.04 - star / 2,
                    width: star,
                    height: star,
                    child: _BobIf(
                      time: time,
                      phase: plot * 0.9,
                      still: ready == 0,
                      child: Opacity(
                        opacity: ready > 0 ? 1 : 0.5 + 0.35 * v.part,
                        child: IslandPic(starPic(kind), height: star),
                      ),
                    ),
                  ),
                // Ripe means it waits for the player: a gardener would have
                // put it in the barn if there was room.
                if (kind != null &&
                    (!v.crowded || (ripe ? v.speaks : ready == 0 && !v.wet)))
                  Positioned(
                    key: Key('bed-tag-$plot'),
                    left: 2 + hangs.$1,
                    right: 2 + hangs.$2,
                    bottom: 0,
                    child: Center(
                      child: _BedTag(
                        text: ready > 1
                            ? 'x$ready'
                            : ready == 1
                            ? 'Ripe!'
                            : v.left,
                        ripe: ready > 0,
                        wet: v.wet && ready == 0,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BedTag extends StatelessWidget {
  const _BedTag({required this.text, required this.ripe, required this.wet});
  final String text;
  final bool ripe;
  final bool wet;

  @override
  Widget build(BuildContext context) {
    final color = ripe ? Palette.skyTop : Palette.text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: ripe ? Palette.moonGold : const Color(0xD92B2060),
        borderRadius: BorderRadius.circular(9),
      ),
      child: FittedBox(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (wet)
              const Icon(
                Icons.water_drop_rounded,
                size: 13,
                color: Color(0xFF8FD8FF),
              ),
            Txt(
              text,
              style: baloo(14, weight: 700, height: 1.25, color: color).tabular,
            ),
          ],
        ),
      ),
    );
  }
}

/// A moth to shoo or, on a night of falling stars, a star to catch.
class _Visitor extends ConsumerWidget {
  const _Visitor({
    required this.time,
    required this.area,
    required this.onDust,
  });

  final ValueNotifier<double> time;
  final Size area;
  final void Function(double dust, Offset at) onDust;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (here, falling, seed) = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        // Nothing to nibble in a garden without stars.
        return (
          s.harvests > 0 && GardenRules.visitorHere(s, c.now),
          GardenRules.shower(c.now),
          s.moths,
        );
      }),
    );
    if (!here) return const SizedBox.shrink();
    const box = 60.0;
    final x0 = area.width * (0.2 + 0.5 * Seeded.unit(seed, 5));
    final y0 = area.height * (0.42 + 0.3 * Seeded.unit(seed, 6));
    Offset at(double t) => Offset(
      (x0 + math.sin(t * 0.7) * area.width * 0.12).clamp(
        0,
        math.max(0, area.width - box),
      ),
      (y0 + math.sin(t * 1.1) * area.height * 0.06).clamp(
        0,
        math.max(0, area.height - box),
      ),
    );
    return ValueListenableBuilder<double>(
      valueListenable: time,
      child: Semantics(
        button: true,
        label: tr(falling ? 'Catch the falling star' : 'Shoo the moth'),
        excludeSemantics: true,
        child: GestureDetector(
          key: const Key('garden-visitor'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final box = context.findRenderObject();
            final where = box is RenderBox
                ? box.localToGlobal(box.size.center(Offset.zero))
                : Offset.zero;
            onDust(c.greetVisitor(), where);
          },
          child: Center(
            child: IslandPic(
              falling ? 'falling_star' : 'star_moth',
              height: 38,
            ),
          ),
        ),
      ),
      builder: (_, t, child) {
        final p = at(t);
        return Positioned(
          left: p.dx,
          top: p.dy,
          width: box,
          height: box,
          child: child!,
        );
      },
    );
  }
}

class _Floating extends StatelessWidget {
  const _Floating({
    super.key,
    required this.float,
    required this.width,
    required this.onDone,
  });

  final _Float float;
  final double width;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 1100),
    onEnd: onDone,
    builder: (_, t, child) => Positioned(
      left: (float.at.dx - 90).clamp(0, math.max(0, width - 180)),
      width: 180,
      top: float.at.dy - 46 - 34 * Curves.easeOut.transform(t),
      child: IgnorePointer(
        child: Opacity(opacity: t < 0.7 ? 1 : (1 - t) / 0.3, child: child),
      ),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        float.text,
        style: baloo(17, weight: 800, color: Palette.moonGold).copyWith(
          shadows: const [Shadow(color: Color(0xCC2B2060), blurRadius: 6)],
        ),
      ),
    ),
  );
}

/// Bobs [child] while there is something to pick.
class _BobIf extends StatelessWidget {
  const _BobIf({
    required this.time,
    required this.phase,
    required this.child,
    this.still = false,
  });

  final ValueNotifier<double> time;
  final double phase;
  final bool still;
  final Widget child;

  @override
  Widget build(BuildContext context) => still
      ? child
      : Bob(time: time, phase: phase, reach: 3, pace: 1.6, child: child);
}

/// Stars that twinkle, more with every constellation finished, and now and
/// then one that falls.
class StarryPainter extends CustomPainter {
  StarryPainter(this.time, {required this.done, this.share = 0.38})
    : super(repaint: time);

  /// How much of the picture is sky.
  final double share;

  final ValueNotifier<double> time;

  /// Constellations finished: the more, the brighter the night.
  final int done;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    final h = size.height;
    final p = Paint();
    for (var i = 0; i < 22 + done * 2; i++) {
      final a = (0.5 + 0.5 * math.sin(t * 1.1 + i * 1.7)) * 0.95;
      final c = Offset(
        Seeded.unit(21, i, 1) * w,
        Seeded.unit(21, i, 2) * h * share,
      );
      final r = 1.0 + 1.5 * Seeded.unit(21, i, 3);
      p.color = Palette.windowGlow.withValues(alpha: 0.18 * a);
      canvas.drawCircle(c, r * 3, p);
      p.color = Colors.white.withValues(alpha: a);
      canvas
        ..drawRect(Rect.fromCenter(center: c, width: r * 5 * a, height: 0.8), p)
        ..drawRect(Rect.fromCenter(center: c, width: 0.8, height: r * 5 * a), p)
        ..drawCircle(c, r * 0.8, p);
    }
    // One falls every nine seconds.
    final turn = (t / 9).floor();
    final part = (t % 9) / 1.1;
    if (part < 1) {
      final from = Offset(
        w * (0.25 + 0.7 * Seeded.unit(22, turn, 1)),
        h * (0.04 + 0.10 * Seeded.unit(22, turn, 2)),
      );
      final head = from + Offset(-w * 0.36, h * 0.12) * part;
      final tail = head + Offset(w * 0.15, -h * 0.05);
      canvas.drawLine(
        head,
        tail,
        Paint()
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              const Color(0xFFFFF6D8)
                  .withValues(alpha: math.sin(part * math.pi)),
              const Color(0x00FFF6D8),
            ],
          ).createShader(Rect.fromPoints(head, tail)),
      );
    }
  }

  @override
  bool shouldRepaint(StarryPainter old) => old.time != time || old.done != done;
}

/// Fireflies over the beds, and petals the wishing tree lets go.
class FireflyPainter extends CustomPainter {
  FireflyPainter(this.time) : super(repaint: time);

  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    final h = size.height;
    final p = Paint();
    for (var i = 0; i < 16; i++) {
      final a = math.max(0, math.sin(t * 0.9 + i * 2.1)).toDouble();
      final c = Offset(
        Seeded.unit(23, i, 1) * w + math.sin(t * 0.35 + i) * 26,
        h * (0.42 + 0.45 * Seeded.unit(23, i, 2)) +
            math.cos(t * 0.5 + i * 1.3) * 16,
      );
      p.color = const Color(0xFFFFE27A).withValues(alpha: 0.18 * a);
      canvas.drawCircle(c, 6, p);
      p.color = const Color(0xFFFFF7D0).withValues(alpha: 0.95 * a);
      canvas.drawCircle(c, 1.7, p);
    }
    for (var i = 0; i < 12; i++) {
      final part =
          (Seeded.unit(24, i, 1) + t * (0.03 + 0.02 * Seeded.unit(24, i, 2))) %
          1;
      final c = Offset(
        w * (-0.1 + 1.2 * ((Seeded.unit(24, i, 3) + part * 0.45) % 1)) +
            math.sin(t * 1.1 + i) * 10,
        h * (0.25 + 0.7 * part),
      );
      p.color = const Color(0xFFFFB3E2)
          .withValues(alpha: 0.75 * math.sin(part * math.pi));
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(t * 1.2 + i)
        ..drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: 7,
            height: 2.2 + 2.4 * math.sin(t * 2 + i).abs(),
          ),
          p,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(FireflyPainter old) => old.time != time;
}
