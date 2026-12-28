import 'dart:math' as math;
import 'dart:ui';

import 'sprite_catalog.dart';
import 'crew.dart';
import 'world_camera.dart';

/// Something drawn in the world from the sprite bank: a building, a prop,
/// a character or a map moment.
class WorldSprite {
  WorldSprite({
    required this.id,
    this.sprite,
    this.frames,
    this.fps = 10,
    required this.pos,
    this.scale = 1,
    this.tint,
    this.flip = false,
    this.silhouette = false,
    this.glow = 1,
    this.flicker = 0.12,
    this.pulse = 0,
    this.bob = 0,
    this.tappable = true,
    this.overMist = false,
    this.depthBias = 0,
    this.opacity = 1,
    this.semanticLabel,
  }) : assert(sprite != null || (frames != null && frames.isNotEmpty));

  /// A stable id the game uses (station id, walker id, moment id…).
  final String id;

  /// A still sprite, or…
  String? sprite;

  /// …an animation played at [fps].
  List<String>? frames;
  double fps;

  WorldPoint pos;
  double scale;

  /// Roof tint (loom colour) for sprites with a roof mask.
  Color? tint;
  bool flip;

  /// Drawn as a flat dark shape (locked districts under mist).
  bool silhouette;

  /// Glow layer strength (0 = off).
  double glow;

  /// Candle-flicker depth of the glow (0..1).
  double flicker;

  /// Slow glow breathing depth (Moon Gate, watchtower), 0..1.
  double pulse;

  /// Gentle hover amplitude in world units (Luma, companions).
  double bob;
  bool tappable;

  /// Drawn after the mist (the "?" signs).
  bool overMist;

  /// Nudges the depth order (positive = drawn later, in front).
  double depthBias;
  double opacity;
  String? semanticLabel;

  /// When a tap squash started (scene seconds), or null.
  double? squashAt;

  /// A station's working animation, ring, queue pips, ready bubble and
  /// upgrade badge (null for everything else).
  StationFx? fx;

  /// When a tier-up show started (scene seconds), or null.
  double? tierUpAt;

  /// A per-sprite phase so flickers and bobs are not in lockstep.
  late final double phase = (id.hashCode & 0xffff) / 0xffff * math.pi * 2;

  /// The sprite to draw at scene time [t].
  String nameAt(double t) {
    final f = frames;
    if (f == null) return sprite!;
    final i = ((t + phase) * fps).floor() % f.length;
    return f[i];
  }

  /// Back-to-front order: the anchor's ground depth (x + z), so hovering
  /// things sort by where they hover over, not by their height.
  double get depth => pos.x + pos.z + depthBias;

  /// The hover offset at time [t].
  double bobAt(double t) => bob == 0 ? 0 : math.sin(t * 2.1 + phase) * bob;

  /// Squash-and-stretch (x, y) scale at time [t], 0.35 s after a tap.
  (double, double) squashScale(double t) {
    final s = squashAt;
    if (s == null) return (1, 1);
    final k = (t - s) / 0.35;
    if (k < 0 || k >= 1) return (1, 1);
    final w = math.sin(k * math.pi * 2) * (1 - k);
    return (1 + 0.12 * w, 1 - 0.14 * w);
  }

  /// The pop-in scale of a tier-up show at [t]: scaffolding for 0.5 s,
  /// the old building out (0.3 s), the new one in with an overshoot
  /// (0.4 s), then it settles (1 outside the show).
  double tierUpScale(double t) {
    final s = tierUpAt;
    if (s == null) return 1;
    final k = t - s;
    if (k < 0.5 || k >= 1.6) return 1;
    if (k < 0.8) return 1 - 0.25 * ((k - 0.5) / 0.3);
    if (k < 1.2) {
      final u = (k - 0.8) / 0.4;
      return 0.75 + 0.45 * math.sin(u * math.pi / 2) - 0.2 * u * u;
    }
    return 1 + 0.05 * math.sin((k - 1.2) / 0.4 * math.pi);
  }

