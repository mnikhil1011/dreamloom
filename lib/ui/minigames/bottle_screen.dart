import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../core/clock.dart';
import '../../services/audio_service.dart';
import 'bottle_logic.dart';
import 'mini_art.dart';
import 'minigame_play.dart';
import 'minigame_session.dart';
import 'particles.dart';
import '../../ui/widgets/txt.dart';

/// The colour of each kind of nightmare in the jar.
Color mistColor(MistKind k) => switch (k) {
  MistKind.wisp => const Color(0xFF9FD8FF),
  MistKind.puff => const Color(0xFFB9A8FF),
  MistKind.kitten => const Color(0xFFFFB3D9),
};

String mistName(MistKind k) => switch (k) {
  MistKind.wisp => 'wisps',
  MistKind.puff => 'puffs',
  MistKind.kitten => 'mist-kittens',
};

/// Bottle the Nightmare, full screen.
class BottleScreen extends ConsumerStatefulWidget {
  const BottleScreen({super.key, this.random, this.art});

  final RandomSource? random;
  final MiniArt? art;

  @override
  ConsumerState<BottleScreen> createState() => BottleState();
}

@immutable
class BottleHud {
  const BottleHud(this.caught, this.trios, this.wisp, this.puff, this.kitten);
  final int caught;
  final int trios;
  final int wisp;
  final int puff;
  final int kitten;

  @override
  bool operator ==(Object other) =>
      other is BottleHud &&
      other.caught == caught &&
      other.trios == trios &&
      other.wisp == wisp &&
      other.puff == puff &&
      other.kitten == kitten;

  @override
  int get hashCode => Object.hash(caught, trios, wisp, puff, kitten);
}

class BottleState extends MinigameHostState<BottleScreen> {
  late BottleGame game;
  late final MiniArt art = widget.art ?? MiniArt.instance;
  final particles = ParticlePool(capacity: 140);
  final labels = FloatingLabels();
  final hud = ValueNotifier(const BottleHud(0, 0, 0, 0, 0));
  final progress = ValueNotifier(0.0);
  final backdrop = BottleBackdrop();

  /// Luma's tip shows for the first few seconds.
  final showTip = ValueNotifier(true);

  /// The jar's wobble after a catch.
  double jarPop = 0;
  Size _size = Size.zero;

  @override
  MinigameKind get kind => MinigameKind.bottle;

  @override
  String get leaveText => tr(
    'The {0} you have bottled still count, but this round ends.',
    [game.score],
  );

  @override
  void createGame({required bool reducedMotion}) {
    game = BottleGame(
      random: widget.random ?? ref.read(servicesProvider).random,
      reducedMotion: reducedMotion,
    );
    unawaited(art.ensure(MiniSprites.bottle));
  }

  @override
  bool get gameOver => game.over;

  @override
  double get gameScore => game.score.toDouble();

  @override
  void endGameNow() => game.endNow();

  Offset toScreen(double x, double y) =>
      Offset(x * _size.width, y * _size.width);

