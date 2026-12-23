import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../core/clock.dart';
import '../../services/audio_service.dart';
import 'mini_art.dart';
import 'minigame_play.dart';
import 'minigame_session.dart';
import 'nightmare_run_logic.dart';
import 'particles.dart';
import '../../ui/widgets/txt.dart';

/// Nightmare Run, full screen. Opens with [showNightmareRun] (the Minigames
/// sheet does this); the play is used when it opens.
class NightmareRunScreen extends ConsumerStatefulWidget {
  const NightmareRunScreen({super.key, this.random, this.art});

  /// Injected for tests; the services' random source otherwise.
  final RandomSource? random;
  final MiniArt? art;

  @override
  ConsumerState<NightmareRunScreen> createState() => NightmareRunState();
}

/// The HUD's numbers; rebuilt only when one changes.
@immutable
class RunHud {
  const RunHud(this.score, this.hearts, this.combo, this.multiplier);
  final int score;
  final int hearts;
  final int combo;
  final int multiplier;

  @override
  bool operator ==(Object other) =>
      other is RunHud &&
      other.score == score &&
      other.hearts == hearts &&
      other.combo == combo &&
      other.multiplier == multiplier;

  @override
  int get hashCode => Object.hash(score, hearts, combo, multiplier);
}

class NightmareRunState extends MinigameHostState<NightmareRunScreen> {
  late NightmareRun run;
  late final MiniArt art = widget.art ?? MiniArt.instance;
  final particles = ParticlePool();
  final labels = FloatingLabels();
  final hud = ValueNotifier(const RunHud(0, NightmareRun.maxHearts, 0, 1));
  final progress = ValueNotifier(0.0);
  late final backdrop = RunBackdrop();
  double shake = 0;
  double flash = 0;
  Size _size = Size.zero;

  @override
  MinigameKind get kind => MinigameKind.nightmareRun;

  @override
  String get leaveText => tr(
    'Your score so far ({0}) still counts, but this run ends.',
    [run.score],
  );

  @override
  void createGame({required bool reducedMotion}) {
    run = NightmareRun(
      random: widget.random ?? ref.read(servicesProvider).random,
      reducedMotion: reducedMotion,
    );
    unawaited(art.ensure(MiniSprites.run));
  }

  @override
  bool get gameOver => run.over;

  @override
  double get gameScore => run.score.toDouble();

  @override
  void endGameNow() => run.endNow();

  Offset _toScreen(double x, double y) =>
      Offset(x * _size.width, y * _size.width);

  @override
  void stepGame(double dt) {
    run.step(dt);
    particles.update(dt);
    labels.update(dt);
    shake = math.max(0, shake - dt);
    flash = math.max(0, flash - dt * 2.5);
    final services = ref.read(servicesProvider);
    final haptics = controller.game.settings.haptics;
    for (final e in run.events) {
      final p = _toScreen(e.x, e.y);
      switch (e.kind) {
        case RunEventKind.mote:
          particles.burst(p.dx, p.dy, count: 10, speed: 180, size: 4);
          labels.add('+${e.value}', p.dx, p.dy - 24, size: 24);
        case RunEventKind.hit:
          particles.burst(
            p.dx,
            p.dy,
            count: 26,
            speed: 260,
            size: 7,
            life: 0.7,
            color: const Color(0xFFB07CFF),
          );
          if (!reducedMotion) shake = 0.35;
          flash = 1;
          unawaited(services.audio.play(Sfx.mistPuff));
          if (haptics) unawaited(services.haptics.medium());
        case RunEventKind.dodge:
          break;
        case RunEventKind.comboUp:
          particles.burst(
            p.dx,
            p.dy,
            count: 18,
            speed: 320,
            size: 3,
            color: const Color(0xFF8FF0D0),
          );
          labels.add(
            tr('Combo x{0}!', [e.value]),
            p.dx,
            p.dy - 70,
            color: const Color(0xFF8FF0D0),
            size: 26,
          );
          unawaited(services.audio.play(Sfx.collect));
          if (haptics) unawaited(services.haptics.light());
        case RunEventKind.over:
          particles.burst(p.dx, p.dy, count: 30, speed: 300, size: 5);
      }
    }
    run.events.clear();
    hud.value = RunHud(run.score, run.hearts, run.combo, run.multiplier);
    progress.value = run.progress;
  }

  @override
  void dispose() {
    hud.dispose();
    progress.dispose();
    super.dispose();
  }

  /// Where Luma is, for screen readers.
  static String _where(double x) {
    final p = (x.clamp(0.0, 1.0) * 100).round();
    return p < 35
        ? 'Luma on the left'
        : p > 65
        ? 'Luma on the right'
        : 'Luma in the middle';
  }

