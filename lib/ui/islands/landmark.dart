import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../config/trade.dart';
import '../../game/engine/islands.dart';
import '../../game/engine/seeded.dart';
import '../../game/engine/trade.dart';
import '../widgets/bubble.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';
import 'island_art.dart';
import 'island_parts.dart';
import 'travel.dart';

/// "+4%", or "+1.5%".
String percent(double share) {
  final p = share * 100;
  final whole = (p - p.roundToDouble()).abs() < 0.05;
  return '+${whole ? p.round() : p.toStringAsFixed(1)}%';
}

/// The medallion on a landmark (1.9): the good it wants, in a ring that
/// fills. Full and golden, one tap lights the next lamp; before that a tap
/// says what it is and where the good comes from.
class LandmarkMedal extends ConsumerStatefulWidget {
  const LandmarkMedal(this.place, {super.key});

  /// Whose landmark: null is the Great Loom.
  final IslandId? place;

  static const double size = 56;

  @override
  ConsumerState<LandmarkMedal> createState() => _LandmarkMedalState();
}

class _LandmarkMedalState extends ConsumerState<LandmarkMedal>
    with SingleTickerProviderStateMixin {
  /// The gain floats up after a tap.
  late final AnimationController _up = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void dispose() {
    _up.dispose();
    super.dispose();
  }

  void _raise() {
    if (!ref.read(gameProvider.notifier).raiseLandmark(widget.place)) return;
    if (mounted) unawaited(_up.forward(from: 0));
  }

  void _tap() {
    final g = ref.read(gameProvider).game!;
    // The first time it says what it is; after that a tap is enough.
    if (TradeRules.canRaise(g, widget.place) &&
        TradeRules.level(g, widget.place) > 0) {
      _raise();
      return;
    }
    unawaited(
      showBubble<bool>(
        context,
        at: globalRect(context),
        builder: (_) => LandmarkBubble(widget.place),
      ).then((lit) {
        if ((lit ?? false) && mounted) _raise();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final def = Trade.landmarkOf(widget.place);
    final (shows, have, cost) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return (
          TradeRules.shows(g, widget.place),
          TradeRules.have(g, widget.place),
          TradeRules.cost(g, widget.place),
        );
      }),
    );
    if (!shows) return const SizedBox.shrink();
    final ready = cost != null && have >= cost;
    final gain = def.gain > 0 ? def.gain : def.town;
    return Semantics(
      button: true,
      label: cost == null
          ? tr('{0}, as bright as can be', [tr(def.name)])
          : tr('{0}: {1} of {2} {3}', [
              tr(def.name),
              math.min(have, cost),
              cost,
              tr(Trade.goodOf(def.good).name),
            ]),
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('landmark-${widget.place?.name ?? 'town'}'),
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: SizedBox.square(
          dimension: LandmarkMedal.size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              _Glow(on: ready),
              CustomPaint(
                painter: _RingPainter(
                  cost == null ? 1 : math.min(1, have / cost),
                  ready: ready,
                ),
                child: SizedBox.square(
                  dimension: 46,
                  child: Center(
                    child: IslandPic(
                      Trade.goodOf(def.good).picture,
                      height: 31,
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _up,
                builder: (_, child) => !_up.isAnimating
                    ? const SizedBox.shrink()
                    : Positioned(
                        bottom:
                            LandmarkMedal.size * 0.7 +
                            44 * Curves.easeOut.transform(_up.value),
                        child: Opacity(
                          opacity: _up.value < 0.7 ? 1 : (1 - _up.value) / 0.3,
                          child: child,
                        ),
                      ),
                child: Text(
                  percent(gain),
                  style: baloo(24, weight: 800, color: Palette.moonGold)
                      .copyWith(
                        shadows: const [
                          Shadow(color: Color(0xE6140F38), blurRadius: 7),
                        ],
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A soft golden light that breathes behind what can be done now; steady
/// when the phone asks for less motion.
class _Glow extends StatefulWidget {
  const _Glow({required this.on});
  final bool on;

  @override
  State<_Glow> createState() => _GlowState();
}

class _GlowState extends State<_Glow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    value: 0.5,
  );

  void _run() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.on && !still) {
      if (!_c.isAnimating) unawaited(_c.repeat(reverse: true));
    } else {
      _c
        ..stop()
        ..value = 0.5;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(_Glow old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _run();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => !widget.on
      ? const SizedBox.shrink()
      : ScaleTransition(
          scale: Tween<double>(
            begin: 1,
            end: 1.35,
          ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Color(0xFFFFE08A),
                  Color(0x80FFD05A),
                  Color(0x00FFC94D),
                ],
                stops: [0, 0.6, 1],
              ),
            ),
            child: SizedBox.square(dimension: 64),
          ),
        );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.part, {required this.ready});
  final double part;
  final bool ready;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas
      ..drawCircle(c, r, Paint()..color = const Color(0xE6231B55))
      ..drawCircle(
        c,
        r - 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0x55E9DCFF),
      )
      ..drawArc(
        Rect.fromCircle(center: c, radius: r - 2),
        -math.pi / 2,
        2 * math.pi * part,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 4
          ..color = ready ? Palette.moonGold : const Color(0xFFB79CFF),
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.part != part || old.ready != ready;
}

/// What a landmark is, what the next level gives, and its one button: light
/// it, or go where its good is made. Pops with true to light it.
class LandmarkBubble extends ConsumerWidget {
  const LandmarkBubble(this.place, {super.key});

  final IslandId? place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final def = Trade.landmarkOf(place);
    final good = Trade.goodOf(def.good);
    final now = ref.read(gameProvider.notifier).now;
    final (level, have, cost, here, canGo) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return (
          TradeRules.level(g, place),
          TradeRules.have(g, place),
          TradeRules.cost(g, place),
          g.islands.place,
          good.from == null || IslandRules.canTravel(g, good.from!, now),
        );
      }),
    );
    final ready = cost != null && have >= cost;
    Widget gain(String picture, double share) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IslandPic(picture, height: 34),
        const SizedBox(width: 4),
        Txt(
          percent(share),
          style: baloo(17, weight: 800, color: Palette.moonGold),
        ),
      ],
    );
    return Column(
      key: const Key('landmark-bubble'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BubbleHead(
          picture: IslandPic(good.picture, height: 60),
          title: level == 0
              ? def.name
              : tr('{0} · Lv {1}', [tr(def.name), level]),
          line: def.line,
        ),
        const SizedBox(height: 8),
        if (cost == null)
          Txt(
            'As bright as can be!',
            textAlign: TextAlign.center,
            style: baloo(16, weight: 700),
          )
        else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (place case final p?) ...[
                gain(IslandPic.mapName(p), def.gain),
                const SizedBox(width: 18),
              ],
              gain(IslandPic.mapName(null), def.town),
            ],
          ),
          const SizedBox(height: 8),
          SoftBar(
            value: math.min(1, have / cost),
            color: Palette.moonGold,
            height: 12,
          ),
          const SizedBox(height: 4),
          Txt(
            tr('{0} of {1} {2}', [math.min(have, cost), cost, tr(good.name)]),
            textAlign: TextAlign.center,
            style: baloo(15, weight: 700),
          ),
          const SizedBox(height: 8),
          if (ready)
            WideButton(
              key: const Key('landmark-light'),
              color: Palette.moonGold,
              text: place == null ? 'Mend it' : 'Light it up',
              onPressed: () => Navigator.of(context).pop(true),
            )
          else ...[
            Txt(
              good.how,
              textAlign: TextAlign.center,
              style: baloo(15, color: Palette.textDim),
            ),
            if (canGo && here != good.from) ...[
              const SizedBox(height: 8),
              WideButton(
                key: const Key('landmark-go'),
                color: Palette.moonGold,
                text: tr('Go to {0}', [
                  tr(
                    good.from == null
                        ? 'Dream town'
                        : Islands.of(good.from!).name,
                  ),
                ]),
                onPressed: () => unawaited(travelTo(context, ref, good.from)),
              ),
            ],
          ],
        ],
      ],
    );
  }
}

