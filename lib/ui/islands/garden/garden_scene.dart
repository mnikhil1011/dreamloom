import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/stargarden.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/seeded.dart';
import '../../../game/engine/stargarden.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../sea/sea_parts.dart' show SeaPic;
import 'garden_parts.dart';

/// How the beds are laid out in a space of [size]: as big as they can be
/// while they all fit, and never too small to tap.
class BedGrid {
  factory BedGrid(Size size, int plots) {
    for (var c = 3; c <= 12; c++) {
      final w = math.min(size.width / c, 118.0);
      if (w < minCell) break;
      if ((plots / c).ceil() * w * aspect <= size.height) {
        return BedGrid._(c, w);
      }
    }
    // They scroll.
    final c = math.max(1, (size.width / minCell).floor());
    return BedGrid._(c, size.width / c);
  }

  const BedGrid._(this.columns, this.cell);

  static const double minCell = 60;
  static const double aspect = 1.28;

  final int columns;
  final double cell;
  double get height => cell * aspect;
}

/// The Stargarden itself: the night above, the buildings on their clouds
/// and every bed with what grows in it.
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

class GardenSceneState extends ConsumerState<GardenScene>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(
    (d) => _time.value = d.inMicroseconds / 1e6,
  );
  final ValueNotifier<double> _time = ValueNotifier(0);
  final List<_Float> _floats = [];
  Size _size = Size.zero;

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
    super.dispose();
  }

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
    final (plots, house, barn, cloud, crew, sky) = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        return (
          s.plots.length,
          s.level(GardenUpgrade.greenhouse),
          s.level(GardenUpgrade.barn),
          s.level(GardenUpgrade.cloud),
          s.level(GardenUpgrade.gardener),
          GardenRules.finishedCount(s),
        );
      }),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final size = _size = Size(box.maxWidth, box.maxHeight);
        if (size.shortestSide < 40) return const SizedBox.shrink();
        final top = math.min(
          230.0,
          math.max(size.height * 0.36, math.min(96.0, size.height * 0.45)),
        );
        final grid = BedGrid(
          Size(size.width - 12, size.height - top - 6),
          plots,
        );
        final look = house >= 6
            ? 3
            : house >= 4
            ? 2
            : house >= 2
            ? 1
            : 0;
        final u = math.min(top, size.width * 0.5);
        return ClipRect(
          child: Stack(
            // A visitor that is away must not shrink the scene.
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: GardenPainter(_time, lawn: top, done: sky),
                  ),
                ),
              ),
              // The night sky is a button of its own.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: top * 0.6,
                child: _spot('garden-sky', 'The night sky', widget.onSky, null),
              ),
              _place(
                left: size.width * 0.01,
                top: 0,
                child: _Bob(
                  time: _time,
                  phase: 0,
                  child: _spot(
                    'garden-ondo',
                    'Ondo, the sky-whale',
                    widget.onOndo,
                    _OndoTag(width: u * 0.78),
                  ),
                ),
              ),
              _place(
                right: size.width * 0.01,
                bottom: size.height - top - 6,
                child: _spot(
                  'garden-house',
                  'Greenhouses',
                  widget.onGarden,
                  SeaPic('greenhouse_$look', width: u * 0.92),
                ),
              ),
              if (barn > 0)
                _place(
                  left: size.width * 0.01,
                  bottom: size.height - top - 8,
                  child: _spot(
                    'garden-barn',
                    'Star barn',
                    widget.onGarden,
                    SeaPic('star_barn', width: u * 0.42),
                  ),
                ),
              _place(
                left: size.width * 0.5 - u * 0.32,
                bottom: size.height - top - 10,
                child: _spot(
                  'garden-pollinator',
                  'Pollinator',
                  widget.onCross,
                  SeaPic('pollinator', width: u * 0.5),
                ),
              ),
              for (var i = 0; i < crew; i++)
                _place(
                  left: size.width * 0.5 + u * (0.16 + 0.13 * i) - u * 0.06,
                  bottom: size.height - top - 12 - (i.isOdd ? 6 : 0),
                  child: IgnorePointer(
                    child: SeaPic('gardener_$i', width: u * 0.2),
                  ),
                ),
              if (cloud > 0)
                _place(
                  left: size.width * 0.52,
                  top: top * 0.08,
                  child: IgnorePointer(
                    child: _Bob(
                      time: _time,
                      phase: 2,
                      child: SeaPic('rain_cloud', width: u * 0.34),
                    ),
                  ),
                ),
              Positioned(
                left: 6,
                right: 6,
                top: top + 2,
                bottom: 0,
                child: SingleChildScrollView(
                  key: const Key('garden-beds'),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0, size.height - top - 6),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < plots; i += grid.columns)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (
                                  var k = i;
                                  k < math.min(plots, i + grid.columns);
                                  k++
                                )
                                  SizedBox(
                                    width: grid.cell,
                                    height: grid.height,
                                    child: _Bed(
                                      plot: k,
                                      time: _time,
                                      onTap: (at) => _tapBed(k, at),
                                      onHold: () => widget.onPlot(k),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _Visitor(time: _time, area: size, onDust: earned),
              for (final f in _floats)
                _Floating(
                  key: ObjectKey(f),
                  float: f,
                  width: size.width,
                  onDone: () => setState(() => _floats.remove(f)),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _place({
    double? left,
    double? right,
    double? top,
    double? bottom,
    required Widget child,
  }) => Positioned(
    left: left,
    right: right,
    top: top,
    bottom: bottom,
    child: child,
  );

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
              color: back ? Palette.moonGold : const Color(0xCC17143E),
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
    required this.time,
    required this.onTap,
    required this.onHold,
  });

  final int plot;
  final ValueNotifier<double> time;
  final ValueChanged<Offset> onTap;
  final VoidCallback onHold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final v = ref.watch(
      gameProvider.select((m) {
        final s = GardenRules.of(m.game!);
        if (plot >= s.plots.length) return null;
        final p = s.plots[plot];
        return (
          kind: p.kind,
          part: (GardenRules.progress(s, plot, c.now) * 50).floor() / 50,
          left: shortLeft(GardenRules.left(s, plot, c.now)),
          stored: p.stored,
          wet: p.misted || GardenRules.rained(s, plot),
          tended: GardenRules.tended(s, plot),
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
            final bed = w * 0.92;
            // The stalk's tip, where the star sits.
            final tip = h - w * 0.10 - bed * 0.80;
            final young = kind != null && v.part < 0.25 && ready == 0;
            final star = w * (ready > 0 ? 0.68 : 0.30 + 0.3 * v.part);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: (w - bed) / 2,
                  bottom: w * 0.10,
                  child: SeaPic(
                    kind == null
                        ? 'bed_0'
                        : young
                        ? 'bed_1'
                        : 'bed_3',
                    width: bed,
                  ),
                ),
                if (kind == null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: w * 0.10 + bed * 0.24,
                    child: Icon(
                      Icons.add_circle_rounded,
                      color: Palette.text.withValues(alpha: 0.85),
                      size: w * 0.32,
                    ),
                  )
                else if (!young)
                  Positioned(
                    left: (w - star) / 2,
                    top: tip + w * 0.14 - star / 2,
                    width: star,
                    height: star,
                    child: _Bob(
                      time: time,
                      phase: plot * 0.9,
                      still: ready == 0,
                      child: Opacity(
                        opacity: ready > 0 ? 1 : 0.5 + 0.35 * v.part,
                        child: IslandPic(starPic(kind), height: star),
                      ),
                    ),
                  ),
                if (kind != null)
                  Positioned(
                    left: 2,
                    right: 2,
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
                        tended: v.tended,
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
  const _BedTag({
    required this.text,
    required this.ripe,
    required this.wet,
    required this.tended,
  });
  final String text;
  final bool ripe;
  final bool wet;
  final bool tended;

  @override
  Widget build(BuildContext context) {
    final color = ripe ? Palette.skyTop : Palette.text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: ripe ? Palette.moonGold : const Color(0xD917143E),
        borderRadius: BorderRadius.circular(9),
      ),
      child: FittedBox(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tended) Icon(Icons.person_rounded, size: 13, color: color),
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
          onTap: () => onDust(c.greetVisitor(), at(time.value)),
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
          shadows: const [Shadow(color: Color(0xCC17143E), blurRadius: 6)],
        ),
      ),
    ),
  );
}

