import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/content.dart';
import '../../../config/sleepsea.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/helper_cards.dart';
import '../../../game/engine/sleepsea.dart';
import '../../guide/how_things_work.dart' show HowToButton;
import '../../widgets/common.dart';
import '../../widgets/content_widgets.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart' show IslandSheet;
import 'haul_view.dart';
import 'sea_finds.dart';
import 'sea_parts.dart';
import 'sea_scene.dart';

/// The deepglow in hand, at the top of every sheet that spends it.
class _Purse extends ConsumerWidget {
  const _Purse();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glow = ref.watch(
      gameProvider.select((m) => formatNumber(SeaRules.of(m.game!).deepglow)),
    );
    return Row(
      children: [
        const GameIcon('cur_deepglow', size: 22),
        const SizedBox(width: 5),
        Expanded(
          child: Txt(
            tr('{0} deepglow', [glow]),
            style: baloo(16, weight: 800).tabular,
          ),
        ),
      ],
    );
  }
}

/// The Nautilus Bell and its six upgrades.
class BellSheet extends ConsumerWidget {
  const BellSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(
      gameProvider.select((m) => bellLook(SeaRules.of(m.game!))),
    );
    return IslandSheet(
      purse: const _Purse(),
      picture: 'nautilus_bell_$look',
      id: 'bell',
      title: 'Nautilus Bell',
      help: 'dives',
      children: [
        TileGrid(
          children: [
            for (final u in SeaUpgrade.values)
              if (Sleepsea.upgrades[u]!.place == SeaPlace.bell)
                SeaUpgradeRow(u),
          ],
        ),
      ],
    );
  }
}

/// The reef: every pearl's choice (plant it, or send it home) and the
/// reef's own upgrades.
class ReefSheet extends ConsumerStatefulWidget {
  const ReefSheet({super.key});

  @override
  ConsumerState<ReefSheet> createState() => _ReefSheetState();
}

class _ReefSheetState extends ConsumerState<ReefSheet> {
  /// Send one pearl at a time, or all of a kind.
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(gameProvider.select((m) => SeaRules.of(m.game!)));
    final c = ref.read(gameProvider.notifier);
    final better = [
      for (var g = 0; g < s.pearls.length; g++)
        if (SeaRules.canPlant(s, g)) g,
    ];
    return IslandSheet(
      purse: const _Purse(),
      picture: 'coral_1_3',
      id: 'reef',
      title: 'The reef',
      help: 'reef',
      children: [
        const SizedBox(height: 4),
        Txt(
          tr('{0} deepglow a second from {1} of {2} pearls', [
            formatRate(SeaRules.glowRate(s)),
            s.plantedCount,
            SeaRules.room(s),
          ]),
          key: const Key('reef-rate'),
          style: baloo(15, weight: 700, color: seaTeal),
        ),
        const SizedBox(height: 8),
        PopButton(
          key: const Key('plant-best'),
          minWidth: double.infinity,
          maxWidth: double.infinity,
          color: seaTeal,
          onPressed: better.isEmpty ? null : c.plantBestPearls,
          child: Txt(
            better.isEmpty
                ? s.bagCount == 0
                      ? 'Dive for pearls to plant'
                      : 'The best pearls are planted'
                : 'Plant the best pearls',
          ),
        ),
        const SeaHeading('Your pearls', help: HowToButton('inlays')),
        InlayBar(state: s),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Txt('Send home:', style: baloo(14, weight: 700)),
            for (final (all, label) in [
              (false, 'one'),
              (true, 'all of a kind'),
            ])
              ChoiceChip(
                key: Key('send-${all ? 'all' : 'one'}'),
                label: Txt(label, style: baloo(14, weight: 700)),
                selected: _all == all,
                onSelected: (_) => setState(() => _all = all),
              ),
          ],
        ),
        TileGrid(
          children: [
            for (
              var g = math.min(Sleepsea.pearls.length - 1, s.reached + 1);
              g >= 0;
              g--
            )
              _PearlTile(
                grade: g,
                bag: s.pearls[g],
                planted: s.planted[g],
                canPlant: SeaRules.canPlant(s, g),
                all: _all,
              ),
          ],
        ),
        const SeaHeading('Make the reef bigger'),
        TileGrid(
          children: [
            for (final u in SeaUpgrade.values)
              if (Sleepsea.upgrades[u]!.place == SeaPlace.reef)
                SeaUpgradeRow(u),
          ],
        ),
      ],
    );
  }
}

