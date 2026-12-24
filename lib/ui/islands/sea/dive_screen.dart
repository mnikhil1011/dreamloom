import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/sleepsea.dart';
import '../../../game/engine/dive.dart';
import '../../../game/engine/seeded.dart';
import '../../../game/engine/sleepsea.dart';
import '../../../services/audio_service.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import 'sea_parts.dart';
import 'sea_scene.dart' show bellLook;

/// A dive (1.6). The Bell sinks on its own; a tap on the water sends a
/// ping, a tap on a find sends the claw. The rules are all in [DiveRun];
/// this only draws them and passes the taps on. The route closes when the
/// dive is over, and whoever opened it brings the haul home.
class DiveScreen extends ConsumerStatefulWidget {
  const DiveScreen({super.key, required this.run});

  final DiveRun run;

  static Route<void> route(DiveRun run) => PageRouteBuilder<void>(
    pageBuilder: (_, _, _) => DiveScreen(run: run),
    transitionDuration: const Duration(milliseconds: 350),
    transitionsBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  );

  @override
  ConsumerState<DiveScreen> createState() => DiveScreenState();
}

class DiveScreenState extends ConsumerState<DiveScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  bool _closed = false;

  DiveRun get run => widget.run;

  /// The line under the gauges, and until when it stays.
  String _say = '';
  double _sayUntil = 0;

  int _held = 0;
  bool _pinged = false;
  bool _grabbed = false;
  DiveEvent? _event;
  int _layer = 0;

  @override
  void initState() {
    super.initState();
    _layer = run.layer;
    _held = run.held.length;
    unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _play(Sfx s) => ref.read(gameProvider.notifier).seaSound(s);

  void _tell(String text) {
    _say = text;
    _sayUntil = run.time + 2.2;
  }

  void _tick(Duration now) {
    // A stall or a call is a pause, never a jump.
    final dt = math.min(0.1, (now - _last).inMicroseconds / 1e6);
    _last = now;
    advance(dt);
  }

  /// Moves the dive on by [dt] seconds (tests call it, too).
  void advance(double dt) {
    if (_closed) return;
    setState(() {
      run.tick(dt);
      if (run.held.length > _held) {
        _tell(findName(run.held.last));
        _play(run.held.last.rare ? Sfx.milestone : Sfx.collect);
      }
      _held = run.held.length;
      if (run.layer != _layer) {
        _layer = run.layer;
        _tell(tr('Down to {0}!', [tr(Sleepsea.layers[_layer].name)]));
      }
      final e = run.event;
      if (!identical(e, _event)) {
        _event = e;
        if (e != null) _play(Sfx.telescopeTing);
      }
    });
    if (run.over) _close();
  }

  void _close() {
    if (_closed) return;
    _closed = true;
    _ticker.stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  void surface() {
    run.surface();
    _close();
  }

  void ping() {
    if (!run.ping()) return;
    _pinged = true;
    _play(Sfx.sonarPing);
    setState(() {});
  }

  void grab(WaterFind f) {
    if (run.grab(f)) {
      _grabbed = true;
      _play(Sfx.tap);
    } else if (run.holdFull) {
      _tell('The hold is full. Surface!');
    } else if (run.reaching != null) {
      _tell('The claw is still busy');
    }
    setState(() {});
  }

  void _tapEvent([int part = 0]) {
    final e = run.event;
    if (e == null) return;
    final before = e.tapped;
    final done = run.tapEvent(part: part);
    if (done) {
      _tell(_eventDone(e));
      _play(Sfx.milestone);
      _held = run.held.length;
    } else {
      if (e.kind == DiveEventKind.chest && e.tapped < before + 1) {
        _tell('Click… start with the smallest shell');
      }
      _play(Sfx.tap);
    }
    setState(() {});
  }

  static String findName(SeaFind f) => switch (f.kind) {
    FindKind.pearl => Sleepsea.pearls[f.value].name,
    FindKind.glow => 'Loose deepglow',
    FindKind.dream => Sleepsea.dreamById[f.id]?.name ?? 'A sunken dream',
    FindKind.page => 'A page of a bedtime story',
    FindKind.card => 'A diver’s card',
    FindKind.friend => 'A new friend!',
    FindKind.whale => 'The Dream Whale hums to you',
    FindKind.seed => 'A star seed',
  };

  static String findPic(SeaFind f) => switch (f.kind) {
    FindKind.pearl => pearlPic(f.value),
    FindKind.glow => 'sea_glow',
    FindKind.dream => 'sea_dream',
    FindKind.page => 'sea_page',
    FindKind.card => 'diver_0',
    FindKind.friend => f.id,
    FindKind.whale => 'sea_whale',
    FindKind.seed => 'star_seed',
  };

  String _eventDone(DiveEvent e) => switch (e.kind) {
    DiveEventKind.school => 'The lantern fish led you to 2 pearls',
    DiveEventKind.bubble => 'Fresh air!',
    DiveEventKind.current => 'Whoosh! The current takes you down',
    DiveEventKind.chest => 'The toy chest opens',
    DiveEventKind.inkmare => 'The Inkmare hurries off and drops a pearl',
    DiveEventKind.whale => 'The Dream Whale hums to you',
    DiveEventKind.rescue => tr('{0} is free, and comes along!', [
      tr(Sleepsea.companions.firstWhere((c) => c.id == e.id).name),
    ]),
  };

  static String eventAsk(DiveEventKind k) => switch (k) {
    DiveEventKind.school => 'Follow the lantern fish! Tap 3 times',
    DiveEventKind.bubble => 'An air pocket! Tap it',
    DiveEventKind.current => 'A current! Tap to ride it down',
    DiveEventKind.chest => 'Tap the shells, smallest first',
    DiveEventKind.inkmare => 'The Inkmare dims your lamp. Shoo! Tap 5 times',
    DiveEventKind.whale => 'The Dream Whale! Tap to greet her',
    DiveEventKind.rescue => 'Someone is tangled in the kelp! Tap 4 times',
  };

  static String eventPic(DiveEvent e) => switch (e.kind) {
    DiveEventKind.school => 'sea_school',
    DiveEventKind.bubble => 'sea_bubble',
    DiveEventKind.current => 'sea_current',
    DiveEventKind.chest => 'sea_chest',
    DiveEventKind.inkmare => 'sea_inkmare',
    DiveEventKind.whale => 'sea_whale',
    DiveEventKind.rescue => e.id,
  };

  /// What to do next, until the player has done it once.
  String get _hint {
    if (run.time < _sayUntil) return _say;
    final e = run.event;
    if (e != null) return eventAsk(e.kind);
    if (run.setup.first && !_pinged) {
      return 'Tap the water to send a ping';
    }
    if (run.setup.first && _pinged && !_grabbed) {
      return 'Something glints! Tap it to grab it';
    }
    if (run.holdFull) return 'The hold is full. Surface!';
    if (run.air < 12) return 'Air is low. Surface soon!';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final look = ref.watch(
      gameProvider.select((m) => bellLook(SeaRules.of(m.game!))),
    );
    return PopScope(
      canPop: false,
      // Back goes up, with everything in the hold.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) surface();
      },
      child: Scaffold(
        key: const Key('dive-screen'),
        backgroundColor: Palette.skyTop,
        body: LayoutBuilder(
          builder: (context, box) {
            final size = Size(box.maxWidth, box.maxHeight);
            final view = DiveView(size, run);
            return Stack(
              // Always the whole screen, whatever is in it.
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: Semantics(
                    button: true,
                    label: tr('Send a ping'),
                    onTap: ping,
                    child: GestureDetector(
                      key: const Key('dive-water'),
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (d) {
                        final p = view.world(d.localPosition);
                        final f = run.findNear(
                          p.dx,
                          p.dy,
                          reach: math.max(0.10, 30 / view.width),
                        );
                        f != null ? grab(f) : ping();
                      },
                      child: CustomPaint(
                        painter: DivePainter(
                          run,
                          view,
                          time: run.time,
                          still: still,
                        ),
                      ),
                    ),
                  ),
                ),
                ..._scenery(view),
                for (final f in run.water)
                  if (run.visible(f)) ?_find(view, f),
                _bell(view, look, still),
                if (run.event case final e?) _eventBox(view, e, still),
                _gauges(),
                _bottom(),
              ],
            );
          },
        ),
      ),
    );
  }

  /// What drifts past behind everything: the layer's own landmarks, now on
  /// one side, now on the other, further away than the finds.
  List<Widget> _scenery(DiveView v) {
    final heart = run.layer == Sleepsea.layers.length - 1;
    const every = 1.5;
    final far = run.depth * 0.6;
    return [
      for (var i = math.max(0, ((far - 1.2) / every).floor()); i < 80; i++)
        if (0.9 + i * every - far < v.size.height / v.width)
          if (!heart || i == 0)
            Positioned(
              key: ValueKey('scene-$i'),
              left: heart
                  ? v.size.width / 2 - v.width * 0.5
                  : i.isEven
                  ? v.size.width / 2 - v.width * 0.56
                  : v.size.width / 2 + v.width * 0.12,
              width: v.width * (heart ? 1 : 0.44),
              // The giant waits at the bottom of the sea and stays in view.
              top:
                  v.width *
                  (heart
                      ? math.max(
                          v.size.height / v.width * 0.42,
                          0.9 - far * 0.5,
                        )
                      : 0.9 + i * every - far),
              child: IgnorePointer(
                child: Opacity(
                  opacity: heart ? 0.55 : 0.45,
                  child: SeaPic(
                    const [
                      'sea_kelp',
                      'sea_jelly',
                      'sea_school',
                      'sea_bedroom',
                      'sea_vent',
                      'sea_sleeper',
                    ][run.layer],
                    width:
                        v.width *
                        (heart
                            ? 1
                            : const [0.2, 0.2, 0.3, 0.44, 0.32][run.layer]),
                  ),
                ),
              ),
            ),
    ];
  }

  /// Null while it is off the screen.
  Widget? _find(DiveView v, WaterFind f) {
    var at = v.screen(f.x, f.y);
    final caught = identical(f, run.reaching);
    if (caught) at = v.clawTip(f);
    if (at.dy < -60 || at.dy > v.size.height + 60) return null;
    final d = v.width * (f.find.kind == FindKind.pearl ? 0.13 : 0.16);
    return Positioned(
      key: ValueKey(f),
      left: at.dx - d / 2,
      top: at.dy - d / 2,
      width: d,
      height: d,
      child: Semantics(
        button: true,
        label: tr('Grab: {0}', [tr(findName(f.find))]),
        onTap: () => grab(f),
        child: IgnorePointer(child: IslandPic(findPic(f.find), height: d)),
      ),
    );
  }

  Widget _bell(DiveView v, int look, bool still) {
    final h = v.width * 0.30;
    final sway = still ? 0.0 : run.time;
    return Positioned(
      left: v.bell.dx - v.width / 2,
      width: v.width,
      top: v.bell.dy - h / 2,
      height: h,
      child: IgnorePointer(
        child: Transform.translate(
          offset: Offset(math.sin(sway * 0.9) * 5, math.sin(sway * 1.4) * 4),
          child: Transform.rotate(
            angle: math.sin(sway * 0.7) * 0.05,
            child: Center(child: IslandPic('nautilus_bell_$look', height: h)),
          ),
        ),
      ),
    );
  }

  Widget _eventBox(DiveView v, DiveEvent e, bool still) {
    final p = ((run.time - e.at) / e.seconds).clamp(0.0, 1.0);
    final big = e.kind == DiveEventKind.whale;
    final h = v.width * (big ? 0.42 : 0.30);
    final bob = still ? 0.0 : math.sin(run.time * 2) * 6;
    final drift = still || !big ? 0.0 : (p - 0.5) * v.width * 0.5;
    final chest = e.kind == DiveEventKind.chest;
    return Positioned(
      left: 0,
      right: 0,
      top: v.size.height * 0.56 + bob,
      child: Transform.translate(
        offset: Offset(drift, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: !chest,
              label: tr(eventAsk(e.kind)),
              excludeSemantics: true,
              onTap: chest ? null : _tapEvent,
              child: GestureDetector(
                key: const Key('dive-event'),
                behavior: HitTestBehavior.opaque,
                onTap: chest ? null : _tapEvent,
                child: Transform.scale(
                  // Shrinks a little with each tap: it is working.
                  scale: 1 - 0.06 * e.tapped,
                  // Tappable at full size before its picture has loaded.
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: h, minHeight: h),
                    child: IslandPic(eventPic(e), height: h),
                  ),
                ),
              ),
            ),
            if (chest) _shells(v, e),
            const SizedBox(height: 4),
            SizedBox(
              width: v.width * 0.36,
              child: SoftBar(value: 1 - p, color: Palette.windowGlow),
            ),
          ],
        ),
      ),
    );
  }

  /// The toy chest's lock: three shells, smallest first.
  Widget _shells(DiveView v, DiveEvent e) {
    final order = [0, 1, 2]
      ..sort(
        (a, b) => Seeded.unit(
          run.setup.seed,
          a,
          81,
        ).compareTo(Seeded.unit(run.setup.seed, b, 81)),
      );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final i in order)
          Semantics(
            button: true,
            label: tr(const ['Small shell', 'Middle shell', 'Big shell'][i]),
            excludeSemantics: true,
            onTap: () => _tapEvent(i),
            child: GestureDetector(
              key: Key('shell-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () => _tapEvent(i),
              child: SizedBox(
                width: math.max(60, v.width * 0.2),
                height: 64,
                child: Center(
                  child: Opacity(
                    opacity: i < e.tapped ? 0.3 : 1,
                    child: IslandPic('sea_shell_$i', height: 26.0 + 16 * i),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _gauges() {
    final share = run.air / run.setup.tankSeconds;
    final low = run.air < 12;
    final hint = _hint;
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: IgnorePointer(
        child: SafeArea(
          bottom: false,
          child: ReadableWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                    decoration: BoxDecoration(
                      color: const Color(0xB317143E),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Txt(
                                  tr('{0} · {1} m', [
                                    tr(run.place.name),
                                    run.metres,
                                  ]),
                                  key: const Key('dive-depth'),
                                  style: baloo(16, weight: 800).tabular,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.inventory_2_rounded,
                                      size: 18,
                                      color: Palette.windowGlow,
                                    ),
                                    const SizedBox(width: 4),
                                    Txt(
                                      tr('Hold {0}/{1}', [
                                        run.held.length,
                                        run.setup.hold,
                                      ]),
                                      key: const Key('dive-hold'),
                                      style: baloo(15, weight: 700).tabular,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Semantics(
                          label: tr('Air for {0} seconds', [run.air.ceil()]),
                          excludeSemantics: true,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.air_rounded,
                                size: 18,
                                color: Palette.text,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: SoftBar(
                                  key: const Key('dive-air-bar'),
                                  value: share,
                                  height: 10,
                                  color: low ? Palette.danger : seaTeal,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Txt(
                                tr('{0} s', [run.air.ceil()]),
                                style: baloo(
                                  14,
                                  weight: 700,
                                  color: low ? Palette.danger : Palette.text,
                                ).tabular,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (hint.isNotEmpty)
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xD917143E),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Txt(
                          hint,
                          key: const Key('dive-hint'),
                          textAlign: TextAlign.center,
                          style: baloo(
                            16,
                            weight: 700,
                            color: Palette.windowGlow,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottom() => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: SafeArea(
      top: false,
      child: ReadableWidth(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: PopButton(
                  key: const Key('dive-surface'),
                  minWidth: 0,
                  maxWidth: double.infinity,
                  onPressed: surface,
                  child: Txt(
                    'Surface',
                    style: baloo(17, weight: 800, color: Palette.skyTop),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PopButton(
                  key: const Key('dive-ping'),
                  minWidth: 0,
                  maxWidth: double.infinity,
                  color: seaTeal,
                  onPressed: run.canPing ? ping : null,
                  child: Row(
                    children: [
                      Icon(
                        Icons.radar_rounded,
                        color: run.canPing ? Palette.skyTop : Palette.text,
                      ),
                      const SizedBox(width: 6),
                      Txt(
                        'Ping',
                        style: baloo(
                          17,
                          weight: 800,
                          color: run.canPing ? Palette.skyTop : Palette.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Turns the dive's places (screen widths, y downward) into pixels. On a
/// wide window the water keeps a phone's proportions in the middle.
class DiveView {
  DiveView(this.size, this.run)
    : width = math.min(size.width, size.height * 0.8);

  final Size size;
  final DiveRun run;
  final double width;

  double get _left => (size.width - width) / 2;
  Offset get bell => Offset(size.width / 2, size.height * 0.38);

  Offset screen(double x, double y) =>
      Offset(_left + x * width, bell.dy + (y - run.depth) * width);

  Offset world(Offset p) =>
      Offset((p.dx - _left) / width, run.depth + (p.dy - bell.dy) / width);

  /// Where the claw is: out to the find, then back with it.
  Offset clawTip(WaterFind f) {
    final at = screen(f.x, f.y);
    final t = run.clawAt;
    return t < 0.4 ? at : Offset.lerp(at, bell, (t - 0.4) / 0.6)!;
  }
}

/// The water of a dive: the layer's colour, its darkness round the lamp's
/// light, drifting specks, the ping's ring and the claw's rope.
class DivePainter extends CustomPainter {
  DivePainter(this.run, this.view, {required this.time, required this.still});

  final DiveRun run;
  final DiveView view;
  final double time;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final deep = (run.time / run.setup.tankSeconds).clamp(0.0, 1.0);
    final layer = run.place;
    final below = run.layer + 1 < Sleepsea.layers.length
        ? Color(Sleepsea.layers[run.layer + 1].color)
        : Palette.skyTop;
    final top = Color.lerp(Color(layer.color), below, deep * 0.6)!;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, Color.lerp(top, Palette.skyTop, 0.6)!],
        ).createShader(rect),
    );
    _descent(canvas, size, top);
    // Darkness from Twilight down, with the lamp's round light in it.
    final dark = (run.layer * 0.17 + (run.inked ? 0.3 : 0)).clamp(0.0, 0.85);
    final light = run.sight * view.width;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(0, view.bell.dy / size.height * 2 - 1),
          radius: light * 1.7 / size.shortestSide,
          colors: [
            Palette.windowGlow.withValues(alpha: run.inked ? 0.05 : 0.20),
            Palette.skyTop.withValues(alpha: dark * 0.45),
            Palette.skyTop.withValues(alpha: dark),
          ],
          stops: const [0, 0.6, 1],
        ).createShader(rect),
    );
    // Specks drift past as the Bell sinks.
    final p = Paint();
    for (var i = 0; i < 26; i++) {
      final far = 0.4 + 0.6 * Seeded.unit(77, i, 1);
      final y =
          (Seeded.unit(77, i, 2) - run.depth * view.width / size.height * far) %
          1.0;
      final x =
          Seeded.unit(77, i, 3) * size.width +
          (still ? 0 : math.sin(time * 0.7 + i) * 5);
      p.color = Colors.white.withValues(alpha: 0.10 + 0.22 * far);
      canvas.drawCircle(Offset(x, y * size.height), 1 + 1.6 * far, p);
    }
    // A soft glint behind everything the player can see: three plain
    // discs, no blur, so cheap phones keep up.
    for (final f in run.water) {
      if (!run.visible(f)) continue;
      final at = identical(f, run.reaching)
          ? view.clawTip(f)
          : view.screen(f.x, f.y);
      final glint = still ? 0.5 : 0.5 + 0.5 * math.sin(time * 5 + f.x * 20);
      final c = f.find.rare ? Palette.moonGold : seaTeal;
      for (final (k, a) in const [(0.12, 0.07), (0.09, 0.09), (0.06, 0.12)]) {
        canvas.drawCircle(
          at,
          view.width * k * (0.9 + 0.2 * glint),
          p..color = c.withValues(alpha: a * (0.7 + 0.9 * glint)),
        );
      }
    }
    // The ping's ring.
    final since = time - run.pingAt;
    if (since >= 0 && since < 0.9) {
      final k = Curves.easeOut.transform(since / 0.9);
      canvas.drawCircle(
        view.bell,
        run.setup.pingReach * view.width * k,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * (1 - k) + 1.5
          ..color = seaTeal.withValues(alpha: 0.9 * (1 - k)),
      );
    }
    if (run.reaching case final f?) {
      final tip = view.clawTip(f);
      final out = (run.clawAt / 0.4).clamp(0.0, 1.0);
      canvas.drawLine(
        view.bell,
        Offset.lerp(view.bell, tip, out)!,
        Paint()
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFD9B45A),
      );
    }
  }

  /// The canyon the Bell sinks through: shafts of light near the surface,
  /// drowned towers far off, then two walls of rock on each side that pass
  /// at their own pace, with things that glow on them further down. Plain
  /// fills only, so cheap phones keep up.
  void _descent(Canvas canvas, Size size, Color water) {
    final w = view.width, h = size.height;
    final cx = size.width / 2;
    final t = still ? 0.0 : time;
    final p = Paint();
    // Light from above, gone by Midnight.
    final sun = (0.20 - run.layer * 0.07).clamp(0.0, 1.0);
    if (sun > 0) {
      for (var i = 0; i < 5; i++) {
        final x = size.width * (0.08 + 0.21 * i) + math.sin(t * 0.25 + i) * 14;
        final wide = w * (0.05 + 0.05 * Seeded.unit(91, i, 1));
        final path = Path()
          ..moveTo(x, -10)
          ..lineTo(x + wide, -10)
          ..lineTo(x + wide * 2.6 - w * 0.22, h * 0.9)
          ..lineTo(x - wide - w * 0.22, h * 0.9)
          ..close();
        final glow = sun * (0.65 + 0.35 * math.sin(t * 0.5 + i * 1.7));
        canvas.drawPath(
          path,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withValues(alpha: glow),
                Colors.white.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromLTWH(0, 0, size.width, h * 0.9)),
        );
      }
    }
    // Drowned towers, far away, now left, now right.
    const every = 1.35;
    final far = run.depth * 0.22;
    // Dark against bright water, pale against the deep.
    final stone = run.layer < 2
        ? Color.lerp(water, Palette.skyTop, 0.34)!
        : Color.lerp(water, const Color(0xFF9FB4FF), 0.24)!;
    for (var i = 0; i < 60; i++) {
      final y = (0.95 + i * every - far) * w;
      if (y > h + w) break;
      if (y < -w * 0.2) continue;
      final side = i.isEven ? -1.0 : 1.0;
      final x = cx + side * w * (0.20 + 0.10 * Seeded.unit(92, i, 1));
      final bw = w * (0.12 + 0.05 * Seeded.unit(92, i, 2));
      // A tower with its spire and a lower turret beside it, fading out
      // of sight below.
      void tower(double x, double y, double bw, double roof) {
        final body = Rect.fromLTWH(x - bw / 2, y, bw, w * 0.95);
        canvas.drawRect(
          body,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [stone, stone.withValues(alpha: 0)],
            ).createShader(body),
        );
        p.color = stone;
        canvas.drawPath(
          Path()
            ..moveTo(x - bw * 0.56, y + 1)
            ..quadraticBezierTo(x - bw * 0.14, y - roof * 0.35, x, y - roof)
            ..quadraticBezierTo(
              x + bw * 0.14,
              y - roof * 0.35,
              x + bw * 0.56,
              y + 1,
            )
            ..close(),
          p,
        );
        canvas.drawCircle(Offset(x, y - roof), bw * 0.07, p);
      }

      tower(x, y, bw, bw * 1.5);
      tower(x - side * bw * 0.72, y + bw * 1.5, bw * 0.55, bw * 0.75);
      // Someone still has a lamp on.
      for (var k = 0; k < 3; k++) {
        if (Seeded.unit(93, i, k) < 0.35) continue;
        final at = Offset(
          x + bw * (k.isEven ? -0.18 : 0.18),
          y + bw * (0.55 + k * 0.75),
        );
        canvas.drawCircle(
          at,
          bw * 0.34,
          p..color = Palette.windowGlow.withValues(alpha: 0.10),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: at, width: bw * 0.18, height: bw * 0.28),
            Radius.circular(bw * 0.09),
          ),
          p..color = Palette.windowGlow.withValues(alpha: 0.75),
        );
      }
    }
    // The walls: the further one paler and slower.
    for (final (pace, reach, seed, shade) in const [
      (0.55, 0.17, 3.0, 0.42),
      (1.0, 0.085, 11.0, 0.66),
    ]) {
      final rock = Color.lerp(water, Palette.skyTop, shade)!;
      for (final side in const [-1.0, 1.0]) {
        double wall(double y) {
          final d = y / w + run.depth * pace + seed + side * 5;
          final bump =
              0.5 +
              0.30 * math.sin(d * 2.3) +
              0.16 * math.sin(d * 5.1 + seed) +
              0.08 * math.sin(d * 11.7);
          return cx + side * (w * 0.5 - w * reach * (0.35 + bump));
        }

        final edge = side < 0 ? 0.0 : size.width;
        final path = Path()..moveTo(edge, -4);
        const step = 14.0;
        for (var y = -4.0; y <= h + step; y += step) {
          path.lineTo(wall(y), y);
        }
        path
          ..lineTo(edge, h + step)
          ..close();
        canvas.drawPath(path, p..color = rock);
        // Small lights that live on the rock, more of them deeper down.
        final life = 0.25 + run.layer * 0.14;
        final first = (run.depth * pace / 0.23).floor() - 1;
        for (var i = first; i < first + h / w / 0.23 + 3; i++) {
          if (Seeded.unit(94, i, seed.toInt() + side.toInt()) > life) continue;
          final y = (i * 0.23 - run.depth * pace) * w;
          final at = Offset(wall(y) + side * w * 0.018, y);
          final c = const [
            Color(0xFF7DF0E0),
            Color(0xFFFF9FD0),
            Color(0xFFFFE08A),
          ][(Seeded.unit(95, i, 2) * 3).floor() % 3];
          final beat = 0.7 + 0.3 * math.sin(t * 1.6 + i);
          canvas.drawCircle(
            at,
            w * 0.028 * beat,
            p..color = c.withValues(alpha: 0.13),
          );
          canvas.drawCircle(
            at,
            w * 0.010,
            p..color = c.withValues(alpha: 0.55 + 0.35 * beat),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(DivePainter old) => true;
}
