import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Zooms the whole UI on tablets, so text, icons and buttons are as big
/// as on a phone held closer (a 10" tablet showed 9 pt shop text).
///
/// The child is laid out in a smaller logical space (the screen divided by
/// [factorFor]) and drawn scaled up, with MediaQuery sizes, insets and the
/// pixel ratio adjusted to match, so layouts, safe areas and the town's
/// art resolution all stay right. Phones (shortest side under 600 dp) are
/// unchanged. Nested zooms (a sheet opened from a zoomed screen) don't
/// zoom twice.
class UiZoom extends StatelessWidget {
  const UiZoom({super.key, required this.child});

  final Widget child;

  /// Shortest side where tablets start.
  static const double tabletFrom = 600;

  /// The zoom for a screen of [size]: from 1.2 to 1.5, as much as keeps
  /// at least a 480 x 640 dp layout (a landscape tablet keeps room for the
  /// town and the list).
  static double factorFor(Size size) {
    if (size.shortestSide < tabletFrom) return 1;
    final w = size.width / 480;
    final h = size.height / 640;
    return (w < h ? w : h).clamp(1.2, 1.5);
  }

  @override
  Widget build(BuildContext context) {
    if (context.dependOnInheritedWidgetOfExactType<_Zoomed>() != null) {
      return child;
    }
    final mq = MediaQuery.of(context);
    final z = factorFor(mq.size);
    if (z == 1) return child;
    return _Zoomed(
      child: MediaQuery(
        data: mq.copyWith(
          size: mq.size / z,
          devicePixelRatio: mq.devicePixelRatio * z,
          padding: mq.padding / z,
          viewPadding: mq.viewPadding / z,
          viewInsets: mq.viewInsets / z,
          systemGestureInsets: mq.systemGestureInsets / z,
        ),
        child: _Zoom(zoom: z, child: child),
      ),
    );
  }
}

class _Zoomed extends InheritedWidget {
  const _Zoomed({required super.child});

  @override
  bool updateShouldNotify(_Zoomed oldWidget) => false;
}

class _Zoom extends SingleChildRenderObjectWidget {
  const _Zoom({required this.zoom, super.child});

  final double zoom;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderZoom(zoom);

  @override
  void updateRenderObject(BuildContext context, _RenderZoom renderObject) =>
      renderObject.zoom = zoom;
}

/// Lays its child out in constraints divided by [zoom] and paints it
/// scaled up by [zoom].
class _RenderZoom extends RenderProxyBox {
  _RenderZoom(this._zoom);

  double _zoom;
  set zoom(double v) {
    if (v == _zoom) return;
    _zoom = v;
    markNeedsLayout();
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_zoom, _zoom, 1);

  BoxConstraints _inner(BoxConstraints c) => BoxConstraints(
    minWidth: c.minWidth / _zoom,
    maxWidth: c.maxWidth / _zoom,
    minHeight: c.minHeight / _zoom,
    maxHeight: c.maxHeight / _zoom,
  );

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_inner(constraints), parentUsesSize: true);
    size = constraints.constrain(child.size * _zoom);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    return constraints.constrain(
      child.getDryLayout(_inner(constraints)) * _zoom,
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      (child?.getMinIntrinsicWidth(height / _zoom) ?? 0) * _zoom;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (child?.getMaxIntrinsicWidth(height / _zoom) ?? 0) * _zoom;

  @override
  double computeMinIntrinsicHeight(double width) =>
      (child?.getMinIntrinsicHeight(width / _zoom) ?? 0) * _zoom;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      (child?.getMaxIntrinsicHeight(width / _zoom) ?? 0) * _zoom;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (context, offset) => context.paintChild(child, offset),
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.multiply(_transform);
}