  @override
  Widget buildPlayfield(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _size = box.biggest;
      if (_size.width > 0) run.aspect = _size.height / _size.width;
      return Semantics(
        key: const Key('run-lane'),
        label: tr(
          'Nightmare Run lane. Drag left and right to dodge the storm '
          'puffs and catch dream motes.',
        ),
        value: trn(_where(run.targetX)),
        increasedValue: _where(run.targetX + 0.15),
        decreasedValue: _where(run.targetX - 0.15),
        onIncrease: () => run.nudge(0.15),
        onDecrease: () => run.nudge(-0.15),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanUpdate: (d) {
            if (_size.width > 0) run.nudge(d.delta.dx / _size.width * 1.25);
          },
          onTapUp: (d) {
            if (_size.width > 0) run.steer(d.localPosition.dx / _size.width);
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _RunPainter(this),
              isComplex: true,
              willChange: true,
            ),
          ),
        ),
      );
    },
  );

  @override
  Widget buildHud(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
    child: Column(
      children: [
        Row(
          children: [
            HudButton(
              key: const Key('run-close'),
              icon: Icons.close_rounded,
              label: 'Leave',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 6),
            ValueListenableBuilder(
              valueListenable: hud,
              builder: (context, h, _) => HeartsRow(hearts: h.hearts),
            ),
            const Spacer(),
            ValueListenableBuilder(
              valueListenable: hud,
              builder: (context, h, _) => _ScoreBlock(hud: h),
            ),
            const SizedBox(width: 6),
            HudButton(
              key: const Key('run-pause'),
              icon: Icons.pause_rounded,
              label: 'Pause',
              onPressed: pause,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ValueListenableBuilder(
            valueListenable: progress,
            builder: (context, p, _) => SizedBox(
              width: double.infinity,
              child: _NightBar(value: p),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ScoreBlock extends StatelessWidget {
  const _ScoreBlock({required this.hud});
  final RunHud hud;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: false,
    label: tr('Score {0}, combo {1}', [hud.score, hud.combo]),
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Txt(
          '${hud.score}',
          key: const Key('run-score'),
          style: baloo(30, weight: 800, height: 1).copyWith(
            shadows: const [Shadow(color: Color(0xCC14123A), blurRadius: 8)],
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: hud.combo < 2
              ? const SizedBox(key: ValueKey('no-combo'), height: 22)
              : Container(
                  key: ValueKey('combo-${hud.multiplier}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E5C52),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Txt(
                    tr('{0} in a row  x{1}', [hud.combo, hud.multiplier]),
                    style: baloo(
                      13,
                      weight: 800,
                      color: const Color(0xFF8FF0D0),
                    ),
                  ),
                ),
        ),
      ],
    ),
  );
}

/// The night's progress: a thin bar with a moon at its end.
class _NightBar extends StatelessWidget {
  const _NightBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 14,
    child: CustomPaint(painter: _NightBarPainter(value)),
  );
}

class _NightBarPainter extends CustomPainter {
  _NightBarPainter(this.value);
  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final track = RRect.fromLTRBR(
      0,
      y - 3,
      size.width,
      y + 3,
      const Radius.circular(3),
    );
    canvas.drawRRect(track, Paint()..color = const Color(0x33FFFFFF));
    final w = size.width * value.clamp(0.0, 1.0);
    canvas.drawRRect(
      RRect.fromLTRBR(0, y - 3, w, y + 3, const Radius.circular(3)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF6A7CFF), Color(0xFFF6C75A)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(
      Offset(size.width - 6, y),
      6,
      Paint()..color = Palette.windowGlow,
    );
  }

  @override
  bool shouldRepaint(_NightBarPainter old) => old.value != value;
}

/// Star layers and cloud banks, made once.
class RunBackdrop {
  RunBackdrop() {
    final r = math.Random(7);
    for (var l = 0; l < 3; l++) {
      final n = [70, 40, 22][l];
      final list = Float32List(n * 3);
      for (var i = 0; i < n; i++) {
        list[i * 3] = r.nextDouble();
        list[i * 3 + 1] = r.nextDouble();
        list[i * 3 + 2] = r.nextDouble();
      }
      stars.add(list);
    }
    for (var i = 0; i < 8; i++) {
      clouds.add((
        i.isEven ? -0.05 + r.nextDouble() * 0.15 : 0.9 + r.nextDouble() * 0.15,
        r.nextDouble(),
        0.18 + r.nextDouble() * 0.16,
      ));
    }
  }

  final stars = <Float32List>[];
  Path? _crescent;
  Offset _crescentAt = Offset.zero;

  /// The moon's crescent at [c] (rebuilt only when it moves).
  Path crescent(Offset c) {
    if (_crescent != null && (c - _crescentAt).distanceSquared < 0.25) {
      return _crescent!;
    }
    _crescentAt = c;
    return _crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: 28)),
      Path()..addOval(
        Rect.fromCircle(center: c + const Offset(10, -6), radius: 24),
      ),
    );
  }

  final clouds = <(double, double, double)>[];
  Size _size = Size.zero;
  Shader? sky;
  Shader? mist;

  void layout(Size size) {
    if (size == _size) return;
    _size = size;
    sky = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF0E0C2C), Color(0xFF241D5C), Color(0xFF3C2A6E)],
      stops: [0, 0.6, 1],
    ).createShader(Offset.zero & size);
    mist = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x00473A8C), Color(0x99473A8C), Color(0xDD2A2160)],
      stops: [0.72, 0.9, 1],
    ).createShader(Offset.zero & size);
  }
}

