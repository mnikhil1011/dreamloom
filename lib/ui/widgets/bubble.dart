import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'txt.dart';
import 'ui_zoom.dart';

/// Where [context]'s widget is on the screen, for [showBubble].
Rect globalRect(BuildContext context) {
  final box = context.findRenderObject()! as RenderBox;
  return MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
}

/// A small bubble that points at what was tapped (1.6.2), instead of a
/// sheet over half the screen: a picture, a gain, a cost and one button.
/// The scene stays visible and alive behind it. It closes by a tap beside
/// it and by Back.
Future<T?> showBubble<T>(
  BuildContext context, {
  required Rect at,
  required WidgetBuilder builder,
  String label = 'Close',
}) {
  final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return Navigator.of(
    context,
  ).push(_BubbleRoute<T>(at: at, builder: builder, name: label, still: still));
}

class _BubbleRoute<T> extends PopupRoute<T> {
  _BubbleRoute({
    required this.at,
    required this.builder,
    required this.name,
    required this.still,
  });

  final Rect at;
  final WidgetBuilder builder;
  final String name;
  final bool still;

  @override
  Color get barrierColor => const Color(0x33080618);
  @override
  bool get barrierDismissible => true;
  @override
  String get barrierLabel => tr(name);
  @override
  Duration get transitionDuration =>
      still ? Duration.zero : const Duration(milliseconds: 230);
  @override
  Duration get reverseTransitionDuration =>
      still ? Duration.zero : const Duration(milliseconds: 120);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> _,
  ) => UiZoom(
    child: Builder(
      builder: (context) {
        final zoom =
            MediaQuery.devicePixelRatioOf(context) /
            View.of(context).devicePixelRatio;
        final spot = Rect.fromLTRB(
          at.left / zoom,
          at.top / zoom,
          at.right / zoom,
          at.bottom / zoom,
        );
        return SafeArea(
          minimum: const EdgeInsets.all(8),
          child: Builder(
            builder: (context) => _Placed(
              spot: spot,
              safe: MediaQuery.viewPaddingOf(context),
              animation: animation,
              child: builder(context),
            ),
          ),
        );
      },
    ),
  );
}

class _Placed extends StatelessWidget {
  const _Placed({
    required this.spot,
    required this.safe,
    required this.animation,
    required this.child,
  });

  final Rect spot;
  final EdgeInsets safe;
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // The box begins inside the safe area; the spot is on the screen.
      final off = Offset(math.max(8, safe.left), math.max(8, safe.top));
      final tip = spot.shift(-off);
      final h = box.maxHeight;
      final below = h - tip.bottom;
      final under = below > tip.top;
      final w = math.min(_Beside.max, box.maxWidth);
      final left = (tip.center.dx - w / 2).clamp(0.0, box.maxWidth - w);
      final x = (tip.center.dx - left).clamp(30.0, w - 30);
      return CustomSingleChildLayout(
        delegate: _Beside(tip, width: w, left: left, under: under),
        child: ScaleTransition(
          alignment: Alignment(x / w * 2 - 1, under ? -1 : 1),
          scale: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
            reverseCurve: Curves.easeIn,
          ),
          child: FadeTransition(
            opacity: animation,
            child: Semantics(
              scopesRoute: true,
              explicitChildNodes: true,
              child: Material(
                key: const Key('bubble'),
                type: MaterialType.transparency,
                child: _Skin(
                  under: under,
                  tipX: x,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _Beside extends SingleChildLayoutDelegate {
  _Beside(
    this.tip, {
    required this.width,
    required this.left,
    required this.under,
  });

  final Rect tip;
  final bool under;

  final double width;
  final double left;

  static const double max = 312;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints box) {
    final room = under ? box.maxHeight - tip.bottom : tip.top;
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      // A spot in the middle of a short screen may be covered.
      maxHeight: math.max(room, math.min(box.maxHeight, 300)),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) => Offset(
    left,
    (under ? tip.bottom : tip.top - child.height).clamp(
      0,
      math.max(0, size.height - child.height),
    ),
  );

  @override
  bool shouldRelayout(_Beside old) =>
      old.tip != tip || old.width != width || old.under != under;
}

/// The bubble's body with its tail towards the thing it belongs to.
class _Skin extends StatelessWidget {
  const _Skin({required this.under, required this.tipX, required this.child});

  final bool under;

  /// The tail's middle, from the bubble's left edge.
  final double tipX;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _SkinPainter(under: under, x: tipX),
    child: Padding(
      padding: EdgeInsets.only(top: under ? 10 : 0, bottom: under ? 0 : 10),
      child: ClipRRect(borderRadius: BorderRadius.circular(22), child: child),
    ),
  );
}

class _SkinPainter extends CustomPainter {
  _SkinPainter({required this.under, required this.x});
  final bool under;
  final double x;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTRB(
      0,
      under ? 10 : 0,
      size.width,
      size.height - (under ? 0 : 10),
    );
    final y = under ? body.top : body.bottom;
    final to = under ? 0.0 : size.height;
    final path = Path.combine(
      PathOperation.union,
      Path()
        ..addRRect(RRect.fromRectAndRadius(body, const Radius.circular(22))),
      Path()
        ..moveTo(x - 13, y)
        ..lineTo(x, to)
        ..lineTo(x + 13, y)
        ..close(),
    );
    canvas
      ..drawPath(
        path.shift(const Offset(0, 5)),
        Paint()
          ..color = const Color(0x66050418)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3B3384), Palette.card],
          ).createShader(body),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x80FFE7A3),
      );
  }

  @override
  bool shouldRepaint(_SkinPainter old) => old.under != under || old.x != x;
}

/// What stands at the top of a bubble: a picture on a glow, a short name
/// and one short line.
class BubbleHead extends StatelessWidget {
  const BubbleHead({
    super.key,
    required this.picture,
    required this.title,
    this.line,
    this.color = Palette.moonGold,
    this.trailing,
  });

  final Widget picture;
  final String title;
  final String? line;
  final Color color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 68,
        height: 68,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.5), color.withValues(alpha: 0)],
          ),
        ),
        child: FittedBox(child: picture),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Txt(title, style: baloo(18, weight: 800, height: 1.15)),
            if (line != null)
              Txt(
                line!,
                style: baloo(15, weight: 700, color: color, height: 1.25),
              ),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}