  @override
  void stepGame(double dt) {
    game.step(dt);
    particles.update(dt, gravity: 60);
    labels.update(dt);
    jarPop = math.max(0, jarPop - dt * 3);
    final services = ref.read(servicesProvider);
    final haptics = controller.game.settings.haptics;
    for (final e in game.events) {
      final p = toScreen(e.x, e.y);
      switch (e.kind) {
        case BottleEventKind.caught:
          final perfect = e.grade == CatchGrade.perfect;
          particles.burst(
            p.dx,
            p.dy,
            count: perfect ? 22 : 14,
            speed: 240,
            size: 4,
            color: mistColor(e.mist!),
          );
          labels.add(
            perfect ? 'Perfect!' : 'Good',
            p.dx,
            p.dy - 46,
            color: perfect ? Palette.moonGold : const Color(0xFF8FF0D0),
            size: perfect ? 28 : 22,
          );
          jarPop = 1;
          unawaited(services.audio.play(Sfx.collect));
          if (haptics) unawaited(services.haptics.light());
        case BottleEventKind.missed:
          particles.burst(
            p.dx,
            p.dy,
            count: 8,
            speed: 120,
            size: 3,
            color: const Color(0xFF8A80B0),
          );
          labels.add(
            e.grade == CatchGrade.early ? 'Too early' : 'Too late',
            p.dx,
            p.dy - 46,
            color: const Color(0xFFFFB3C8),
            size: 20,
          );
        case BottleEventKind.escaped:
          labels.add(
            'Slipped away',
            p.dx,
            p.dy - 40,
            color: Palette.textDim,
            size: 18,
          );
        case BottleEventKind.trio:
          particles.burst(
            p.dx,
            p.dy - 40,
            count: 36,
            speed: 340,
            size: 5,
            life: 0.9,
            color: Palette.moonGold,
          );
          labels.add(
            'Tamed nightmare! +1',
            p.dx,
            p.dy - 150,
            color: Palette.moonGold,
            size: 26,
          );
          unawaited(services.audio.play(Sfx.milestone));
          if (haptics) unawaited(services.haptics.medium());
        case BottleEventKind.over:
          break;
      }
    }
    game.events.clear();
    hud.value = BottleHud(
      game.caught,
      game.trios,
      game.jar[MistKind.wisp]!,
      game.jar[MistKind.puff]!,
      game.jar[MistKind.kitten]!,
    );
    progress.value = game.progress;
    if (game.time > 3.5) showTip.value = false;
  }

  void _tapAt(Offset local) {
    if (phase != PlayPhase.playing || _size.width <= 0) return;
    game.tap(local.dx / _size.width, local.dy / _size.width);
  }

  /// For screen readers: catch the nightmare whose ring is closest.
  void catchNearest() {
    if (phase != PlayPhase.playing) return;
    Drifter? best;
    var gap = double.infinity;
    for (final d in game.drifters) {
      if (d.state != DrifterState.drifting) continue;
      final g = (game.ringOf(d) - 1).abs();
      if (g < gap) {
        gap = g;
        best = d;
      }
    }
    if (best != null) game.tap(best.x, best.y);
  }

  @override
  void dispose() {
    hud.dispose();
    progress.dispose();
    showTip.dispose();
    backdrop.dispose();
    super.dispose();
  }

  @override
  Widget buildPlayfield(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _size = box.biggest;
      if (_size.width > 0) game.aspect = _size.height / _size.width;
      return Semantics(
        key: const Key('bottle-field'),
        label: tr(
          'Bottle the Nightmare. Tap a nightmare when its ring of light '
          'hugs it.',
        ),
        value: tr('{0} bottled', [game.score]),
        button: true,
        onTap: catchNearest,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _tapAt(d.localPosition),
          onPanStart: (d) => _tapAt(d.localPosition),
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _BottlePainter(this),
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
              key: const Key('bottle-close'),
              icon: Icons.close_rounded,
              label: 'Leave',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: hud,
                builder: (context, h, _) => _JarCounts(hud: h),
              ),
            ),
            HudButton(
              key: const Key('bottle-pause'),
              icon: Icons.pause_rounded,
              label: 'Pause',
              onPressed: pause,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ValueListenableBuilder(
            valueListenable: progress,
            builder: (context, p, _) => SizedBox(
              height: 8,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: 1 - p,
                  backgroundColor: const Color(0x33FFFFFF),
                  color: const Color(0xFF8FF0D0),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        ValueListenableBuilder(
          valueListenable: showTip,
          builder: (context, show, _) => IgnorePointer(
            child: AnimatedOpacity(
              opacity: show ? 1 : 0,
              duration: const Duration(milliseconds: 400),
              child: const _Tip(),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Tip extends StatelessWidget {
  const _Tip();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 24),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xCC221E52),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0x55F6C75A)),
    ),
    child: Txt(
      'Tap a nightmare just as its ring of light hugs it!',
      textAlign: TextAlign.center,
      style: baloo(15, weight: 700),
    ),
  );
}

class _JarCounts extends StatelessWidget {
  const _JarCounts({required this.hud});
  final BottleHud hud;

