import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../town/town_art.dart';
import '../town/town_fx.dart';
import '../town/town_painter.dart';
import '../town/town_world.dart';
import 'common.dart';

/// The living town: every workshop on the map, townsfolk at work, and a
/// visible change for every purchase. Tapping a workshop spins its loom;
/// tapping the next plot buys it when you can afford it.
class TownScene extends ConsumerStatefulWidget {
  const TownScene({super.key, this.animate = true});

  /// Off in widget tests so frames settle; changes still show, frozen.
  final bool animate;

  @override
  ConsumerState<TownScene> createState() => TownSceneState();
}

class TownSceneState extends ConsumerState<TownScene>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  final ValueNotifier<double> _clock = ValueNotifier(0);
  final List<TownFx> _fx = [];
  double _resumeAt = 0;
  TownArt? _art;

  /// Shows [art], holding it so a later bake can't free it under us.
  void _show(TownArt? art) {
    if (identical(art, _art)) return;
    _art?.release(this);
    _art = art?..hold(this);
  }

  /// Effects currently showing, for tests.
  @visibleForTesting
  List<TownFx> get effects => List.unmodifiable(_fx);

  /// Whether the town is animating, for tests.
  @visibleForTesting
  bool get ticking => _ticker?.isActive ?? false;

  /// The scene clock in seconds, for tests.
  @visibleForTesting
  double get clock => _clock.value;

  bool get _motion => !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void initState() {
    super.initState();
    final current = TownArt.current;
    if (current != null && !current.isDisposed) _show(current);
    if (widget.animate) {
      _ticker = createTicker((elapsed) {
        // A restarted ticker counts from zero again; carry on from where
        // the town stopped.
        final t = _resumeAt + elapsed.inMicroseconds / 1e6;
        // ~30 fps keeps the town smooth and is kind to batteries.
        if (t - _clock.value < 1 / 30) return;
        _clock.value = t;
        if (_fx.isNotEmpty && !_fx.any((f) => f.aliveAt(t))) {
          setState(_fx.clear);
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // With "remove animations" on, the town holds still and asks for no
    // frames at all; it still repaints when the game changes.
    final ticker = _ticker;
    if (ticker == null) return;
    if (_motion && !ticker.isActive) {
      _resumeAt = _clock.value;
      ticker.start();
    } else if (!_motion && ticker.isActive) {
      ticker.stop();
    }
  }

  @override
  void dispose() {
    _art?.release(this);
    _ticker?.dispose();
    _clock.dispose();
    super.dispose();
  }

  /// Bakes the town art at this screen's resolution, once.
  void _ensureArt(Size size, double dpr, int town) {
    final want = TownWorld.camera(size, dpr).scale * dpr;
    final have = _art;
    if (have != null &&
        have.town == town &&
        have.scale >= want.clamp(2.0, 6.0).ceilToDouble()) {
      return;
    }
    TownArt.bake(want, town: town).then((art) {
      // A bake for a town we have since left is not shown.
      if (!mounted ||
          art == _art ||
          art.isDisposed ||
          art.town != ref.read(gameProvider).game!.town) {
        return;
      }
      setState(() => _show(art));
    });
  }

  void _onLooms(List<LoomState>? prev, List<LoomState> next) {
    if (prev == null || !_motion) return;
    final added = TownFx.diff(prev, next, _clock.value);
    if (added.isEmpty) return;
    setState(() {
      _fx.removeWhere((f) => !f.aliveAt(_clock.value));
      _fx.addAll(added);
    });
  }

  void _onTap(TapUpDetails d, Size size) {
    final g = ref.read(gameProvider).game!;
    final cam = TownWorld.camera(size, MediaQuery.devicePixelRatioOf(context));
    final i = TownWorld.hitTest(cam.toWorld(d.localPosition), g);
    if (i == null) return;
    final c = ref.read(gameProvider.notifier);
    if (g.looms[i].owned) {
      if (!g.looms[i].hasHelper && !g.looms[i].running && _motion) {
        setState(() => _fx.add(TownFx(FxKind.tap, i, _clock.value)));
      }
      c.tapLoom(i);
    } else if (i == TownWorld.nextPlot(g) && Engine.canBuy(g, i, BuyMode.x1)) {
      c.buyLoom(i, mode: BuyMode.x1);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(gameProvider.select((m) => m.game!.looms), _onLooms);
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final levels = g.looms.fold<int>(0, (n, l) => n + l.level);
    final owned = g.looms.where((l) => l.owned).length;
    // Cottage lights come on as the town grows.
    final lit = math.min(1.0, 0.1 + levels / (g.looms.length * 60));
    final boosted = Engine.isBoosted(g, c.now);
    final next = TownWorld.nextPlot(g);
    final snapshot = TownSnapshot(
      game: g,
      boosted: boosted,
      aurora: Engine.hasAurora(g),
      litFraction: lit,
      affordableNext: next != null && Engine.canBuy(g, next, BuyMode.x1),
      fx: List.of(_fx),
      tide: Engine.tide(g, c.now),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final dpr = MediaQuery.devicePixelRatioOf(context);
        _ensureArt(size, dpr, g.town);
        return Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: 'The sleeping town, $owned of 8 dream looms working',
                child: GestureDetector(
                  key: const Key('town-map'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTap(d, size),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: TownPainter(
                        snapshot: snapshot,
                        clock: _clock,
                        art: _art,
                        dpr: dpr,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (g.nightmareVisible)
              ValueListenableBuilder<double>(
                valueListenable: _clock,
                builder: (context, t, _) => _Nightmare(
                  key: const Key('nightmare'),
                  area: size,
                  time: t,
                  lifeLeft: g.nightmareLeft,
                  onTap: c.tapNightmare,
                ),
              ),
            if (boosted)
              Positioned(
                left: 10,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.moonGold.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '2x BOOST',
                    style: baloo(12, weight: 800, color: Palette.skyTop),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Nightmare extends StatelessWidget {
  const _Nightmare({
    super.key,
    required this.area,
    required this.time,
    required this.lifeLeft,
    required this.onTap,
  });

  final Size area;
  final double time;
  final double lifeLeft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const size = 56.0;
    // Drifts across the sky and wobbles; fades out in its last seconds.
    final progress = 1 - lifeLeft / Balance.nightmareLifetimeSeconds;
    final x = (area.width - size - 16) * (0.1 + 0.8 * progress);
    final y = math.min(area.height * 0.12, 40.0) + math.sin(time * 2) * 8;
    final opacity = lifeLeft < 3 ? (lifeLeft / 3).clamp(0.0, 1.0) : 1.0;
    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: opacity,
        child: Transform.rotate(
          angle: math.sin(time * 3) * 0.12,
          child: Semantics(
            button: true,
            label: 'Nightmare. Tap to chase it away',
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: GameIcon('nightmare', size: size),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
