import 'dart:math' as math;

import 'package:dreamloom/ui/world/world_camera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IsoProjection', () {
    test('matches the renderer formula', () {
      const p = WorldPoint(2, -1);
      final s = IsoProjection.project(p, 150);
      expect(s.dx, closeTo(150 * 3 * 0.7071, 0.05));
      expect(s.dy, closeTo(150 * 1 * 0.354, 0.1));
      // Height lifts on screen by cos 30°.
      final up = IsoProjection.project(const WorldPoint(2, -1, 1), 150);
      expect(s.dy - up.dy, closeTo(150 * 0.866, 0.01));
    });

    test('unproject inverts project on the ground', () {
      final r = math.Random(1);
      for (var i = 0; i < 200; i++) {
        final p = WorldPoint(
          r.nextDouble() * 40 - 20,
          r.nextDouble() * 40 - 20,
        );
        final ppu = 20 + r.nextDouble() * 200;
        final back = IsoProjection.unproject(
          IsoProjection.project(p, ppu),
          ppu,
        );
        expect(back.x, closeTo(p.x, 1e-9));
        expect(back.z, closeTo(p.z, 1e-9));
      }
    });
  });

  group('WorldCamera', () {
    WorldCamera cam({Rect? bounds, double zoom = 1}) =>
        WorldCamera(centre: const WorldPoint(1, 2), zoom: zoom, bounds: bounds)
          ..viewport = const Size(360, 800);

    test('toWorld inverts toScreen at every zoom', () {
      final c = cam();
      for (final z in [0.6, 1.0, 1.37, 1.6]) {
        c.zoomTo(z);
        for (final p in const [
          WorldPoint(0, 0),
          WorldPoint(3.5, -2),
          WorldPoint(-7, 6.25),
        ]) {
          final back = c.toWorld(c.toScreen(p));
          expect(back.x, closeTo(p.x, 1e-9));
          expect(back.z, closeTo(p.z, 1e-9));
        }
      }
    });

    test('the centre is drawn in the middle of the view', () {
      final c = cam();
      expect(c.toScreen(c.centre), const Offset(180, 400));
      expect(c.basePpu, closeTo(50, 1e-9));
    });

    test('panning moves the world with the finger', () {
      final c = cam();
      const p = WorldPoint(2, 2);
      final before = c.toScreen(p);
      c.panBy(const Offset(30, -12));
      final after = c.toScreen(p);
      expect(after.dx - before.dx, closeTo(30, 1e-9));
      expect(after.dy - before.dy, closeTo(-12, 1e-9));
    });

    test('zoom is clamped to 0.6..1.6 and keeps the focal point still', () {
      final c = cam();
      c.zoomTo(5);
      expect(c.zoom, 1.6);
      c.zoomTo(0.1);
      expect(c.zoom, 0.6);
      c.zoomTo(1);
      const focal = Offset(90, 600);
      final w = c.toWorld(focal);
      c.zoomTo(1.4, focal: focal);
      final again = c.toWorld(focal);
      expect(again.x, closeTo(w.x, 1e-9));
      expect(again.z, closeTo(w.z, 1e-9));
    });

    test('bounds keep the view inside the world', () {
      final c = cam(bounds: const Rect.fromLTRB(-20, -60, 20, 60), zoom: 1.6);
      c.panBy(const Offset(-100000, 0));
      final uv = c.visibleUV;
      expect(uv.right, lessThanOrEqualTo(20 + 1e-6));
      c.panBy(const Offset(100000, 0));
      expect(c.visibleUV.left, greaterThanOrEqualTo(-20 - 1e-6));
      c.panBy(const Offset(0, 100000));
      expect(c.visibleUV.top, greaterThanOrEqualTo(-60 - 1e-6));
      c.panBy(const Offset(0, -100000));
      expect(c.visibleUV.bottom, lessThanOrEqualTo(60 + 1e-6));
    });

    test('a view bigger than the bounds only roams near their middle', () {
      final c = cam(bounds: const Rect.fromLTRB(-2, -2, 2, 2), zoom: 0.6);
      c.panBy(const Offset(3000, 3000));
      final u = c.centre.x - c.centre.z, v = c.centre.x + c.centre.z;
      expect(u.abs(), closeTo(4 * c.roamFraction, 1e-9));
      expect(v.abs(), closeTo(4 * c.roamFraction, 1e-9));
    });

    test('fling glides, slows down and stops', () {
      final c = cam();
      final start = c.centre;
      c.fling(const Offset(-1200, 0));
      expect(c.isAnimating, isTrue);
      var last = 0.0;
      var steps = 0;
      while (c.advance(1 / 60) && steps < 1000) {
        steps++;
        final d = c.centre.distanceTo(start);
        expect(d, greaterThanOrEqualTo(last - 1e-9));
        last = d;
      }
      expect(c.isAnimating, isFalse);
      expect(last, greaterThan(1));
      expect(steps, lessThan(200), reason: 'stops within ~3 s');
    });

    test('a slow release does not fling', () {
      final c = cam()..fling(const Offset(10, 5));
      expect(c.isAnimating, isFalse);
    });

    test('flyTo eases to the target and zoom', () {
      final c = cam();
      const target = WorldPoint(-5, 4);
      c.flyTo(target, zoom: 1.5, duration: const Duration(seconds: 1));
      c.advance(0.1);
      final early = c.centre.distanceTo(target);
      c.advance(0.4);
      final mid = c.centre.distanceTo(target);
      expect(mid, lessThan(early));
      // Ease-in-out: the first 10% covers much less than 10% of the way.
      expect(
        early,
        greaterThan(0.9 * const WorldPoint(1, 2).distanceTo(target)),
      );
      for (var i = 0; i < 40; i++) {
        c.advance(1 / 60);
      }
      expect(c.centre.distanceTo(target), lessThan(1e-9));
      expect(c.zoom, closeTo(1.5, 1e-9));
      expect(c.isAnimating, isFalse);
    });

    test('recentre flies home; touching stops a flight', () {
      final c = cam()..home = const WorldPoint(-1, -1);
      c.recentre();
      c.advance(0.2);
      c.stop();
      final stopped = c.centre;
      c.advance(0.5);
      expect(c.centre, stopped);
      c.recentre(duration: Duration.zero);
      expect(c.centre, const WorldPoint(-1, -1));
    });
  });
}
