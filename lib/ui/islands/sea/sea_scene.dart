import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/folk.dart';
import '../../../config/islands.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/seeded.dart';
import '../../../game/engine/sleepsea.dart';
import '../../../game/engine/trade.dart';
import '../../../game/model/sea_state.dart';
import '../../widgets/bubble.dart';
import '../../widgets/common.dart';
import '../../widgets/fly.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../folk_bubble.dart';
import '../landmark.dart';
import '../scene/scenery.dart';
import 'sea_parts.dart';

/// One plot of the reef: how many pearls it holds and the finest kind.
class ReefPlot {
  const ReefPlot(this.grade, this.count);
  final int grade;
  final int count;

  /// 0 bare sand, 3 a full coral.
  int get stage => count == 0
      ? 0
      : count < 3
      ? 1
      : count < Sleepsea.pearlsPerPlot
      ? 2
      : 3;

  String get pic => stage == 0 ? 'reef_empty' : 'coral_${grade}_$stage';

  /// The planted pearls laid out plot by plot, finest first.
  static List<ReefPlot> of(SeaState s) {
    final all = <int>[
      for (var g = s.planted.length - 1; g >= 0; g--)
        for (var i = 0; i < s.planted[g]; i++) g,
    ];
    const per = Sleepsea.pearlsPerPlot;
    return [
      for (var p = 0; p < Sleepsea.plotsAt(s.level(SeaUpgrade.plots)); p++)
        p * per >= all.length
            ? const ReefPlot(0, 0)
            : ReefPlot(all[p * per], math.min(per, all.length - p * per)),
    ];
  }
}

/// The sunken town (1.6.2): the reef grows on its terraces, the divers
/// swim round the station's pier and the Bell hangs from its chain. The
/// scenery's own spots say where each thing stands.
class SeaScene extends ConsumerWidget {
  const SeaScene({
    super.key,
    required this.onBell,
    required this.onStation,
    required this.onDiver,
    required this.onReef,
  });

  final ValueChanged<Rect> onBell;
  final ValueChanged<Rect> onStation;
  final void Function(int berth, Rect at) onDiver;

  /// The plot tapped, or the one nearest to the tap.
  final void Function(int plot, Rect at) onReef;

  /// How big the corals are: a young reef's few are bigger.
  static double coralScale(int plots) => plots <= 8
      ? 1.75
      : plots <= 14
      ? 1.55
      : 1.38;

  static const List<Color> _pearlGlow = [
    Color(0xFFDDE8FF),
    Color(0xFFFF9CCB),
    Color(0xFF6FF0E2),
    Color(0xFFFFC46B),
    Color(0xFFB894FF),
    Color(0xFFFFF0A8),
  ];

  /// The light a grown coral gives off: the colour of its pearls.
  static Color? _glow(String pic) =>
      pic == 'reef_empty' ? null : _pearlGlow[int.parse(pic.split('_')[1])];

