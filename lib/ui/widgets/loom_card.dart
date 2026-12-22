import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import 'common.dart';
import 'pulse.dart';

/// One loom on the Town tab: icon, name, level, milestone progress,
/// income, cycle bar and Buy button. Locked looms show their unlock cost.
///
/// Feedback for the first minutes: the icon squishes when tapped, a
/// "+amount" floats up when the loom pays out, a milestone pops a
/// "Faster!" label, and a newly unlocked loom pops in. All of it is
/// skipped when the phone asks for reduced motion.
class LoomCard extends ConsumerStatefulWidget {
  const LoomCard({super.key, required this.index});

  final int index;

  /// How often a helper-run loom shows its earnings, so fast looms don't
  /// flood the screen.
  static const helperFloatEvery = Duration(milliseconds: 1500);

  /// Shortest gap between two floats on one card.
  static const minFloatGap = Duration(milliseconds: 350);

  @override
  ConsumerState<LoomCard> createState() => _LoomCardState();
}

class _Float {
  _Float(this.text, this.big, this.controller);

  final String text;
  final bool big;
  final AnimationController controller;
}

class _LoomCardState extends ConsumerState<LoomCard>
    with TickerProviderStateMixin {
  late final AnimationController _squish = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );
  final List<_Float> _floats = [];
  DateTime? _lastFloat;
  DateTime? _helperSince;

  int get index => widget.index;

  /// The game clock, read fresh each time (never cached from a parent).
  DateTime get now => ref.read(gameProvider.notifier).now;

  bool get _motion => !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void dispose() {
    _squish.dispose();
    _pop.dispose();
    for (final f in _floats) {
      f.controller.dispose();
    }
    super.dispose();
  }

  void _spawn(String text, {bool big = false}) {
    if (!mounted || !_motion) return;
    final c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: big ? 1300 : 900),
    );
    final f = _Float(text, big, c);
    c.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _floats.remove(f));
        c.dispose();
      }
    });
    setState(() => _floats.add(f));
    c.forward();
  }

  /// Compares the loom before and after a change and plays the matching
  /// feedback.
  void _onLoomChanged(LoomState? before, LoomState after) {
    if (before == null) return;
    final g = ref.read(gameProvider).game!;
    final def = Engine.loomDef(g, index);
    String fmt(double v) => Economy.format(v, g);
    final boosted = Engine.isBoosted(g, now);

    if (!before.owned && after.owned) {
      if (_motion) _pop.forward(from: 0);
      return;
    }
    if (Economy.previousMilestone(after.level) !=
        Economy.previousMilestone(before.level)) {
      final was = Economy.milestoneEffect(def, before.level);
      final is_ = Economy.milestoneEffect(def, after.level);
      _spawn(
        is_.cycle < was.cycle
            ? 'Faster!'
            : 'Output x${(is_.multiplier / was.multiplier).round()}!',
        big: true,
      );
    }
    final last = _lastFloat;
    final gapOk = last == null || now.difference(last) >= LoomCard.minFloatGap;
    if (!after.hasHelper && before.running && !after.running) {
      // A manual spin paid out.
      if (gapOk) {
        _lastFloat = now;
        _spawn('+${fmt(Economy.payoutPerCycle(g, index, boosted: boosted))}');
      }
    } else if (after.hasHelper) {
      final since = _helperSince ??= now;
      final elapsed = now.difference(since);
      if (elapsed >= LoomCard.helperFloatEvery && gapOk) {
        _helperSince = now;
        _lastFloat = now;
        final rate = Economy.loomRate(g, index, boosted: boosted);
        _spawn('+${fmt(rate * elapsed.inMilliseconds / 1000)}');
      }
    }
  }

  void _tap() {
    if (_motion) _squish.forward(from: 0);
    ref.read(gameProvider.notifier).tapLoom(index);
  }

  Widget _withFloats(Widget icon) => Stack(
    clipBehavior: Clip.none,
    alignment: Alignment.center,
    children: [
      AnimatedBuilder(
        animation: _squish,
        builder: (context, child) => Transform.scale(
          scale: 1 - 0.14 * math.sin(math.pi * _squish.value),
          child: child,
        ),
        child: icon,
      ),
      for (final f in _floats)
        Positioned(
          top: -6,
          left: -40,
          right: -40,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: f.controller,
              builder: (context, _) {
                final t = Curves.easeOut.transform(f.controller.value);
                return Transform.translate(
                  offset: Offset(0, -34 * t),
                  child: Opacity(
                    opacity: (1 - f.controller.value).clamp(0.0, 1.0),
                    child: Text(
                      f.text,
                      key: const Key('payout-float'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style:
                          baloo(
                            f.big ? 16 : 14,
                            weight: 800,
                            color: f.big
                                ? Palette.windowGlow
                                : Palette.moonGold,
                          ).copyWith(
                            shadows: const [
                              Shadow(color: Color(0xAA000000), blurRadius: 4),
                            ],
                          ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    ref.listen<LoomState>(
      gameProvider.select((m) => m.game!.looms[index]),
      _onLoomChanged,
    );
    return AnimatedBuilder(
      animation: _pop,
      builder: (context, child) => Transform.scale(
        scale: 0.85 + 0.15 * Curves.easeOutBack.transform(_pop.value),
        child: child,
      ),
      child: _card(context),
    );
  }

  Widget _card(BuildContext context) {
    final model = ref.watch(gameProvider);
    final g = model.game!;
    final def = Engine.loomDef(g, index);
    final loom = g.looms[index];
    final color = Color(def.color);
    final controller = ref.read(gameProvider.notifier);
    final mode = model.buyMode;
    final count = Engine.levelsFor(g, index, mode);
    final cost = Engine.costFor(g, index, mode);
    final affordable = Engine.canBuy(g, index, mode);
    String fmt(double v) => Economy.format(v, g);

    if (!loom.owned) {
      // Show only the next locked loom in full; later ones stay hidden.
      final previousOwned = index == 0 || g.looms[index - 1].owned;
      return Opacity(
        opacity: previousOwned ? 1 : 0.45,
        child: GlowCard(
          key: Key('loom-$index'),
          color: Palette.locked,
          child: Row(
            children: [
              Opacity(
                opacity: 0.5,
                child: _IconDisc(color: color, icon: def.icon, size: 52),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      previousOwned ? def.name : 'Locked dream',
                      style: baloo(16, weight: 700, color: Palette.textDim),
                    ),
                    Text(
                      'Unlock for ${fmt(def.baseCost)}',
                      style: baloo(12, color: Palette.textDim),
                    ),
                  ],
                ),
              ),
              PopButton(
                key: Key('buy-$index'),
                semanticLabel: 'Unlock ${def.name}',
                onPressed: previousOwned && g.dreamlight >= def.baseCost
                    ? () => controller.buyLoom(index, mode: BuyMode.x1)
                    : null,
                child: Text('Unlock\n${fmt(def.baseCost)}'),
              ),
            ],
          ),
        ),
      );
    }

    final effect = Economy.milestoneEffect(def, loom.level);
    final boosted = Engine.isBoosted(g, now);
    final rate = Economy.loomRate(g, index, boosted: boosted);
    final next = Economy.nextMilestone(loom.level);
    final prev = Economy.previousMilestone(loom.level);
    final milestoneProgress = next == null
        ? 1.0
        : (loom.level - prev) / (next - prev);
    final fast = effect.cycle <= Balance.minCycleSeconds;
    final cycleProgress = loom.hasHelper || loom.running
        ? (fast ? 1.0 : loom.progress / effect.cycle)
        : 0.0;
    final canTap = !loom.hasHelper && !loom.running;

    // Big text on a narrow screen (2x on a phone) wrapped the card to
    // four lines and showed one loom per screen: there the Buy button
    // moves under the name and runs the full width.
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final compact = MediaQuery.sizeOf(context).width / textScale < 300;
    // The name and "tap to spin" text spin the loom too: the tutorial
    // says "Tap Flying dreams", and players tap the words.
    final Widget spin = Semantics(
      button: canTap,
      label: canTap
          ? 'Spin ${def.name}'
          : '${def.name}${loom.hasHelper ? ', run by ${def.helperName}' : ', spinning'}',
      child: GestureDetector(
        key: Key('tap-$index'),
        onTap: canTap ? _tap : null,
        child: _withFloats(
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Tutorial step 1: a ring pulses round the loom to
              // tap (it holds still with reduced motion).
              PulseRing(
                key: Key('tap-ring-$index'),
                active: canTap && index == 0 && g.tutorialStep == 0,
                child: _IconDisc(color: color, icon: def.icon, size: 56),
              ),
              if (loom.hasHelper)
                Positioned(
                  right: -6,
                  bottom: -6,
                  child: HelperPortrait(
                    color: color,
                    size: 28,
                    golden: Engine.hasGoldenNightcaps(g),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final Widget info = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: canTap ? _tap : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: def.name),
                TextSpan(
                  text: '  Lv ${loom.level}',
                  style: baloo(13, weight: 700, color: color),
                ),
              ],
            ),
            key: Key('level-$index'),
            style: baloo(15, weight: 700),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Semantics(
            label: next == null
                ? 'All milestones reached'
                : 'Next milestone at level $next',
            child: SoftBar(value: milestoneProgress, color: color, height: 4),
          ),
          const SizedBox(height: 4),
          Text(
            fast || loom.hasHelper
                ? '${fmt(rate)}/s'
                : '${fmt(Economy.payoutPerCycle(g, index, boosted: boosted))} per spin'
                      '${canTap ? ' • tap to spin' : ''}',
            style: baloo(12, color: Palette.textDim),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          SoftBar(value: cycleProgress, color: Palette.windowGlow),
        ],
      ),
    );
    final Widget buy = PopButton(
      maxWidth: compact ? double.infinity : 128,
      key: Key('buy-$index'),
      semanticLabel: 'Buy $count levels of ${def.name}',
      onPressed: affordable ? () => controller.buyLoom(index) : null,
      child: Text(
        compact ? 'Buy x$count  ${fmt(cost)}' : 'Buy x$count\n${fmt(cost)}',
        maxLines: compact ? 1 : 2,
      ),
    );
    return GlowCard(
      key: Key('loom-$index'),
      glow: loom.running || loom.hasHelper ? color : null,
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    spin,
                    const SizedBox(width: 10),
                    Expanded(child: info),
                  ],
                ),
                const SizedBox(height: 8),
                buy,
              ],
            )
          : Row(
              children: [
                spin,
                const SizedBox(width: 10),
                Expanded(child: info),
                const SizedBox(width: 8),
                buy,
              ],
            ),
    );
  }
}

class _IconDisc extends StatelessWidget {
  const _IconDisc({required this.color, required this.icon, this.size = 56});

  final Color color;
  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.16),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: 0.35),
      border: Border.all(color: color, width: 2),
    ),
    child: GameIcon(icon, size: size * 0.68),
  );
}

/// The x1 / x10 / x100 / Max toggle above the loom list.
class BuyModeToggle extends ConsumerWidget {
  const BuyModeToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(gameProvider.select((m) => m.buyMode));
    // "x100" must stay on one line at any text size.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: SegmentedButton<BuyMode>(
        key: const Key('buy-mode'),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: BuyMode.x1, label: Text('x1', softWrap: false)),
          ButtonSegment(
            value: BuyMode.x10,
            label: Text('x10', softWrap: false),
          ),
          ButtonSegment(
            value: BuyMode.x100,
            label: Text('x100', softWrap: false),
          ),
          ButtonSegment(
            value: BuyMode.max,
            label: Text('Max', softWrap: false),
          ),
        ],
        selected: {mode},
        onSelectionChanged: (s) =>
            ref.read(gameProvider.notifier).setBuyMode(s.first),
      ),
    );
  }
}
