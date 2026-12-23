import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../game/engine/seeded.dart';
import '../../services/audio_service.dart';
import '../widgets/txt.dart';
import 'boat_journey.dart';
import 'island_art.dart';

/// Who takes the player to an island beyond the Sleepsea, and what is said.
class RideScript {
  const RideScript({
    required this.vehicle,
    required this.guide,
    required this.lines,
    required this.push,
    required this.from,
    required this.to,
    required this.puffs,
    required this.sound,
    this.rising = false,
  });

  /// Pictures of the ride and of who meets the player.
  final String vehicle;
  final String guide;
  final List<String> lines;

  /// "Tap to…" while under way.
  final String push;

  /// The sky's colour when setting off and on arrival.
  final Color from;
  final Color to;
  final Color puffs;
  final Sfx sound;

  /// Up through the clouds, or along the ground.
  final bool rising;

  static const Map<IslandId, RideScript> all = {
    IslandId.stargarden: RideScript(
      vehicle: 'ondo',
      guide: 'ondo',
      lines: [
        'Hmmmm! Hello, small one. I am Ondo. That song you heard? It was me.',
        'My garden grows wishing stars. Nobody has picked them for so long.',
        'Hop into the gondola. Hold your hat: we go up!',
      ],
      push: 'Tap to rise through the clouds!',
      from: Color(0xFF2B2A6B),
      to: Color(0xFF8A64AE),
      puffs: Color(0xFFD9C8F5),
      sound: Sfx.whaleSong,
      rising: true,
    ),
    IslandId.dunes: RideScript(
      vehicle: 'sand_train',
      guide: 'grain',
      lines: [
        'All aboard! Oh, a real passenger! I am Grain, the Sandman’s helper.',
        'The Sandman lay down for a nap, long ago. Nobody knows where.',
        'The Sandglass Railway goes through the glass and out the other side!',
      ],
      push: 'Tap to ring the bell!',
      from: Color(0xFF3A2A6B),
      to: Color(0xFFB06A9A),
      puffs: Color(0xFFF2CB7E),
      sound: Sfx.caravanBells,
    ),
  };
}

enum RideScene { talk, ride, arrive }

/// The first ride to the Stargarden or the Dunes (1.6): a few words, half
/// a minute under way in the player's hands, and the island comes into
/// sight. Like the Dream Boat it goes on by itself and can be skipped.
class IslandRide extends ConsumerStatefulWidget {
  const IslandRide({super.key, required this.to, required this.onArrive});

  final IslandId to;
  final VoidCallback onArrive;

  /// The first ride to any island.
  static Route<void> route(IslandId to, {required VoidCallback onArrive}) =>
      RideScript.all.containsKey(to)
      ? PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => IslandRide(to: to, onArrive: onArrive),
          transitionsBuilder: (_, a, _, child) =>
              FadeTransition(opacity: a, child: child),
        )
      : BoatJourney.route(to, onArrive: onArrive);

  @override
  ConsumerState<IslandRide> createState() => IslandRideState();
}

