import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/seeded.dart';
import '../../../game/engine/sleepsea.dart';
import '../../../game/model/sea_state.dart';
import '../../widgets/common.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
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

/// Where everything stands, for a scene of [size].
class SeaLayout {
  SeaLayout(this.size, int plots)
    : unit = math.min(size.width, size.height * 0.8),
      columns = math.max(
        2,
        math.sqrt(plots * size.width / math.max(1, size.height) * 1.2).round(),
      ),
      _plots = plots;

  final Size size;
  final double unit;
  final int columns;
  final int _plots;

  /// The water's surface and where the reef begins.
  double get surface => size.height * 0.24;
  double get reefTop => size.height * 0.55;

  int get rows => (_plots / columns).ceil();
  double get rowPitch => (size.height - reefTop) / (rows + 0.35);
  double get plotWidth =>
      math.min(size.width / (columns + 0.4) * 0.98, rowPitch * 1.7);

  /// The bottom centre of plot [i]; every other row is shifted.
  Offset plot(int i) {
    final row = i ~/ columns;
    final inRow = math.min(columns, _plots - row * columns);
    final step = size.width / (columns + 0.4);
    final shift = (row.isEven ? -0.12 : 0.12) * step;
    final x = size.width / 2 + ((i % columns) - (inRow - 1) / 2) * step + shift;
    return Offset(x, reefTop + (row + 1) * rowPitch + rowPitch * 0.2);
  }
}

/// The Sleepsea itself: the station on the surface, the Bell on its chain,
/// the divers and the reef with every pearl planted so far.
class SeaScene extends ConsumerStatefulWidget {
  const SeaScene({
    super.key,
    required this.onBell,
    required this.onStation,
    required this.onReef,
  });

  final VoidCallback onBell;
  final VoidCallback onStation;
  final VoidCallback onReef;

  @override
  ConsumerState<SeaScene> createState() => _SeaSceneState();
}