  @override
  Widget build(BuildContext context) {
    Widget dot(MistKind k, int n) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: mistColor(k),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 3),
          Txt('${n % 3}/3', style: baloo(14, weight: 700)),
        ],
      ),
    );
    return Semantics(
      label: tr(
        '{0} bottled, {1} tamed. Three of a kind brews a tamed nightmare.',
        [hud.caught, hud.trios],
      ),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Txt(
            '${hud.caught}',
            key: const Key('bottle-score'),
            style: baloo(30, weight: 800, height: 1),
          ),
          const SizedBox(width: 4),
          Txt('bottled', style: baloo(14, color: Palette.textDim)),
          const SizedBox(width: 10),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  dot(MistKind.wisp, hud.wisp),
                  dot(MistKind.puff, hud.puff),
                  dot(MistKind.kitten, hud.kitten),
                  if (hud.trios > 0) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.egg_rounded,
                      size: 16,
                      color: Palette.moonGold,
                    ),
                    Txt(
                      '${hud.trios}',
                      key: const Key('bottle-trios'),
                      style: baloo(14, weight: 800, color: Palette.moonGold),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Lab's back wall: shelves of little glowing bottles, recorded once
/// per size into a picture.
class BottleBackdrop {
  ui.Picture? _picture;
  Size _size = Size.zero;

  ui.Picture picture(Size size) {
    if (_picture != null && size == _size) return _picture!;
    _picture?.dispose();
    _size = size;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final rect = Offset.zero & size;
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF15123C), Color(0xFF1F2558), Color(0xFF2A1E57)],
        ).createShader(rect),
    );
    final w = size.width;
    final r = math.Random(11);
    // Arched window with the moon.
    final win = Rect.fromCenter(
      center: Offset(w * 0.5, size.height * 0.2),
      width: w * 0.42,
      height: w * 0.5,
    );
    final arch = RRect.fromRectAndCorners(
      win,
      topLeft: Radius.circular(w * 0.21),
      topRight: Radius.circular(w * 0.21),
    );
    c.drawRRect(arch, Paint()..color = const Color(0xFF0D0B26));
    c.drawCircle(
      win.center - Offset(w * 0.05, w * 0.06),
      w * 0.06,
      Paint()..color = const Color(0xFFFFF1C8),
    );
    for (var i = 0; i < 18; i++) {
      c.drawCircle(
        Offset(
          win.left + r.nextDouble() * win.width,
          win.top + w * 0.1 + r.nextDouble() * (win.height - w * 0.1),
        ),
        1 + r.nextDouble(),
        Paint()..color = const Color(0xAAFFF8E1),
      );
    }
    c.drawRRect(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = const Color(0xFF3A2F78),
    );
    c.drawLine(
      Offset(win.center.dx, win.top + 6),
      Offset(win.center.dx, win.bottom),
      Paint()
        ..strokeWidth = 4
        ..color = const Color(0xFF3A2F78),
    );
    // Shelves with small glowing bottles on both sides.
    final colors = [
      const Color(0xFF9FD8FF),
      const Color(0xFFB9A8FF),
      const Color(0xFFFFB3D9),
      const Color(0xFF8FF0D0),
    ];
    for (var s = 0; s < 4; s++) {
      final y = size.height * (0.34 + s * 0.12);
      for (final side in [0, 1]) {
        final x0 = side == 0 ? 0.0 : w * 0.72;
        final x1 = side == 0 ? w * 0.28 : w;
        c.drawRect(
          Rect.fromLTRB(x0, y, x1, y + 7),
          Paint()..color = const Color(0xFF3B2C6E),
        );
        var x = x0 + 10;
        while (x < x1 - 22) {
          final bw = 12 + r.nextDouble() * 12;
          final bh = 18 + r.nextDouble() * 26;
          final col = colors[r.nextInt(colors.length)];
          final gc = Offset(x + bw / 2, y - bh / 2);
          c.drawCircle(
            gc,
            bh * 1.1,
            Paint()
              ..shader = ui.Gradient.radial(gc, bh * 1.1, [
                col.withValues(alpha: 0.16),
                col.withValues(alpha: 0),
              ]),
          );
          c.drawRRect(
            RRect.fromLTRBR(x, y - bh, x + bw, y, const Radius.circular(5)),
            Paint()..color = col.withValues(alpha: 0.55),
          );
          c.drawRect(
            Rect.fromLTWH(x + bw * 0.3, y - bh - 5, bw * 0.4, 6),
            Paint()..color = const Color(0xFF8C6A4A),
          );
          x += bw + 6 + r.nextDouble() * 10;
        }
      }
    }
    // The table the big jar stands on.
    c.drawRect(
      Rect.fromLTRB(0, size.height - w * 0.12, w, size.height),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4A3270), Color(0xFF2A1B45)],
        ).createShader(rect),
    );
    _picture = rec.endRecording();
    return _picture!;
  }

  void dispose() {
    _picture?.dispose();
    _picture = null;
  }
}