class _RunPainter extends CustomPainter {
  _RunPainter(this.s) : super(repaint: s.frame);

  final NightmareRunState s;

  static final _fill = Paint();
  static final _img = Paint()..filterQuality = FilterQuality.medium;
  static final sp = Paint()
    ..color = const Color(0xCCFFF4D0)
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  static final dash = Paint()
    ..color = const Color(0x22FFE7A3)
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final run = s.run;
    final w = size.width;
    final b = s.backdrop..layout(size);
    final t = s.clock;
    // The world scrolls faster as the run speeds up.
    final travel = run.time * 0.35 + run.time * run.time * 0.004;

    canvas.drawRect(Offset.zero & size, _fill..shader = b.sky);
    _fill.shader = null;

    // Far: the moon, barely moving.
    final moon = Offset(w * 0.78, size.height * 0.13 + travel * 2);
    SoftGlow.draw(canvas, const Color(0x66FFE7A3), moon, 110);
    canvas.drawPath(b.crescent(moon), _fill..color = const Color(0xFFFFF1C8));

    // Stars in three layers, nearer ones faster and brighter.
    for (var l = 0; l < 3; l++) {
      final list = b.stars[l];
      final speed = [0.04, 0.1, 0.22][l];
      final rad = [1.0, 1.5, 2.2][l];
      for (var i = 0; i < list.length; i += 3) {
        final y = ((list[i + 1] + travel * speed) % 1.0) * size.height;
        final tw = 0.5 + 0.5 * math.sin(t * 2 + list[i + 2] * 20);
        _fill.color = Color.fromRGBO(
          255,
          248,
          225,
          (0.35 + 0.5 * tw) * (0.5 + l * 0.25),
        );
        canvas.drawCircle(Offset(list[i] * w, y), rad, _fill);
      }
    }

    // Mid: soft cloud banks at the edges.
    for (final (cx, cy, cr) in b.clouds) {
      final y = ((cy + travel * 0.3) % 1.3 - 0.15) * size.height;
      final c = Offset(cx * w, y);
      final puff = s.art['mist_puff'];
      if (puff != null) {
        _img.color = const Color(0x44FFFFFF);
        canvas.drawImageRect(
          puff,
          Rect.fromLTWH(0, 0, puff.width.toDouble(), puff.height.toDouble()),
          Rect.fromCircle(center: c, radius: cr * w * 1.4),
          _img,
        );
        _img.color = const Color(0xFFFFFFFF);
      } else {
        SoftGlow.draw(
          canvas,
          const Color(0x33968AE6),
          c,
          cr * w,
          mode: BlendMode.srcOver,
        );
      }
    }

    // Near: the dream path's glowing dashes rushing past.
    final gap = size.height / 7;
    final off = (travel * 2.2 * size.height / 4) % gap;
    for (final lx in [0.33, 0.67]) {
      for (var y = -gap + off; y < size.height; y += gap) {
        canvas.drawLine(Offset(lx * w, y), Offset(lx * w, y + gap * 0.4), dash);
      }
    }
    // Speed streaks once it gets fast.
    if (run.speedFactor > 1.6 && !s.reducedMotion) {
      final a = ((run.speedFactor - 1.6) * 0.3).clamp(0.0, 0.25);
      final streak = Paint()
        ..color = Color.fromRGBO(200, 190, 255, a)
        ..strokeWidth = 1.5;
      for (var i = 0; i < 10; i++) {
        final x = ((i * 0.137 + 0.05) % 1.0) * w;
        final y = ((i * 0.31 + travel * 1.8) % 1.0) * size.height;
        canvas.drawLine(Offset(x, y), Offset(x, y + 50), streak);
      }
    }

    // Mist rolling in at the bottom, behind the dreamer.
    canvas.drawRect(Offset.zero & size, _fill..shader = b.mist);
    _fill.shader = null;

    canvas.save();
    if (s.shake > 0 && !s.reducedMotion) {
      final amp = 9 * (s.shake / 0.35);
      canvas.translate(math.sin(t * 73) * amp, math.cos(t * 59) * amp);
    }

