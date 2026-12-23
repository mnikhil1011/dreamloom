import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../services/audio_service.dart';
import '../widgets/txt.dart';
import 'island_art.dart';

/// The parts of a first ride, in order.
enum JourneyScene { sail, station, dive, dark, lamp }

/// The first ride to an island (1.6), about a minute and in the player's
/// hands: tap to fill the Dream Boat's sail, meet the station master at
/// Driftlight Station, then go down in the Nautilus Bell until the first
/// lamp comes on. It never gets stuck (the boat drifts on its own) and can
/// be skipped. The world map replays it.
class BoatJourney extends ConsumerStatefulWidget {
  const BoatJourney({super.key, required this.to, required this.onArrive});

  final IslandId to;

  /// Called once at the end, skipped or not.
  final VoidCallback onArrive;

  static Route<void> route(IslandId to, {required VoidCallback onArrive}) =>
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => BoatJourney(to: to, onArrive: onArrive),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      );

  /// What the station master says, a tap each.
  static const List<String> mossback = [
    'Mmm? A visitor… I am Mossback. I mind this station, between naps.',
    'The call you heard came from the Sleepsea. Its lamps went out, one by one.',
    'Take my Nautilus Bell. She is old, but she knows the way down.',
  ];

  @override
  ConsumerState<BoatJourney> createState() => BoatJourneyState();
}

