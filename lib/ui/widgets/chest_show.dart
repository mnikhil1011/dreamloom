import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../islands/island_art.dart';
import '../islands/scene/scene_data.g.dart';

/// The four dream chests, plainest first, and the light each one holds.
enum ChestLook {
  pillow(Color(0xFFFFE2A8)),
  moon(Color(0xFFA9C8FF)),
  star(Color(0xFFFFC76A)),
  dream(Color(0xFFF3A4FF));

  const ChestLook(this.light);

  final Color light;

  String get shut => 'chest_$name';
  String get open => 'chest_${name}_open';
}

/// A chest shakes, bursts open in its own light and fades. It only plays on
/// top: the reward is already given and taps go through to the game.
/// Nothing plays when animations are off.
void playChest(BuildContext context, ChestLook look) {
  if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => ChestShow(look: look, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class ChestShow extends StatefulWidget {
  const ChestShow({super.key, required this.look, required this.onDone});

  final ChestLook look;
  final VoidCallback onDone;

  /// When the lid flies open, as a part of the whole.
  static const burst = 0.34;
  static const length = Duration(milliseconds: 1700);

  @override
  State<ChestShow> createState() => _ChestShowState();
}

class _ChestShowState extends State<ChestShow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: ChestShow.length,
  );

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
    unawaited(_c.forward());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decoded before the lid opens, or it would blink.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    unawaited(
      precacheImage(
        IslandPic.provider(
          widget.look.open,
          IslandPic.decodedHeight(_openHeight, dpr),
        ),
        context,
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // The two pictures share a scale: open is taller by its lid.
  static double _tall(String name) => islandPics[name]!.$2 * 138;

  double get _openHeight => _tall(widget.look.open);
  double get _shutHeight => _tall(widget.look.shut);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final open = t >= ChestShow.burst;
            // Shaking harder and harder, then a spring as the lid goes.
            final s = (t / ChestShow.burst).clamp(0.0, 1.0);
            final after = ((t - ChestShow.burst) / 0.2).clamp(0.0, 1.0);
            final size = open
                ? 1 + 0.22 * math.sin(after * math.pi) * (1 - after * 0.5)
                : Curves.easeOutBack.transform((t / 0.1).clamp(0.0, 1.0));
            final gone = ((t - 0.86) / 0.14).clamp(0.0, 1.0);
            return Opacity(
              opacity: 1 - gone,
              child: CustomPaint(
                painter: _Rays(t: t, light: widget.look.light),
                child: Center(
                  child: Transform.translate(
                    offset: Offset(0, open ? -10 * after : -7 * s * _wave(t)),
                    child: Transform.rotate(
                      angle: open ? 0 : math.sin(t * 95) * 0.1 * s,
                      child: Transform.scale(
                        scale: size,
                        alignment: Alignment.bottomCenter,
                        child: SizedBox(
                          height: math.max(_openHeight, _shutHeight),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: IslandPic(
                              open ? widget.look.open : widget.look.shut,
                              height: open ? _openHeight : _shutHeight,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );

  static double _wave(double t) => math.sin(t * 47).abs();
}

/// The dimmed room, the turning rays, the flash and the pixel stars.
class _Rays extends CustomPainter {
  _Rays({required this.t, required this.light});

  final double t;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(const Offset(0, 10));
    final reach = size.shortestSide * 0.62;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = const Color(0xFF17113F)
            .withValues(alpha: 0.55 * (t / 0.1).clamp(0.0, 1.0)),
    );
    // Light leaks out before the lid goes.
    final leak = (t / ChestShow.burst).clamp(0.0, 1.0);
    final o = ((t - ChestShow.burst) / (1 - ChestShow.burst)).clamp(0.0, 1.0);
    _glow(canvas, c, 90 + 40 * leak + 80 * math.min(1, o * 6), 0.35 * leak);
    if (o <= 0) return;

    final grown = Curves.easeOutCubic.transform(math.min(1, o * 3));
    final ray = Paint()
      ..blendMode = BlendMode.plus
      ..shader = RadialGradient(
        colors: [light.withValues(alpha: 0.42), light.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: c, radius: reach * grown));
    final wedges = Path();
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + o * 0.7;
      final half = i.isEven ? 0.13 : 0.07;
      wedges
        ..moveTo(c.dx, c.dy)
        ..lineTo(
          c.dx + math.cos(a - half) * reach * grown,
          c.dy + math.sin(a - half) * reach * grown,
        )
        ..lineTo(
          c.dx + math.cos(a + half) * reach * grown,
          c.dy + math.sin(a + half) * reach * grown,
        )
        ..close();
    }
    canvas.drawPath(wedges, ray);
    _glow(canvas, c, reach * 0.9, 0.8 * math.pow(1 - math.min(1, o * 4), 2));

    // Little stars of squares fly out and fall.
    final p = Paint();
    for (var i = 0; i < 22; i++) {
      final a = i * 2.399 - math.pi / 2;
      final far = reach * (0.45 + 0.55 * ((i * 37 % 22) / 22));
      final out = Curves.easeOutCubic.transform(math.min(1, o * 1.6));
      final at =
          c +
          Offset(math.cos(a) * far * out, math.sin(a) * far * out + 60 * o * o);
      final u = (i % 3 + 2.0) * (1 - o * 0.6);
      p.color = (i.isEven ? const Color(0xFFFFF3CF) : light).withValues(
        alpha: 1 - o * 0.7,
      );
      canvas
        ..drawRect(Rect.fromCenter(center: at, width: u * 3, height: u), p)
        ..drawRect(Rect.fromCenter(center: at, width: u, height: u * 3), p);
    }
  }

  void _glow(Canvas canvas, Offset c, double r, num a) {
    if (a <= 0) return;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          colors: [
            light.withValues(alpha: a.toDouble()),
            light.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Rays old) => old.t != t || old.light != light;
}
