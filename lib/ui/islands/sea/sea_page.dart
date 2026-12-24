import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/islands.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/sea_goals.dart';
import '../../../game/engine/sleepsea.dart';
import '../../home/resources.dart';
import '../../widgets/bubble.dart';
import '../../widgets/common.dart';
import '../../widgets/pulse.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';
import 'dive_screen.dart';
import 'haul_view.dart';
import 'sea_bubbles.dart';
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
    if (mounted) c.renewHarvestOffer(IslandId.sleepsea);
  }

  Future<void> _pickLayer(int now) async {
    final layer = await showGameSheet<int>(
      context,
      (_) => LayerSheet(selected: now),
    );
    if (layer != null && mounted) setState(() => _layer = layer);
  }

  void _sheet(Widget sheet) =>
      unawaited(showGameSheet<void>(context, (_) => sheet));

  void _diver(int berth, Rect at) {
    final c = ref.read(gameProvider.notifier);
    // Back with a haul: one tap unpacks it.
    if (SeaRules.tripBack(SeaRules.of(c.game), berth, c.now)) {
      final haul = c.unpackDiver(berth);
      if (haul != null) {
        unawaited(
          showHaul(
            context,
            haul,
            title: tr('{0} is back', [Sleepsea.crew[berth].name]),
          ).then((_) {
            if (mounted) c.renewHarvestOffer(IslandId.sleepsea);
          }),
        );
      }
      return;
    }
    unawaited(
      showBubble<void>(context, at: at, builder: (_) => DiverBubble(berth)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deepest = ref.watch(
      gameProvider.select((m) => SeaRules.deepestLayer(SeaRules.of(m.game!))),
    );
    final layer = _layer == Sleepsea.starlitLayer
        ? Sleepsea.starlitLayer
        : math.min(_layer ?? deepest, deepest);
    final (glow, pearls, rank) = ref.watch(
      gameProvider.select((m) {
        final s = SeaRules.of(m.game!);
        return (formatNumber(s.deepglow), s.bagCount, SeaRules.rank(s));
      }),
    );
    return IslandFrame(
      key: const Key('sea-page'),
      id: IslandId.sleepsea,
      money: [
        MoneyChip(
          key: const Key('sea-glow'),
          icon: 'cur_deepglow',
          text: glow,
          say: tr('{0} deepglow', [glow]),
          onTap: () => ResourceSheet.open(context, Resource.deepglow),
        ),
        MoneyChip(
          key: const Key('sea-pearls'),
          icon: 'cur_pearl',
          text: '$pearls',
          say: tr('{0} pearls in the bag', [pearls]),
          onTap: () => ResourceSheet.open(context, Resource.pearls),
        ),
        InfoChip(
          key: const Key('sea-rank'),
          text: tr('Rank {0}', [rank]),
          onTap: () => _sheet(const RankCard()),
        ),
      ],
      goal: const _GoalStrip(),
      scene: SeaScene(
        onBell: (_) => _sheet(const BellSheet()),
        onStation: (_) => _sheet(const StationSheet()),
        onDiver: _diver,
        onReef: (plot, at) => unawaited(
          showBubble<void>(
            context,
            at: at,
            builder: (_) =>
                ReefBubble(plot, onMore: () => _sheet(const ReefSheet())),
          ),
        ),
      ),
      bottomShare: 0.56,
      bottom: [
        const Align(alignment: Alignment.centerLeft, child: CollectPill()),
        const SizedBox(height: 6),
        _DiveBar(
          layer: layer,
          canPick: deepest > 0,
          onDive: () => unawaited(_dive(layer)),
          onPick: () => unawaited(_pickLayer(layer)),
        ),
        const SizedBox(height: 8),
        const _SeaNav(),
      ],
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
    return GuideStrip(
      id: 'sea',
      picture: 'mossback',
      title: 'Mossback’s next step',
      text: goal.text,
      ready: ready,
      accent: seaTeal,
      rewards: [
        ('cur_deepglow', formatNumber(math.max(1, SeaGoals.glow(s)))),
        if (goal.stars > 0) ('cur_star', '${goal.stars}'),
      ],
      onClaim: ref.read(gameProvider.notifier).claimSeaGoal,
    );
  }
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
            child: GestureDetector(
              key: const Key('dive-layers'),
              behavior: HitTestBehavior.opaque,
              onTap: onPick,
              child: const HudPill(
                edge: seaTeal,
                radius: 18,
                padding: EdgeInsets.symmetric(horizontal: 13, vertical: 16),
                child: Icon(Icons.unfold_more_rounded, color: seaTeal),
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
    void open(Widget sheet) =>
        unawaited(showGameSheet<void>(context, (_) => sheet));
    return IslandNav(
      island: 'sea',
      accent: seaTeal,
      items: [
        NavItem(
          'bell',
          'Bell',
          'nautilus_bell_1',
          bell,
          () => open(const BellSheet()),
        ),
        NavItem(
          'reef',
          'Reef',
          'coral_1_3',
          reef,
          () => open(const ReefSheet()),
        ),
        NavItem(
          'station',
          'Station',
          'diver_0',
          station,
          () => open(const StationSheet()),
        ),
        NavItem(
          'finds',
          'Finds',
          'sea_chest_open',
          0,
          () => open(const FindsSheet()),
        ),
      ],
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