  /// The first [plots] places of the reef, on [v].
  static List<(Offset, double)> places(SceneView v, int plots) => [
    for (final s in v.spots('plots').take(plots))
      (v.at(s), v.unit(s) * coralScale(plots)),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The tank and the clock change ten times a second; the reef doesn't.
    final (plots, bell, berths, lit) = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        return (
          ReefPlot.of(s).map((p) => p.pic).join(','),
          bellLook(s),
          s.level(SeaUpgrade.berths),
          TradeRules.level(m.game!, IslandId.sleepsea),
        );
      }),
    );
    final pics = plots.split(',');
    return SceneryStage(
      name: 'sleepsea',
      focus: const Offset(0.5, 0.5),
      air: SeaAirPainter.new,
      over: SeaBubblePainter.new,
      things: (v, time) {
        final at = places(v, pics.length);
        final order = [for (var i = 0; i < pics.length; i++) i]
          ..sort((a, b) => at[a].$1.dy.compareTo(at[b].$1.dy));
        final pier = v.at(v.spots('pier').first);
        final u = v.size.width;
        final bellH = u * 0.27;
        final bellW = bellH * 306 / 450;
        final bellX = u * 0.79;
        return [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: LandmarkLightsPainter(
                    time,
                    lights: LandmarkLights.sea,
                    ropes: LandmarkLights.seaRopes,
                    level: lit,
                    unit: u * 0.011,
                    scale: v.size,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: pier.dx - u * 0.13,
            top: pier.dy - u * 0.20,
            width: u * 0.27,
            height: u * 0.27,
            child: _Tap(
              id: 'sea-station',
              label: 'Driftlight Station',
              onTap: onStation,
              child: const SizedBox.expand(),
            ),
          ),
          // The reef is one button: it finds the coral that was meant.
          Positioned.fill(
            top: at.map((p) => p.$1.dy - p.$2 * 1.2).reduce(math.min),
            child: Builder(
              builder: (context) => Semantics(
                button: true,
                label: tr('The reef'),
                child: GestureDetector(
                  key: const Key('sea-reef'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) {
                    final box = context.findRenderObject()! as RenderBox;
                    final top = v.size.height - box.size.height;
                    final p = d.localPosition + Offset(0, top);
                    var best = 0;
                    double far(int i) =>
                        (at[i].$1 - Offset(0, at[i].$2 * 0.4) - p).distance;
                    for (var i = 1; i < at.length; i++) {
                      if (far(i) < far(best)) best = i;
                    }
                    final r = StandPic.box(
                      pics[best],
                      at[best].$1,
                      at[best].$2,
                    );
                    onReef(
                      best,
                      box.localToGlobal(r.topLeft - Offset(0, top)) & r.size,
                    );
                  },
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: Stack(
                  children: [
                    for (final i in order) ...[
                      if (_glow(pics[i]) case final c?)
                        Positioned.fromRect(
                          rect: Rect.fromCenter(
                            center: at[i].$1 - Offset(0, at[i].$2 * 0.4),
                            width: at[i].$2 * 1.9,
                            height: at[i].$2 * 1.7,
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  c.withValues(alpha: 0.42),
                                  c.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      StandPic(pics[i], foot: at[i].$1, scale: at[i].$2),
                    ],
                  ],
                ),
              ),
            ),
          ),
          for (var i = 0; i < berths; i++)
            Positioned(
              left: u * (0.17 + 0.145 * i),
              top: v.size.height * (0.285 + (i.isOdd ? 0.045 : 0)),
              child: Bob(
                time: time,
                phase: 1.1 * i,
                sway: 6,
                reach: 5,
                child: _Diver(
                  berth: i,
                  width: math.max(48, u * 0.105),
                  onTap: (r) => onDiver(i, r),
                ),
              ),
            ),
          Positioned(
            left: bellX - bellW / 2,
            top: v.size.height * 0.225,
            child: Bob(
              time: time,
              phase: 0.4,
              sway: 5,
              child: _Tap(
                id: 'sea-bell',
                label: 'Nautilus Bell',
                onTap: onBell,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: bellW / 2 - 1.5,
                      bottom: bellH * 0.93,
                      width: 3,
                      height: v.size.height * 0.3,
                      child: const ColoredBox(color: Color(0xFF6E5A8E)),
                    ),
                    Positioned(
                      left: -bellW * 0.35,
                      top: bellH * 0.1,
                      width: bellW * 1.7,
                      height: bellH,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [Color(0x59FFD98A), Color(0x00FFD98A)],
                          ),
                        ),
                      ),
                    ),
                    IslandPic('nautilus_bell_$bell', height: bellH),
                  ],
                ),
              ),
            ),
          ),
          for (final (i, k) in keepsakesAt(ref, IslandId.sleepsea).indexed)
            Keepsake(
              k,
              foot: Offset(u * (i == 0 ? 0.36 : 0.53), v.size.height * 0.535),
              height: v.size.height * (i == 0 ? 0.075 : 0.10),
            ),
          // Mossback stands by the old pier (1.9).
          Keepsake(
            'mossback',
            foot: Offset(u * 0.19, v.size.height * 0.545),
            height: v.size.height * 0.085,
          ),
          Positioned(
            left: u * 0.265 - FolkBubble.size / 2,
            top: v.size.height * 0.475 - FolkBubble.size,
            child: const FolkBubble(Folk.mossback),
          ),
          Positioned(
            left: u * 0.578 - LandmarkMedal.size / 2,
            // Never behind the guide's strip on a short screen.
            top:
                math.max(
                  v.size.height * 0.205,
                  MediaQuery.paddingOf(context).top + 150,
                ) -
                LandmarkMedal.size / 2,
            child: const LandmarkMedal(IslandId.sleepsea),
          ),
        ];
      },
    );
  }
}

