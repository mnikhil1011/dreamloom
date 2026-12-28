import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../home/mission_slot.dart';
import 'banners.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/towns.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import 'common.dart';
import 'star_flights.dart';
import '../home/home_controller.dart';
import '../../ui/widgets/txt.dart';
import 'offer_strip.dart';

/// Layers drawn over the town (never inside it): the lucid bubble, the
/// lucid chip, Harbour's tide gauge and the reveal pop-ups. On the other
/// tabs ([town] false) only the pop-ups show.
class HomeOverlay extends ConsumerWidget {
  const HomeOverlay({super.key, required this.home, this.town = true});

  final HomeController home;
  final bool town;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final lucidVisible = town && Engine.lucidVisible(g, now);
    final lucidActive = town && Engine.lucidActive(g, now);
    // Not over Welcome back's buttons.
    final tides =
        town &&
        g.townDef.twist == TownTwist.tides &&
        ref.watch(gameProvider.select((m) => m.welcomeBack == null));
    // The dock floats over the lower edge.
    final dock = MediaQuery.paddingOf(context).bottom;
    return Stack(
      children: [
        if (lucidVisible)
          Positioned.fill(bottom: dock, child: const LucidBubble()),
        if (lucidActive)
          Positioned(
            left: 84,
            top: 64,
            child: IgnorePointer(
              child: _Chip(
                key: const Key('lucid-chip'),
                color: Palette.aurora[2],
                text: tr('x{0} LUCID {1}', [
                  LucidMoments.multiplierValue(g).round(),
                  formatDuration(LucidMoments.remaining(g, now)),
                ]),
              ),
            ),
          ),
        if (tides)
          Positioned(
            left: 8,
            bottom: 8 + OfferButtons.reach + dock,
            // Nor over an open station card.
            child: ListenableBuilder(
              listenable: home,
              builder: (_, _) => home.selected == null
                  ? const TideGauge()
                  : const SizedBox.shrink(),
            ),
          ),
        // The mission, or what can be taken for an ad, just above the dock;
        // never over an open station card.
        if (town)
          Positioned(
            left: 0,
            right: 0,
            bottom: 4 + dock,
            child: ListenableBuilder(
              listenable: home,
              builder: (_, _) => home.selected == null
                  ? MissionSlot(home: home)
                  : const SizedBox.shrink(),
            ),
          ),
        // All the news under the bars, one at a time.
        const Positioned(
          left: 12,
          right: 12,
          top: 6,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1,
            child: NewsBanner(),
          ),
        ),
        const Positioned.fill(child: StarFlights()),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(10),
      boxShadow: [
        BoxShadow(color: color.withValues(alpha: 0.5), blurRadius: 8),
      ],
    ),
    child: Txt(
      text,
      maxLines: 1,
      style: baloo(14, weight: 800, color: Palette.skyTop),
    ),
  );
}

/// The lucid moment: a glowing bubble that drifts in the sky. Tap it for
/// x7 income. Holds still (and still works) with reduced motion.
class LucidBubble extends ConsumerStatefulWidget {
  const LucidBubble({super.key});

  @override
  ConsumerState<LucidBubble> createState() => _LucidBubbleState();
}

class _LucidBubbleState extends ConsumerState<LucidBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const size = 64.0;
      return AnimatedBuilder(
        animation: _float,
        builder: (context, child) {
          final t = _float.value * 2 * math.pi;
          final x = box.maxWidth * 0.62 + math.sin(t) * 10 - size / 2;
          final y =
              math.min(box.maxHeight * 0.32, 90.0) +
              math.cos(t * 2) * 6 -
              size / 2;
          return Stack(
            children: [
              Positioned(
                left: x.clamp(0.0, math.max(0.0, box.maxWidth - size)),
                top: y.clamp(0.0, math.max(0.0, box.maxHeight - size)),
                child: child!,
              ),
            ],
          );
        },
        child: Semantics(
          button: true,
          label: tr('Lucid moment. Tap for seven times the income'),
          child: GestureDetector(
            key: const Key('lucid-bubble'),
            behavior: HitTestBehavior.opaque,
            onTap: ref.read(gameProvider.notifier).tapLucid,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white,
                    Palette.aurora[2].withValues(alpha: 0.85),
                    Palette.aurora[1].withValues(alpha: 0.2),
                  ],
                  stops: const [0, 0.55, 1],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Palette.aurora[2].withValues(alpha: 0.7),
                    blurRadius: 22,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Txt(
                  'x${LucidMoments.multiplierValue(ref.read(gameProvider).game!).round()}',
                  style: baloo(18, weight: 800, color: Palette.skyTop),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Harbour City: the tide multiplier on a small gauge, and the high-tide
/// bonus when it can be collected.
class TideGauge extends ConsumerWidget {
  const TideGauge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final tide = Engine.tide(g, now);
    final high = Engine.highTideAvailable(g, now);
    final level = ((tide - Towns.tideMin) / (Towns.tideMax - Towns.tideMin))
        .clamp(0.0, 1.0);
    return Container(
      key: const Key('tide-gauge'),
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      decoration: BoxDecoration(
        color: Palette.card.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: high ? Palette.moonGold : const Color(0x339FD8FF),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.waves_rounded, size: 16, color: Color(0xFF9FD8FF)),
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Txt(
                tr('Tide x{0}', [tide.toStringAsFixed(2)]),
                key: const Key('tide-value'),
                style: baloo(14, weight: 800),
              ),
              SizedBox(
                width: 64,
                child: SoftBar(
                  value: level,
                  height: 4,
                  color: high ? Palette.moonGold : const Color(0xFF9FD8FF),
                ),
              ),
            ],
          ),
          if (high) ...[
            const SizedBox(width: 6),
            PopButton(
              key: const Key('high-tide-collect'),
              minWidth: 64,
              semanticLabel: 'Collect the high tide bonus',
              onPressed: c.collectHighTide,
              child: const Txt('Collect'),
            ),
          ] else
            const SizedBox(width: 4),
        ],
      ),
    );
  }
}
