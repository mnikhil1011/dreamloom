import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/choices.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../islands/island_art.dart';
import '../widgets/bounce.dart';
import '../widgets/common.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';
import 'builder_look.dart';

/// The big picture cards of a plot with a choice (1.9): one tap picks. The
/// one that fits how the player plays says so.
class ChoiceCards extends ConsumerWidget {
  const ChoiceCards({
    super.key,
    required this.id,
    required this.picked,
    required this.onPick,
    this.now,
  });

  final String id;
  final String picked;
  final ValueChanged<String> onPick;

  /// What stands there already.
  final String? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final suits = GrowthRules.suits(g, id)?.id;
    return Column(
      children: [
        for (final c in Choices.of(id))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Semantics(
              button: true,
              selected: c.id == picked,
              child: Bounce(
                key: Key('choice-${c.id}'),
                onTap: () => onPick(c.id),
                child: TileCard(
                  lit: c.id == picked,
                  padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 104,
                        child: IslandPic(
                          choicePicture(g, id, c.id)!,
                          height: 84,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Txt(
                              c.name,
                              style: baloo(17, weight: 800, height: 1.15),
                            ),
                            Txt(
                              c.line,
                              style: baloo(14, weight: 600, height: 1.2),
                            ),
                            if (c.id == now || c.id == suits)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: _Badge(
                                  c.id == now ? 'Here now' : 'Suits you',
                                  key: Key('choice-badge-${c.id}'),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Icon(
                        c.id == picked
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: c.id == picked
                            ? Palette.moonGold
                            : Palette.textDim,
                        size: 28,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
    decoration: BoxDecoration(
      color: Palette.moonGold,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Txt(
      text,
      style: baloo(14, weight: 800, color: Palette.skyTop, height: 1.35),
    ),
  );
}

/// Opens the choice again, for a rebuild.
class ChangeButton extends ConsumerWidget {
  const ChangeButton({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = GrowthRules.pickOf(g, id);
    if (now == null || !GrowthRules.isBuilt(g, id)) {
      return const SizedBox.shrink();
    }
    final job = GrowthRules.jobAt(g, id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: PopButton(
        key: const Key('choice-change'),
        outline: true,
        maxWidth: 280,
        onPressed: () => ChangeSheet.open(context, id),
        child: Txt(
          job != null
              ? tr('Rebuilding: {0} left', [
                  formatDuration(
                    GrowthRules.left(job, ref.read(gameProvider.notifier).now),
                  ),
                ])
              : tr('{0}: change it', [tr(now.name)]),
        ),
      ),
    );
  }
}

/// Another building for the same plot: its level stays.
class ChangeSheet extends ConsumerStatefulWidget {
  const ChangeSheet({super.key, required this.id});

  final String id;

  static Future<void> open(BuildContext context, String id) =>
      showGameSheet<void>(context, (_) => ChangeSheet(id: id));

  @override
  ConsumerState<ChangeSheet> createState() => _ChangeSheetState();
}

class _ChangeSheetState extends ConsumerState<ChangeSheet> {
  String? _pick;

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final here = GrowthRules.pickOf(g, widget.id)!.id;
    final pick = _pick ?? here;
    final gems = GrowthRules.swapGems(g, c.now);
    final job = GrowthRules.jobAt(g, widget.id);
    final busy = job != null || GrowthRules.freeBuilders(g) == 0;
    return SingleChildScrollView(
      key: const Key('change-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetTitle('Something else here?'),
          Txt(
            'Its level stays. One change a day is free.',
            textAlign: TextAlign.center,
            style: baloo(15, weight: 600, color: Palette.textDim),
          ),
          const SizedBox(height: 6),
          ChoiceCards(
            id: widget.id,
            picked: pick,
            now: here,
            onPick: (p) => setState(() => _pick = p),
          ),
          const SizedBox(height: 10),
          if (busy || pick == here || gems == 0)
            PopButton(
              key: const Key('change-go'),
              minWidth: 200,
              maxWidth: 280,
              onPressed: busy || pick == here ? null : () => _go(pick),
              child: Txt(
                busy
                    ? 'Builders busy'
                    : pick == here
                    ? 'Pick another one'
                    : 'Change it: free today!',
              ),
            )
          else
            BuyButton(
              key: const Key('change-go'),
              minWidth: 200,
              maxWidth: 280,
              label: 'Change it',
              cost: gems.toDouble(),
              have: g.stars.toDouble(),
              format: formatNumber,
              icon: 'cur_star',
              onBuy: () => _go(pick),
            ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  void _go(String pick) {
    if (ref.read(gameProvider.notifier).swapPlot(widget.id, pick)) {
      Navigator.of(context).pop();
    }
  }
}

/// "Lv 7" with the way to the last level.
class LevelLine extends StatelessWidget {
  const LevelLine({super.key, required this.level, required this.top});

  final int level;
  final int top;

  @override
  Widget build(BuildContext context) => Txt(
    tr(level >= top ? 'Level {0}, the highest!' : 'Level {0}', [level]),
    key: const Key('venue-level'),
    style: baloo(15, weight: 700, color: Palette.moonGold),
  );
}
