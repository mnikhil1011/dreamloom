import 'dart:math' as math;
import 'dart:ui';

import '../../config/balance.dart';
import '../../game/engine/economy.dart';
import '../../game/model/game_state.dart';
import 'town_art.dart';

/// A tile on the isometric map, by column and row.
typedef Tile = ({int c, int r});

/// What the town looks like, worked out from the game state alone.
///
/// Everything here is pure: positions are functions of the scene clock, so
/// the town needs no per-frame state and is easy to test. World coordinates
/// are in art pixels with the dream well at (0, 0).
abstract final class TownWorld {
  static const int tileW = 32;
  static const int tileH = 16;

  /// Workshop tiles, in loom order. The first loom sits nearest the viewer
  /// and later ones spiral out and back.
  static const List<Tile> plots = [
    (c: 5, r: 5),
    (c: 3, r: 5),
    (c: 5, r: 3),
    (c: 1, r: 5),
    (c: 5, r: 1),
    (c: 1, r: 3),
    (c: 3, r: 1),
    (c: 1, r: 1),
  ];

  static const Tile well = (c: 3, r: 3);

  /// Townsfolk cottages and the path tile at each front door.
  static const List<(Tile house, Tile door)> houses = [
    ((c: 0, r: 2), (c: 1, r: 2)),
    ((c: 2, r: 0), (c: 2, r: 1)),
    ((c: 0, r: 4), (c: 1, r: 4)),
    ((c: 4, r: 0), (c: 4, r: 1)),
    ((c: 0, r: 0), (c: 1, r: 1)),
    ((c: -1, r: 3), (c: 1, r: 3)),
    ((c: 3, r: -1), (c: 3, r: 1)),
    ((c: 0, r: 6), (c: 1, r: 5)),
    ((c: 6, r: 0), (c: 5, r: 1)),
  ];

  /// Small tiles between the paths for lamps and bushes.
  static const List<Tile> gardens = [
    (c: 2, r: 2),
    (c: 2, r: 4),
    (c: 4, r: 2),
    (c: 4, r: 4),
  ];

  /// Trees around the edge of town.
  static const List<Tile> trees = [
    (c: -1, r: 1),
    (c: 1, r: -1),
    (c: -1, r: 5),
    (c: 5, r: -1),
    (c: -2, r: 2),
    (c: 2, r: -2),
    (c: -1, r: -1),
    (c: 6, r: 2),
    (c: 2, r: 6),
    (c: -2, r: 4),
    (c: 4, r: -2),
    (c: 7, r: 1),
    (c: 1, r: 7),
  ];

  static bool isPath(int c, int r) {
    if (c < 1 || c > 5 || r < 1 || r > 5) return false;
    return c == 1 || c == 5 || r == 1 || r == 5 || c == 3 || r == 3;
  }

  static bool isPlaza(int c, int r) => (c - 3).abs() + (r - 3).abs() <= 1;

  /// Centre of a tile in world art pixels.
  static Offset tileCenter(int c, int r) =>
      Offset(((c - r) * tileW / 2).toDouble(), ((c + r - 6) * tileH / 2));

  static Offset plotCenter(int i) => tileCenter(plots[i].c, plots[i].r);

  // ------------------------------------------------------------ growth
  /// Building size by level: a hut, a hall, a hall with a tower, a grand
  /// hall. Changes at the 25th, 100th and 300th level milestones.
  static int tier(int level) {
    if (level >= 300) return 3;
    if (level >= 100) return 2;
    if (level >= 25) return 1;
    return 0;
  }

  /// Milestones reached, 0 to [Balance.milestoneLevels] length.
  static int milestones(int level) =>
      Balance.milestoneLevels.where((m) => level >= m).length;

  static String workshopSprite(int i, int level) => 'shop${i}_t${tier(level)}';

  /// Carriers walking for loom [i]: one more at every second milestone,
  /// capped so the town never gets crowded.
  static int carriers(LoomState l) {
    if (!l.owned) return 0;
    return math.min(1 + milestones(l.level) ~/ 2, 4);
  }