class BoatJourneyState extends ConsumerState<BoatJourney>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  JourneyScene scene = JourneyScene.sail;

  /// Seconds since the ride and since this scene began.
  double _t = 0;
  double _inScene = 0;

  /// How far the boat has come, 0 to 1.
  double sailed = 0;

  /// Wind in the sail, 0 to 1; a tap adds some, and it falls away.
  double wind = 0;
  int _line = 0;
  bool _done = false;

  /// Seconds the boat takes with no tap at all, and the dive.
  static const double driftSeconds = 40;
  static const double diveSeconds = 12;

  /// Where along the way the flying fish leap.
  static const List<double> _fish = [0.18, 0.42, 0.66, 0.86];

  @override
  void initState() {
    super.initState();
    unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    // Big pictures, seen once: the memory goes back to the map.
    for (final n in const ['drift_station', 'dream_boat', 'flying_fish']) {
      unawaited(AssetImage(IslandPic.asset(n)).evict());
    }
    super.dispose();
  }

  void _play(Sfx s) => unawaited(ref.read(servicesProvider).audio.play(s));

  void _tick(Duration now) {
    // A stall (or coming back from another app) is never a jump.
    final dt = math.min(0.1, (now - _last).inMicroseconds / 1e6);
    _last = now;
    setState(() {
      _t += dt;
      _inScene += dt;
      switch (scene) {
        case JourneyScene.sail:
          wind = math.max(0, wind - dt * 0.45);
          sailed = math.min(1, sailed + dt * (1 + wind * 1.6) / driftSeconds);
          if (sailed >= 1) _go(JourneyScene.station);
        case JourneyScene.dive:
          if (_inScene >= diveSeconds) _go(JourneyScene.dark);
        case JourneyScene.lamp:
          if (_inScene >= 2.6) _arrive();
        case JourneyScene.station || JourneyScene.dark:
          break;
      }
    });
  }

  void _go(JourneyScene next) {
    scene = next;
    _inScene = 0;
    switch (next) {
      case JourneyScene.station:
        _play(Sfx.telescopeTing);
      case JourneyScene.dive:
        _play(Sfx.wellSplash);
      case JourneyScene.lamp:
        _play(Sfx.milestone);
      case JourneyScene.sail || JourneyScene.dark:
        break;
    }
  }

  /// A tap anywhere moves the story on.
  void tap() {
    if (_done) return;
    setState(() {
      switch (scene) {
        case JourneyScene.sail:
          wind = math.min(1, wind + 0.4);
          _play(Sfx.tap);
        case JourneyScene.station:
          if (_line < BoatJourney.mossback.length - 1) {
            _line++;
            _play(Sfx.tap);
          } else {
            _go(JourneyScene.dive);
          }
        case JourneyScene.dark:
          _go(JourneyScene.lamp);
        case JourneyScene.dive || JourneyScene.lamp:
          break;
      }
    });
  }

  void _arrive() {
    if (_done) return;
    _done = true;
    _ticker.stop();
    // Not while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onArrive();
    });
  }

  String get _hint => switch (scene) {
    JourneyScene.sail => 'Tap to fill the sail!',
    JourneyScene.station => 'Tap to go on',
    JourneyScene.dive => 'Down we go…',
    JourneyScene.dark => 'It is dark. Tap to light the lamp!',
    JourneyScene.lamp => Islands.of(widget.to).name,
  };

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final t = still ? 0.0 : _t;
    final size = MediaQuery.sizeOf(context);
    final under =
        scene == JourneyScene.dive ||
        scene == JourneyScene.dark ||
        scene == JourneyScene.lamp;
    final depth = switch (scene) {
      JourneyScene.dive => (_inScene / diveSeconds).clamp(0.0, 1.0),
      JourneyScene.dark || JourneyScene.lamp => 1.0,
      _ => 0.0,
    };
    final lamp = scene == JourneyScene.lamp
        ? (_inScene / 0.8).clamp(0.0, 1.0)
        : 0.0;
    return Scaffold(
      key: const Key('journey'),
      backgroundColor: Palette.skyTop,
      body: Semantics(
        button: true,
        label: tr(_hint),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: tap,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: under
                      ? DeepPainter(t: t, depth: depth, lamp: lamp)
                      : SeaPainter(t: t, sailed: sailed),
                ),
              ),
              if (scene == JourneyScene.sail) ..._boat(size, t),
              if (scene == JourneyScene.station) ..._station(size, t),
              if (under)
                Center(
                  child: Transform.translate(
                    offset: Offset(
                      math.sin(t * 0.9) * 8,
                      math.sin(t * 1.4) * 6,
                    ),
                    child: Opacity(
                      opacity: scene == JourneyScene.dark
                          ? 0.12
                          : (1 - depth * 0.85 + lamp).clamp(0.0, 1.0),
                      child: IslandPic(
                        'nautilus_bell_1',
                        height: math.min(220, size.height * 0.3),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 20 + MediaQuery.paddingOf(context).bottom,
                child: IgnorePointer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (scene == JourneyScene.station)
                        Says(BoatJourney.mossback[_line]),
                      const SizedBox(height: 10),
                      Txt(
                        _hint,
                        key: const Key('journey-hint'),
                        textAlign: TextAlign.center,
                        style: baloo(
                          scene == JourneyScene.lamp ? 26 : 18,
                          weight: 800,
                          color: Palette.windowGlow,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 6 + MediaQuery.paddingOf(context).top,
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

  List<Widget> _boat(Size size, double t) {
    final sea = size.height * SeaPainter.horizon;
    final boatH = math.min(240.0, size.height * 0.34);
    return [
      for (final (i, at) in _fish.indexed)
        if (sailed > at && sailed < at + 0.09)
          _leap(size, sea, (sailed - at) / 0.09, fromLeft: i.isEven),
      Positioned(
        left: 0,
        right: 0,
        top: sea - boatH * 0.62 + math.sin(t * 1.7) * 5,
        child: Center(
          child: Transform.rotate(
            angle: math.sin(t * 1.3) * 0.03 + wind * 0.04,
            alignment: Alignment.bottomCenter,
            // The sail swells with the wind.
            child: Transform.scale(
              scale: 1 + wind * 0.07,
              alignment: Alignment.bottomCenter,
              child: IslandPic('dream_boat', height: boatH),
            ),
          ),
        ),
      ),
      Positioned(
        left: 40,
        right: 40,
        top: 70 + MediaQuery.paddingOf(context).top,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            key: const Key('journey-way'),
            value: sailed,
            minHeight: 8,
            backgroundColor: Palette.locked,
            color: Palette.moonGold,
          ),
        ),
      ),
    ];
  }

  Widget _leap(Size size, double sea, double p, {required bool fromLeft}) {
    final x = fromLeft ? p : 1 - p;
    return Positioned(
      left: size.width * (0.05 + x * 0.7),
      top: sea + 50 - math.sin(p * math.pi) * size.height * 0.24,
      child: Transform.flip(
        flipX: !fromLeft,
        child: Transform.rotate(
          angle: (p - 0.5) * 1.4,
          child: IslandPic('flying_fish', height: size.shortestSide * 0.16),
        ),
      ),
    );
  }

  List<Widget> _station(Size size, double t) {
    final h = math.min(300.0, size.height * 0.4);
    return [
      Positioned(
        left: 0,
        right: 0,
        top: size.height * 0.12,
        child: Center(child: IslandPic('drift_station', height: h)),
      ),
      Positioned(
        left: size.width * 0.08,
        top: size.height * 0.12 + h * 0.72,
        child: IslandPic(
          math.sin(t * 1.2) > 0.4 ? 'mossback_nod' : 'mossback',
          height: h * 0.42,
        ),
      ),
      // The Bell is what he hands over: it comes with the last line.
      if (_line == BoatJourney.mossback.length - 1)
        Positioned(
          right: size.width * 0.1,
          top: size.height * 0.12 + h * 0.7 + math.sin(t * 2) * 4,
          child: IslandPic('nautilus_bell_1', height: h * 0.42),
        ),
    ];
  }
}

/// A guide speaks, in a bubble over the picture.
class Says extends StatelessWidget {
  const Says(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxWidth: 480),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xF0221E52),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Palette.moonGold.withValues(alpha: 0.6)),
    ),
    child: Txt(text, key: const Key('journey-says'), style: baloo(16)),
  );
}

