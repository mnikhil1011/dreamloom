import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'frame_budget.dart';
import 'sprite_bank.dart';
import 'crew.dart';
import 'world_camera.dart';
import 'world_effects.dart';
import 'world_painter.dart';
import 'world_scene.dart';
import '../widgets/idle.dart';
import '../../ui/widgets/txt.dart';

/// What a tap on the world hit.
sealed class WorldHit {
  const WorldHit(this.world, this.screen);
  final WorldPoint world;
  final Offset screen;
}

class SpriteHit extends WorldHit {
  const SpriteHit(this.sprite, super.world, super.screen);
  final WorldSprite sprite;
}

/// A tap on a station's upgrade badge (opens its card, never runs it).
class BadgeHit extends WorldHit {
  const BadgeHit(this.sprite, super.world, super.screen);
  final WorldSprite sprite;
}

/// A tap on someone at work (cheers them on).
class CrewHit extends WorldHit {
  const CrewHit(this.member, super.world, super.screen);
  final CrewMember member;
}

class MistHit extends WorldHit {
  const MistHit(this.zone, super.world, super.screen);
  final MistZone zone;
}

class GroundHit extends WorldHit {
  const GroundHit(super.world, super.screen);
}

/// The worker nearest to screen point [p], within a fingertip.
CrewMember? crewAt(WorldScene scene, WorldCamera camera, Offset p) {
  if (!scene.crewTaps) return null;
  CrewMember? who;
  var nearest = 24.0;
  for (final m in scene.crew) {
    final d =
        (camera.toScreen(WorldPoint(m.pos.x, m.pos.z, 0.45)) - p).distance;
    if (d < nearest) {
      nearest = d;
      who = m;
    }
  }
  return who;
}

/// Finds the front-most tappable sprite under [p] (alpha mask with a
/// little slop), else a mist zone, else the ground.
WorldHit hitTestWorld({
  required WorldScene scene,
  required SpriteBank bank,
  required WorldCamera camera,
  required Offset p,
  double time = 0,
  int walkerCap = 1 << 30,
}) {
  final items = depthSorted([
    ...scene.sprites,
    ...scene.walkers.take(walkerCap),
  ]).reversed;
  final front = items.where((s) => s.overMist);
  final rest = items.where((s) => !s.overMist);
  WorldSprite? under;
  for (final ws in [...front, ...rest]) {
    if (!ws.tappable) continue;
    final f = bank.frame(ws.nameAt(time));
    if (f == null) continue;
    final s = camera.spriteScale(f.info.ppu) * ws.scale;
    final pos = ws.bob == 0
        ? ws.pos
        : WorldPoint(ws.pos.x, ws.pos.z, ws.pos.y + ws.bobAt(time));
    if (f.hit(p, camera.toScreen(pos), s, flip: ws.flip)) {
      under = ws;
      break;
    }
  }
  // Something alive under the finger (a nightmare, a falling star, a
  // keeper) wins; then badges and bubbles, which float over buildings: a
  // badge opens the card, a bubble counts as a tap on its station.
  if (under != null && under.fx == null) {
    return SpriteHit(under, camera.toWorld(p), p);
  }
  for (final ws in items) {
    final fx = ws.fx;
    if (fx == null || !ws.tappable) continue;
    final f = bank.frame(ws.nameAt(time));
    if (f == null) continue;
    final s = camera.spriteScale(f.info.ppu) * ws.scale;
    final at = camera.toScreen(ws.pos);
    final r = f.screenRect(at, s);
    if (fx.mote &&
        (p - StationFxLayout.mote(r, at, time)).distance <=
            StationFxLayout.moteHitRadius) {
      return SpriteHit(ws, camera.toWorld(p), p);
    }
    if (fx.badge &&
        (p - StationFxLayout.badge(r, at)).distance <=
            StationFxLayout.badgeHitRadius) {
      return BadgeHit(ws, camera.toWorld(p), p);
    }
    if (fx.ready != ReadyKind.none &&
        (p - StationFxLayout.bubble(r, at)).distance <=
            StationFxLayout.bubbleHitRadius) {
      return SpriteHit(ws, camera.toWorld(p), p);
    }
  }
  // Workers next: small and on the move, so near is near enough. They
  // stand before the buildings. A building that waits for a tap goes
  // first.
  final asks = under?.fx?.ready == ReadyKind.ready;
  final who = asks ? null : crewAt(scene, camera, p);
  if (who != null) return CrewHit(who, camera.toWorld(p), p);
  if (under != null) return SpriteHit(under, camera.toWorld(p), p);
  final g = camera.toWorld(p);
  for (final m in scene.mists) {
    if (m.opacity > 0.3 && g.distanceTo(m.centre) <= m.radius) {
      return MistHit(m, g, p);
    }
  }
  return GroundHit(g, p);
}

