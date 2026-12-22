import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/towns.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../screens/collections_sheet.dart';
import 'common.dart';
import 'content_widgets.dart';

/// Layers drawn over the town (never inside it): the lucid bubble, the
/// lucid chip, Harbour's tide gauge and the reveal pop-ups.
class HomeOverlay extends ConsumerWidget {
  const HomeOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final lucidVisible = Engine.lucidVisible(g, now);
    final lucidActive = Engine.lucidActive(g, now);
    final tides = g.townDef.twist == TownTwist.tides;
    return Stack(
      children: [
        if (lucidVisible) const Positioned.fill(child: LucidBubble()),
        if (lucidActive)
          Positioned(
            right: 10,
            top: 8,
            child: IgnorePointer(
              child: _Chip(
                key: const Key('lucid-chip'),
                color: Palette.aurora[2],
                text:
                    'x${LucidMoments.multiplierValue(g).round()} LUCID ${formatDuration(LucidMoments.remaining(g, now))}',
              ),
            ),
          ),
        if (tides) const Positioned(left: 8, bottom: 8, child: TideGauge()),
        const Positioned(
          left: 12,
          right: 12,
          top: 34,
          child: Center(child: RevealToast()),
        ),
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
    child: Text(
      text,
      maxLines: 1,
      style: baloo(12, weight: 800, color: Palette.skyTop),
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
          label: 'Lucid moment. Tap for seven times the income',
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
                child: Text(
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
              Text(
                'Tide x${tide.toStringAsFixed(2)}',
                key: const Key('tide-value'),
                style: baloo(11, weight: 800),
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
              child: const Text('Collect'),
            ),
          ] else
            const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Shows the oldest reveal for a few seconds, then the next.
class RevealToast extends ConsumerStatefulWidget {
  const RevealToast({super.key});

  static const Duration showFor = Duration(milliseconds: 3200);

  @override
  ConsumerState<RevealToast> createState() => _RevealToastState();
}

class _RevealToastState extends ConsumerState<RevealToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _life = AnimationController(
    vsync: this,
    duration: RevealToast.showFor,
  )..addStatusListener(_onStatus);
  int? _showing;

  /// Times the toast when animations are off: an AnimationController
  /// would run 20x faster then (the toast flashed for 0.16 s) and would
  /// still tick every frame.
  Timer? _timer;

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed) _done();
  }

  void _done() {
    if (!mounted) return;
    _showing = null;
    ref.read(gameProvider.notifier).dismissReveal();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reveals = ref.watch(gameProvider.select((m) => m.reveals));
    if (reveals.isEmpty) return const SizedBox.shrink();
    final r = reveals.first;
    final motion = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (_showing != r.serial) {
      _showing = r.serial;
      _timer?.cancel();
      if (motion) {
        // Started after this frame: starting it during build would
        // rebuild the animated child mid-build.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _showing == r.serial) _life.forward(from: 0);
        });
      } else {
        _life.value = 0;
        _timer = Timer(RevealToast.showFor, _done);
      }
    }
    final color = r.rarity != null
        ? rarityColor(r.rarity!)
        : switch (r.kind) {
            RevealKind.dream => Palette.aurora[2],
            RevealKind.duplicate => Palette.textDim,
            _ => Palette.moonGold,
          };
    final Widget icon = switch (r.kind) {
      RevealKind.card => Container(
        width: 40,
        height: 40,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color(r.color ?? 0xFFFFFFFF).withValues(alpha: 0.35),
          border: Border.all(color: color, width: 2),
        ),
        child: GameIcon(r.icon ?? '', size: 26),
      ),
      RevealKind.dream || RevealKind.duplicate => DreamOrb(
        color: color,
        found: true,
        size: 40,
        seed: r.serial,
      ),
      RevealKind.goal => Icon(Icons.flag_rounded, color: color, size: 32),
    };
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _life,
        builder: (context, child) {
          final t = _life.value;
          final o = motion
              ? (t < 0.1 ? t / 0.1 : (t > 0.85 ? (1 - t) / 0.15 : 1.0))
              : 1.0;
          final s = motion
              ? 0.9 + 0.1 * Curves.easeOutBack.transform(math.min(1, t * 6))
              : 1.0;
          return Opacity(
            opacity: o.clamp(0.0, 1.0),
            child: Transform.scale(scale: s, child: child),
          );
        },
        child: Container(
          key: Key('reveal-${r.kind.name}'),
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
          decoration: BoxDecoration(
            color: Palette.card.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color, width: 2),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 18),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: baloo(14, weight: 800, color: color),
                    ),
                    Text(
                      r.detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: baloo(12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