/// The starry sea: the sky's stars drift by as the boat goes on.
class SeaPainter extends CustomPainter {
  const SeaPainter({required this.t, required this.sailed});

  final double t;
  final double sailed;
  static const double horizon = 0.56;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final sea = size.height * horizon;
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14123A), Color(0xFF4A3F8F), Color(0xFF7A62B8)],
          stops: [0, 0.4, horizon],
        ).createShader(all),
    );
    final r = math.Random(4);
    final star = Paint();
    for (var i = 0; i < 70; i++) {
      final x = (r.nextDouble() - sailed * 0.35) % 1 * size.width;
      final y = r.nextDouble() * sea * 0.92;
      final tw = 0.45 + 0.4 * math.sin(t * 2 + i);
      star.color = Colors.white.withValues(alpha: tw.clamp(0.1, 0.9));
      canvas.drawCircle(Offset(x, y), 0.8 + r.nextDouble() * 1.5, star);
    }
    // The moon.
    final moon = Offset(size.width * 0.78, size.height * 0.2);
    canvas
      ..drawCircle(moon, 46, Paint()..color = const Color(0x22FFE7A3))
      ..drawCircle(moon, 28, Paint()..color = const Color(0xFFFFE7A3));
    // Four bands of waves, nearer ones faster.
    const waves = [
      Color(0xFF3D4C9E),
      Color(0xFF2F3E8C),
      Color(0xFF243078),
      Color(0xFF1A2362),
    ];
    for (var b = 0; b < waves.length; b++) {
      final y = sea + b * (size.height - sea) * 0.2;
      final path = Path()..moveTo(0, size.height);
      final shift = t * (0.6 + b * 0.35) + sailed * 30 * (b + 1);
      for (var x = 0.0; x <= size.width + 10; x += 10) {
        path.lineTo(x, y + math.sin(x / (38 + b * 16) + shift) * (4 + b * 2.5));
      }
      path
        ..lineTo(size.width + 10, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = waves[b]);
    }
    // Moonlight on the water.
    final glint = Paint()..color = const Color(0x55FFE7A3);
    for (var i = 0; i < 12; i++) {
      final y = sea + 10 + i * 13.0;
      final w = 10 + 16 * (0.5 + 0.5 * math.sin(t * 1.5 + i * 2));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(moon.dx + math.sin(i * 2.4 + t) * (3 + i), y),
            width: w,
            height: 2.4,
          ),
          const Radius.circular(2),
        ),
        glint,
      );
    }
  }

  @override
  bool shouldRepaint(SeaPainter old) => old.t != t || old.sailed != sailed;
}

/// Going down: blue fades to black, bubbles rise, and in the end the
/// Bell's lamp opens a warm circle in the dark.
class DeepPainter extends CustomPainter {
  const DeepPainter({required this.t, required this.depth, required this.lamp});

  final double t;
  final double depth;
  final double lamp;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    Color down(Color a, Color b) => Color.lerp(a, b, depth)!;
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            down(const Color(0xFF55C2E0), const Color(0xFF03060F)),
            down(const Color(0xFF1C5A94), const Color(0xFF010208)),
          ],
        ).createShader(all),
    );
    // Light from above, gone by half way.
    final light = (1 - depth * 2).clamp(0.0, 1.0);
    if (light > 0) {
      for (var i = 0; i < 5; i++) {
        final x = size.width * (0.1 + i * 0.2) + math.sin(t * 0.5 + i) * 14;
        final ray = Path()
          ..moveTo(x, -10)
          ..lineTo(x + 26, -10)
          ..lineTo(x + 130, size.height + 10)
          ..lineTo(x - 60, size.height + 10)
          ..close();
        canvas.drawPath(
          ray,
          Paint()..color = Colors.white.withValues(alpha: 0.07 * light),
        );
      }
    }
    final r = math.Random(11);
    final bubble = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = Colors.white.withValues(alpha: 0.4 * (1 - depth * 0.9));
    for (var i = 0; i < 26; i++) {
      final x = r.nextDouble() * size.width + math.sin(t + i) * 6;
      final y =
          (r.nextDouble() - t * (0.12 + r.nextDouble() * 0.2)) %
          1 *
          size.height;
      canvas.drawCircle(Offset(x, y), 2 + r.nextDouble() * 6, bubble);
    }
    if (lamp > 0) {
      final c = size.center(Offset.zero);
      final rad = size.shortestSide * (0.2 + 0.5 * lamp);
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFE7A3).withValues(alpha: 0.75 * lamp),
              const Color(0xFF3FA9C9).withValues(alpha: 0.35 * lamp),
              const Color(0x003FA9C9),
            ],
            stops: const [0, 0.5, 1],
          ).createShader(Rect.fromCircle(center: c, radius: rad)),
      );
    }
  }

  @override
  bool shouldRepaint(DeepPainter old) =>
      old.t != t || old.depth != depth || old.lamp != lamp;
}
