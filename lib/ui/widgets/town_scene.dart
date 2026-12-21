import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/engine/engine.dart';
import '../painters/town_painter.dart';
import 'common.dart';

/// The night skyline in the top third of the screen. Windows light up as
/// looms are bought, wisps drift to the workshop and nightmares float in.
class TownScene extends ConsumerStatefulWidget {
  const TownScene({super.key, this.animate = true});

  /// Off in widget tests so frames settle.
  final bool animate;

  @override
  ConsumerState<TownScene> createState() => _TownSceneState();
}

class _TownSceneState extends ConsumerState<TownScene>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;
  double _time = 0;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _ticker = createTicker((elapsed) {
        // Repaint at ~30 fps; the scene is slow and gentle.
        final t = elapsed.inMilliseconds / 1000;
        if (t - _time >= 1 / 30) setState(() => _time = t);
      })..start();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = ref.watch(gameProvider);
    final g = model.game!;
    final c = ref.read(gameProvider.notifier);
    final levels = g.looms.fold<int>(0, (n, l) => n + l.level);
    final owned = g.looms.where((l) => l.owned).length;
    // Lights grow with total levels; a full town around 8 x 100 levels.
    final lit = math.min(1.0, 0.06 + levels / (Balance.looms.length * 100));
    final boosted = Engine.isBoosted(g, c.now);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        return Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: 'The sleeping town, $owned of 8 dream looms working',
                child: CustomPaint(
                  painter: TownPainter(
                    time: _time,
                    litFraction: lit,
                    wisps: owned * 2,
                    aurora: Engine.hasAurora(g),
                    boosted: boosted,
                  ),
                ),
              ),
            ),
            if (g.nightmareVisible)
              _Nightmare(
                key: const Key('nightmare'),
                area: size,
                time: _time,
                lifeLeft: g.nightmareLeft,
                onTap: c.tapNightmare,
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
    const size = 64.0;
    // Drifts across the sky and wobbles; fades out in its last seconds.
    final progress = 1 - lifeLeft / Balance.nightmareLifetimeSeconds;
    final x = (area.width - size) * (0.1 + 0.8 * progress);
    final y = area.height * 0.25 + math.sin(time * 2) * 10;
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
