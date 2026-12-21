import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/balance.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import 'common.dart';

/// One loom on the Town tab: icon, name, level, milestone progress,
/// income, cycle bar and Buy button. Locked looms show their unlock cost.
class LoomCard extends ConsumerWidget {
  const LoomCard({super.key, required this.index, required this.now});

  final int index;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final model = ref.watch(gameProvider);
    final g = model.game!;
    final def = Balance.looms[index];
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

    return GlowCard(
      key: Key('loom-$index'),
      glow: loom.running || loom.hasHelper ? color : null,
      child: Row(
        children: [
          Semantics(
            button: canTap,
            label: canTap
                ? 'Spin ${def.name}'
                : '${def.name}${loom.hasHelper ? ', run by ${def.helperName}' : ', spinning'}',
            child: GestureDetector(
              key: Key('tap-$index'),
              onTap: canTap ? () => controller.tapLoom(index) : null,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _IconDisc(color: color, icon: def.icon, size: 56),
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
          const SizedBox(width: 10),
          Expanded(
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Semantics(
                  label: next == null
                      ? 'All milestones reached'
                      : 'Next milestone at level $next',
                  child: SoftBar(
                    value: milestoneProgress,
                    color: color,
                    height: 4,
                  ),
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
          ),
          const SizedBox(width: 8),
          PopButton(
            key: Key('buy-$index'),
            semanticLabel: 'Buy $count levels of ${def.name}',
            onPressed: affordable ? () => controller.buyLoom(index) : null,
            child: Text('Buy x$count\n${fmt(cost)}'),
          ),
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
    return SegmentedButton<BuyMode>(
      key: const Key('buy-mode'),
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: BuyMode.x1, label: Text('x1')),
        ButtonSegment(value: BuyMode.x10, label: Text('x10')),
        ButtonSegment(value: BuyMode.x100, label: Text('x100')),
        ButtonSegment(value: BuyMode.max, label: Text('Max')),
      ],
      selected: {mode},
      onSelectionChanged: (s) =>
          ref.read(gameProvider.notifier).setBuyMode(s.first),
    );
  }
}
