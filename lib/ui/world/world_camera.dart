import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// A point in the world: x and z on the ground, y up (world units; one
/// KayKit hex is 2 units).
@immutable
class WorldPoint {
  const WorldPoint(this.x, this.z, [this.y = 0]);

  final double x;
  final double y;
  final double z;

  WorldPoint operator +(WorldPoint o) => WorldPoint(x + o.x, z + o.z, y + o.y);
  WorldPoint operator -(WorldPoint o) => WorldPoint(x - o.x, z - o.z, y - o.y);
  WorldPoint operator *(double k) => WorldPoint(x * k, z * k, y * k);

  double distanceTo(WorldPoint o) => math.sqrt(
    (x - o.x) * (x - o.x) + (z - o.z) * (z - o.z) + (y - o.y) * (y - o.y),
  );

  static WorldPoint lerp(WorldPoint a, WorldPoint b, double t) => WorldPoint(
    a.x + (b.x - a.x) * t,
    a.z + (b.z - a.z) * t,
    a.y + (b.y - a.y) * t,
  );

  @override
  bool operator ==(Object other) =>
      other is WorldPoint && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() =>
      'WorldPoint(${x.toStringAsFixed(2)}, ${z.toStringAsFixed(2)}, y ${y.toStringAsFixed(2)})';
}

/// The renderer's orthographic 3/4 view (30° elevation, 45° azimuth),
/// as screen offsets in pixels for [ppu] pixels per world unit:
/// `sx = ppu·(x−z)·0.7071`, `sy = ppu·(x+z)·0.354 − ppu·y·0.866`.
abstract final class IsoProjection {
  static const double kx = 0.70710678;
  static const double ky = 0.35355339;

  /// cos(30°): how much one unit of height rises on screen.
  static const double kh = 0.8660254;

  static Offset project(WorldPoint p, double ppu) =>
      Offset(ppu * (p.x - p.z) * kx, ppu * (p.x + p.z) * ky - ppu * p.y * kh);

  /// The ground point (y = 0) under screen offset [s].
  static WorldPoint unproject(Offset s, double ppu) {
    final a = s.dx / (ppu * kx); // x − z
    final b = s.dy / (ppu * ky); // x + z
    return WorldPoint((a + b) / 2, (b - a) / 2);
  }
}

/// The isometric camera: pan, pinch-zoom (0.6–1.6), fling with inertia,
/// bounds, and eased fly-to. It is time-driven: call [advance] every frame
/// (WorldView does), which also makes it easy to test.
///
/// Screen pixels per world unit at zoom 1 follow the 1.3 mock-ups: 150
/// device pixels per unit on a 1080-pixel-wide screen, so the town looks
/// the same on every phone width.
class WorldCamera extends ChangeNotifier {
  WorldCamera({
    WorldPoint centre = const WorldPoint(0, 0),
    double zoom = 1,
    this.minZoom = 0.6,
    this.maxZoom = 1.6,
    this.bounds,
    this.home = const WorldPoint(0, 0),
    this.homeZoom = 1,
    this.friction = 3.2,
  }) : _zoom = zoom.clamp(minZoom, maxZoom) {
    _centre = centre;
  }

  final double minZoom;
  final double maxZoom;

  /// The ground area the view may show, in projected units (u = x − z,
  /// v = x + z), e.g. `Rect.fromLTRB(-14, -14, 14, 14)`. Null means free.
  Rect? bounds;

  /// How far (as a share of the bounds) the centre may still move along an
  /// axis where the view is about as big as the bounds.
  double roamFraction = 0.15;

  /// Where double-tap recentres.
  WorldPoint home;
  double homeZoom;

  /// Fling velocity decay per second (exponential).
  final double friction;

  WorldPoint _centre = const WorldPoint(0, 0);
  double _zoom;
  Size _viewport = const Size(400, 800);

  Offset _velocity = Offset.zero; // screen px/s
  _Flight? _flight;

  WorldPoint get centre => _centre;
  double get zoom => _zoom;
  Size get viewport => _viewport;

  /// Whether it is still moving on its own (fling or fly-to).
  bool get isAnimating => _flight != null || _velocity != Offset.zero;

  /// Screen pixels per world unit at zoom 1.
  double get basePpu => _viewport.width / 1080 * 150;

  /// Screen pixels per world unit now.
  double get ppu => basePpu * _zoom;

  /// Screen pixels per full-size sprite pixel for a sprite rendered at
  /// [spritePpu] (240 for world sprites, 160 for grounds).
  double spriteScale(double spritePpu) => ppu / spritePpu;

  set viewport(Size s) => updateViewport(s);

  /// Sets the view size. The painter calls this with [notify] false, since
  /// listeners must not run in the middle of a paint.
  void updateViewport(Size s, {bool notify = true}) {
    if (s.isEmpty || s == _viewport) return;
    _viewport = s;
    _clamp();
    if (notify) notifyListeners();
  }

  Offset get _screenCentre => Offset(_viewport.width / 2, _viewport.height / 2);

  /// World point to screen pixels (logical).
  Offset toScreen(WorldPoint p) =>
      _screenCentre +
      IsoProjection.project(p, ppu) -
      IsoProjection.project(_centre, ppu);

