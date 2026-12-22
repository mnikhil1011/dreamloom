import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../config/companions.dart';
import '../minigames/mini_art.dart';
import '../minigames/particles.dart';
import 'companion_info.dart';

/// A companion's portrait, round-framed in its family colour, or a dark
/// silhouette while it is still unmet.
class CompanionPortrait extends StatelessWidget {
  const CompanionPortrait({
    super.key,
    required this.id,
    this.size = 72,
    this.silhouette = false,
  });

  final String id;
  final double size;
  final bool silhouette;

  @override
  Widget build(BuildContext context) {
    Widget img = Image.asset(
      MiniSprites.companionPortraitAsset(id),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => Icon(
        familyIcon(Companions.byId[id]!.family),
        size: size * 0.6,
        color: familyColor(Companions.byId[id]!.family),
      ),
    );
    if (silhouette) {
      img = ColorFiltered(
        colorFilter: const ColorFilter.mode(Color(0xFF0E0B2A), BlendMode.srcIn),
        child: img,
      );
    }
    return img;
  }
}

/// A companion floating in place: its portrait bobbing and swaying, with
/// slow sparkles around it in its family colour. One painter, driven by
/// one animation, so it costs a single layer repaint a frame.
class CompanionFloat extends StatefulWidget {
  const CompanionFloat({
    super.key,
    required this.id,
    this.size = 160,
    this.animate = true,
  });

  final String id;
  final double size;

  /// False keeps it still (tests, screenshots).
  final bool animate;

  @override
  State<CompanionFloat> createState() => _CompanionFloatState();
}

class _CompanionFloatState extends State<CompanionFloat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _c.duration = Duration(seconds: reduce ? 6 : 3);
    if (widget.animate && !_c.isAnimating) {
      unawaited(_c.repeat());
    } else if (!widget.animate) {
      _c.value = 0.3;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fam = Companions.byId[widget.id]!.family;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final s = widget.size;
    return SizedBox.square(
      dimension: s,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _AuraPainter(_c, familyColor(fam), reduce),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = _c.value * math.pi * 2;
              final amp = reduce ? 0.02 : 0.05;
              return Transform.translate(
                offset: Offset(0, math.sin(t) * s * amp),
                child: Transform.rotate(
                  angle: reduce ? 0 : math.sin(t + 0.8) * 0.05,
                  child: child,
                ),
              );
            },
            child: CompanionPortrait(id: widget.id, size: s * 0.78),
          ),
        ],
      ),
    );
  }
}

class _AuraPainter extends CustomPainter {
  _AuraPainter(this.a, this.color, this.reduce) : super(repaint: a);
  final Animation<double> a;
  final Color color;
  final bool reduce;

  static final _plus = Paint()..blendMode = BlendMode.plus;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final t = a.value * math.pi * 2;
    SoftGlow.draw(canvas, color.withValues(alpha: 0.45), c, r);
    // Sparkles drifting round.
    for (var i = 0; i < 7; i++) {
      final ang = i * math.pi * 2 / 7 + (reduce ? 0 : t * 0.5);
      final rr = r * (0.7 + 0.18 * math.sin(t * 2 + i));
      final p = c + Offset(math.cos(ang) * rr, math.sin(ang) * rr * 0.8);
      final tw = 0.5 + 0.5 * math.sin(t * 3 + i * 1.7);
      canvas.drawCircle(
        p,
        2 + 2.5 * tw,
        _plus..color = color.withValues(alpha: 0.25 + 0.45 * tw),
      );
    }
  }

  @override
  bool shouldRepaint(_AuraPainter old) => old.color != color;
}

/// Draws [frames] of a sprite animation (MiniArt), bobbing; a coloured
/// orb until the frames have loaded.
class SpriteFloatPainter extends CustomPainter {
  SpriteFloatPainter({
    required this.anim,
    required this.art,
    required this.frames,
    required this.color,
    this.reduce = false,
    this.seconds = 3,
  }) : super(repaint: Listenable.merge([anim, art]));

  final Animation<double> anim;
  final MiniArt art;
  final List<String> frames;
  final Color color;
  final bool reduce;

  /// The animation's period, for the frame rate.
  final double seconds;

  static final _img = Paint()..filterQuality = FilterQuality.medium;
  static final _shadow = Paint()..color = const Color(0x44000000);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value * seconds;
    final w = size.width;
    final bob = math.sin(anim.value * math.pi * 2) * w * (reduce ? 0.03 : 0.08);
    final c = Offset(w / 2, size.height * 0.45 + bob);
    // A soft shadow below, smaller when it floats higher.
    final sh = 1 - bob / (w * 0.2);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, size.height * 0.92),
        width: w * 0.45 * sh,
        height: w * 0.1 * sh,
      ),
      _shadow,
    );
    SoftGlow.draw(canvas, color.withValues(alpha: 0.4), c, w * 0.5);
    final ui.Image? img = art.frameAt(frames, t, fps: reduce ? 3 : 6);
    if (img == null) {
      canvas.drawCircle(
        c,
        w * 0.28,
        Paint()..color = color.withValues(alpha: 0.8),
      );
      return;
    }
    final dw = w * 0.92;
    final dh = dw * img.height / img.width;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromCenter(center: c, width: dw, height: dh),
      _img,
    );
  }

  @override
  bool shouldRepaint(SpriteFloatPainter old) =>
      old.frames != frames || old.color != color || old.reduce != reduce;
}
