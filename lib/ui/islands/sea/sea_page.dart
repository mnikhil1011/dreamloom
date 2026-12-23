import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/sea_goals.dart';
import '../../../game/engine/sleepsea.dart';
import '../../home/resources.dart';
import '../../widgets/common.dart';
import '../../widgets/content_widgets.dart';
import '../../widgets/pulse.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../world_map.dart';
import 'dive_screen.dart';
import 'haul_view.dart';
import 'sea_finds.dart';
import 'sea_parts.dart';
import 'sea_scene.dart';
import 'sea_sheets.dart';

/// The Sleepsea (1.6), inside the frame every island shares: money and
/// Mossback's next step on top, the living reef in the middle, and
/// everything to press at the bottom, in reach of a thumb.
class SeaPage extends ConsumerStatefulWidget {
  const SeaPage({super.key});

  @override
  ConsumerState<SeaPage> createState() => _SeaPageState();
}

class _SeaPageState extends ConsumerState<SeaPage> {
  /// The layer to dive in; null follows the hull to the deepest one.
  int? _layer;
  bool _diving = false;

  Future<void> _dive(int layer) async {
    if (_diving) return;
    final c = ref.read(gameProvider.notifier);
    final run = c.startDive(layer);
    if (run == null) return;
    _diving = true;
    await Navigator.of(context).push(DiveScreen.route(run));
    final haul = c.endDive();
    _diving = false;
    if (haul == null || !mounted) return;
    await showHaul(
      context,
      haul,
      title: run.ranOut ? 'Out of air!' : 'Back at the station',
      note: run.ranOut
          ? 'The Bell bobbed up on its own. A few pearls slipped away.'
          : null,
    );
  }

  Future<void> _pickLayer(int now) async {
    final layer = await showGameSheet<int>(
      context,
      (_) => LayerSheet(selected: now),
    );
    if (layer != null && mounted) setState(() => _layer = layer);
  }