/// The 1.3 world: a pannable, zoomable isometric town drawn from the
/// sprite bank, with a cheap living layer on top.
///
/// Gestures: drag to pan, pinch to zoom (0.6–1.6), fling, double-tap the
/// ground to recentre. Taps are reported at once (no double-tap delay):
/// a tap on a sprite squashes it, bursts a few sparks, and calls
/// [onTap].
class WorldView extends StatefulWidget {
  const WorldView({
    this.halfRate = false,
    super.key,
    required this.scene,
    required this.bank,
    this.camera,
    this.onTap,
    this.onLongPress,
    this.onLongPressEnd,
    this.budget,
    this.frozenTime,
    this.stats,
    this.tapSparks = true,
    this.semanticLabel = 'Town map',
  });

  final WorldScene scene;
  final SpriteBank bank;

  /// Pass one to drive the camera from outside (fly-to, guide targets).
  final WorldCamera? camera;
  final ValueChanged<WorldHit>? onTap;

  /// A long press (on a station: open its card).
  final ValueChanged<WorldHit>? onLongPress;

  /// The finger of a long press lifted (or it was cancelled).
  final VoidCallback? onLongPressEnd;
  final FrameBudget? budget;

  /// Draws at about 30 frames a second (Settings, battery saver).
  final bool halfRate;

  /// Freezes time (screenshots, golden tests): no ticker runs.
  final double? frozenTime;

  /// Filled every frame (tests and profiling).
  final WorldPaintStats? stats;
  final bool tapSparks;
  final String semanticLabel;

  @override
  State<WorldView> createState() => WorldViewState();
}