/// One light a landmark's levels have lit: where, how big and what colour.
class LandmarkLight {
  const LandmarkLight(
    this.at, {
    this.color = const Color(0xFFFFE3A0),
    this.size = 1,
    this.pole = 0,
  });

  /// On the scenery, in parts of its size, or in pixels of a map.
  final Offset at;
  final Color color;
  final double size;

  /// How long a stick it stands on, in light sizes.
  final double pole;
}

/// Where the lights of each place go, first to last.
abstract final class LandmarkLights {
  /// Hangs [n] lights on a rope from [a] to [b].
  static List<LandmarkLight> _rope(Offset a, Offset b, double sag, int n) => [
    for (var i = 1; i <= n; i++) LandmarkLight(ropeAt(a, b, sag, i / (n + 1))),
  ];

  static Offset ropeAt(Offset a, Offset b, double sag, double t) =>
      Offset.lerp(a, b, t)! + Offset(0, sag * 4 * t * (1 - t));

  /// The ropes of the drowned town: from the bell to the pier, and to the
  /// roofs on the right. (from, to, sag, first light)
  static const List<(Offset, Offset, double, int)> seaRopes = [
    (Offset(0.535, 0.245), Offset(0.335, 0.175), 0.035, 4),
    (Offset(0.63, 0.245), Offset(0.955, 0.335), 0.03, 10),
    (Offset(0.555, 0.085), Offset(0.335, 0.085), 0.03, 24),
  ];