    final art = s.art;
    // Motes: golden sparks with a halo.
    for (final o in run.pool) {
      if (!o.alive || o.kind != RunThing.mote) continue;
      final c = Offset(o.x * w, o.y * w);
      final pulse = 1 + 0.15 * math.sin(t * 6 + o.phase);
      SoftGlow.draw(
        canvas,
        const Color(0xAAF6C75A),
        c,
        NightmareRun.moteRadius * w * 3.4 * pulse,
      );
      canvas.drawCircle(
        c,
        NightmareRun.moteRadius * w * 0.75,
        _fill..color = const Color(0xFFFFF4D0),
      );
      // A four-point twinkle.
      final tw = NightmareRun.moteRadius * w * 1.9 * pulse;
      canvas
        ..drawLine(c - Offset(tw, 0), c + Offset(tw, 0), sp)
        ..drawLine(c - Offset(0, tw), c + Offset(0, tw), sp);
    }

    // Storm-puff nightmares.
    for (final o in run.pool) {
      if (!o.alive || o.kind != RunThing.nightmare) continue;
      final c = Offset(o.x * w, o.y * w);
      final r = NightmareRun.nightmareRadius * w;
      final wob = 1 + 0.07 * math.sin(t * 5 + o.phase);
      // A dark, stormy aura with a violet edge.
      SoftGlow.draw(
        canvas,
        const Color(0xCC0A0620),
        c,
        r * 2.2 * wob,
        mode: BlendMode.srcOver,
      );
      SoftGlow.draw(canvas, const Color(0x337C4DFF), c, r * 2.6 * wob);
      final img = art.frameAt(MiniSprites.stormPuff, t + o.phase, fps: 6);
      if (img != null) {
        final dw = r * 3.3 * wob;
        final dh = dw * img.height / img.width;
        canvas.drawImageRect(
          img,
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
          Rect.fromCenter(center: c, width: dw, height: dh),
          _img,
        );
      } else {
        canvas.drawCircle(c, r * wob, _fill..color = const Color(0xFF2C1F66));
        for (final dx in [-0.35, 0.35]) {
          canvas.drawCircle(
            c + Offset(dx * r, -0.1 * r),
            r * 0.18,
            _fill..color = const Color(0xFFFFD36B),
          );
        }
      }
    }

    // The dreamer: Luma with a lantern glow, tilting into turns.
    final pc = Offset(run.x * w, run.playerY * w + math.sin(t * 3.2) * 3);
    final blink =
        run.invulnerable > 0 && (run.invulnerable * 10).floor().isEven;
    SoftGlow.draw(
      canvas,
      const Color(0x77FFD278),
      pc + Offset(0, NightmareRun.playerRadius * w * 0.5),
      NightmareRun.playerRadius * w * 2.8,
    );
    final luma = art.frameAt(MiniSprites.lumaHover, t, fps: 10);
    final tilt = ((run.targetX - run.x) * 4).clamp(-0.35, 0.35);
    canvas
      ..save()
      ..translate(pc.dx, pc.dy)
      ..rotate(tilt);
    _img.color = Color.fromRGBO(255, 255, 255, blink ? 0.35 : 1);
    if (luma != null) {
      final dw = NightmareRun.playerRadius * w * 3.6;
      final dh = dw * luma.height / luma.width;
      canvas.drawImageRect(
        luma,
        Rect.fromLTWH(0, 0, luma.width.toDouble(), luma.height.toDouble()),
        Rect.fromCenter(center: Offset.zero, width: dw, height: dh),
        _img,
      );
    } else {
      canvas.drawCircle(
        Offset.zero,
        NightmareRun.playerRadius * w,
        _fill..color = const Color(0xFFD9CCFF),
      );
    }
    _img.color = const Color(0xFFFFFFFF);
    canvas.restore();

    s.particles.paint(canvas);
    s.labels.paint(canvas);
    canvas.restore();

    // A violet flash on a hit.
    if (s.flash > 0) {
      canvas.drawRect(
        Offset.zero & size,
        _fill
          ..shader = RadialGradient(
            radius: 0.9,
            colors: [
              const Color(0x00000000),
              Color.fromRGBO(150, 60, 200, 0.35 * s.flash),
            ],
          ).createShader(Offset.zero & size),
      );
      _fill.shader = null;
    }
  }

  @override
  bool shouldRepaint(_RunPainter old) => old.s != s;
}

/// Pushes Nightmare Run full screen.
Future<void> showNightmareRun(BuildContext context) =>
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        settings: const RouteSettings(name: 'nightmare_run'),
        pageBuilder: (_, _, _) => const NightmareRunScreen(),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