  @override
  Widget build(BuildContext context) {
    final deepest = ref.watch(
      gameProvider.select((m) => SeaRules.deepestLayer(SeaRules.of(m.game!))),
    );
    final layer = _layer == Sleepsea.starlitLayer
        ? Sleepsea.starlitLayer
        : math.min(_layer ?? deepest, deepest);
    return Column(
      key: const Key('sea-page'),
      children: [
        const ReadableWidth(
          child: ShrinkToFit(
            maxFraction: 0.24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [_Money(), _GoalStrip()],
            ),
          ),
        ),
        Expanded(
          child: ReadableWidth(
            child: SeaScene(
              onBell: () => unawaited(
                showGameSheet<void>(context, (_) => const BellSheet()),
              ),
              onStation: () => unawaited(
                showGameSheet<void>(context, (_) => const StationSheet()),
              ),
              onReef: () => unawaited(
                showGameSheet<void>(context, (_) => const ReefSheet()),
              ),
            ),
          ),
        ),
        ReadableWidth(
          // On its side with huge text the controls shrink to fit.
          child: ShrinkToFit(
            maxFraction: 0.56,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: CollectPill(),
                        ),
                      ),
                      SizedBox(width: 8),
                      Padding(
                        // Room for its badge with large text.
                        padding: EdgeInsets.only(right: 8),
                        child: IslandsButton(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _DiveBar(
                    layer: layer,
                    canPick: deepest > 0,
                    onDive: () => unawaited(_dive(layer)),
                    onPick: () => unawaited(_pickLayer(layer)),
                  ),
                  const SizedBox(height: 6),
                  const _SeaNav(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Deepglow, pearls in the bag and the rank; a tap explains each.
class _Money extends ConsumerWidget {
  const _Money();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (glow, pearls, rank) = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        return (formatNumber(s.deepglow), s.bagCount, SeaRules.rank(s));
      }),
    );
    Widget chip(
      Key key,
      String icon,
      String text,
      String say,
      VoidCallback f,
    ) => Semantics(
      button: true,
      label: say,
      excludeSemantics: true,
      child: InkWell(
        key: key,
        onTap: f,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameIcon(icon, size: 24),
              const SizedBox(width: 5),
              Txt(text, style: baloo(17, weight: 800).tabular),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            chip(
              const Key('sea-glow'),
              'cur_deepglow',
              glow,
              tr('{0} deepglow', [glow]),
              () => ResourceSheet.open(context, Resource.deepglow),
            ),
            const SizedBox(width: 16),
            chip(
              const Key('sea-pearls'),
              'cur_pearl',
              '$pearls',
              tr('{0} pearls in the bag', [pearls]),
              () => ResourceSheet.open(context, Resource.pearls),
            ),
            const SizedBox(width: 16),
            InkWell(
              key: const Key('sea-rank'),
              onTap: () =>
                  showGameSheet<void>(context, (_) => const RankCard()),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x9917143E),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Palette.moonGold),
                  ),
                  child: Txt(
                    tr('Rank {0}', [rank]),
                    style: baloo(14, weight: 800, color: Palette.moonGold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mossback's next step, with its reward once it is done.
class _GoalStrip extends ConsumerWidget {
  const _GoalStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (index, ready) = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        return (s.goal, SeaGoals.ready(s));
      }),
    );
    if (index >= SeaGoals.all.length) return const SizedBox.shrink();
    final goal = SeaGoals.all[index];
    final s = SeaRules.of(ref.read(gameProvider).game!);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: Container(
        key: const Key('sea-goal'),
        padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
        decoration: BoxDecoration(
          color: const Color(0xD917143E),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: ready ? Palette.moonGold : const Color(0x553FD8CC),
          ),
        ),
        child: Row(
          children: [
            const IslandPic('mossback', height: 46),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Txt(
                    ready ? 'Well done!' : 'Mossback’s next step',
                    style: baloo(14, color: Palette.textDim, height: 1.1),
                  ),
                  Txt(goal.text, style: baloo(15, weight: 700, height: 1.15)),
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (ready)
              PopButton(
                key: const Key('sea-goal-claim'),
                minWidth: 72,
                semanticLabel: 'Claim the reward',
                onPressed: ref.read(gameProvider.notifier).claimSeaGoal,
                child: const Txt('Claim'),
              )
            else
              Column(
                children: [
                  _reward(
                    'cur_deepglow',
                    formatNumber(math.max(1, SeaGoals.glow(s))),
                  ),
                  if (goal.stars > 0) _reward('cur_star', '${goal.stars}'),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _reward(String icon, String text) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      GameIcon(icon, size: 16),
      const SizedBox(width: 3),
      Txt(text, style: baloo(14, weight: 700).tabular),
    ],
  );
}

/// "Dive" with the layer it goes to, and beside it the layer picker.
class _DiveBar extends ConsumerWidget {
  const _DiveBar({
    required this.layer,
    required this.canPick,
    required this.onDive,
    required this.onPick,
  });

  final int layer;
  final bool canPick;
  final VoidCallback onDive;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (can, air, wait, tide, first) = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        return (
          SeaRules.canDive(s, layer),
          (s.air * 20).floor() * 5,
          ((Sleepsea.minAir - s.air) * Sleepsea.refillSeconds).ceil(),
          SeaRules.usesTide(s),
          s.dives == 0,
        );
      }),
    );
    final line = !can
        ? tr('Filling the tank: {0} s', [math.max(1, wait)])
        : tide
        ? 'A Dawn tide fills the tank'
        : air >= 100
        ? 'The tank is full'
        : tr('Air {0}%', [air]);
    return Row(
      children: [
        Expanded(
          child: PulseRing(
            active: first && can,
            child: PopButton(
              key: const Key('dive'),
              minWidth: double.infinity,
              maxWidth: double.infinity,
              color: seaTeal,
              onPressed: can ? onDive : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Txt(
                    tr('Dive: {0}', [tr(Sleepsea.layerAt(layer).name)]),
                    style: baloo(
                      18,
                      weight: 800,
                      height: 1.1,
                      color: can ? Palette.skyTop : Palette.text,
                    ),
                  ),
                  Txt(line, key: const Key('dive-air')),
                ],
              ),
            ),
          ),
        ),
        if (canPick) ...[
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: tr('Choose a layer'),
            excludeSemantics: true,
            child: InkWell(
              key: const Key('dive-layers'),
              onTap: onPick,
              borderRadius: BorderRadius.circular(14),
              child: Ink(
                width: 52,
                height: 56,
                decoration: BoxDecoration(
                  color: Palette.cardHigh,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: seaTeal.withValues(alpha: 0.7)),
                ),
                child: const Icon(Icons.unfold_more_rounded, color: seaTeal),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The four places of the Sleepsea, with a badge for what waits in each.
class _SeaNav extends ConsumerWidget {
  const _SeaNav();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final (bell, reef, station) = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        final back = SeaRules.tripsBack(s, c.now);
        var idle = 0;
        for (var i = 0; i < s.trips.length; i++) {
          if (SeaRules.canSend(s, i)) idle++;
        }
        var better = false;
        for (var g = 0; g < s.pearls.length; g++) {
          better = better || SeaRules.canPlant(s, g);
        }
        return (
          seaAffordable(s, SeaPlace.bell),
          seaAffordable(s, SeaPlace.reef) + (better ? 1 : 0),
          seaAffordable(s, SeaPlace.station) + back + idle,
        );
      }),
    );
    Widget item(String id, String label, IconData icon, int n, Widget sheet) =>
        Expanded(
          child: Semantics(
            button: true,
            label: n == 0 ? tr(label) : tr('{0}, {1} ready', [tr(label), n]),
            excludeSemantics: true,
            child: InkWell(
              key: Key('sea-nav-$id'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => showGameSheet<void>(context, (_) => sheet),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CountBadge(
                      count: n,
                      child: Icon(icon, color: Palette.text, size: 26),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Txt(label, style: baloo(14, weight: 700)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xD9221E52),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          item(
            'bell',
            'Bell',
            Icons.scuba_diving_rounded,
            bell,
            const BellSheet(),
          ),
          item('reef', 'Reef', Icons.spa_rounded, reef, const ReefSheet()),
          item(
            'station',
            'Station',
            Icons.anchor_rounded,
            station,
            const StationSheet(),
          ),
          item(
            'finds',
            'Finds',
            Icons.auto_stories_rounded,
            0,
            const FindsSheet(),
          ),
        ],
      ),
    );
  }
}

/// Which layer to dive in: what each is, and which pearls live there.
class LayerSheet extends ConsumerWidget {
  const LayerSheet({super.key, required this.selected});

  final int selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => SeaRules.of(m.game!)));
    final deepest = SeaRules.deepestLayer(s);
    final record = SeaRules.recordOpen(s);
    return Column(
      key: const Key('layer-sheet'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('How deep?', help: 'dives'),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            children: [
              if (SeaRules.starlitOpen(s))
                _LayerTile(
                  layer: Sleepsea.starlitLayer,
                  selected: selected == Sleepsea.starlitLayer,
                  record: 0,
                  onTap: () => Navigator.of(context).pop(Sleepsea.starlitLayer),
                ),
              for (final (i, l) in Sleepsea.layers.indexed)
                if (i <= deepest)
                  _LayerTile(
                    layer: i,
                    selected: i == selected,
                    record: i == Sleepsea.layers.length - 1 ? record : 0,
                    onTap: () => Navigator.of(context).pop(i),
                  )
                else if (i == deepest + 1)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.lock_rounded,
                      color: Palette.textDim,
                    ),
                    title: Txt(
                      l.name,
                      style: baloo(15, weight: 700, color: Palette.textDim),
                    ),
                    subtitle: Txt(
                      'A stronger hull gets you there.',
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

class _LayerTile extends StatelessWidget {
  const _LayerTile({
    required this.layer,
    required this.selected,
    required this.record,
    required this.onTap,
  });

  final int layer;
  final bool selected;
  final int record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = Sleepsea.layerAt(layer);
    final odds = Sleepsea.gradeOdds(
      math.min(layer, Sleepsea.layers.length - 1),
      0,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Color.lerp(Color(l.color), Palette.card, 0.45),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            width: selected ? 2.5 : 1,
            color: selected ? seaTeal : const Color(0x33FFFFFF),
          ),
        ),
        child: InkWell(
          key: Key('layer-$layer'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(l.name, style: baloo(17, weight: 800)),
                Txt(
                  record > 0
                      ? tr('Deep Record {0}: down to {1} m', [
                          record,
                          l.to + Sleepsea.recordMetres * record,
                        ])
                      : tr('{0} to {1} m', [l.from, l.to]),
                  style: baloo(14, weight: 700, color: Palette.windowGlow),
                ),
                Txt(l.what, style: baloo(14)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    for (var g = 0; g < odds.length; g++)
                      if (odds[g] > 0.004)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Semantics(
                            label: tr(Sleepsea.pearls[g].name),
                            child: IslandPic(pearlPic(g), height: 24),
                          ),
                        ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
