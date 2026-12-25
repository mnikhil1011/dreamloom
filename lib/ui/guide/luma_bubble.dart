import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'luma_lessons.dart';
import '../../ui/widgets/txt.dart';

/// Luma's portraits (1100 ppu renders, front view).
const lumaPortraitAsset = 'assets/3d/webp/luma/luma_portrait.webp';
const lumaPortraitHappyAsset = 'assets/3d/webp/luma/luma_portrait_happy.webp';

/// Text that types itself out. Screen readers get the whole line at once;
/// with reduced motion it appears in full straight away.
class Typewriter extends StatefulWidget {
  const Typewriter(
    this.text, {
    super.key,
    this.style,
    this.charMs = 26,
    this.onDone,
    this.controller,
  });

  final String text;
  final TextStyle? style;
  final int charMs;
  final VoidCallback? onDone;

  /// Lets a parent finish the typing early (a tap on the bubble).
  final TypewriterController? controller;

  @override
  State<Typewriter> createState() => _TypewriterState();
}

class TypewriterController {
  _TypewriterState? _state;

  bool get isTyping => _state?._typing ?? false;

  /// Shows the whole line now.
  void finish() => _state?._finish();
}

class _TypewriterState extends State<Typewriter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this)
    ..addListener(() => setState(() {}))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && !_instant) widget.onDone?.call();
    });
  bool _started = false;
  bool _instant = false;

  bool get _typing => _c.isAnimating;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start();
    }
  }

  @override
  void didUpdateWidget(Typewriter old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller?._state = null;
      widget.controller?._state = this;
    }
    if (old.text != widget.text) _start();
  }

  void _start() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _c.duration = Duration(
      milliseconds: (widget.text.length * widget.charMs).clamp(1, 6000),
    );
    if (reduce) {
      // Set during build: report "done" after the frame, not now.
      _instant = true;
      _c.value = 1;
      _instant = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onDone?.call();
      });
    } else {
      _c.forward(from: 0);
    }
  }

  void _finish() {
    if (_c.isAnimating) {
      _c.value = 1;
      _c.stop();
      widget.onDone?.call();
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller!._state = null;
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = (widget.text.length * _c.value).round();
    // The hidden rest keeps the bubble's size steady while typing.
    return Semantics(
      label: trn(widget.text),
      liveRegion: true,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          style: widget.style,
          children: [
            TextSpan(text: tr(widget.text.substring(0, n))),
            TextSpan(
              text: tr(widget.text.substring(n)),
              style: const TextStyle(color: Color(0x00000000)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Luma's round portrait in a soft glow.
class LumaPortrait extends StatelessWidget {
  const LumaPortrait({super.key, this.size = 84, this.mood = LumaMood.talk});

  final double size;
  final LumaMood mood;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [Color(0xFF4A3F9A), Color(0xFF241F5A)],
          ),
          border: Border.all(
            color: Palette.moonGold.withValues(alpha: 0.8),
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Palette.windowGlow.withValues(alpha: 0.35),
              blurRadius: 18,
            ),
          ],
        ),
        child: ClipOval(
          child: Transform.scale(
            scale: 1.25,
            alignment: const Alignment(0, 0.2),
            child: Image.asset(
              mood == LumaMood.happy
                  ? lumaPortraitHappyAsset
                  : lumaPortraitAsset,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
              // Never an empty circle while the picture loads.
              frameBuilder: (_, child, frame, sync) => frame == null && !sync
                  ? Center(
                      child: Icon(
                        Icons.auto_awesome,
                        size: size * 0.4,
                        color: Palette.moonGold,
                      ),
                    )
                  : child,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(Icons.auto_awesome, color: Palette.moonGold),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A speech bubble with a tail pointing at Luma.
class SpeechBubble extends StatelessWidget {
  const SpeechBubble({
    super.key,
    required this.child,
    this.tailLeft = true,
    this.tailUp = false,
    this.closable = false,
  });

  final Widget child;
  final bool tailLeft;
  final bool tailUp;

  /// Room for a close button on the top right corner, so it never lies on
  /// the words.
  final bool closable;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BubblePainter(tailLeft: tailLeft, tailUp: tailUp),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, closable ? 34 : 16, 12),
        child: child,
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter({required this.tailLeft, required this.tailUp});
  final bool tailLeft;
  final bool tailUp;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(18),
    );
    final tailY = tailUp ? 22.0 : size.height - 22;
    final x = tailLeft ? 0.0 : size.width;
    final dir = tailLeft ? -1.0 : 1.0;
    final tail = Path()
      ..moveTo(x - dir * 2, tailY - 9)
      ..quadraticBezierTo(x + dir * 6, tailY - 2, x + dir * 12, tailY + 6)
      ..quadraticBezierTo(x + dir * 2, tailY + 6, x - dir * 2, tailY + 9)
      ..close();
    final shape = Path.combine(PathOperation.union, Path()..addRRect(r), tail);
    canvas.drawShadow(shape, const Color(0xFF000000), 6, false);
    canvas.drawPath(
      shape,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFBF2), Color(0xFFF3EAFF)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Palette.moonGold,
    );
  }

  @override
  bool shouldRepaint(_BubblePainter old) =>
      old.tailLeft != tailLeft || old.tailUp != tailUp;
}

/// The ink colour of text in Luma's bubbles.
const bubbleInk = Color(0xFF2B2560);