  static final List<LandmarkLight> sea = [
    // Dark windows wake first.
    for (final p in const [
      Offset(0.395, 0.397),
      Offset(0.383, 0.437),
      Offset(0.416, 0.437),
      Offset(0.965, 0.483),
    ])
      LandmarkLight(p, size: 0.9),
    ..._rope(seaRopes[0].$1, seaRopes[0].$2, seaRopes[0].$3, 6),
    ..._rope(seaRopes[1].$1, seaRopes[1].$2, seaRopes[1].$3, 9),
    for (final p in const [
      Offset(0.305, 0.477),
      Offset(0.300, 0.395),
      Offset(0.845, 0.530),
      Offset(0.915, 0.530),
      Offset(0.578, 0.056),
    ])
      LandmarkLight(p, size: 0.9),
    ..._rope(seaRopes[2].$1, seaRopes[2].$2, seaRopes[2].$3, 6),
  ];

  static const List<Color> _pearls = [
    Color(0xFFFFF0C8),
    Color(0xFFBFE8FF),
    Color(0xFFFFC4DE),
    Color(0xFFD9C8FF),
  ];

  /// Lamps all over the crown of the old tree, none on top of another.
  static final List<LandmarkLight> garden = () {
    final out = <LandmarkLight>[];
    for (var i = 0; out.length < 30 && i < 900; i++) {
      final a = Seeded.unit(19, i, 1) * 2 * math.pi;
      final r = math.sqrt(Seeded.unit(19, i, 2));
      final p = Offset(
        0.235 + 0.185 * r * math.cos(a),
        0.185 + 0.072 * r * math.sin(a),
      );
      if (out.any((l) => (l.at - p).distance < 0.030)) continue;
      out.add(LandmarkLight(p, color: _pearls[out.length % 4], size: 0.85));
    }
    return out;
  }();
}

/// Draws the first [level] lights of a landmark, the newest a little
/// brighter, all of them breathing.
class LandmarkLightsPainter extends CustomPainter {
  LandmarkLightsPainter(
    this.time, {
    required this.lights,
    required this.level,
    required this.unit,
    this.scale = const Size(1, 1),
    this.ropes = const [],
  }) : super(repaint: time);

  final ValueNotifier<double> time;
  final List<LandmarkLight> lights;
  final int level;

  /// How big a light is.
  final double unit;

  /// What [LandmarkLight.at] is multiplied by.
  final Size scale;

  /// Ropes, shown once their first light is lit.
  final List<(Offset, Offset, double, int)> ropes;

  Offset _on(Offset p) => Offset(p.dx * scale.width, p.dy * scale.height);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, unit * 0.16)
      ..color = const Color(0xB3D9C8FF);
    for (final (a, b, sag, first) in ropes) {
      if (level <= first) continue;
      final path = Path()..moveTo(_on(a).dx, _on(a).dy);
      for (var i = 1; i <= 16; i++) {
        final p = _on(LandmarkLights.ropeAt(a, b, sag, i / 16));
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, line);
    }
    final n = math.min(level, lights.length);
    // Past the last lamp they all burn brighter.
    final rich = 1 + 0.35 * math.min(1, (level - n) / 40);
    for (var i = 0; i < n; i++) {
      final l = lights[i];
      final c = _on(l.at);
      final r = unit * l.size;
      final breath = 0.82 + 0.18 * math.sin(t * 1.3 + i * 1.9);
      if (l.pole > 0) {
        canvas.drawLine(
          c,
          c + Offset(0, r * l.pole),
          Paint()
            ..strokeWidth = math.max(1.4, r * 0.28)
            ..color = const Color(0xFF6B4A86),
        );
      }
      final halo = r * 3.6 * rich;
      canvas
        ..drawCircle(
          c,
          halo,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = RadialGradient(
              colors: [
                l.color.withValues(alpha: 0.55 * breath),
                l.color.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: c, radius: halo)),
        )
        ..drawCircle(c, r * 0.72, Paint()..color = l.color)
        ..drawCircle(
          c - Offset(r * 0.12, r * 0.16),
          r * 0.4,
          Paint()..color = const Color(0xF2FFFFFF),
        );
    }
  }

  @override
  bool shouldRepaint(LandmarkLightsPainter old) =>
      old.time != time ||
      old.level != level ||
      old.unit != unit ||
      old.scale != scale ||
      old.lights != lights;
}