  /// Sleepwalking townsfolk: two to start, one more for every loom owned.
  static int sleepwalkers(GameState g) {
    final owned = g.looms.where((l) => l.owned).length;
    return math.min(2 + owned, 10);
  }

  /// The loom whose plot is next to unlock, or null when all are owned.
  static int? nextPlot(GameState g) {
    for (var i = 0; i < g.looms.length; i++) {
      if (!g.looms[i].owned) return i;
    }
    return null;
  }

  // ------------------------------------------------------------ camera
  /// Fits the town in a viewport of [size] logical pixels. Wide enough to
  /// read the townsfolk; shrinks a little if the view is too short for the
  /// whole town, and crops beyond that (short views, like the other tabs,
  /// show the middle of town at nearly the same zoom).
  /// Logical pixels per world unit at which the townsfolk read well.
  static const double readableZoom = 2.0;

  static TownCamera camera(Size size, double dpr) {
    final physW = size.width * dpr;
    final physH = size.height * dpr;
    final byWidth = physW / 212;
    final byHeight = physH / 172;
    // Cropping is only worth it while the whole town would be too small
    // to read: on a tablet or a landscape window the width rule alone
    // zoomed in so far that the roofs and the sky were cut off.
    final k = math.max(
      math.min(byWidth, byHeight),
      math.min(byWidth * 0.8, readableZoom * dpr),
    );
    final artPerLogical = dpr / k;
    final viewW = size.width * artPerLogical;
    final viewH = size.height * artPerLogical;
    // The town's buildings span about y = -106 (top of the back grand
    // hall) to y = +44 (front of the first workshop).
    const contentTop = -104.0;
    const contentBottom = 46.0;
    double top;
    if (viewH >= contentBottom - contentTop + 8) {
      top = contentBottom + 4 - viewH;
    } else {
      // Short viewport (other tabs): centre on the town.
      top = (contentTop + contentBottom) / 2 - viewH / 2;
    }
    final left = -viewW / 2;
    return TownCamera(
      scale: k / dpr,
      left: left.floorToDouble(),
      top: top.floorToDouble(),
      viewW: viewW,
      viewH: viewH,
    );
  }

  // ------------------------------------------------------------ walking
  /// Shortest walk along path tiles from [a] to [b] (both on the path).
  static List<Tile> route(Tile a, Tile b) {
    final prev = <Tile, Tile>{};
    final queue = <Tile>[a];
    final seen = <Tile>{a};
    while (queue.isNotEmpty) {
      final t = queue.removeAt(0);
      if (t == b) break;
      for (final (dc, dr) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final n = (c: t.c + dc, r: t.r + dr);
        if (!isPath(n.c, n.r) || seen.contains(n)) continue;
        seen.add(n);
        prev[n] = t;
        queue.add(n);
      }
    }
    final out = <Tile>[b];
    var t = b;
    while (t != a) {
      final p = prev[t];
      if (p == null) return [a, b];
      out.add(p);
      t = p;
    }
    return out.reversed.toList();
  }

  static final Map<int, CarrierLoop> _loops = {};

  /// A carrier's round: from a cottage door to the workshop, then to the
  /// well with the woven dream, then home.
  static CarrierLoop carrierLoop(int loom, int k) {
    final key = loom * 16 + k;
    return _loops.putIfAbsent(key, () {
      final door = houses[(loom * 3 + k * 5) % houses.length].$2;
      final shop = plots[loom];
      final a = route(door, shop);
      final b = route(shop, well);
      final c = route(well, door);
      final tiles = [...a, ...b.skip(1), ...c.skip(1)];
      final n = tiles.length - 1;
      return CarrierLoop(
        tiles,
        (a.length - 1) / n,
        (a.length + b.length - 2) / n,
      );
    });
  }

  /// A slow wander around the outer path.
  static final List<Tile> ring = () {
    final out = <Tile>[];
    for (var c = 1; c <= 5; c++) {
      out.add((c: c, r: 1));
    }
    for (var r = 2; r <= 5; r++) {
      out.add((c: 5, r: r));
    }
    for (var c = 4; c >= 1; c--) {
      out.add((c: c, r: 5));
    }
    for (var r = 4; r >= 1; r--) {
      out.add((c: 1, r: r));
    }
    return out;
  }();

