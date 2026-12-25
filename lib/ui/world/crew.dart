import 'dart:math' as math;

import 'world_camera.dart';
import 'world_scene.dart';

/// The pictures of what the crew carries (tool/render3d/goods.js).
abstract final class Goods {
  static const moon = 'goods_moon';
  static const dream = 'goods_dream';
  static const letter = 'goods_letter';
  static const light = 'goods_light';
  static const jar = 'goods_jar';
  static const star = 'goods_star';
  static const essence = 'goods_essence';
  static const all = [moon, dream, letter, light, jar, star, essence];
}

/// One place on a worker's round.
class CrewStop {
  const CrewStop(
    this.at, {
    this.wait = 0.5,
    this.works = false,
    this.take,
    this.into,
    this.pays,
  });

  final WorldPoint at;

  /// Seconds spent here.
  final double wait;

  /// Hops while here: this is where the job is done.
  final bool works;

  /// What the worker walks off with (null: empty hands).
  final String? take;

  /// The map sprite that takes in what was carried here (it squashes).
  final String? into;

  /// What pops up when the load is dropped, and flies to the counter.
  final String? pays;
}

/// Something small in the air: a dream hopping into the Post, dreamlight
/// on its way up to the counter.
class GoodsFlight {
  GoodsFlight(
    this.sprite,
    this.from,
    this.to, {
    this.seconds = 0.45,
    this.lift = 0.7,
    this.scale = 0.6,
  });

  final String sprite;
  final WorldPoint from;

  /// Null: up to the dreamlight counter.
  final WorldPoint? to;
  final double seconds;

  /// How high the arc goes, in world units.
  final double lift;
  final double scale;
  double age = 0;

  double get share => (age / seconds).clamp(0.0, 1.0);
}

/// A keeper, loom helper or carrier at work (1.8). They walk a round of
/// [stops]; what they carry floats over their head, so a look at the town
/// tells who does what, what it makes and where that goes.
class CrewMember extends WorldSprite {
  CrewMember({
    required super.id,
    required this.walk,
    required this.idle,
    required this.stops,
    this.speed = 1.25,
    this.active = true,
    super.scale = 2,
    super.semanticLabel,
    double start = 0,
  }) : assert(stops.length >= 2),
       super(
         sprite: idle,
         pos: stops.first.at,
         glow: 0.8,
         flicker: 0.05,
         tappable: false,
       ) {
    _left = stops.first.wait;
    // Not everyone sets out at the same moment.
    if (active) {
      for (var t = 0.0; t < start; t += 0.1) {
        update(0.1);
      }
    }
  }

  final List<String> walk;
  final String idle;
  final List<CrewStop> stops;

  /// World units a second.
  double speed;

  /// Without work they finish their round and wait at the first stop.
  bool active;

  int _at = 0;
  double _left = 0;
  double _along = 0;
  bool _moving = false;
  double _hop = 0;

  double _cheer = 0;

  /// Fresh buns from the bakery: twice as quick on their feet.
  bool hurry = false;

  /// Someone cheered them on: they jump for joy and hurry a while.
  void cheer() => _cheer = 2.5;
  bool get cheered => _cheer > 0;

  /// The mission is about them: a hand points here.
  bool point = false;

  /// What is in their hands now.
  String? carries;

  bool get moving => _moving;

  /// The stop they stand at, or left last.
  int get stop => _at;

  /// How high they hop right now, in world units.
  double get hop => _cheer > 1.7
      ? 0.45 * math.sin((_cheer - 1.7) / 0.8 * math.pi * 2).abs()
      : _moving || !stops[_at].works || (_at == 0 && !active)
      ? 0
      : 0.1 * math.sin(_hop * math.pi * 3).abs();

  /// Moves on by [dt]; returns the stop just reached and what was dropped
  /// there, if any.
  (CrewStop, String)? update(double dt) {
    if (_cheer > 0) {
      _cheer -= dt;
      dt *= 2;
    } else if (hurry) {
      dt *= 2;
    }
    if (!_moving) {
      if (_at == 0 && !active) {
        _hop = 0;
        return null;
      }
      _hop += dt;
      _left -= dt;
      if (_left > 0) return null;
      carries = stops[_at].take;
      _moving = true;
      _along = 0;
      frames = walk;
      sprite = null;
      _face();
      return null;
    }
    final a = stops[_at].at, b = stops[(_at + 1) % stops.length].at;
    final len = math.max(1e-6, a.distanceTo(b));
    _along += dt * speed;
    if (_along < len) {
      pos = WorldPoint.lerp(a, b, _along / len);
      return null;
    }
    pos = b;
    _at = (_at + 1) % stops.length;
    _moving = false;
    _left = stops[_at].wait;
    _hop = 0;
    sprite = idle;
    frames = null;
    final load = carries;
    carries = null;
    return load == null ? null : (stops[_at], load);
  }

  void _face() {
    final a = stops[_at].at, b = stops[(_at + 1) % stops.length].at;
    final dx = (b.x - b.z) - (a.x - a.z);
    if (dx.abs() > 1e-6) flip = dx > 0;
  }
}
