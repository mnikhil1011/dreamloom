import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../world/world_camera.dart';
import 'luma_bubble.dart';
import 'luma_lessons.dart';
import 'pointing_finger.dart';
import '../../ui/widgets/txt.dart';

/// Finds the rectangle to point at, in the overlay's own coordinates, or
/// null when there is nothing to point at (yet). Called every frame, so a
/// target that moves (the camera pans) is followed.
typedef GuideTargetResolver = Rect? Function(RenderBox overlay);

/// Ready-made resolvers.
abstract final class GuideTargets {
  /// A widget, by its key (its whole box, padded).
  static GuideTargetResolver widget(GlobalKey key) => (overlay) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    final tl = overlay.globalToLocal(box.localToGlobal(Offset.zero));
    return tl & box.size;
  };

  /// A point in the world, through the camera: a circle of [radius]
  /// logical pixels at zoom 1 (it grows and shrinks with the zoom), drawn
  /// around the world point lifted by [lift] units (a building's middle).
  static GuideTargetResolver world({
    required GlobalKey worldKey,
    required WorldCamera camera,
    required WorldPoint point,
    double radius = 44,
    double lift = 0.5,
  }) => (overlay) {
    final box = worldKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    final local = camera.toScreen(WorldPoint(point.x, point.z, point.y + lift));
    final c = overlay.globalToLocal(box.localToGlobal(local));
    final r = radius * camera.zoom;
    return Rect.fromCircle(center: c, radius: r);
  };

  /// Any global rectangle from a callback (e.g. the game's own maths).
  static GuideTargetResolver global(Rect? Function() rect) => (overlay) {
    final r = rect();
    if (r == null) return null;
    return overlay.globalToLocal(r.topLeft) & r.size;
  };

  /// Nothing to point at: Luma just talks.
  static Rect? none(RenderBox overlay) => null;
}

/// One moment of the tutorial: Luma says 1–3 [lines] while the screen is
/// dimmed around the target.
@immutable
class GuideStep {
  const GuideStep({
    required this.targetResolver,
    required this.lines,
    this.allowTapThrough = true,
    this.doIt,
    this.waitForTarget,
    this.id,
  }) : assert(lines.length >= 1 && lines.length <= 3);

  /// Plain-text lines (all in Luma's talking mood).
  factory GuideStep.say(
    List<String> lines, {
    GuideTargetResolver targetResolver = GuideTargets.none,
    bool allowTapThrough = true,
    String? doIt,
  }) => GuideStep(
    targetResolver: targetResolver,
    lines: [for (final l in lines) LumaLine(l)],
    allowTapThrough: allowTapThrough,
    doIt: doIt,
  );

  final GuideTargetResolver targetResolver;
  final List<LumaLine> lines;

  /// Taps inside the cut-out reach the game underneath (and finish the
  /// step). When false, the cut-out only shows the target; a tap there
  /// just finishes the step.
  final bool allowTapThrough;

  /// The "now you try" prompt after the lines, while waiting for the
  /// target to be tapped.
  final String? doIt;

  /// Whether the step waits for a tap on the target after the lines.
  /// Defaults to true when there is a target and a [doIt] prompt.
  final bool? waitForTarget;
  final String? id;
}

/// Dims the screen except a cut-out around the step's target, with a
/// pulsing ring, an animated pointing finger, and Luma with a speech
/// bubble. Wraps the screen it explains ([child]).
///
/// - A tap finishes typing, then shows the next line.
/// - After the last line, the step ends on a tap, or, if it waits for the
///   target, when the target is tapped.
/// - "Skip" (top right, a real button for screen readers) ends it all.
class GuideOverlay extends StatefulWidget {
  const GuideOverlay({
    super.key,
    required this.child,
    this.step,
    this.onStepDone,
    this.onSkip,
    this.onSettings,
    this.skipLabel = 'Skip',
  });

  final Widget child;

  /// The current step, or null to show [child] alone.
  final GuideStep? step;
  final VoidCallback? onStepDone;
  final VoidCallback? onSkip;

  /// A Settings button beside Skip, if given.
  final VoidCallback? onSettings;
  final String skipLabel;

  @override
  State<GuideOverlay> createState() => GuideOverlayState();
}