  /// Glow strength with flicker and pulse at time [t].
  double glowAt(double t) {
    if (glow <= 0) return 0;
    var g = glow;
    if (flicker > 0) {
      // Two incommensurate sines and a fast jitter read as candle light.
      final n =
          math.sin(t * 7.3 + phase) * 0.5 +
          math.sin(t * 13.1 + phase * 2.3) * 0.3 +
          math.sin(t * 29.7 + phase * 0.7) * 0.2;
      g *= 1 - flicker * (0.5 + 0.5 * n);
    }
    if (pulse > 0) g *= 1 - pulse * (0.5 + 0.5 * math.sin(t * 1.4 + phase));
    return g;
  }
}

/// What a hand-run station's bubble says.
enum ReadyKind {
  /// Nothing to show (busy, or a keeper runs it).
  none,

  /// Free and it has what it needs: tap me!
  ready,

  /// Free but missing an input ([StationFx.need]).
  blocked,
}

/// Which working animation a station plays.
enum StationFxKind { well, loom, post, venue }

/// The live layer over a station (1.4): what it is doing and whether it
/// wants the player. Set by the town sync; the bubble's start time is
/// kept by the painter (for its bounce).
class StationFx {
  StationFx(this.kind);

  final StationFxKind kind;

  /// A cycle runs (by hand or by its keeper).
  bool working = false;

  /// 0 to 1 through the current hand cycle (the ring round its base).
  double progress = 0;

  /// How full the station's store is (the well bucket's gauge), 0 to 1.
  double fill = 0;
  Color color = const Color(0xFFFFE7A3);

  /// Taps saved while busy (the pips).
  int queued = 0;
  ReadyKind ready = ReadyKind.none;

  /// The ready bubble's icon (a Material icon code point).
  int icon = 0;

  /// What it makes (a goods picture): on the bubble, or on a small sign
  /// over the building.
  String? makes;

  /// What a blocked station needs ("Needs moonlight") and where that
  /// comes from (the arrow).
  String? need;

  /// A keeper runs it (no bubble; a ready skill glows instead).
  bool keeper = false;
  bool skillReady = false;

  /// Taps hurrying it now, 0 to 5 (1.9), and whether a caught mote does.
  int taps = 0;
  bool moted = false;

  /// A dream mote floats over it, waiting for a tap.
  bool mote = false;

  /// It is a drop of dreamlight.
  bool moteLight = false;

  /// The upgrade badge: shown, and gold when an upgrade is affordable.
  /// Since 1.5 it shows only then ([offer]), to keep the map calm.
  bool badge = false;
  bool badgeGold = false;

  /// Worth buying, but three others are worth more: only a dot (1.9).
  bool dot = false;

  /// The one worth buying now (1.8): big, with a hand on it. The others
  /// are small.
  bool best = false;

  /// The mission is here: a hand points at the building.
  bool point = false;

  /// An empty plot: once it can be paid it shakes gently; a building
  /// that can be made better breathes (2.0).
  bool plot = false;

  /// Its price tag hangs under it (2.0): no arrow then.
  bool chip = false;

  /// The share of the way to its next doubling; null when there is none.
  double? star;

  /// What it makes a second, beside its sign ("3.1/s").
  String? rate;

  /// What the best buy adds, beside its arrow ("+2.4/s").
  String? gain;

  void offer(bool affordable) => badge = badgeGold = affordable;

  /// Where the thread to a loom starts (the Moon Well).
  WorldPoint? from;

  /// The turning layer (crank or wheel) drawn over the building while it
  /// works, if the art has one.
  String? turning;

  /// Scene time the current bubble appeared.
  double? readyAt;
  ReadyKind _shown = ReadyKind.none;

  /// Starts the bubble's bounce when [ready] changes (called at paint).
  void syncBubble(double t) {
    if (ready != _shown) {
      _shown = ready;
      readyAt = ready == ReadyKind.none ? null : t;
    }
  }
}

