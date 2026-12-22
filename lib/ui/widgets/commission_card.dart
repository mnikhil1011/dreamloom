import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../config/towns.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import 'common.dart';
import 'content_widgets.dart';

/// Dream commissions on the Town tab: offers to accept or decline, the
/// running one's progress and countdown, and Claim when it is done.
class CommissionPanel extends ConsumerWidget {
  const CommissionPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    if (g.tutorialStep < GameState.tutorialDone) {
      return const SizedBox.shrink();
    }
    final list = g.commissions;
    final free = list.length < CommissionRules.slots(g);
    final wait = Duration(
      milliseconds: g.commissionNextMs - now.millisecondsSinceEpoch,
    );
    if (list.isEmpty && (g.commissionNextMs == 0 || wait.isNegative)) {
      return const SizedBox.shrink();
    }
    return Column(
      key: const Key('commissions'),
      children: [
        for (var i = 0; i < list.length; i++) ...[
          CommissionCard(slot: i),
          const SizedBox(height: 8),
        ],
        if (free && g.commissionNextMs > 0 && !wait.isNegative)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              key: const Key('commission-next'),
              children: [
                const Icon(
                  Icons.mark_email_unread_rounded,
                  size: 16,
                  color: Palette.textDim,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'A townsperson will knock with a dream request in ${formatDuration(wait)}',
                    style: baloo(12, color: Palette.textDim),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class CommissionCard extends ConsumerWidget {
  const CommissionCard({super.key, required this.slot});

  final int slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final ctl = ref.read(gameProvider.notifier);
    final now = ctl.now;
    if (slot >= g.commissions.length) return const SizedBox.shrink();
    final c = g.commissions[slot];
    final def = Towns.all[c.town].looms[c.loom];
    final color = Color(def.color);
    String fmt(double v) => Economy.format(v, g);
    final produce = c.kind == CommissionKind.produce;
    final ask = produce
        ? '${def.helperName} asks for ${fmt(c.target)} ${def.name.toLowerCase()}'
        : '${def.helperName} wants ${def.name} at level ${c.target.round()}';
    final minutes = (c.durationMs / 60000).round();
    final value = c.target <= 0
        ? 1.0
        : (c.progress / c.target).clamp(0.0, 1.0);
    final left = CommissionRules.timeLeft(c, now);

    final Widget actions;
    if (c.done) {
      actions = PopButton(
        key: Key('commission-claim-$slot'),
        minWidth: 72,
        semanticLabel: 'Claim commission reward',
        onPressed: () => ctl.claimCommission(slot),
        child: const Text('Claim'),
      );
    } else if (c.accepted) {
      actions = TextButton(
        key: Key('commission-decline-$slot'),
        onPressed: () => ctl.declineCommission(slot),
        child: Text('Give up', style: baloo(12, color: Palette.textDim)),
      );
    } else {
      actions = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopButton(
            key: Key('commission-accept-$slot'),
            minWidth: 72,
            semanticLabel: 'Accept commission',
            onPressed: () => ctl.acceptCommission(slot),
            child: const Text('Accept'),
          ),
          TextButton(
            key: Key('commission-decline-$slot'),
            onPressed: () => ctl.declineCommission(slot),
            child: Text('Decline', style: baloo(12, color: Palette.textDim)),
          ),
        ],
      );
    }

    return GlowCard(
      key: Key('commission-$slot'),
      glow: c.done ? Palette.moonGold : (c.accepted ? color : null),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.3),
              border: Border.all(color: color, width: 2),
            ),
            child: GameIcon(def.icon, size: 28),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.done
                      ? 'Commission done!'
                      : c.accepted
                      ? 'Commission'
                      : 'A dream request',
                  style: baloo(11, weight: 700, color: color),
                ),
                Text(ask, style: baloo(14, weight: 700)),
                const SizedBox(height: 4),
                if (c.accepted) ...[
                  SoftBar(value: value, color: color),
                  const SizedBox(height: 2),
                  Text(
                    c.done
                        ? 'Ready to hand over'
                        : '${produce ? '${fmt(c.progress)} / ${fmt(c.target)}' : 'Lv ${c.progress.round()} / ${c.target.round()}'}'
                              ' · ${formatDuration(left)} left',
                    key: Key('commission-status-$slot'),
                    style: baloo(11, color: Palette.textDim),
                  ),
                ] else
                  Text(
                    'You’ll have $minutes minutes once you accept',
                    style: baloo(11, color: Palette.textDim),
                  ),
                const SizedBox(height: 4),
                RewardChips(c.reward),
              ],
            ),
          ),
          const SizedBox(width: 8),
          actions,
        ],
      ),
    );
  }
}