class GuideOverlayState extends State<GuideOverlay>
    with SingleTickerProviderStateMixin {
  final _overlayKey = GlobalKey();
  final _typer = TypewriterController();
  late final Ticker _ticker = createTicker(_tick);
  double _t = 0;
  Rect? _target;
  int _line = 0;
  bool _typed = false;

  /// The player closed Luma's speech bubble for this step (her finger
  /// stays on the target).
  bool _bubbleHidden = false;

  /// Whether the bubble is closed (tests).
  bool get bubbleHidden => _bubbleHidden;

  /// The cut-out now, in overlay coordinates (tests).
  Rect? get target => _target;

  /// Which line is showing.
  int get lineIndex => _line;
  bool get waitingForTarget => _linesDone && _waits;

  bool get _linesDone =>
      widget.step != null && _line >= widget.step!.lines.length - 1 && _typed;

  bool get _waits {
    final s = widget.step;
    if (s == null) return false;
    return (s.waitForTarget ?? s.doIt != null) && _target != null;
  }

  @override
  void initState() {
    super.initState();
    if (widget.step != null) _ticker.start();
  }

  @override
  void didUpdateWidget(GuideOverlay oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(old);
    if (!identical(old.step, widget.step)) {
      _line = 0;
      _typed = false;
      _target = null;
      _bubbleHidden = false;
    }
    // Only tick (follow the target) while there is a step to show.
    if (widget.step != null && !_ticker.isActive) _ticker.start();
  }

  void _tick(Duration d) {
    _t = d.inMicroseconds / 1e6;
    final step = widget.step;
    if (step == null) {
      _ticker.stop();
      return;
    }
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      // Nothing moves: stop asking for frames and just check now and then
      // whether the target moved (a camera flight, a card opening).
      _ticker.stop();
      _poll ??= Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _follow(),
      );
      _follow();
      return;
    }
    _poll?.cancel();
    _poll = null;
    setState(() => _target = _resolve(step));
  }

  Timer? _poll;

  Rect? _resolve(GuideStep step) {
    final box = _overlayKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) return step.targetResolver(box);
    return null;
  }

  void _follow() {
    final step = widget.step;
    if (!mounted || step == null) {
      _poll?.cancel();
      _poll = null;
      return;
    }
    final r = _resolve(step);
    if (r != _target) setState(() => _target = r);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  /// A tap anywhere outside the cut-out (or anywhere, for screen readers).
  void advance() {
    final step = widget.step;
    if (step == null) return;
    if (_typer.isTyping) {
      _typer.finish();
      return;
    }
    if (_line < step.lines.length - 1) {
      setState(() {
        _line++;
        _typed = false;
      });
      return;
    }
    if (_waits) return; // the target must be tapped
    widget.onStepDone?.call();
  }

  void _targetTapped() {
    final step = widget.step;
    if (step == null) return;
    // Doing the thing always counts, even mid-sentence.
    widget.onStepDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.step;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final hole = _target?.inflate(8);
    return Material(
      type: MaterialType.transparency,
      child: _stack(step, reduce, hole),
    );
  }

  Widget _stack(GuideStep? step, bool reduce, Rect? hole) {
    return Stack(
      key: _overlayKey,
      fit: StackFit.expand,
      children: [
        Listener(
          behavior: HitTestBehavior.translucent,
          onPointerUp: (e) {
            if (step != null &&
                step.allowTapThrough &&
                hole != null &&
                hole.contains(e.localPosition)) {
              _targetTapped();
            }
          },
          child: widget.child,
        ),
        if (step != null) ...[
          _HoleBarrier(
            hole: step.allowTapThrough ? hole : null,
            child: Semantics(
              button: true,
              label: tr('Tutorial'),
              hint: tr('Double tap to continue'),
              onTap: advance,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) {
                  if (!step.allowTapThrough &&
                      hole != null &&
                      hole.contains(d.localPosition)) {
                    _targetTapped();
                  } else {
                    advance();
                  }
                },
                child: CustomPaint(
                  painter: GuideDimPainter(
                    hole: hole,
                    pulse: reduce ? 0.35 : (_t * 0.9) % 1,
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
          if (hole != null) _finger(hole, reduce),
          if (_bubbleHidden) _reopen(step, hole) else _luma(step, hole),
          _skipButton(),
        ],
      ],
    );
  }

  Widget _finger(Rect hole, bool reduce) {
    final size = MediaQuery.sizeOf(context);
    const w = 64.0, h = 96.0;
    // Point from below-right, unless that would leave the screen.
    final fromRight = hole.center.dx < size.width - w - 24;
    final fromBelow = hole.bottom + h * 0.8 < size.height - 140;
    final bob = reduce ? 0.0 : (math.sin(_t * 5) + 1) * 5;
    final press = reduce ? 0.0 : math.max(0.0, math.sin(_t * 5 - 1.2));
    // The fingertip sits on the edge of the cut-out, nudged by the bob.
    final edge = Offset(
      hole.center.dx + (fromRight ? 1 : -1) * hole.width * 0.22,
      fromBelow
          ? hole.center.dy + hole.height * 0.28
          : hole.center.dy - hole.height * 0.28,
    );
    final dir = Offset(fromRight ? 1 : -1, fromBelow ? 1 : -1);
    final tip = edge + dir * (6 + bob);
    final flipX = !fromRight, flipY = !fromBelow;
    return Positioned(
      left:
          tip.dx -
          (flipX
              ? w * (1 - PointingFingerPainter.tip.dx)
              : w * PointingFingerPainter.tip.dx),
      top:
          tip.dy -
          (flipY
              ? h * (1 - PointingFingerPainter.tip.dy)
              : h * PointingFingerPainter.tip.dy),
      width: w,
      height: h,
      child: IgnorePointer(
        child: Transform.scale(
          scaleX: flipX ? -1 : 1,
          scaleY: flipY ? -1 : 1,
          child: CustomPaint(
            key: const Key('guide-finger'),
            painter: PointingFingerPainter(press: press),
          ),
        ),
      ),
    );
  }

  Widget _luma(GuideStep step, Rect? hole) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    // Luma sits in the half of the screen away from the target.
    final top = hole != null && hole.center.dy > size.height * 0.5;
    final line = step.lines[_line.clamp(0, step.lines.length - 1)];
    final waiting = _linesDone && _waits;
    final more = _line < step.lines.length - 1;
    final hint = waiting
        ? (step.doIt ?? 'Tap it!')
        : _typed
        ? (more
              ? 'Tap to continue'
              : (step.doIt == null ? 'Tap to finish' : ''))
        : '';
    final bubble = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        LumaPortrait(mood: line.mood, size: 78),
        const SizedBox(width: 10),
        Flexible(
          child: SpeechBubble(
            tailLeft: true,
            closable: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  // The close button's corner.
                  padding: const EdgeInsets.only(right: 14),
                  child: Typewriter(
                    line.text,
                    key: ValueKey('${step.id}-$_line-${line.text}'),
                    controller: _typer,
                    style: baloo(
                      16,
                      weight: 600,
                      color: bubbleInk,
                      height: 1.25,
                    ),
                    onDone: () {
                      if (mounted) setState(() => _typed = true);
                    },
                  ),
                ),
                if (hint.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Txt(
                          hint,
                          key: const Key('guide-hint'),
                          style: baloo(
                            13,
                            weight: 700,
                            color: waiting
                                ? const Color(0xFFB0640A)
                                : bubbleInk.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                      if (!waiting) ...[
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: bubbleInk.withValues(alpha: 0.6),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
    final closable = Stack(
      clipBehavior: Clip.none,
      children: [
        bubble,
        Positioned(
          right: -6,
          top: -14,
          child: Semantics(
            button: true,
            label: tr('Hide Luma'),
            excludeSemantics: true,
            child: GestureDetector(
              key: const Key('guide-bubble-close'),
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _bubbleHidden = true),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: const Color(0xEE1B1842),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Palette.moonGold.withValues(alpha: 0.6),
                      ),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Palette.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    // Never over the target: big text or a small screen shrinks the
    // bubble to the room between the target and the screen edge.
    final topEdge = pad.top + 64;
    final bottomEdge = size.height - pad.bottom - 28;
    final room = hole == null
        ? size.height * 0.6
        : top
        ? hole.top - 12 - topEdge
        : bottomEdge - hole.bottom - 12;
    return Positioned(
      left: 14,
      right: 14,
      top: top ? topEdge : null,
      bottom: top ? null : pad.bottom + 28,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: advance,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: math.max(90, room)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: top ? Alignment.topLeft : Alignment.bottomLeft,
            child: SizedBox(width: size.width - 28, child: closable),
          ),
        ),
      ),
    );
  }

  /// With the bubble closed: a small Luma in the corner brings it back.
  Widget _reopen(GuideStep step, Rect? hole) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final top = hole != null && hole.center.dy > size.height * 0.5;
    return Positioned(
      left: 14,
      top: top ? pad.top + 64 : null,
      bottom: top ? null : pad.bottom + 28,
      child: Semantics(
        button: true,
        label: tr('Show Luma again'),
        excludeSemantics: true,
        child: GestureDetector(
          key: const Key('guide-bubble-open'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _bubbleHidden = false),
          child: LumaPortrait(
            mood: step.lines[_line.clamp(0, step.lines.length - 1)].mood,
            size: 52,
          ),
        ),
      ),
    );
  }

  Widget _skipButton() {
    final pad = MediaQuery.paddingOf(context);
    final settings = widget.onSettings;
    // A solid pill over the top bar's own buttons (1.5: they used to show
    // through and overlap).
    return Positioned(
      top: pad.top + 6,
      right: 4,
      child: Container(
        constraints: const BoxConstraints(minWidth: 152, minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1842),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0x55F4F1FF)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (settings != null) ...[
              IconButton(
                key: const Key('guide-settings'),
                tooltip: tr('Settings'),
                onPressed: settings,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.settings_rounded, color: Palette.text),
              ),
              const SizedBox(width: 6),
            ],
            _skip(),
          ],
        ),
      ),
    );
  }

  Widget _skip() {
    return Semantics(
      button: true,
      label: tr('Skip tutorial'),
      excludeSemantics: true,
      onTap: widget.onSkip,
      child: TextButton(
        key: const Key('guide-skip'),
        onPressed: widget.onSkip,
        style: TextButton.styleFrom(
          foregroundColor: Palette.text,
          backgroundColor: Colors.transparent,
          minimumSize: const Size(72, 48),
          shape: const StadiumBorder(),
        ),
        child: Txt(widget.skipLabel, style: baloo(14, weight: 700)),
      ),
    );
  }
}

/// Lets pointer events inside [hole] fall through to what is underneath.
class _HoleBarrier extends SingleChildRenderObjectWidget {
  const _HoleBarrier({required this.hole, super.child});
  final Rect? hole;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderHole(hole);

  @override
  void updateRenderObject(BuildContext context, _RenderHole r) => r.hole = hole;
}

class _RenderHole extends RenderProxyBox {
  _RenderHole(this.hole);
  Rect? hole;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (hole?.contains(position) ?? false) return false;
    return super.hitTest(result, position: position);
  }
}

/// The dimmed screen with a soft-edged cut-out and a pulsing ring.
class GuideDimPainter extends CustomPainter {
  const GuideDimPainter({required this.hole, required this.pulse});

  final Rect? hole;

  /// 0..1, the ring's phase.
  final double pulse;

  static const dim = Color(0xB80A0820);

  RRect? get cutout {
    final h = hole;
    if (h == null) return null;
    final r = math.min(h.width, h.height) / 2;
    // Square targets (world points) get a circle; widgets a rounded box.
    final square = (h.width - h.height).abs() < 2;
    return RRect.fromRectAndRadius(
      h,
      Radius.circular(square ? r : math.min(r, 28)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = cutout;
    final full = Offset.zero & size;
    if (c == null) {
      canvas.drawRect(full, Paint()..color = dim);
      return;
    }
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(full)
      ..addRRect(c);
    canvas.drawPath(path, Paint()..color = dim);
    // A soft inner rim so the hole looks lit, not cut.
    canvas.drawRRect(
      c,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Palette.windowGlow.withValues(alpha: 0.9),
    );
    // The pulse: a ring growing out of the hole and fading.
    final grow = 4 + pulse * 22;
    canvas.drawRRect(
      c.inflate(grow),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + (1 - pulse) * 3
        ..color = Palette.moonGold.withValues(alpha: 0.85 * (1 - pulse)),
    );
  }

  @override
  bool shouldRepaint(GuideDimPainter old) =>
      old.hole != hole || old.pulse != pulse;
}
