import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/companions.dart';
import '../../game/engine/engine.dart';
import '../minigames/particles.dart';
import 'companion_float.dart';
import 'companion_info.dart';
import '../../ui/widgets/txt.dart';

/// Shows the companions that just woke, one egg at a time: the egg
/// shakes, cracks, bursts in sparkles and reveals who was inside. With
/// reduced motion the egg does not shake and everything moves slower.
Future<void> showHatchReveal(
  BuildContext context,
  HatchResult result, {
  Set<String> ownedBefore = const {},
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: const Color(0xF20B0920),
  barrierLabel: tr('New companion'),
  pageBuilder: (_, _, _) =>
      HatchReveal(result: result, ownedBefore: ownedBefore),
);

/// The reveal for every companion in [result].
class HatchReveal extends StatefulWidget {
  const HatchReveal({
    super.key,
    required this.result,
    this.ownedBefore = const {},
  });

  final HatchResult result;

  /// Companions owned before this hatch (their copies become feed).
  final Set<String> ownedBefore;

  @override
  State<HatchReveal> createState() => _HatchRevealState();
}

class _HatchRevealState extends State<HatchReveal> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final woke = widget.result.woke;
    final id = woke[_i];
    final def = Companions.byId[id]!;
    final repeat =
        widget.ownedBefore.contains(id) || woke.take(_i).contains(id);
    final maxed =
        widget.result.state.companions.levelOf(id) >= Companions.maxLevel;
    final last = _i == woke.length - 1;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 300) Navigator.of(context).maybePop();
      },
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: HatchEgg(
                      key: ValueKey('egg-$_i'),
                      companionId: id,
                      repeat: repeat,
                      footer: (revealed) => AnimatedOpacity(
                        opacity: revealed ? 1 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Txt(
                              repeat
                                  ? tr('Another {0}!', [def.name])
                                  : tr('Welcome, {0}!', [def.name]),
                              key: const Key('hatch-name'),
                              textAlign: TextAlign.center,
                              style: baloo(28, weight: 800),
                            ),
                            Txt(
                              repeat
                                  ? (maxed
                                        ? tr(
                                            'Yours is fully grown, so this one became {0} essence.',
                                            [Companions.duplicateEssence],
                                          )
                                        : 'It cuddles up with the one you have: '
                                              'a level up!')
                                  : tr('A {0} woke in the Nook.', [
                                      familyName(def.family).toLowerCase(),
                                    ]),
                              textAlign: TextAlign.center,
                              style: baloo(15, color: familyColor(def.family)),
                            ),
                            const SizedBox(height: 4),
                            Txt(
                              companionFlavour[id] ?? '',
                              textAlign: TextAlign.center,
                              style: baloo(14, color: Palette.textDim),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              key: const Key('hatch-next'),
                              onPressed: revealed
                                  ? () {
                                      if (last) {
                                        Navigator.of(context).maybePop();
                                      } else {
                                        setState(() => _i++);
                                      }
                                    }
                                  : null,
                              child: Txt(last ? 'Lovely!' : 'Next egg'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Closes like every pop-up: the X, a swipe down, or Back.
              Positioned(
                right: 4,
                top: 4,
                child: IconButton(
                  key: const Key('hatch-close'),
                  tooltip: tr('Close'),
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close_rounded, color: Palette.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One egg's hatch, about three seconds: appear, shake, crack, burst,
/// reveal. [footer] is built with whether the companion shows yet.
class HatchEgg extends StatefulWidget {
  const HatchEgg({
    super.key,
    required this.companionId,
    required this.footer,
    this.repeat = false,
    this.autoplay = true,
  });

  final String companionId;
  final Widget Function(bool revealed) footer;
  final bool repeat;

  /// False leaves it at the start (tests drive it with [HatchEggState]).
  final bool autoplay;

  @override
  State<HatchEgg> createState() => HatchEggState();
}

class HatchEggState extends State<HatchEgg>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) setState(() {});
    });
  bool reduce = false;
  bool _started = false;

  static const double revealAt = 0.68;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    c.duration = Duration(milliseconds: reduce ? 4200 : 3000);
    if (!_started && widget.autoplay) {
      _started = true;
      unawaited(c.forward());
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  bool get revealed => c.value >= revealAt + 0.08;

  @override
  Widget build(BuildContext context) {
    final def = Companions.byId[widget.companionId]!;
    final color = familyColor(def.family);
    return Semantics(
      key: const Key('hatch-overlay'),
      liveRegion: true,
      label: trn(
        trn(revealed ? tr('{0} hatched', [def.name]) : 'An egg is hatching'),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 280,
            child: AnimatedBuilder(
              animation: c,
              builder: (context, _) {
                final v = c.value;
                final show = ((v - revealAt) / 0.22).clamp(0.0, 1.0);
                final ease = Curves.elasticOut.transform(show);
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _HatchPainter(
                          t: v,
                          color: color,
                          reduce: reduce,
                        ),
                      ),
                    ),
                    if (show > 0)
                      Opacity(
                        opacity: show,
                        child: Transform.scale(
                          scale: 0.3 + 0.7 * (reduce ? show : ease),
                          child: CompanionFloat(
                            id: widget.companionId,
                            size: 220,
                            animate: c.isCompleted,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          AnimatedBuilder(
            animation: c,
            builder: (context, _) => widget.footer(revealed),
          ),
        ],
      ),
    );
  }
}

class _HatchPainter extends CustomPainter {
  _HatchPainter({required this.t, required this.color, required this.reduce});

  final double t;
  final Color color;
  final bool reduce;

  static const _shell = [Color(0xFFF3ECFF), Color(0xFFB9A8FF)];

  Path _egg(Offset c, double w, double h) => Path()
    ..moveTo(c.dx, c.dy - h / 2)
    ..cubicTo(
      c.dx + w * 0.62,
      c.dy - h / 2,
      c.dx + w / 2,
      c.dy + h / 2,
      c.dx,
      c.dy + h / 2,
    )
    ..cubicTo(
      c.dx - w / 2,
      c.dy + h / 2,
      c.dx - w * 0.62,
      c.dy - h / 2,
      c.dx,
      c.dy - h / 2,
    )
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final plus = Paint()..blendMode = BlendMode.plus;

    // Phases.
    final appear = (t / 0.12).clamp(0.0, 1.0);
    final shake = ((t - 0.12) / 0.4).clamp(0.0, 1.0);
    final crack = ((t - 0.3) / 0.3).clamp(0.0, 1.0);
    final burst = ((t - 0.6) / 0.12).clamp(0.0, 1.0);
    final after = ((t - 0.68) / 0.32).clamp(0.0, 1.0);

    // Rays behind, once it bursts.
    if (burst > 0) {
      final rays = Paint()
        ..blendMode = BlendMode.plus
        ..color = color.withValues(alpha: 0.07 * (1 - after * 0.5));
      final spin = reduce ? 0.0 : t * 1.5;
      for (var i = 0; i < 12; i++) {
        final a = spin + i * math.pi / 6;
        final p = Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(
            c.dx + math.cos(a - 0.09) * 200,
            c.dy + math.sin(a - 0.09) * 200,
          )
          ..lineTo(
            c.dx + math.cos(a + 0.09) * 200,
            c.dy + math.sin(a + 0.09) * 200,
          )
          ..close();
        canvas.drawPath(p, rays);
      }
    }
    // A glow that swells as the egg is about to burst.
    final glow = 0.15 + 0.5 * crack + 0.6 * burst * (1 - after);
    SoftGlow.draw(canvas, color, c, 150, opacity: (glow * 0.6).clamp(0, 1));

    if (burst < 1) {
      final wob = reduce
          ? 0.0
          : math.sin(t * 90) * 0.12 * shake * shake * (1 - burst);
      final scale = Curves.easeOutBack.transform(appear) * (1 + 0.12 * burst);
      canvas
        ..save()
        ..translate(c.dx, c.dy + 50)
        ..rotate(wob)
        ..scale(scale)
        ..translate(-c.dx, -c.dy - 50);
      final egg = _egg(c, 130, 160);
      final rect = Rect.fromCenter(center: c, width: 130, height: 160);
      canvas.drawShadow(egg, Colors.black, 8, false);
      canvas.drawPath(
        egg,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.45),
            radius: 0.9,
            colors: _shell,
          ).createShader(rect),
      );
      // Starry speckles.
      final dots = Paint()..color = const Color(0xFF7C6BD8);
      for (final (dx, dy, r) in [
        (-30.0, -30.0, 6.0),
        (24.0, -10.0, 5.0),
        (-10.0, 28.0, 7.0),
        (30.0, 40.0, 4.0),
        (-38.0, 20.0, 4.0),
        (6.0, -52.0, 4.0),
      ]) {
        canvas.drawCircle(c + Offset(dx, dy), r, dots);
      }
      // Cracks, growing.
      if (crack > 0) {
        final pts = [
          const Offset(-60, -6),
          const Offset(-38, -22),
          const Offset(-20, 2),
          const Offset(0, -20),
          const Offset(18, 4),
          const Offset(38, -18),
          const Offset(60, -4),
        ];
        final n = (crack * (pts.length - 1)).clamp(0.0, pts.length - 1.0);
        final path = Path()..moveTo(c.dx + pts[0].dx, c.dy + pts[0].dy);
        for (var i = 1; i <= n.floor(); i++) {
          path.lineTo(c.dx + pts[i].dx, c.dy + pts[i].dy);
        }
        final f = n - n.floor();
        if (f > 0 && n.floor() + 1 < pts.length) {
          final a = pts[n.floor()];
          final b = pts[n.floor() + 1];
          final p = Offset.lerp(a, b, f)!;
          path.lineTo(c.dx + p.dx, c.dy + p.dy);
        }
        canvas
          ..save()
          ..clipPath(egg);
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeJoin = StrokeJoin.round
            ..color = const Color(0xFF3A2F78),
        );
        // Light leaking through the crack.
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..blendMode = BlendMode.plus
            ..color = color.withValues(alpha: 0.8 * crack),
        );
        canvas.restore();
      }
      canvas.restore();
      // A white flash as it pops.
      if (burst > 0) {
        canvas.drawCircle(
          c,
          60 + 140 * burst,
          Paint()..color = Colors.white.withValues(alpha: 0.7 * (1 - burst)),
        );
      }
    } else {
      // Shell halves flying apart and fading.
      final k = after;
      final fade = (1 - k).clamp(0.0, 1.0);
      final shellPaint = Paint()
        ..color = const Color(0xFFE6DEFF).withValues(alpha: fade);
      for (final dir in [-1.0, 1.0]) {
        canvas
          ..save()
          ..translate(c.dx + dir * (40 + 90 * k), c.dy + 40 + 120 * k * k)
          ..rotate(dir * (0.4 + 2 * k));
        canvas.drawPath(
          Path()
            ..moveTo(-40, 0)
            ..quadraticBezierTo(0, 40, 40, 0)
            ..lineTo(28, -10)
            ..lineTo(14, 2)
            ..lineTo(0, -12)
            ..lineTo(-14, 2)
            ..lineTo(-28, -10)
            ..close(),
          shellPaint,
        );
        canvas.restore();
      }
    }

    // Sparkles bursting outwards.
    if (burst > 0) {
      final k = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
      for (var i = 0; i < 22; i++) {
        final a = i * 2.399 + 0.3;
        final dist =
            (40 + 150 * Curves.easeOut.transform(k)) *
            (0.6 + 0.4 * ((i * 37) % 10) / 10);
        final p = c + Offset(math.cos(a) * dist, math.sin(a) * dist);
        final r = (5 - 4 * k) * (i.isEven ? 1.2 : 0.8);
        if (r <= 0) continue;
        canvas.drawCircle(
          p,
          r,
          plus
            ..color = (i % 3 == 0 ? Palette.windowGlow : color).withValues(
              alpha: 1 - k * 0.8,
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HatchPainter old) => old.t != t || old.color != color;
}

/// A small egg (for the Nook's sleeping slots).
class EggIcon extends StatelessWidget {
  const EggIcon({super.key, this.size = 40, this.ready = false});
  final double size;
  final bool ready;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(size * 0.8, size),
    painter: _EggIconPainter(ready),
  );
}

class _EggIconPainter extends CustomPainter {
  _EggIconPainter(this.ready);
  final bool ready;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final w = size.width;
    final h = size.height;
    final egg = Path()
      ..moveTo(c.dx, 0)
      ..cubicTo(c.dx + w * 0.62, 0, c.dx + w / 2, h, c.dx, h)
      ..cubicTo(c.dx - w / 2, h, c.dx - w * 0.62, 0, c.dx, 0)
      ..close();
    if (ready) {
      SoftGlow.draw(
        canvas,
        Palette.moonGold.withValues(alpha: 0.6),
        c,
        h * 0.8,
      );
    }
    canvas.drawPath(
      egg,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          colors: [Color(0xFFF3ECFF), Color(0xFFB9A8FF)],
        ).createShader(Offset.zero & size),
    );
    final dots = Paint()..color = const Color(0xFF7C6BD8);
    canvas
      ..drawCircle(c + Offset(-w * 0.18, -h * 0.15), w * 0.07, dots)
      ..drawCircle(c + Offset(w * 0.16, h * 0.1), w * 0.06, dots)
      ..drawCircle(c + Offset(-w * 0.05, h * 0.28), w * 0.08, dots);
  }

  @override
  bool shouldRepaint(_EggIconPainter old) => old.ready != ready;
}