  /// Screen pixels to the ground point under them.
  WorldPoint toWorld(Offset screen) {
    final c = IsoProjection.project(_centre, ppu);
    final g = IsoProjection.unproject(screen - _screenCentre + c, ppu);
    return g;
  }

  /// The ground area visible now, in projected units, for culling.
  Rect get visibleUV {
    final tl = toWorld(Offset.zero),
        br = toWorld(_viewport.bottomRight(Offset.zero));
    return Rect.fromPoints(
      Offset(tl.x - tl.z, tl.x + tl.z),
      Offset(br.x - br.z, br.x + br.z),
    );
  }

  // ---------------------------------------------------------- gestures

  /// Moves the view by a finger drag of [delta] screen pixels.
  void panBy(Offset delta) {
    _flight = null;
    _velocity = Offset.zero;
    _moveScreen(delta);
    notifyListeners();
  }

  void _moveScreen(Offset delta) {
    final c = IsoProjection.project(_centre, ppu) - delta;
    _centre = IsoProjection.unproject(c, ppu);
    _clamp();
  }

  /// Zooms to [zoom] keeping the world point under [focal] still.
  void zoomTo(double zoom, {Offset? focal}) {
    _flight = null;
    final f = focal ?? _screenCentre;
    final before = toWorld(f);
    _zoom = zoom.clamp(minZoom, maxZoom);
    final after = toWorld(f);
    _centre = WorldPoint(
      _centre.x + before.x - after.x,
      _centre.z + before.z - after.z,
    );
    _clamp();
    notifyListeners();
  }

  /// Starts an inertial glide with the finger's release velocity.
  void fling(Offset velocity) {
    _flight = null;
    _velocity = velocity.distance < 40 ? Offset.zero : velocity;
    notifyListeners();
  }

  /// Stops any fling or flight (a finger touched down).
  void stop() {
    _velocity = Offset.zero;
    _flight = null;
  }

  /// Glides to [target] (and [zoom]) with an ease-in-out curve.
  void flyTo(
    WorldPoint target, {
    double? zoom,
    Duration duration = const Duration(milliseconds: 900),
    Curve curve = Curves.easeInOutCubic,
  }) {
    _velocity = Offset.zero;
    final z = (zoom ?? _zoom).clamp(minZoom, maxZoom);
    if (duration == Duration.zero) {
      _centre = target;
      _zoom = z;
      _clamp();
      _flight = null;
      notifyListeners();
      return;
    }
    _flight = _Flight(
      from: _centre,
      to: target,
      fromZoom: _zoom,
      toZoom: z,
      seconds: duration.inMicroseconds / 1e6,
      curve: curve,
    );
  }

  /// Double-tap: back to [home].
  void recentre({Duration duration = const Duration(milliseconds: 700)}) =>
      flyTo(home, zoom: homeZoom, duration: duration);

  /// Steps fling and flight by [dt] seconds. Returns whether it moved.
  bool advance(double dt) {
    if (dt <= 0) return false;
    final f = _flight;
    if (f != null) {
      f.t = math.min(f.seconds, f.t + dt);
      final k = f.curve.transform(f.t / f.seconds);
      _centre = WorldPoint.lerp(f.from, f.to, k);
      _zoom = f.fromZoom + (f.toZoom - f.fromZoom) * k;
      _clamp();
      if (f.t >= f.seconds) _flight = null;
      notifyListeners();
      return true;
    }
    if (_velocity != Offset.zero) {
      _moveScreen(_velocity * dt);
      _velocity *= math.exp(-friction * dt);
      if (_velocity.distance < 8) _velocity = Offset.zero;
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Keeps the view inside [bounds].
  void _clamp() {
    final b = bounds;
    if (b == null) return;
    final halfU = _viewport.width / 2 / (ppu * IsoProjection.kx);
    final halfV = _viewport.height / 2 / (ppu * IsoProjection.ky);
    var u = _centre.x - _centre.z, v = _centre.x + _centre.z;
    final hadVelocity = _velocity != Offset.zero;
    // The view stays inside the bounds. Where the view is (nearly) as big
    // as the bounds, the centre may still roam a little, so the player
    // can always drag a bit and see the edge of the island.
    double fit(double c, double lo, double hi, double half) {
      final roam = (hi - lo) * roamFraction;
      final a = lo + half, b = hi - half;
      if (b - a >= 2 * roam) return c.clamp(a, b);
      final mid = (lo + hi) / 2;
      return c.clamp(mid - roam, mid + roam);
    }

    final nu = fit(u, b.left, b.right, halfU);
    final nv = fit(v, b.top, b.bottom, halfV);
    if (hadVelocity) {
      if (nu != u) _velocity = Offset(0, _velocity.dy);
      if (nv != v) _velocity = Offset(_velocity.dx, 0);
    }
    u = nu;
    v = nv;
    _centre = WorldPoint((u + v) / 2, (v - u) / 2, 0);
  }
}

class _Flight {
  _Flight({
    required this.from,
    required this.to,
    required this.fromZoom,
    required this.toZoom,
    required this.seconds,
    required this.curve,
  });

  final WorldPoint from;
  final WorldPoint to;
  final double fromZoom;
  final double toZoom;
  final double seconds;
  final Curve curve;
  double t = 0;
}
