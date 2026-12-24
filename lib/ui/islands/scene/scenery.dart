import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../widgets/idle.dart';
import '../../../app/theme.dart';
import '../island_art.dart';
import 'scene_data.g.dart';

export 'scene_data.g.dart' show Spot;

/// Where things stand in a scenery that covers a screen.
class SceneView {
  SceneView(this.name, this.screen, {required double aspect})
    : size = screen.width / screen.height > aspect
          ? Size(screen.width, screen.width / aspect)
          : Size(screen.height * aspect, screen.height);

  final String name;
  final Size screen;

  /// The whole scenery on this screen; its edges hang over.
  final Size size;

  List<Spot> spots(String kind) => scenerySpots[name]![kind]!;

  Offset at(Spot s) => Offset(s.$1 * size.width, s.$2 * size.height);

  /// One metre there, in pixels of the screen.
  double unit(Spot s) => s.$3 * size.width;
}

/// A picture whose foot stands on [foot], [scale] pixels to a metre.
class StandPic extends StatelessWidget {
  const StandPic(
    this.name, {
    super.key,
    required this.foot,
    required this.scale,
    this.shadow = true,
    this.child,
  });

  final String name;
  final Offset foot;
  final double scale;

  /// A soft shadow on the ground under it.
  final bool shadow;

  /// Drawn over the picture, in its box.
  final Widget? child;

  static Rect box(String name, Offset foot, double scale) {
    final p = islandPics[name] ?? (1, 1, 0.5, 1);
    return Rect.fromLTWH(
      foot.dx - p.$3 * scale,
      foot.dy - p.$4 * scale,
      p.$1 * scale,
      p.$2 * scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = box(name, foot, scale);
    final pic = IslandPic(name, height: r.height);
    return Positioned.fromRect(
      rect: r,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          if (shadow)
            Positioned(
              left: foot.dx - r.left - scale * 0.5,
              top: foot.dy - r.top - scale * 0.2,
              width: scale,
              height: scale * 0.42,
              child: const DecoratedBox(
                decoration: ShapeDecoration(
                  shape: OvalBorder(),
                  gradient: RadialGradient(
                    colors: [Color(0x660A0830), Color(0x000A0830)],
                  ),
                ),
              ),
            ),
          pic,
          ?child,
        ],
      ),
    );
  }
}

/// Moves [child] up and down a little, as if it floats.
class Bob extends StatelessWidget {
  const Bob({
    super.key,
    required this.time,
    required this.child,
    this.phase = 0,
    this.reach = 4,
    this.sway = 0,
    this.pace = 1.2,
  });

  final ValueNotifier<double> time;
  final double phase;
  final double reach;
  final double sway;
  final double pace;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: time,
    child: RepaintBoundary(child: child),
    builder: (_, t, child) => Transform.translate(
      offset: Offset(
        math.sin(t * pace * 0.66 + phase) * sway,
        math.sin(t * pace + phase * 2) * reach,
      ),
      child: child,
    ),
  );
}

/// A place that fills the whole screen (1.6.2). Three painted layers lie
/// behind and in front of what the player owns; they slide at their own
/// pace when the scene is dragged, so it has depth. It drifts a little on
/// its own, and stands still when animations are off.
class SceneryStage extends StatefulWidget {
  const SceneryStage({
    super.key,
    required this.name,
    required this.things,
    this.aspect = 0.6,
    this.focus = const Offset(0.5, 0.6),
    this.air,
    this.over,
    this.near = true,
    this.layers,
  });

  /// The pictures assets/scenery/NAME_back, _land and _near.
  final String name;
  final double aspect;

  /// What is in the middle of the screen at first.
  final Offset focus;

  /// What stands on the land, back to front.
  final List<Widget> Function(SceneView view, ValueNotifier<double> time)
  things;

  /// Moving air between the far picture and the land, and over it all.
  final CustomPainter Function(ValueNotifier<double> time)? air;
  final CustomPainter Function(ValueNotifier<double> time)? over;
  final bool near;

  /// Draws a layer some other way than from its picture.
  final Widget Function(String layer)? layers;