/// A townsperson or keeper walking a looped path, at about 10 fps.
class Walker extends WorldSprite {
  Walker({
    required super.id,
    required List<String> walk,
    required this.idle,
    required this.path,
    this.speed = 0.55,
    this.pauseSeconds = 1.6,
    super.fps = 10,
    super.scale,
    super.semanticLabel,
    double start = 0,
  }) : assert(path.length >= 2),
       super(frames: walk, pos: path.first, glow: 0.8, flicker: 0.05) {
    _walk = walk;
    _seg = 0;
    _along = 0;
    _advanceBy(start, allowPause: false);
  }

  final String idle;
  final List<WorldPoint> path;

  /// World units per second.
  final double speed;

  /// How long they stop at each waypoint.
  final double pauseSeconds;

  late List<String> _walk;
  late int _seg;
  late double _along;
  double _pause = 0;

  bool get paused => _pause > 0;

  void update(double dt) {
    if (_pause > 0) {
      _pause -= dt;
      if (_pause <= 0) {
        frames = _walk;
        sprite = null;
      }
      return;
    }
    _advanceBy(dt * speed);
  }

  void _advanceBy(double d, {bool allowPause = true}) {
    var left = d;
    while (left > 0) {
      final a = path[_seg], b = path[(_seg + 1) % path.length];
      final len = math.max(1e-6, a.distanceTo(b));
      final remain = len - _along;
      if (left < remain) {
        _along += left;
        left = 0;
      } else {
        left -= remain;
        _seg = (_seg + 1) % path.length;
        _along = 0;
        if (allowPause && pauseSeconds > 0 && _seg % 2 == 0) {
          _pause = pauseSeconds;
          sprite = idle;
          frames = null;
          left = 0;
        }
      }
    }
    final a = path[_seg], b = path[(_seg + 1) % path.length];
    final len = math.max(1e-6, a.distanceTo(b));
    pos = WorldPoint.lerp(a, b, _along / len);
    // Frames face down-left (+Z). Mirror when heading right on screen.
    final screenDx = (b.x - b.z) - (a.x - a.z);
    if (screenDx.abs() > 1e-6) flip = screenDx > 0;
  }
}

/// A flat ground backdrop (a district's meadow disc), drawn first.
class GroundPatch {
  const GroundPatch(this.sprite, this.pos, {this.opacity = 1, this.scale = 1});
  final String sprite;
  final WorldPoint pos;
  final double opacity;
  final double scale;
}

/// A locked district under drifting mist, with its "?" sign and hint.
class MistZone {
  MistZone({
    required this.id,
    required this.centre,
    required this.radius,
    required this.title,
    required this.hint,
    this.opacity = 0.85,
  });

  final String id;
  final WorldPoint centre;

  /// World units.
  final double radius;
  final String title;
  final String hint;

  /// 0 hides it; animate down to reveal the district.
  double opacity;

  double _fadeRate = 0;
  double _fadeTo = 0;

  /// Starts the unlock reveal: the mist rolls back over [seconds].
  void reveal({double seconds = 1.6}) {
    _fadeTo = 0;
    _fadeRate = opacity / seconds;
  }

  bool get revealing => _fadeRate > 0;

  void update(double dt) {
    if (_fadeRate <= 0) return;
    opacity = (opacity - _fadeRate * dt).clamp(_fadeTo, 1.0);
    if (opacity <= _fadeTo) _fadeRate = 0;
  }
}

/// Everything the world view draws.
class WorldScene {
  WorldScene({
    this.grounds = const [],
    List<WorldSprite>? sprites,
    List<Walker>? walkers,
    List<MistZone>? mists,
    List<CrewMember>? crew,
    this.bounds,
    this.home = const WorldPoint(0, 0),
    this.districts = const {WorldDistrict.lanternSquare},
    this.groundRadius = 14,
  }) : sprites = sprites ?? [],
       walkers = walkers ?? [],
       crew = crew ?? [],
       mists = mists ?? [];

  final List<GroundPatch> grounds;
  final List<WorldSprite> sprites;
  final List<Walker> walkers;
  final List<MistZone> mists;