class WorldViewState extends State<WorldView>
    with SingleTickerProviderStateMixin {
  late WorldCamera camera;
  late FrameBudget budget;
  late final Fireflies fireflies;
  final particles = ParticleSystem();
  final _repaint = ValueNotifier<int>(0);
  Ticker? _ticker;
  Duration _last = Duration.zero;
  double _time = 0;
  ui.Image? _mistTile;
  double _startZoom = 1;
  Offset _lastFocal = Offset.zero;
  int _pointers = 0;
  (Duration, Offset)? _lastGroundTap;
  final _clock = Stopwatch()..start();

  double get time => widget.frozenTime ?? _time;

  @override
  void initState() {
    super.initState();
    camera = widget.camera ?? WorldCamera();
    camera.bounds ??= widget.scene.bounds;
    camera.home = widget.scene.home;
    budget = widget.budget ?? FrameBudget();
    fireflies = Fireflies(radius: widget.scene.groundRadius * 0.8);
    camera.addListener(_bump);
    widget.bank.addListener(_bump);
    unawaited(_load());
    if (widget.frozenTime == null) {
      _ticker = createTicker(_tick)..start();
      SchedulerBinding.instance.addTimingsCallback(_timings);
    }
  }

  Future<void> _load() async {
    await widget.bank.ensure(widget.scene.spriteNames);
    for (final d in widget.scene.districts) {
      unawaited(widget.bank.ensureDistrict(d));
    }
    final tile = await widget.bank.loadStandalone('fx_mist_tile');
    if (!mounted) {
      tile?.dispose();
      return;
    }
    setState(() => _mistTile = tile);
  }

  @override
  void didUpdateWidget(WorldView oldWidget) {
    final old = oldWidget;
    super.didUpdateWidget(old);
    if (old.camera != widget.camera && widget.camera != null) {
      camera.removeListener(_bump);
      camera = widget.camera!..addListener(_bump);
    }
    if (old.bank != widget.bank) {
      old.bank.removeListener(_bump);
      widget.bank.addListener(_bump);
    }
    if (old.scene != widget.scene) unawaited(_load());
    _bump();
  }

  /// Reduced motion: no sparks, and the view idles when nothing moves.
  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _bump() {
    _repaint.value++;
    _wake();
  }

  /// With reduced motion the ticker idles once nothing moves (no camera
  /// flight or fling, no sparks, no finger down): the town holds still
  /// and draws a fresh frame only when something changes.
  void _wake() {
    final t = _ticker;
    if (t == null || t.isActive) return;
    _last = Duration.zero;
    t.start();
  }

  void _timings(List<ui.FrameTiming> timings) {
    for (final t in timings) {
      final ms =
          [
            t.buildDuration,
            t.rasterDuration,
          ].reduce((a, b) => a > b ? a : b).inMicroseconds /
          1000;
      budget.record(ms);
    }
  }

  final _pace = IdlePace();

  void _tick(Duration now) {
    // Every other frame with the battery saver, or while nobody touches the
    // screen and the camera rests.
    if (_pace.skip(now, saver: widget.halfRate, busy: camera.isAnimating)) {
      return;
    }
    var dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    // After a pause (app in background, a long frame) do not jump.
    if (dt <= 0) dt = 1 / 60;
    if (dt > 0.1) dt = 0.1;
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _time += reduce ? dt * 0.35 : dt;
    camera.advance(dt);
    widget.scene
      ..time = _time
      ..update(reduce ? dt * 0.5 : dt);
    particles.update(dt);
    _repaint.value++;
    if (reduce &&
        !camera.isAnimating &&
        particles.particles.isEmpty &&
        _pointers == 0) {
      _ticker?.stop();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    if (widget.frozenTime == null) {
      SchedulerBinding.instance.removeTimingsCallback(_timings);
    }
    camera.removeListener(_bump);
    widget.bank.removeListener(_bump);
    if (widget.camera == null) camera.dispose();
    _mistTile?.dispose();
    _repaint.dispose();
    super.dispose();
  }

  /// Feedback on a sprite without a tap (a keeper worked the station, an
  /// upgrade landed): squash it and burst [count] sparks of [color].
  void poke(
    String id, {
    int count = 10,
    Color color = const Color(0xFFFFE7A3),
  }) {
    final s = widget.scene.byId(id);
    if (s == null) return;
    s.squashAt = time;
    if (!_reduce) {
      particles.burst(
        s.pos,
        count: count,
        color: color,
        cap: budget.particleCap,
      );
    }
    _wake();
  }

  /// Sparks at [at] (see [ParticleSystem.burst]); wakes an idle view.
  void sparks(
    WorldPoint at, {
    int count = 14,
    ui.Color color = const ui.Color(0xFFFFE7A3),
    int? cap,
    double speed = 220,
  }) {
    if (_reduce) return;
    particles.burst(
      at,
      count: count,
      color: color,
      cap: cap ?? budget.particleCap,
      speed: speed,
    );
    _wake();
  }

  double _pressed = -1;

  /// A finger comes down at [local]: what is under it answers at once
  /// (2.0), whatever the tap turns out to be.
  void pressAt(Offset local) {
    final hit = hitTestWorld(
      scene: widget.scene,
      bank: widget.bank,
      camera: camera,
      p: local,
      time: time,
      walkerCap: budget.walkerCap,
    );
    if (hit is SpriteHit) hit.sprite.squashAt = _pressed = time;
  }

  /// Taps at [local] as if the player did (squash, sparks, callback).
  void tapAt(Offset local) {
    _wake();
    final hit = hitTestWorld(
      scene: widget.scene,
      bank: widget.bank,
      camera: camera,
      p: local,
      time: time,
      walkerCap: budget.walkerCap,
    );
    final now = _clock.elapsed;
    if (hit is SpriteHit) {
      // Once for a quick tap: it already gave way under the finger.
      if (_pressed < 0 || time - _pressed > 0.3) hit.sprite.squashAt = time;
      if (widget.tapSparks && !_reduce) {
        particles.burst(hit.sprite.pos, count: 10, cap: budget.particleCap);
      }
      _lastGroundTap = null;
    } else if (hit is GroundHit) {
      final last = _lastGroundTap;
      if (last != null &&
          now - last.$1 < const Duration(milliseconds: 320) &&
          (last.$2 - local).distance < 40) {
        camera.recentre();
        _lastGroundTap = null;
      } else {
        _lastGroundTap = (now, local);
      }
    }
    widget.onTap?.call(hit);
  }

  /// A long press at [local] (tests call it directly).
  void longPressAt(Offset local) {
    _wake();
    final hit = hitTestWorld(
      scene: widget.scene,
      bank: widget.bank,
      camera: camera,
      p: local,
      time: time,
      walkerCap: budget.walkerCap,
    );
    widget.onLongPress?.call(hit);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // A picture for screen readers, not one big button: every station
    // is also reachable from the Upgrades and Keepers tabs.
    return Semantics(
      label: trn(widget.semanticLabel),
      hint: tr('Drag to look around, pinch to zoom'),
      image: true,
      child: ExcludeSemantics(
        child: Listener(
          onPointerDown: (e) {
            _pointers++;
            _wake();
            camera.stop();
            if (_pointers == 1) pressAt(e.localPosition);
          },
          onPointerUp: (_) => _pointers = (_pointers - 1).clamp(0, 10),
          onPointerCancel: (_) => _pointers = (_pointers - 1).clamp(0, 10),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => tapAt(d.localPosition),
            onLongPressStart: widget.onLongPress == null
                ? null
                : (d) => longPressAt(d.localPosition),
            onLongPressEnd: (_) => widget.onLongPressEnd?.call(),
            onLongPressCancel: () => widget.onLongPressEnd?.call(),
            onScaleStart: (d) {
              _startZoom = camera.zoom;
              _lastFocal = d.localFocalPoint;
            },
            onScaleUpdate: (d) {
              camera.panBy(d.localFocalPoint - _lastFocal);
              _lastFocal = d.localFocalPoint;
              if (d.pointerCount > 1) {
                camera.zoomTo(_startZoom * d.scale, focal: d.localFocalPoint);
              }
            },
            onScaleEnd: (d) {
              if (_pointers <= 1) camera.fling(d.velocity.pixelsPerSecond);
            },
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: WorldPainter(
                  scene: widget.scene,
                  bank: widget.bank,
                  camera: camera,
                  clock: () => time,
                  budget: budget,
                  fireflies: fireflies,
                  particles: particles,
                  mistTile: _mistTile,
                  stats: widget.stats,
                  reducedMotion: reduce,
                  repaint: _repaint,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The world view's state under [key] (to call [WorldViewState.tapAt]).
WorldViewState? worldViewOf(GlobalKey key) => key.currentState is WorldViewState
    ? key.currentState! as WorldViewState
    : null;