/// One kind of pearl: how many there are, and its two uses.
class _PearlTile extends ConsumerWidget {
  const _PearlTile({
    required this.grade,
    required this.bag,
    required this.planted,
    required this.canPlant,
    required this.all,
  });

  final int grade;
  final int bag;
  final int planted;
  final bool canPlant;
  final bool all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final def = Sleepsea.pearls[grade];
    final send = all ? bag : math.min(1, bag);
    final home = tr('Send {0} home (+{1})', [
      send,
      send * Sleepsea.inlayOf(grade),
    ]);
    Widget action(IconData icon, String text, Color ink) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: ink),
        Txt(text, style: baloo(14, weight: 800, color: ink, height: 1.1)),
      ],
    );
    return TileCard(
      key: Key('pearl-row-$grade'),
      accent: seaTeal,
      lit: canPlant,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: tr('{0}: {1} in the bag', [tr(def.name), bag]),
            excludeSemantics: true,
            child: Row(
              children: [
                CountBadge(
                  count: bag,
                  child: IslandPic(pearlPic(grade), height: 44),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Txt(def.name, style: baloo(15, weight: 800, height: 1.1)),
                      Txt(
                        tr('{0} planted', [planted]),
                        style: baloo(14, color: Palette.textDim, height: 1.2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          const SizedBox(height: 8),
          if (bag > 0)
            Row(
              children: [
                Expanded(
                  child: PopButton(
                    key: Key('plant-$grade'),
                    minWidth: 0,
                    maxWidth: double.infinity,
                    color: seaTeal,
                    semanticLabel: canPlant ? 'Plant one' : 'The reef is full',
                    onPressed: canPlant ? () => c.plantPearl(grade) : null,
                    child: action(
                      Icons.spa_rounded,
                      canPlant
                          ? tr('+{0}/s', [formatRate(Sleepsea.glowOf(grade))])
                          : 'Full',
                      canPlant ? Palette.skyTop : Palette.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PopButton(
                    key: Key('send-home-$grade'),
                    minWidth: 0,
                    maxWidth: double.infinity,
                    semanticLabel: home,
                    onPressed: () => c.sendPearlsHome(grade, send),
                    child: action(
                      Icons.home_rounded,
                      '+${send * Sleepsea.inlayOf(grade)}',
                      Palette.skyTop,
                    ),
                  ),
                ),
              ],
            )
          else
            Txt(
              tr('+{0}/s', [formatRate(Sleepsea.glowOf(grade))]),
              textAlign: TextAlign.center,
              style: baloo(14, weight: 700, color: Palette.textDim),
            ),
        ],
      ),
    );
  }
}

/// Driftlight Station: the divers, the workshop and the sorting table.
class StationSheet extends ConsumerWidget {
  const StationSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => SeaRules.of(m.game!)));
    final berths = s.level(SeaUpgrade.berths);
    final workshop = s.level(SeaUpgrade.workshop);
    final c = ref.read(gameProvider.notifier);
    return IslandSheet(
      purse: const _Purse(),
      picture: 'drift_station',
      id: 'station',
      title: 'Driftlight Station',
      help: 'divers',
      children: [
        for (var i = 0; i < berths; i++) _CrewCard(berth: i),
        const SizedBox(height: 4),
        TileGrid(
          children: [
            for (final u in SeaUpgrade.values)
              if (Sleepsea.upgrades[u]!.place == SeaPlace.station)
                SeaUpgradeRow(u),
          ],
        ),
        if (workshop > 0) ...[
          const SeaHeading('Polish pearls'),
          Txt(
            tr(
              '{0} pearls become 1 of the next kind, up to what your '
              'deepest layer holds.',
              [Sleepsea.polishCount],
            ),
            style: baloo(14, color: Palette.textDim),
          ),
          for (var g = 0; g < workshop; g++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  PearlCount(g, Sleepsea.polishCount, size: 30),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.arrow_forward_rounded, size: 18),
                  ),
                  PearlCount(g + 1, 1, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Txt(
                      g >= s.reached
                          ? tr('Reach {0} first', [
                              tr(Sleepsea.layers[g + 1].name),
                            ])
                          : tr('You have {0}', [s.pearls[g]]),
                      style: baloo(14, color: Palette.textDim),
                    ),
                  ),
                  PopButton(
                    key: Key('polish-$g'),
                    color: seaTeal,
                    onPressed: SeaRules.canPolish(s, g)
                        ? () => c.polishPearls(g)
                        : null,
                    child: const Txt('Polish'),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// One diver: where they are, where to send them, and their card.
class _CrewCard extends ConsumerWidget {
  const _CrewCard({required this.berth});

  final int berth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    // Rebuilt by the game's own ticks, so the countdown runs.
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final crew = Sleepsea.crew[berth];
    final trip = SeaRules.of(g).trips[berth];
    final back = SeaRules.tripBack(SeaRules.of(g), berth, c.now);
    final card = HelperCards.of(g, crew.id);
    final need = HelperCards.copiesForNext(g, crew.id);
    final more = ((SeaRules.crewBonus(g, berth) - 1) * 100).round();
    final up = HelperCards.canLevelUp(g, crew.id);
    return Card(
      key: Key('crew-$berth'),
      color: Palette.cardHigh,
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IslandPic('diver_$berth', height: 64),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Txt(
                        tr('{0} · Lv {1}', [crew.name, card.level]),
                        style: baloo(16, weight: 800),
                      ),
                      Txt(
                        more > 0
                            ? tr('{0} · brings {1}% more', [
                                tr(rarityName(Rarity.values[card.rarity])),
                                more,
                              ])
                            : rarityName(Rarity.values[card.rarity]),
                        style: baloo(
                          14,
                          weight: 700,
                          color: rarityColor(Rarity.values[card.rarity]),
                        ),
                      ),
                      if (need != null)
                        Row(
                          children: [
                            Expanded(
                              child: SoftBar(
                                value: (card.copies / need).clamp(0.0, 1.0),
                                height: 6,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Semantics(
                              label: tr('{0} of {1} cards to the next step', [
                                card.copies,
                                need,
                              ]),
                              excludeSemantics: true,
                              child: Txt(
                                '${card.copies}/$need',
                                style: baloo(14, color: Palette.textDim),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                if (up)
                  PopButton(
                    key: Key('crew-level-$berth'),
                    minWidth: 72,
                    semanticLabel: tr('Level up {0}', [crew.name]),
                    onPressed: () => c.levelUpCard(crew.id),
                    child: const Txt('Level up'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (back)
              PopButton(
                key: Key('unpack-$berth'),
                minWidth: double.infinity,
                maxWidth: double.infinity,
                onPressed: () {
                  final haul = c.unpackDiver(berth);
                  if (haul == null) return;
                  unawaited(
                    showHaul(
                      context,
                      haul,
                      title: tr('{0} is back', [crew.name]),
                    ),
                  );
                },
                child: const Txt('Back! Unpack the haul'),
              )
            else if (trip != null) ...[
              SoftBar(
                value:
                    1 -
                    SeaRules.tripLeft(trip, c.now).inSeconds /
                        (trip.minutes * 60),
                color: seaTeal,
                height: 10,
              ),
              const SizedBox(height: 3),
              Txt(
                tr('Diving in {0}. Back in {1}', [
                  tr(Sleepsea.layers[trip.layer].name),
                  formatDuration(SeaRules.tripLeft(trip, c.now)),
                ]),
                style: baloo(14, color: Palette.textDim),
              ),
            ] else
              Row(
                children: [
                  for (final (i, t) in Sleepsea.trips.entries.indexed) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: PopButton(
                        key: Key('send-$berth-${t.key}'),
                        minWidth: 0,
                        maxWidth: double.infinity,
                        color: seaTeal,
                        onPressed: () => c.sendDiver(berth, t.key),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Txt(tr('{0} min', [t.key])),
                            Txt(
                              tr('{0} pearls', [
                                (t.value * SeaRules.crewBonus(g, berth))
                                    .round(),
                              ]),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}
