import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../home/flow_strip.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/nights.dart';
import '../../game/engine/engine.dart';
import '../home/calm.dart';
import '../home/home_controller.dart';
import '../widgets/town_dock.dart';
import '../widgets/txt.dart';
import 'night_look.dart';
import 'night_sheet.dart';

/// A special night over the town: its air and the lights to catch. Nothing at all on other days or while
/// the first steps are learned. The home screen shows it with the town.
class NightLayer extends ConsumerWidget {
  const NightLayer({super.key, required this.home});

  final HomeController home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final run = ref.watch(
      gameProvider.select((m) {
        final g = m.game;
        if (g == null || Calm.learning(g)) return null;
        return NightRules.running(g, c.now)?.def;
      }),
    );
    if (run == null) return const SizedBox.shrink();
    return _Night(key: ValueKey(run.id), def: run, home: home);
  }
}

class _Night extends ConsumerStatefulWidget {
  const _Night({super.key, required this.def, required this.home});

  final NightDef def;
  final HomeController home;

  @override
  ConsumerState<_Night> createState() => _NightState();
}

class _NightState extends ConsumerState<_Night> {
  /// Fifteen pictures a second are plenty for things that drift, and leave
  /// the phone to the town.
  static const Duration _frame = Duration(milliseconds: 66);

  final ValueNotifier<double> _time = ValueNotifier(0);
  Timer? _timer;
  bool _still = false;

  /// Lights just caught: where, and when.
  final List<(int, Offset)> _pops = [];
  int _popId = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final on = !_still && TickerMode.valuesOf(context).enabled;
    if (!on) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(
        _frame,
        (_) => _time.value += _frame.inMilliseconds / 1000,
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _time.dispose();
    super.dispose();
  }

  void _catch(Offset at) {
    if (!ref.read(gameProvider.notifier).catchLight()) return;
    setState(() {
      _pops.add((_popId++, at));
      if (_pops.length > 12) _pops.removeAt(0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.read(gameProvider.notifier);
    final (:lights, :caught) = ref.watch(
      gameProvider.select((m) {
        final g = m.game!;
        return (
          lights: m.welcomeBack == null ? NightRules.lights(g, c.now) : 0,
          caught: g.nights.caught,
        );
      }),
    );
    final style = NightStyle.of(widget.def.look);
    final top = MediaQuery.paddingOf(context).top + FlowStrip.hud;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                key: const Key('night-air'),
                painter: NightAir(
                  look: widget.def.look,
                  time: _time,
                  garlandTop: top,
                  still: _still,
                ),
              ),
            ),
          ),
        ),
        // Not over an open card: its buttons come first.
        Positioned.fill(
          child: ListenableBuilder(
            listenable: widget.home,
            builder: (context, _) => widget.home.selected != null
                ? const SizedBox.shrink()
                : LayoutBuilder(
                    builder: (context, box) => Stack(
                      children: [
                        for (var i = 0; i < math.min(lights, 5); i++)
                          _light(caught + i, box.biggest, top, style),
                        for (final (id, at) in _pops)
                          _Pop(
                            key: ValueKey('pop-$id'),
                            at: at,
                            color: style.accent,
                            still: _still,
                            done: () => setState(
                              () => _pops.removeWhere((p) => p.$1 == id),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  static const double _size = 64;

  /// Light number [n] of the night has its own place, clear of the bars
  /// above, the icons at the sides and the mission below.
  Widget _light(int n, Size box, double top, NightStyle style) {
    double u(int k) {
      final v = math.sin(n * 91.7 + k * 47.3) * 9631.37;
      return v - v.floorToDouble();
    }

    final from = top + 56;
    final to = math.max(from, box.height - _size - 260);
    const side = RoundButton.width + 8;
    final x = side + math.max(0, box.width - _size - 2 * side) * u(1);
    final y = from + (to - from) * u(2);
    return AnimatedBuilder(
      key: ValueKey('light-$n'),
      animation: _time,
      builder: (context, child) => Positioned(
        left: x + math.sin(_time.value * 1.1 + n) * 9,
        top: y + math.cos(_time.value * 1.5 + n) * 7,
        child: child!,
      ),
      child: Semantics(
        button: true,
        label: tr('Catch the {0}', [tr(widget.def.light)]),
        child: GestureDetector(
          key: Key('night-light-$n'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _catch(Offset(x + _size / 2, y + _size / 2)),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: _still ? 1 : 0, end: 1),
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutBack,
            builder: (context, v, child) =>
                Transform.scale(scale: v, child: child),
            child: SizedBox.square(
              dimension: _size,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: style.accent.withValues(alpha: 0.22),
                  border: Border.all(
                    color: style.accent.withValues(alpha: 0.75),
                    width: 2,
                  ),
                ),
                child: Center(child: NightGlyph(widget.def.look, size: 46)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "+1" where a light was caught.
class _Pop extends StatelessWidget {
  const _Pop({
    super.key,
    required this.at,
    required this.color,
    required this.still,
    required this.done,
  });

  final Offset at;
  final Color color;
  final bool still;
  final VoidCallback done;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 700),
    onEnd: done,
    builder: (context, v, child) => Positioned(
      left: at.dx - 20,
      top: at.dy - 20 - (still ? 0 : 44 * v),
      child: IgnorePointer(
        child: Opacity(opacity: 1 - v, child: child),
      ),
    ),
    child: Txt('+1', style: baloo(26, weight: 800, color: color)),
  );
}

/// The night's own button at the side: its shape in a ring that fills
/// towards the next treat.
class NightIcon extends ConsumerWidget {
  const NightIcon({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final def = NightRules.running(g, c.now)?.def;
    if (def == null) return const SizedBox.shrink();
    final t = NightRules.next(g, c.now);
    final (caught, next, ready) = (
      g.nights.caught,
      t?.$1.at ?? 0,
      t?.$2 ?? false,
    );
    return RoundButton(
      key: const Key('night-button'),
      textKey: const Key('night-count'),
      label: ready
          ? 'Open!'
          : next == 0
          ? 'Tonight'
          : '$caught/$next',
      say: ready ? tr('{0}: a treat is waiting', [tr(def.name)]) : tr(def.name),
      icon: NightGlyph(def.look, size: 28),
      edge: NightStyle.of(def.look).accent,
      ring: ready || next == 0 ? 1 : caught / next,
      dot: ready,
      onTap: () => unawaited(NightSheet.open(context)),
    );
  }
}