class IslandRideState extends ConsumerState<IslandRide>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  late final RideScript _script = RideScript.all[widget.to]!;
  Duration _last = Duration.zero;
  RideScene scene = RideScene.talk;
  double _t = 0;
  double _inScene = 0;

  /// The way behind, 0 to 1, and the push of the last taps.
  double way = 0;
  double push = 0;
  int _line = 0;
  bool _done = false;

  static const double driftSeconds = 24;

  @override
  void initState() {
    super.initState();
    unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    // Seen once, and big: the memory goes back.
    IslandPic.evict(_script.guide);
    IslandPic.evict(_script.vehicle);
    super.dispose();
  }

  void _play(Sfx s) => unawaited(ref.read(servicesProvider).audio.play(s));

  void _tick(Duration now) {
    final dt = math.min(0.1, (now - _last).inMicroseconds / 1e6);
    _last = now;
    setState(() {
      _t += dt;
      _inScene += dt;
      if (scene == RideScene.ride) {
        push = math.max(0, push - dt * 0.45);
        way = math.min(1, way + dt * (1 + push * 2) / driftSeconds);
        if (way >= 1) {
          _go(RideScene.arrive);
          _play(Sfx.milestone);
        }
      } else if (scene == RideScene.arrive && _inScene >= 2.8) {
        _arrive();
      }
    });
  }

  void _go(RideScene next) {
    scene = next;
    _inScene = 0;
  }

  void tap() {
    if (_done) return;
    setState(() {
      switch (scene) {
        case RideScene.talk when _line < _script.lines.length - 1:
          _line++;
          _play(Sfx.tap);
        case RideScene.talk:
          _go(RideScene.ride);
          _play(_script.sound);
        case RideScene.ride:
          push = math.min(1, push + 0.4);
          _play(Sfx.tap);
        case RideScene.arrive:
          break;
      }
    });
  }

  void _arrive() {
    if (_done) return;
    _done = true;
    _ticker.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onArrive();
    });
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final t = still ? 0.0 : _t;
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final hint = switch (scene) {
      RideScene.talk => 'Tap to go on',
      RideScene.ride => _script.push,
      RideScene.arrive => Islands.of(widget.to).name,
    };
    final h = math.min(280.0, size.height * 0.36);
    final sight = scene == RideScene.arrive
        ? Curves.easeOut.transform((_inScene / 1.2).clamp(0.0, 1.0))
        : 0.0;
    return Scaffold(
      key: const Key('journey'),
      backgroundColor: Palette.skyTop,
      body: Semantics(
        button: true,
        label: tr(hint),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: RidePainter(t: t, way: way, script: _script),
                ),
              ),
              if (sight > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  top: size.height * 0.10,
                  child: Opacity(
                    opacity: sight,
                    child: Transform.scale(
                      scale: 0.6 + 0.4 * sight,
                      child: Center(
                        child: IslandPic(
                          IslandPic.mapName(widget.to),
                          height: math.min(320, size.height * 0.4),
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top:
                    size.height * (0.22 + 0.26 * sight) +
                    math.sin(t * 1.4) * 8 -
                    push * (_script.rising ? 18 : 0),
                child: Center(
                  child: Transform.translate(
                    offset: Offset(
                      _script.rising ? math.sin(t * 0.6) * 12 : push * 22,
                      0,
                    ),
                    child: Transform.rotate(
                      angle: _script.rising
                          ? -0.05 - push * 0.08
                          : math.sin(t * 9) * 0.006,
                      child: IslandPic(
                        scene == RideScene.talk
                            ? _script.guide
                            : _script.vehicle,
                        height: h * (1 - 0.45 * sight),
                      ),
                    ),
                  ),
                ),
              ),
              if (scene == RideScene.ride)
                Positioned(
                  left: 40,
                  right: 40,
                  top: 70 + pad.top,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      key: const Key('journey-way'),
                      value: way,
                      minHeight: 8,
                      backgroundColor: Palette.locked,
                      color: Palette.moonGold,
                    ),
                  ),
                ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 20 + pad.bottom,
                child: IgnorePointer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (scene == RideScene.talk) Says(_script.lines[_line]),
                      const SizedBox(height: 10),
                      Txt(
                        hint,
                        key: const Key('journey-hint'),
                        textAlign: TextAlign.center,
                        style:
                            baloo(
                              scene == RideScene.arrive ? 26 : 18,
                              weight: 800,
                              color: Palette.windowGlow,
                            ).copyWith(
                              // Readable over pale sand too.
                              shadows: const [
                                Shadow(color: Palette.skyTop, blurRadius: 4),
                                Shadow(color: Palette.skyTop, blurRadius: 10),
                              ],
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 6 + pad.top,
                right: 8,
                child: TextButton(
                  key: const Key('journey-skip'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    backgroundColor: const Color(0x9917143E),
                  ),
                  onPressed: _arrive,
                  child: Txt('Skip', style: baloo(15, weight: 700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sky going by: clouds sinking past, or dunes rolling along.
class RidePainter extends CustomPainter {
  RidePainter({required this.t, required this.way, required this.script});

  final double t;
  final double way;
  final RideScript script;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Color.lerp(script.from, script.to, way)!;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Palette.skyTop, c],
        ).createShader(Offset.zero & size),
    );
    final p = Paint();
    for (var i = 0; i < 40; i++) {
      p.color = Palette.windowGlow.withValues(
        alpha: 0.35 + 0.35 * math.sin(t * 1.5 + i * 2.1),
      );
      canvas.drawCircle(
        Offset(Seeded.unit(33, i, 1) * w, Seeded.unit(33, i, 2) * h * 0.8),
        1 + Seeded.unit(33, i, 3),
        p,
      );
    }
    if (script.rising) {
      // Clouds sink past, nearer ones faster.
      for (var i = 0; i < 12; i++) {
        final near = 0.4 + 0.6 * Seeded.unit(34, i, 1);
        final y =
            ((Seeded.unit(34, i, 2) + way * 3.2 * near + t * 0.02) % 1.3 -
                0.15) *
            h;
        final x = Seeded.unit(34, i, 3) * w;
        p.color = script.puffs.withValues(alpha: 0.16 + 0.24 * near);
        final r = w * 0.09 * (0.7 + near);
        // One shape, so its puffs don't show through each other.
        final cloud = Path();
        for (var k = -1; k <= 1; k++) {
          cloud.addOval(
            Rect.fromCircle(
              center: Offset(x + k * r * 1.1, y + (k == 0 ? -r * 0.4 : 0)),
              radius: k == 0 ? r * 1.1 : r * 0.85,
            ),
          );
        }
        canvas.drawPath(cloud, p);
      }
    } else {
      for (final (k, y) in const [(0.35, 0.62), (0.65, 0.72), (1.0, 0.84)]) {
        final hill = Path()..moveTo(0, h);
        for (var x = 0.0; x <= w + 8; x += 8) {
          hill.lineTo(
            x,
            h * y +
                math.sin(x / w * 5 + way * 26 * k + y * 40) * h * 0.035 +
                math.sin(x / w * 2 + way * 11 * k) * h * 0.02,
          );
        }
        hill
          ..lineTo(w + 8, h)
          ..close();
        canvas.drawPath(
          hill,
          p..color = Color.lerp(c, script.puffs, 0.25 + 0.6 * k)!,
        );
      }
      _throughTheGlass(canvas, size);
    }
  }

  /// Halfway, the train passes the neck of a giant hourglass: its walls
  /// close in, and the sand runs upward.
  void _throughTheGlass(Canvas canvas, Size size) {
    final part = ((way - 0.3) / 0.4).clamp(0.0, 1.0);
    final near = math.sin(part * math.pi);
    if (near <= 0) return;
    final w = size.width;
    final h = size.height;
    final wall = Paint()
      ..color = const Color(0xFF8FD0F0).withValues(alpha: 0.42 * near);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = Colors.white.withValues(alpha: 0.5 * near);
    // The walls bend in to the neck at the train's height.
    final reach = w * 0.34 * near;
    for (final side in [-1.0, 1.0]) {
      final edge = side < 0 ? 0.0 : w;
      final line = Path()..moveTo(edge - side * reach * 0.1, -10);
      line.cubicTo(
        edge - side * reach * 0.2,
        h * 0.25,
        edge - side * reach * 1.25,
        h * 0.30,
        edge - side * reach,
        h * 0.42,
      );
      line.cubicTo(
        edge - side * reach * 1.25,
        h * 0.55,
        edge - side * reach * 0.2,
        h * 0.62,
        edge - side * reach * 0.1,
        h + 10,
      );
      canvas
        ..drawPath(
          Path.from(line)
            ..lineTo(edge, h + 10)
            ..lineTo(edge, -10)
            ..close(),
          wall,
        )
        ..drawPath(line, rim);
    }
    final sand = Paint()..color = script.puffs.withValues(alpha: 0.9 * near);
    for (var i = 0; i < 70; i++) {
      final up = (Seeded.unit(35, i, 1) + t * (0.35 + 0.4 * (i % 5) / 5)) % 1;
      final y = h * (1 - up);
      // Narrow at the neck, wide above and below it.
      final spread = 0.10 + 0.5 * ((y / h) - 0.42).abs();
      canvas.drawCircle(
        Offset(w / 2 + (Seeded.unit(35, i, 2) - 0.5) * w * spread * 2, y),
        1.6 + 2 * Seeded.unit(35, i, 3),
        sand,
      );
    }
  }

  @override
  bool shouldRepaint(RidePainter old) => old.t != t || old.way != way;
}