  @override
  State<SceneryStage> createState() => SceneryStageState();
}

class SceneryStageState extends State<SceneryStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> time = ValueNotifier(0);

  /// How far the land has slid from where it began.
  final ValueNotifier<Offset> _pan = ValueNotifier(Offset.zero);
  Offset _held = Offset.zero;
  Offset _speed = Offset.zero;
  double _last = 0;
  SceneView? _view;
  Rect _room = Rect.zero;

  final _pace = IdlePace();

  void _tick(Duration d) {
    if (_pace.skip(d, busy: _speed != Offset.zero)) return;
    final t = d.inMicroseconds / 1e6;
    final dt = (t - _last).clamp(0.0, 0.05);
    _last = t;
    time.value = t;
    if (_speed != Offset.zero) {
      _held = _keep(_held + _speed * dt);
      _speed *= math.pow(0.02, dt).toDouble();
      if (_speed.distance < 6) _speed = Offset.zero;
    }
    _pan.value = _keep(
      _held + Offset(math.sin(t * 0.21) * 9, math.sin(t * 0.17) * 3),
    );
  }

  Offset _keep(Offset o) => Offset(
    o.dx.clamp(_room.left, _room.right),
    o.dy.clamp(_room.top, _room.bottom),
  );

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
    time.dispose();
    _pan.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d) {
    _speed = Offset.zero;
    _held = _keep(_held + d.delta);
    _pan.value = _held;
  }

  void _letGo(DragEndDetails d) {
    if (_ticker.isActive) _speed = d.velocity.pixelsPerSecond * 0.7;
  }

  Widget _layer(String layer, SceneView v, double dpr) =>
      widget.layers?.call(layer) ??
      Image.asset(
        'assets/scenery/${widget.name}_$layer.webp',
        width: v.size.width,
        height: v.size.height,
        fit: BoxFit.fill,
        cacheWidth: (v.size.width * dpr).ceil().clamp(1, 1200),
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final screen = Size(box.maxWidth, box.maxHeight);
      if (screen.isEmpty) return const SizedBox.shrink();
      final v = SceneView(widget.name, screen, aspect: widget.aspect);
      // Where the land begins: the focus in the middle, no edge showing.
      final start = Offset(
        (screen.width / 2 - widget.focus.dx * v.size.width).clamp(
          screen.width - v.size.width,
          0,
        ),
        (screen.height / 2 - widget.focus.dy * v.size.height).clamp(
          screen.height - v.size.height,
          0,
        ),
      );
      _view = v;
      _room = Rect.fromLTRB(
        math.min(0, screen.width - v.size.width - start.dx),
        math.min(0, screen.height - v.size.height - start.dy),
        math.max(0, -start.dx),
        math.max(0, -start.dy),
      );
      _held = _keep(_held);
      final dpr = MediaQuery.devicePixelRatioOf(context);
      Widget slide(double pace, Widget child) => Positioned(
        left: start.dx,
        top: start.dy,
        width: v.size.width,
        height: v.size.height,
        child: ValueListenableBuilder<Offset>(
          valueListenable: _pan,
          child: child,
          builder: (_, pan, child) =>
              Transform.translate(offset: _keep(pan) * pace, child: child),
        ),
      );
      return ClipRect(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: _drag,
          onPanEnd: _letGo,
          child: ColoredBox(
            color: Palette.skyTop,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                slide(0.55, RepaintBoundary(child: _layer('back', v, dpr))),
                if (widget.air != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(painter: widget.air!(time)),
                      ),
                    ),
                  ),
                slide(
                  1,
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: RepaintBoundary(child: _layer('land', v, dpr)),
                      ),
                      ...widget.things(v, time),
                    ],
                  ),
                ),
                if (widget.near)
                  slide(
                    1.35,
                    IgnorePointer(
                      child: Transform.scale(
                        scale: 1.08,
                        child: RepaintBoundary(child: _layer('near', v, dpr)),
                      ),
                    ),
                  ),
                if (widget.over != null)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(painter: widget.over!(time)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  /// The view last laid out, for things that fly over the scene.
  SceneView? get view => _view;
}