class _SeaSceneState extends ConsumerState<SeaScene>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(
    (d) => _time.value = d.inMicroseconds / 1e6,
  );

  /// Seconds, for everything that sways. Only the painter and the small
  /// moving parts listen, never the whole page.
  final ValueNotifier<double> _time = ValueNotifier(0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still && _ticker.isActive) _ticker.stop();
    if (!still && !_ticker.isActive) unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The tank and the clock change ten times a second; the reef doesn't.
    final (plots, bell, layer, berths) = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        return (
          ReefPlot.of(s).map((p) => p.pic).join(','),
          bellLook(s),
          s.reached,
          s.level(SeaUpgrade.berths),
        );
      }),
    );
    final pics = plots.split(',');
    return LayoutBuilder(
      builder: (context, box) {
        final size = Size(box.maxWidth, box.maxHeight);
        if (size.shortestSide < 40) return const SizedBox.shrink();
        final l = SeaLayout(size, pics.length);
        return ClipRect(
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: ReefPainter(
                      _time,
                      surface: l.surface,
                      deep: Color(Sleepsea.layers[layer].color),
                    ),
                  ),
                ),
              ),
              _at(
                Offset(size.width * 0.96, l.reefTop + l.unit * 0.02),
                l.unit * 0.13,
                const SeaPicBox('sea_kelp'),
              ),
              // The reef, back to front.
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: tr('The reef'),
                  child: GestureDetector(
                    key: const Key('sea-reef'),
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onReef,
                    child: RepaintBoundary(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (var i = 0; i < pics.length; i++)
                            _at(l.plot(i), l.plotWidth, SeaPicBox(pics[i])),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _station(l),
              _bell(l, bell),
              if (berths > 0) _divers(l, berths),
            ],
          ),
        );
      },
    );
  }

  /// [child] with the middle of its bottom edge at [foot].
  Widget _at(Offset foot, double width, Widget child) => Positioned(
    left: foot.dx - width / 2,
    top: foot.dy - width * 1.6,
    width: width,
    height: width * 1.6,
    child: child,
  );

  Widget _station(SeaLayout l) {
    // Its whole tower fits above, its foot stands in the waves.
    final w = math.min(l.unit * 0.40, l.surface / 0.92);
    return Positioned(
      left: l.size.width * 0.02,
      top: l.surface - w * 0.92,
      child: Semantics(
        button: true,
        label: tr('Driftlight Station'),
        child: GestureDetector(
          key: const Key('sea-station'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onStation,
          child: SeaPic('drift_station', width: w),
        ),
      ),
    );
  }

  Widget _bell(SeaLayout l, int look) {
    final h = l.unit * 0.30;
    return Positioned(
      right: l.size.width * 0.08,
      top: l.surface + l.unit * 0.02,
      child: _Sway(
        time: _time,
        phase: 0.4,
        child: Semantics(
          button: true,
          label: tr('Nautilus Bell'),
          child: GestureDetector(
            key: const Key('sea-bell'),
            behavior: HitTestBehavior.opaque,
            onTap: widget.onBell,
            child: IslandPic('nautilus_bell_$look', height: h),
          ),
        ),
      ),
    );
  }

  Widget _divers(SeaLayout l, int berths) {
    final w = l.unit * 0.13;
    return Positioned(
      left: l.size.width * 0.03,
      top: l.surface + l.unit * 0.11,
      child: Row(
        children: [
          for (var i = 0; i < berths; i++)
            _Sway(
              time: _time,
              phase: 1.1 * i,
              child: _Diver(berth: i, width: w, onTap: widget.onStation),
            ),
        ],
      ),
    );
  }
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

/// Stretches a [SeaPic] over the box it is given.
class SeaPicBox extends StatelessWidget {
  const SeaPicBox(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => Align(
      alignment: Alignment.bottomCenter,
      child: SeaPic(name, width: box.maxWidth),
    ),
  );
}

class _Diver extends ConsumerWidget {
  const _Diver({required this.berth, required this.width, required this.onTap});

  final int berth;
  final double width;
  final VoidCallback onTap;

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
        onTap: onTap,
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
                      : const Color(0xCC17143E),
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

/// Bobs [child] gently in the water.
class _Sway extends StatelessWidget {
  const _Sway({required this.time, required this.phase, required this.child});

  final ValueNotifier<double> time;
  final double phase;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: time,
    child: RepaintBoundary(child: child),
    builder: (_, t, child) => Transform.translate(
      offset: Offset(
        math.sin(t * 0.8 + phase) * 4,
        math.sin(t * 1.2 + phase * 2) * 5,
      ),
      child: child,
    ),
  );
}

/// The water: a starry strip of night above, light rays, bubbles and the
/// sand the reef grows on.
class ReefPainter extends CustomPainter {
  ReefPainter(this.time, {required this.surface, required this.deep})
    : super(repaint: time);

  final ValueNotifier<double> time;
  final double surface;

  /// The colour of the deepest layer reached.
  final Color deep;

  static const Color _top = Color(0xFF2F8FB8);

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final w = size.width;
    final h = size.height;
    // Night above the waves.
    final p = Paint();
    for (var i = 0; i < 18; i++) {
      final a = 0.4 + 0.4 * math.sin(t * 1.3 + i * 1.7);
      p.color = Palette.windowGlow.withValues(alpha: a);
      canvas.drawCircle(
        Offset(
          Seeded.unit(16, i, 1) * w,
          Seeded.unit(16, i, 2) * surface * 0.9,
        ),
        1.1 + Seeded.unit(16, i, 3),
        p,
      );
    }
    final water = Path()..moveTo(0, surface);
    // Counted in steps: adding up w / 24 can stop one short of the edge.
    for (var i = 0; i <= 24; i++) {
      final x = w * i / 24;
      water.lineTo(x, surface + math.sin(x / w * 14 + t * 1.1) * 3);
    }
    water
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      water,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _top,
            Color.lerp(_top, deep, 0.75)!,
            Color.lerp(deep, Palette.skyTop, 0.35)!,
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromLTRB(0, surface, w, h)),
    );
    // A rectangle, not the wavy line: a clip that changes shape on every
    // frame is slow, and crashed emulators (QA finding 66).
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, surface, w, h));
    // Rays that lean and breathe.
    for (var i = 0; i < 4; i++) {
      final x = w * (0.12 + i * 0.26) + math.sin(t * 0.25 + i) * 14;
      final wide = w * (0.07 + 0.03 * i % 2);
      final ray = Path()
        ..moveTo(x, surface)
        ..lineTo(x + wide, surface)
        ..lineTo(x + wide * 2.6 - w * 0.12, h * 0.85)
        ..lineTo(x - w * 0.14, h * 0.85)
        ..close();
      canvas.drawPath(
        ray,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(
                alpha: 0.09 + 0.04 * math.sin(t * 0.6 + i * 2),
              ),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTRB(0, surface, w, h * 0.85)),
      );
    }
    // The sand, in two soft hills.
    for (final (y, c) in [
      (0.53, Color.lerp(deep, const Color(0xFF6E7FC8), 0.45)!),
      (0.69, Color.lerp(deep, const Color(0xFF8C97DA), 0.5)!),
    ]) {
      final hill = Path()..moveTo(0, h * (y + 0.03));
      hill
        ..quadraticBezierTo(w * 0.3, h * (y - 0.03), w * 0.6, h * (y + 0.02))
        ..quadraticBezierTo(w * 0.85, h * (y + 0.05), w, h * y)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(hill, Paint()..color = c.withValues(alpha: 0.75));
    }
    // Bubbles.
    for (var i = 0; i < 16; i++) {
      final speed = 0.03 + 0.04 * Seeded.unit(9, i, 1);
      final up = (Seeded.unit(9, i, 2) + t * speed) % 1;
      final y = h - up * (h - surface);
      final x = Seeded.unit(9, i, 3) * w + math.sin(t + i) * 6 * (0.5 + up);
      canvas.drawCircle(
        Offset(x, y),
        1.5 + 3 * Seeded.unit(9, i, 4),
        p..color = Colors.white.withValues(alpha: 0.28 * (1 - up) + 0.06),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ReefPainter old) =>
      old.surface != surface || old.deep != deep;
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
        onTap: on ? ref.read(gameProvider.notifier).collectReef : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xE61B1842),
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