/// A thing in the scene that can be tapped; it says where it is.
class _Tap extends StatelessWidget {
  const _Tap({
    required this.id,
    required this.label,
    required this.onTap,
    required this.child,
  });

  final String id;
  final String label;
  final ValueChanged<Rect> onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tr(label),
    child: GestureDetector(
      key: Key(id),
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(globalRect(context)),
      child: child,
    ),
  );
}

/// The Bell grows with its upgrades: rivets, a bigger window, twin lamps.
int bellLook(SeaState s) {
  final levels = [
    for (final u in SeaUpgrade.values)
      if (Sleepsea.upgrades[u]!.place == SeaPlace.bell) s.level(u),
  ].fold(0, (a, b) => a + b);
  return levels < 12
      ? 1
      : levels < 32
      ? 2
      : 3;
}

class _Diver extends ConsumerWidget {
  const _Diver({required this.berth, required this.width, required this.onTap});

  final int berth;
  final double width;
  final ValueChanged<Rect> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    // Whole minutes: it changes once a minute, not ten times a second.
    final (out, minutes) = ref.watch(
      gameProvider.select((m) {
        final t = SeaRules.of(m.game!).trips[berth];
        return t == null
            ? (false, 0)
            : (true, (SeaRules.tripLeft(t, c.now).inSeconds / 60).ceil());
      }),
    );
    final word = !out
        ? 'Send'
        : minutes == 0
        ? 'Back!'
        : tr('{0} min', [minutes]);
    return Semantics(
      button: true,
      label: '${Sleepsea.crew[berth].name}: ${tr(word)}',
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('sea-diver-$berth'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(globalRect(context)),
        child: SizedBox(
          width: math.max(48, width * 1.15),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Under way: only the bubbles are left.
              Opacity(
                opacity: out && minutes > 0 ? 0.35 : 1,
                child: SeaPic(
                  out && minutes > 0 ? 'sea_bubble' : 'diver_$berth',
                  width: width,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: word == 'Back!'
                      ? Palette.moonGold
                      : const Color(0xCC2B2060),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: FittedBox(
                  child: Txt(
                    word,
                    style: baloo(
                      14,
                      weight: 700,
                      height: 1.3,
                      color: word == 'Back!' ? Palette.skyTop : Palette.text,
                    ),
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

/// Light from the surface and far fish, behind the town.
class SeaAirPainter extends CustomPainter {
  SeaAirPainter(this.time) : super(repaint: time);

  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    final h = size.height;
    // Rays that lean and breathe.
    for (var i = 0; i < 5; i++) {
      final x = w * (0.02 + i * 0.23) + math.sin(t * 0.23 + i * 1.7) * 18;
      final wide = w * (0.06 + 0.035 * (i % 3));
      final ray = Path()
        ..moveTo(x, -4)
        ..lineTo(x + wide, -4)
        ..lineTo(x + wide * 2.8 - w * 0.10, h * 0.72)
        ..lineTo(x - w * 0.16, h * 0.72)
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFBFF6FF)
                  .withValues(alpha: 0.15 + 0.07 * math.sin(t * 0.55 + i * 2)),
              const Color(0x00BFF6FF),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h * 0.72)),
      );
    }
    // Two small schools cross the bay, far away.
    final p = Paint()..color = const Color(0x7FD8F6FF);
    for (var k = 0; k < 2; k++) {
      final part = (t / (34 + k * 13) + k * 0.45) % 1;
      final right = k.isEven;
      final x0 = w * (right ? part * 1.5 - 0.25 : 1.25 - part * 1.5);
      final y0 = h * (0.17 + k * 0.13) + math.sin(t * 0.4 + k) * 9;
      for (var i = 0; i < 9; i++) {
        final x = x0 + (Seeded.unit(31, i, k) - 0.5) * 78;
        final y =
            y0 +
            (Seeded.unit(32, i, k) - 0.5) * 34 +
            math.sin(t * 2.2 + i) * 1.6;
        final len = 3.2 + Seeded.unit(33, i, k) * 2.4;
        final d = right ? 1.0 : -1.0;
        canvas
          ..drawOval(
            Rect.fromCenter(center: Offset(x, y), width: len * 2, height: len),
            p,
          )
          ..drawPath(
            Path()
              ..moveTo(x - d * len * 0.8, y)
              ..lineTo(x - d * len * 1.8, y - len * 0.55)
              ..lineTo(x - d * len * 1.8, y + len * 0.55)
              ..close(),
            p,
          );
      }
    }
  }

  @override
  bool shouldRepaint(SeaAirPainter old) => old.time != time;
}

/// Bubbles on their way up, and motes that glow over the reef.
class SeaBubblePainter extends CustomPainter {
  SeaBubblePainter(this.time) : super(repaint: time);

  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    final h = size.height;
    final fill = Paint();
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (var i = 0; i < 18; i++) {
      final up =
          (Seeded.unit(9, i, 2) + t * (0.025 + 0.035 * Seeded.unit(9, i, 1))) %
          1;
      final r = 1.6 + 4.2 * Seeded.unit(9, i, 4) * Seeded.unit(9, i, 5);
      final c = Offset(
        Seeded.unit(9, i, 3) * w + math.sin(t * 0.9 + i) * 7 * (0.4 + up),
        h * (1 - up),
      );
      final a = math.min(1, up * 6) * (1 - up);
      canvas
        ..drawCircle(
          c,
          r,
          fill..color = Colors.white.withValues(alpha: 0.10 * a),
        )
        ..drawCircle(
          c,
          r,
          rim..color = const Color(0xFFD6FAFF).withValues(alpha: 0.65 * a),
        )
        ..drawCircle(
          c - Offset(r * 0.35, r * 0.4),
          r * 0.22,
          fill..color = Colors.white.withValues(alpha: 0.9 * a),
        );
    }
    for (var i = 0; i < 14; i++) {
      final a = 0.25 + 0.75 * math.sin(t * 0.8 + i * 1.9).abs();
      final c = Offset(
        Seeded.unit(11, i, 1) * w + math.sin(t * 0.3 + i) * 16,
        h * (0.45 + 0.42 * Seeded.unit(11, i, 2)) + math.cos(t * 0.4 + i) * 10,
      );
      canvas
        ..drawCircle(
          c,
          5,
          fill..color = const Color(0xFF7FF3E4).withValues(alpha: 0.13 * a),
        )
        ..drawCircle(
          c,
          1.5,
          fill..color = const Color(0xFFD9FFF8).withValues(alpha: 0.8 * a),
        );
    }
  }

  @override
  bool shouldRepaint(SeaBubblePainter old) => old.time != time;
}

/// The reef's deepglow, waiting: a tap banks it.
class CollectPill extends ConsumerWidget {
  const CollectPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (amount, share, rate, tender) = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        final cap = SeaRules.tankCap(s);
        return (
          formatNumber(s.tank),
          cap <= 0 ? 0.0 : (s.tank / cap * 100).floorToDouble() / 100,
          SeaRules.glowRate(s),
          s.level(SeaUpgrade.tender) > 0,
        );
      }),
    );
    if (rate <= 0) return const SizedBox.shrink();
    final full = share >= 0.99 && !tender;
    final on = !tender && amount != '0';
    final text = tender
        ? tr('{0} deepglow a second', [formatRate(rate)])
        : full
        ? tr('Full! Collect {0}', [amount])
        : tr('Collect {0}', [amount]);
    return Semantics(
      button: on,
      enabled: on,
      label: tender ? text : tr('{0} deepglow', [text]),
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('sea-collect'),
        behavior: HitTestBehavior.opaque,
        onTap: !on
            ? null
            : () {
                flyToCounter(
                  context,
                  icon: 'cur_deepglow',
                  from: globalRect(context).center,
                );
                ref.read(gameProvider.notifier).collectReef();
              },
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xE62F2468),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: full ? Palette.moonGold : seaTeal.withValues(alpha: 0.8),
              width: full ? 2 : 1,
            ),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              if (!tender)
                Positioned.fill(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: share.clamp(0.0, 1.0),
                    child: ColoredBox(color: seaTeal.withValues(alpha: 0.28)),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const GameIcon('cur_deepglow', size: 22),
                      const SizedBox(width: 6),
                      Txt(text, style: baloo(15, weight: 800).tabular),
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