class _BottlePainter extends CustomPainter {
  _BottlePainter(this.s) : super(repaint: s.frame);

  final BottleState s;
  static final _fill = Paint();
  static final _img = Paint()..filterQuality = FilterQuality.medium;
  static final _ring = Paint()..style = PaintingStyle.stroke;

  void _sprite(Canvas canvas, ui.Image? img, Offset c, double width, double a) {
    if (img == null) {
      canvas.drawCircle(
        c,
        width * 0.35,
        _fill..color = Color.fromRGBO(60, 40, 130, a),
      );
      return;
    }
    _img.color = Color.fromRGBO(255, 255, 255, a);
    final h = width * img.height / img.width;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromCenter(center: c, width: width, height: h),
      _img,
    );
    _img.color = const Color(0xFFFFFFFF);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final g = s.game;
    final w = size.width;
    final t = s.clock;
    canvas.drawPicture(s.backdrop.picture(size));

    final art = s.art;
    final r = BottleGame.radius * w;

    // Drifting nightmares and their rings.
    for (final d in g.pool) {
      if (!d.alive) continue;
      final frames = MiniSprites.mistling(d.kind.name);
      final img = art.frameAt(frames, t + d.age * 0.3, fps: 6);
      switch (d.state) {
        case DrifterState.drifting:
          final c = Offset(d.x * w, d.y * w + math.sin(d.age * 2.4) * 4);
          final ring = g.ringOf(d);
          final inGood =
              ring >= BottleGame.goodLow && ring <= BottleGame.goodHigh;
          final inPerfect =
              ring >= BottleGame.perfectLow && ring <= BottleGame.perfectHigh;
          final col = mistColor(d.kind);
          // A soft aura.
          SoftGlow.draw(canvas, col.withValues(alpha: 0.6), c, r * 2.4);
          // The target: where the ring should be when you tap.
          canvas.drawCircle(
            c,
            r * 1.02,
            _ring
              ..strokeWidth = 1.5
              ..color = const Color(0x55FFFFFF),
          );
          // The shrinking ring.
          final fade = (d.age < 0.3 ? d.age / 0.3 : 1.0);
          canvas.drawCircle(
            c,
            r * ring,
            _ring
              ..strokeWidth = inPerfect ? 6 : (inGood ? 4.5 : 3)
              ..color = (inGood ? Palette.moonGold : col).withValues(
                alpha: (inGood ? 1.0 : 0.7) * fade,
              ),
          );
          if (inGood) {
            SoftGlow.draw(
              canvas,
              Palette.moonGold.withValues(alpha: 0.4),
              c,
              r * ring * 1.3,
            );
          }
          // Running out of patience: it starts to fade.
          final left = BottleGame.patience - d.age;
          final a = left < 1.5 ? 0.45 + 0.55 * (left / 1.5) : 1.0;
          _sprite(canvas, img, c, r * 2.6, a * fade);
        case DrifterState.caught:
          final (x, y) = g.flightPos(d);
          final k = 1 - (d.since / BottleGame.flightSeconds).clamp(0.0, 1.0);
          _sprite(
            canvas,
            img,
            Offset(x * w, y * w),
            r * 2.6 * (0.35 + 0.65 * k),
            1,
          );
        case DrifterState.fleeing:
          final k = (1 - d.since / 1.2).clamp(0.0, 1.0);
          _sprite(canvas, img, Offset(d.x * w, d.y * w), r * 2.4, k * 0.8);
      }
    }

    _paintJar(canvas, size, g, t);