/// Bobs [child] gently, as if on a cloud.
class _Bob extends StatelessWidget {
  const _Bob({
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
      : ValueListenableBuilder<double>(
          valueListenable: time,
          child: RepaintBoundary(child: child),
          builder: (_, t, child) => Transform.translate(
            offset: Offset(0, math.sin(t * 1.6 + phase) * 3),
            child: child,
          ),
        );
}

/// The night, the last constellations finished, and the cloud lawn.
class GardenPainter extends CustomPainter {
  GardenPainter(this.time, {required this.lawn, required this.done})
    : super(repaint: time);

  final ValueNotifier<double> time;

  /// Where the lawn begins.
  final double lawn;

  /// Constellations finished: the more, the brighter the night.
  final int done;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x001C1748), Color(0xFF4B3A86), Color(0xFF8A64AE)],
        ).createShader(Rect.fromLTWH(0, 0, w, lawn)),
    );
    final p = Paint();
    for (var i = 0; i < 26 + done * 2; i++) {
      p.color = Palette.windowGlow.withValues(
        alpha: 0.45 + 0.4 * math.sin(t * 1.3 + i * 1.7),
      );
      canvas.drawCircle(
        Offset(Seeded.unit(21, i, 1) * w, Seeded.unit(21, i, 2) * lawn * 0.85),
        0.9 + Seeded.unit(21, i, 3),
        p,
      );
    }
    // Rows of soft cloud, back to front.
    for (final (y, r, c) in [
      (lawn - 26, 30.0, const Color(0xFF9C82CC)),
      (lawn - 4, 26.0, const Color(0xFFB59BDD)),
    ]) {
      p.color = c;
      final n = (w / (r * 1.25)).ceil() + 1;
      for (var i = 0; i <= n; i++) {
        canvas.drawCircle(
          Offset(
            i * r * 1.25 + math.sin(t * 0.2 + y) * 5,
            y + 8 * math.sin(i * 1.9 + y),
          ),
          r,
          p,
        );
      }
      canvas.drawRect(Rect.fromLTRB(0, y + 10, w, h), p);
    }
    canvas.drawRect(
      Rect.fromLTRB(0, lawn + 6, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB59BDD), Color(0xFF6E58AE), Color(0xFF2A2560)],
        ).createShader(Rect.fromLTRB(0, lawn + 6, w, h)),
    );
  }

  @override
  bool shouldRepaint(GardenPainter old) => old.lawn != lawn || old.done != done;
}