  /// Where someone walking [loop] at [speed] tiles per second is at time
  /// [t], starting [phase] (0..1) of the way round.
  static Walk walk(List<Tile> loop, double t, double speed, double phase) {
    final n = loop.length - 1;
    if (n <= 0) {
      return Walk(tileCenter(loop[0].c, loop[0].r), true, false, 0);
    }
    final pos = ((t * speed / n + phase) % 1.0) * n;
    final i = pos.floor().clamp(0, n - 1);
    final f = pos - i;
    final a = loop[i];
    final b = loop[i + 1];
    final pa = tileCenter(a.c, a.r);
    final pb = tileCenter(b.c, b.r);
    final p = Offset.lerp(pa, pb, f)!;
    final dx = pb.dx - pa.dx;
    final dy = pb.dy - pa.dy;
    // Facing: down the screen shows the face, up shows the back.
    return Walk(p, dy >= 0, dx < 0, pos / n);
  }

  // ------------------------------------------------------------ tapping
  /// The loom whose workshop or plot is under [world], front-most first.
  static int? hitTest(Offset world, GameState g) {
    int? best;
    var bestY = double.negativeInfinity;
    for (var i = 0; i < plots.length; i++) {
      final p = plotCenter(i);
      final level = g.looms[i].level;
      final bool hit;
      if (level > 0) {
        // The building's outline: its walls, then the roof narrowing to
        // the top, with a little room for fingers.
        final t = tier(level);
        final top = TownArt.defsFor(g.town)[workshopSprite(i, level)]!.top!.dy;
        final hw = const [10.0, 12.0, 12.5, 14.0][t] + 3;
        final roofStart = -const [11.0, 17.2, 17.2, 20.2][t] - hw / 2;
        final rel = world - p;
        var inside =
            rel.dx.abs() <= hw && rel.dy <= hw / 2 + 3 && rel.dy >= top;
        if (inside && rel.dy < roofStart) {
          inside = rel.dx.abs() <= hw * (rel.dy - top) / (roofStart - top);
        }
        hit = inside;
      } else {
        // Plots get the whole tile.
        hit = Rect.fromCenter(
          center: p + const Offset(0, -3),
          width: 30,
          height: 22,
        ).contains(world);
      }
      if (hit && p.dy > bestY) {
        best = i;
        bestY = p.dy;
      }
    }
    return best;
  }

  /// Cycle progress 0..1 of loom [i], for the little bar above it.
  static double progress(GameState g, int i) {
    final l = g.looms[i];
    if (!l.owned) return 0;
    final cycle = Economy.milestoneEffect(Economy.loomDef(g, i), l.level).cycle;
    return (l.progress / cycle).clamp(0.0, 1.0);
  }
}

/// A carrier's round and where its legs end, as fractions of the loop.
class CarrierLoop {
  const CarrierLoop(this.tiles, this.atShop, this.atWell);

  final List<Tile> tiles;
  final double atShop;
  final double atWell;
}

/// Where a walker is and which way it faces.
class Walk {
  const Walk(this.pos, this.front, this.flip, this.along);

  final Offset pos;

  /// Walking down the screen (face visible).
  final bool front;

  /// Walking to the left.
  final bool flip;

  /// How far round the loop, 0..1.
  final double along;
}

/// Maps world art pixels to the screen.
class TownCamera {
  const TownCamera({
    required this.scale,
    required this.left,
    required this.top,
    required this.viewW,
    required this.viewH,
  });

  /// Logical pixels per art pixel.
  final double scale;
  final double left;
  final double top;
  final double viewW;
  final double viewH;

  Offset toScreen(Offset world) =>
      Offset((world.dx - left) * scale, (world.dy - top) * scale);

  Offset toWorld(Offset screen) =>
      Offset(screen.dx / scale + left, screen.dy / scale + top);
}