  /// Everyone at work: always drawn, however slow the phone.
  final List<CrewMember> crew;

  /// Whether a tap finds the workers (not while Luma shows the ropes: her
  /// finger is on the buildings).
  bool crewTaps = true;

  /// The sprite without station effects a hand points at (1.8), like a
  /// little star the mission asks to catch.
  String? handOn;

  /// Whether the hand is drawn (1.9): while the player is new, and for a
  /// moment after a mission's Go. The badges are enough for the rest.
  bool hands = true;

  /// Goods in the air.
  final flights = <GoodsFlight>[];

  /// Seconds the scene has lived (the clock of [WorldSprite.squashAt]).
  double time = 0;

  /// Camera bounds in projected units (u = x − z, v = x + z).
  final Rect? bounds;
  final WorldPoint home;

  /// Districts whose sprites the bank should load.
  final Set<WorldDistrict> districts;

  /// Radius of the night meadow under everything, in world units.
  final double groundRadius;

  /// Every sprite name the scene can draw right now (for loading).
  Iterable<String> get spriteNames sync* {
    for (final g in grounds) {
      yield g.sprite;
    }
    for (final c in crew) {
      yield* c.walk;
      yield c.idle;
    }
    for (final s in [...sprites, ...walkers]) {
      if (s.sprite != null) yield s.sprite!;
      if (s.frames != null) yield* s.frames!;
      final turning = s.fx?.turning;
      if (turning != null) yield turning;
      if (s is Walker) yield s.idle;
    }
  }

  void update(double dt) {
    for (final w in walkers) {
      w.update(dt);
    }
    for (final m in mists) {
      m.update(dt);
    }
    for (final f in flights) {
      f.age += dt;
    }
    flights.removeWhere((f) => f.age >= f.seconds);
    for (final c in crew) {
      final done = c.update(dt);
      if (done == null) continue;
      final (stop, load) = done;
      final hands = WorldPoint(c.pos.x, c.pos.z, 1.1);
      final into = stop.into == null ? null : byId(stop.into!);
      flights.add(
        GoodsFlight(
          load,
          hands,
          WorldPoint(into?.pos.x ?? c.pos.x, into?.pos.z ?? c.pos.z, 0.5),
        ),
      );
      into?.squashAt = time;
      if (stop.pays != null) {
        flights.add(GoodsFlight(stop.pays!, hands, null, seconds: 1.3));
      }
    }
  }

  /// Unlocks a district: rolls its mist back and turns its silhouettes
  /// into the real sprites (those listed in [ids], or all silhouettes
  /// within the mist's radius). The camera fly-in and Luma's lesson are
  /// the caller's.
  void revealDistrict(String mistId, {Iterable<String>? ids}) {
    final m = mists.where((z) => z.id == mistId).firstOrNull;
    if (m == null) return;
    m.reveal();
    final only = ids?.toSet();
    for (final s in sprites) {
      if (!s.silhouette) continue;
      if (only != null
          ? only.contains(s.id)
          : s.pos.distanceTo(m.centre) <= m.radius) {
        s.silhouette = false;
      }
    }
    sprites.removeWhere(
      (s) => s.overMist && s.pos.distanceTo(m.centre) <= m.radius,
    );
  }

  WorldSprite? byId(String id) {
    for (final s in sprites) {
      if (s.id == id) return s;
    }
    for (final s in walkers) {
      if (s.id == id) return s;
    }
    for (final s in crew) {
      if (s.id == id) return s;
    }
    return null;
  }
}

/// Back-to-front order for drawing (ties broken by x − z, then id, so the
/// order is stable frame to frame).
List<WorldSprite> depthSorted(Iterable<WorldSprite> items) {
  final l = items.toList();
  l.sort((a, b) {
    final c = a.depth.compareTo(b.depth);
    if (c != 0) return c;
    final u = (a.pos.x - a.pos.z).compareTo(b.pos.x - b.pos.z);
    if (u != 0) return u;
    return a.id.compareTo(b.id);
  });
  return l;
}
