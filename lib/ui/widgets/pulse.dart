import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A glowing ring round [child] that pulses outwards while [active], to
/// say "tap here". With "remove animations" on, the ring holds still (it
/// is still drawn, so the hint is not lost) and nothing ticks.
class PulseRing extends StatefulWidget {
  const PulseRing({
    super.key,
    required this.child,
    this.active = true,
    this.color = Palette.moonGold,
    this.circle = true,
    this.spread = 10,
  });

  final Widget child;
  final bool active;
  final Color color;

  /// A circle (an icon disc), or a rounded square (a button).
  final bool circle;

  /// How far past the child the ring grows.
  final double spread;

  /// One pulse.
  static const Duration period = Duration(milliseconds: 1200);

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: PulseRing.period,
  );

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _sync() {
    if (widget.active && !_still) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PulseRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    final still = _still;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              key: const Key('pulse-ring'),
              animation: _c,
              builder: (context, _) {
                final t = still ? 0.35 : Curves.easeOut.transform(_c.value);
                final grow = widget.spread * t;
                final alpha = still ? 0.9 : (1 - t);
                // Drawn past the child's edges; nothing clips it.
                return CustomPaint(
                  painter: _RingPainter(
                    grow: grow,
                    color: widget.color.withValues(alpha: alpha),
                    circle: widget.circle,
                  ),
                );
              },
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.grow, required this.color, required this.circle});

  final double grow;
  final Color color;
  final bool circle;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = color;
    final r = (Offset.zero & size).inflate(grow);
    if (circle) {
      canvas.drawOval(r, paint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(12 + grow)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.grow != grow || old.color != color || old.circle != circle;
}