    // Luma cheering beside the jar.
    final luma =
        art[g.caught > 0 && s.jarPop > 0 ? 'luma_happy' : 'luma_point'];
    final lc = Offset(w * 0.17, (g.jarY - 0.05) * w + math.sin(t * 2.6) * 4);
    if (luma != null) {
      canvas
        ..save()
        ..translate(lc.dx, lc.dy)
        ..scale(-1, 1);
      _sprite(canvas, luma, Offset.zero, w * 0.24, 1);
      canvas.restore();
    }

    s.particles.paint(canvas);
    s.labels.paint(canvas);
  }

  void _paintJar(Canvas canvas, Size size, BottleGame g, double t) {
    final w = size.width;
    final pop = 1 + 0.06 * math.sin(s.jarPop * math.pi) * s.jarPop;
    final base = Offset(g.jarX * w, size.height - w * 0.12);
    final bw = w * 0.36 * pop;
    final bh = w * 0.34 * pop;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(base.dx - bw / 2, base.dy - bh, bw, bh),
      Radius.circular(bw * 0.22),
    );
    final neck = Rect.fromLTWH(
      base.dx - bw * 0.28,
      base.dy - bh - bw * 0.14,
      bw * 0.56,
      bw * 0.16,
    );
    // Glow behind the jar grows as it fills.
    final fill = (g.caught / 12).clamp(0.0, 1.0);
    SoftGlow.draw(
      canvas,
      const Color(0xFFB9A8FF),
      base - Offset(0, bh / 2),
      bw * (0.9 + 0.3 * fill),
      opacity: 0.18 + 0.3 * fill + 0.3 * s.jarPop,
    );
    canvas.drawRRect(body, _fill..color = const Color(0x332A2160));

    // The layers of bottled nightmares, oldest at the bottom.
    canvas
      ..save()
      ..clipRRect(body.deflate(4));
    final layerH = (bh - 8) / 12;
    var y = base.dy - 4;
    for (var i = 0; i < g.layers.length && i < 12; i++) {
      final col = mistColor(g.layers[i]);
      final wave = math.sin(t * 2 + i) * 3;
      final path = Path()
        ..moveTo(body.left, y)
        ..lineTo(body.left, y - layerH - wave)
        ..quadraticBezierTo(
          base.dx,
          y - layerH + wave * 2,
          body.right,
          y - layerH - wave,
        )
        ..lineTo(body.right, y)
        ..close();
      canvas.drawPath(path, _fill..color = col.withValues(alpha: 0.75));
      y -= layerH;
    }
    // Bubbles rising through the brew.
    if (g.layers.isNotEmpty) {
      for (var i = 0; i < 6; i++) {
        final k = (t * 0.4 + i / 6) % 1.0;
        final by = base.dy - 6 - k * (base.dy - 6 - y);
        final bx = body.left + bw * (0.2 + 0.6 * ((i * 0.37) % 1.0));
        canvas.drawCircle(
          Offset(bx + math.sin(t * 3 + i) * 3, by),
          2.5 + (i % 3),
          _fill..color = const Color(0x88FFFFFF),
        );
      }
    }
    canvas.restore();

    // Glass: outline, shine and the cork.
    canvas.drawRRect(
      body,
      _ring
        ..strokeWidth = 3
        ..color = const Color(0xCCDCD6FF),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          body.left + bw * 0.1,
          body.top + bh * 0.12,
          bw * 0.07,
          bh * 0.6,
        ),
        const Radius.circular(8),
      ),
      _fill..color = const Color(0x55FFFFFF),
    );
    canvas.drawRect(neck, _fill..color = const Color(0x332A2160));
    canvas.drawRect(
      neck,
      _ring
        ..strokeWidth = 3
        ..color = const Color(0xCCDCD6FF),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          neck.left - 4,
          neck.top - bw * 0.1,
          neck.width + 8,
          bw * 0.12,
        ),
        const Radius.circular(6),
      ),
      _fill..color = const Color(0xFFA77B55),
    );
  }

  @override
  bool shouldRepaint(_BottlePainter old) => old.s != s;
}

/// Pushes Bottle the Nightmare full screen.
Future<void> showBottleGame(BuildContext context) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    settings: const RouteSettings(name: 'bottle'),
    pageBuilder: (_, _, _) => const BottleScreen(),
    transitionsBuilder: (_, a, _, child) =>
        FadeTransition(opacity: a, child: child),
  ),
);
