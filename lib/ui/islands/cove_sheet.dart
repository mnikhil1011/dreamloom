import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/islands.dart';
import '../guide/luma_bubble.dart';
import '../widgets/common.dart';
import '../widgets/txt.dart';
import 'island_art.dart';
import 'travel.dart';

/// The message in the bottle, read out by Luma.
class BottleLetter extends StatelessWidget {
  const BottleLetter({super.key});

  static const String letter =
      '“To anyone awake up there: our lamps are going out. It is very dark '
      'and very deep. Please come down.”';

  static Future<void> open(BuildContext context) =>
      showGameDialog<void>(context, (_) => const BottleLetter());

  @override
  Widget build(BuildContext context) => GameDialog(
    key: const Key('bottle-letter'),
    title: 'A message in a bottle',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const IslandPic('bottle_note', height: 90),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF1CF),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Txt(
            letter,
            style: baloo(16, weight: 600, color: const Color(0xFF43341C)),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const LumaPortrait(size: 52),
            const SizedBox(width: 10),
            Expanded(
              child: Txt(
                'Someone down below needs help! That old boat might float '
                'again.',
                style: baloo(15),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// The wreck on the shore: what it needs, and the repair.
class CoveSheet extends ConsumerWidget {
  const CoveSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const CoveSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final now = c.now;
    final repaired = g.islands.boatRepaired;
    final sea = Islands.of(IslandId.sleepsea);
    final day = IslandRules.day(g, now);
    final cost = IslandRules.boatCost(g);
    final ready = IslandRules.stage(g, sea.id, now) == IslandStage.ready;
    return SingleChildScrollView(
      key: const Key('cove-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SheetTitle(repaired ? 'The Dream Boat' : 'A wrecked boat'),
          Center(
            child: IslandPic(
              repaired ? 'dream_boat' : 'dream_boat_wreck',
              height: 150,
            ),
          ),
          const SizedBox(height: 8),
          Txt(
            repaired
                ? 'She floats! Her sail already points out to sea.'
                : 'A little boat that once sailed on dreams. It could sail '
                      'again.',
            style: baloo(16),
          ),
          const SizedBox(height: 10),
          if (!repaired) ...[
            _Need(
              done: g.dawnCount >= Islands.boatDawns,
              text: tr('Finish {0} Dawns ({1} so far)', [
                Islands.boatDawns,
                g.dawnCount.clamp(0, Islands.boatDawns),
              ]),
            ),
            _Need(
              done: day >= sea.openDay,
              text: tr('Calm seas on your day {0} (today is day {1})', [
                sea.openDay,
                day,
              ]),
            ),
            if (g.islands.bottleRead)
              TextButton.icon(
                key: const Key('read-letter'),
                onPressed: () => BottleLetter.open(context),
                icon: const Icon(Icons.mail_outline_rounded),
                label: Txt('Read the letter', style: baloo(15, weight: 700)),
              ),
            const SizedBox(height: 8),
            Center(
              child: BuyButton(
                key: const Key('repair-boat'),
                minWidth: 180,
                maxWidth: 260,
                label: 'Repair the boat',
                cost: cost,
                have: g.dreamlight,
                format: (v) => Economy.format(v, g),
                lockedText: ready ? null : 'Not yet',
                onBuy: c.repairBoat,
              ),
            ),
          ] else
            Center(
              child: PopButton(
                key: const Key('set-sail'),
                minWidth: 180,
                maxWidth: 260,
                onPressed: () => travelTo(context, ref, IslandId.sleepsea),
                child: const Txt('Set sail'),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _Need extends StatelessWidget {
  const _Need({required this.done, required this.text});
  final bool done;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(
          done
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: done ? const Color(0xFF7FE0B0) : Palette.textDim,
          semanticLabel: tr(done ? 'Done' : 'Not yet'),
        ),
        const SizedBox(width: 8),
        Expanded(child: Txt(text, style: baloo(15, weight: 600))),
      ],
    ),
  );
}
