import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/content.dart';
import '../../config/towns.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../home/go_to.dart';
import '../home/station_cards.dart' show StationRef;
import 'common.dart';
import 'content_widgets.dart';
import 'tiles.dart';
import '../../ui/widgets/txt.dart';

/// What the townspeople ask for: how far each request is, Go, and Claim
/// when it is done. No yes or no and no clock (1.9).
class CommissionPanel extends ConsumerWidget {
  const CommissionPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    if (g.tutorialStep < GameState.tutorialDone) {
      return const SizedBox.shrink();
    }
    final list = g.commissions;
    final free = list.length < CommissionRules.slots(g);
    if (list.isEmpty && g.commissionNextMs == 0) {
      return const SizedBox.shrink();
    }
    return Column(
      key: const Key('commissions'),
      children: [
        for (var i = 0; i < list.length; i++) ...[
          CommissionCard(slot: i),
          const SizedBox(height: 8),
        ],
        if (free && g.commissionNextMs > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              key: const Key('commission-next'),
              children: [
                const _Envelope(),
                const SizedBox(width: 8),
                Expanded(
                  child: Txt(
                    'Someone will knock soon…',
                    style: baloo(14, color: Palette.textDim),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The letter on its way: it rocks now and then, like something inside
/// wants out.
class _Envelope extends StatefulWidget {
  const _Envelope();

  @override
  State<_Envelope> createState() => _EnvelopeState();
}

class _EnvelopeState extends State<_Envelope>
    with SingleTickerProviderStateMixin {
  late final _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _a
        ..stop()
        ..value = 0;
    } else if (!_a.isAnimating) {
      _a.repeat();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    builder: (context, child) {
      // Still for most of the time, then a short wobble and a hop.
      final k = ((_a.value - 0.6) / 0.4).clamp(0.0, 1.0);
      final fade = math.sin(k * math.pi);
      return Transform.translate(
        offset: Offset(0, -3 * fade),
        child: Transform.rotate(
          angle: 0.22 * fade * math.sin(k * math.pi * 6),
          child: child,
        ),
      );
    },
    child: const Icon(Icons.mail_rounded, size: 24, color: Palette.moonGold),
  );
}

class CommissionCard extends ConsumerWidget {
  const CommissionCard({super.key, required this.slot});

  final int slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final ctl = ref.read(gameProvider.notifier);
    if (slot >= g.commissions.length) return const SizedBox.shrink();
    final c = g.commissions[slot];
    final def = Towns.all[c.town].looms[c.loom];
    final color = Color(def.color);
    String fmt(double v) => Economy.format(v, g);
    final produce = c.kind == CommissionKind.produce;
    final ask = produce
        ? tr('{0} asks for {1} {2}', [
            def.helperName,
            fmt(c.target),
            def.name.toLowerCase(),
          ])
        : tr('{0} wants {1} at level {2}', [
            def.helperName,
            def.name,
            c.target.round(),
          ]);
    final value = c.target <= 0 ? 1.0 : (c.progress / c.target).clamp(0.0, 1.0);
    return ShortWords(
      max: 1.3,
      child: GlowCard(
        key: Key('commission-$slot'),
        glow: c.done ? Palette.moonGold : color,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            HelperPortrait(color: color, size: 62),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Txt(
                    c.done ? 'Request done!' : 'A dream request',
                    style: baloo(14, weight: 700, color: color),
                  ),
                  Txt(ask, style: baloo(14, weight: 700)),
                  const SizedBox(height: 4),
                  SoftBar(value: value, color: color),
                  const SizedBox(height: 2),
                  Txt(
                    c.done
                        ? 'Ready to hand over'
                        : produce
                        ? '${fmt(c.progress)} / ${fmt(c.target)}'
                        : tr('Lv {0} / {1}', [
                            c.progress.round(),
                            c.target.round(),
                          ]),
                    key: Key('commission-status-$slot'),
                    style: baloo(14, color: Palette.textDim),
                  ),
                  const SizedBox(height: 4),
                  RewardChips(c.reward),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (c.done)
              PopButton(
                key: Key('commission-claim-$slot'),
                minWidth: 72,
                semanticLabel: 'Claim the reward',
                onPressed: () => ctl.claimCommission(slot),
                child: const Txt('Claim'),
              )
            else if (c.town == g.town)
              GoButton(
                key: Key('commission-go-$slot'),
                station: StationRef.loom(c.loom),
              ),
          ],
        ),
      ),
    );
  }
}
