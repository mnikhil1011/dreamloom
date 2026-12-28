import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/landmarks.dart';
import '../../../config/moon_tree.dart';
import '../../../config/roster.dart';
import '../../../config/stations.dart';
import '../../../config/town_ranks.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/economy.dart';
import '../../../game/engine/engine.dart';
import '../../../game/model/game_state.dart';
import '../../build/build_sheet.dart';
import '../../build/builder_look.dart';
import '../../build/group_tabs.dart';
import '../../build/landmark_sheet.dart';
import '../../home/go_to.dart';
import '../../home/station_cards.dart';
import '../../home/station_pictures.dart';
import '../../home/venue_sheet.dart';
import '../../islands/island_art.dart';
import '../../widgets/commission_card.dart';
import '../../widgets/common.dart';
import '../../widgets/content_widgets.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../moon_tree_screen.dart';

/// Room round a tab's list; the last row clears the dock.
EdgeInsets tabPadding(BuildContext context) =>
    EdgeInsets.fromLTRB(12, 6, 12, 16 + MediaQuery.paddingOf(context).bottom);

/// Everything to better (1.9): the three best on top, then building by
/// building, one kind at a time.
class UpgradesTab extends ConsumerStatefulWidget {
  const UpgradesTab({super.key});

  @override
  ConsumerState<UpgradesTab> createState() => _UpgradesTabState();
}

class _UpgradesTabState extends ConsumerState<UpgradesTab> {
  BuildGroup? _group;
  bool _canOnly = false;

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final group = _group ??= switch (GoalRules.bestBuy(g, now)) {
      final id? => Upgrades.tabOf(id),
      null => BuildGroup.weave,
    };
    final all = Upgrades.buildings(g, group);
    final shown = [
      for (final id in all)
        if (!_canOnly || Upgrades.of(g, id, now).any((u) => u.ready(g))) id,
    ];
    return Column(
      children: [
        GroupTabs(selected: group, onTap: (b) => setState(() => _group = b)),
        Expanded(
          child: ListView(
            key: const Key('upgrades-list'),
            padding: tabPadding(context),
            children: [
              const RecommendedRow(),
              // Town orders ask for the levels below.
              const CommissionPanel(),
              TileHeading(
                group.label,
                trailing: _CanBuy(
                  on: _canOnly,
                  onTap: () => setState(() => _canOnly = !_canOnly),
                ),
              ),
              for (final id in shown)
                Padding(
                  key: ValueKey('tile-$id'),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: UpgradeCard(id: id, canOnly: _canOnly),
                ),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Txt(
                    all.isEmpty ? 'Nothing here yet. Look in Build!' : 'Nothing to buy here right now. More light is coming!',
                    key: const Key('upgrades-none'),
                    textAlign: TextAlign.center,
                    style: baloo(16, weight: 700, color: Palette.textDim),
                  ),
                ),
              const TileHeading('Whole town'),
              TileGrid(
                children: [
                  const _TreeTile(),
                  _RankCard(level: GrowthRules.level(g)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The switch that hides what can't be paid yet.
class _CanBuy extends StatelessWidget {
  const _CanBuy({required this.on, required this.onTap});

  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: on,
    label: tr('Can buy now'),
    excludeSemantics: true,
    child: GestureDetector(
      key: const Key('can-buy-now'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
            decoration: BoxDecoration(
              color: on ? Palette.moonGold : const Color(0x22F4F1FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: on ? Palette.moonGold : const Color(0x55F4F1FF),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  on
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 18,
                  color: on ? Palette.skyTop : Palette.textDim,
                ),
                const SizedBox(width: 5),
                Txt(
                  'Can buy now',
                  style: baloo(
                    14,
                    weight: 700,
                    color: on ? Palette.skyTop : Palette.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The three best things to buy, each with its Go.
class RecommendedRow extends ConsumerStatefulWidget {
  const RecommendedRow({super.key});

  @override
  ConsumerState<RecommendedRow> createState() => _RecommendedRowState();
}

class _RecommendedRowState extends ConsumerState<RecommendedRow> {
  List<Upgrade> _best = const [];
  DateTime? _at;
  double _light = 0;

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    if (g.tutorialStep < GameState.tutorialDone) return const SizedBox.shrink();
    final now = ref.read(gameProvider.notifier).now;
    // Weighing every upgrade takes a moment: once a second, or at once
    // after a purchase, is enough.
    final at = _at;
    if (at == null ||
        g.dreamlight < _light ||
        now.difference(at).inMilliseconds.abs() >= 1000) {
      _best = Upgrades.best(g, now);
      _at = now;
    }
    _light = g.dreamlight;
    if (_best.isEmpty) return const SizedBox.shrink();
    final rest = _best.skip(1).toList();
    return Column(
      key: const Key('recommended'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 4),
        _BestNext(_best.first, onBought: () => setState(() => _at = null)),
        if (rest.isNotEmpty) const TileHeading('Good too'),
        // Large text: one line each, so the list below stays near.
        if (MediaQuery.textScalerOf(context).scale(14) > 18.5)
          for (final u in rest)
            Padding(
              key: Key('best-${u.building}'),
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: TileCard(
                lit: u.ready(g),
                padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 56,
                      child: IslandPic(
                        buildingPicture(g, u.building),
                        height: 50,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Txt(
                            buildingName(g, u.building),
                            style: baloo(15, weight: 800, height: 1.1),
                          ),
                          Txt(
                            _gain(g, u, now),
                            style: baloo(
                              14,
                              weight: 700,
                              color: Palette.moonGold,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GoButton(station: refOf(u.building)!),
                  ],
                ),
              ),
            )
        else
          TileGrid(
            tile: 96,
            most: 2,
            children: [
              for (final u in rest)
                PicTile(
                  key: Key('best-${u.building}'),
                  picture: IslandPic(
                    buildingPicture(g, u.building),
                    height: 62,
                  ),
                  height: 64,
                  lit: u.ready(g),
                  name: buildingName(g, u.building),
                  line: _gain(g, u, now),
                  lineColor: Palette.moonGold,
                  button: GoButton(station: refOf(u.building)!),
                ),
            ],
          ),
      ],
    );
  }

  static String _gain(GameState g, Upgrade u, DateTime now) {
    if (u.kind == UpKind.hire) return tr('Hire!');
    final light =
        Engine.stationRates(u.after!, now).income -
        Engine.stationRates(g, now).income;
    return light > 0
        ? tr('+{0}/s', [Economy.format(light, g)])
        : upgradeWhat(g, u);
  }
}

/// The one to buy next, over everything else (2.0): a picture, what it
/// brings, and the price as one wide button.
class _BestNext extends ConsumerWidget {
  const _BestNext(this.upgrade, {required this.onBought});

  final Upgrade upgrade;
  final VoidCallback onBought;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final u = upgrade;
    final name = buildingName(g, u.building);
    return TileCard(
      key: Key('best-${u.building}'),
      accent: Palette.moonGold,
      lit: u.ready(g),
      padding: const EdgeInsets.fromLTRB(8, 8, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                width: 84,
                child: IslandPic(buildingPicture(g, u.building), height: 76),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Txt(
                      'Best next',
                      style: baloo(14, weight: 800, color: Palette.moonGold),
                    ),
                    Txt(name, style: baloo(18, weight: 800, height: 1.1)),
                    Txt(
                      u.kind == UpKind.level
                          ? upgradeGain(g, u)
                          : [
                              tr(upgradeName(g, u)),
                              if (u.kind != UpKind.hire) upgradeGain(g, u),
                            ].where((t) => t.isNotEmpty).join('  '),
                      key: const Key('best-gain'),
                      style: baloo(
                        15,
                        weight: 700,
                        color: const Color(0xFF8FE3B0),
                      ).tabular,
                    ),
                  ],
                ),
              ),
              if (refOf(u.building) case final r?) ShowOnMap(station: r),
            ],
          ),
          const SizedBox(height: 8),
          BuyButton(
            key: const Key('best-buy'),
            label: u.kind == UpKind.hire ? 'Hire' : 'Upgrade',
            semanticLabel: '$name: ${tr(upgradeName(g, u))}',
            cost: u.cost,
            have: g.dreamlight,
            format: (v) => Economy.format(v, g),
            minWidth: 240,
            maxWidth: 420,
            onBuy: () {
              buyUpgrade(c, u);
              onBought();
            },
          ),
        ],
      ),
    );
  }
}

/// What an upgrade is, in a few words.
String upgradeName(GameState g, Upgrade u) {
  final loom = Roster.loomOf(u.building);
  final station = Roster.stationOf(u.building);
  final keeper = Stations.keeperName[station] ?? 'Helper';
  return switch (u.kind) {
    UpKind.level => 'Level up',
    UpKind.hire =>
      loom >= 0
          ? tr('Hire {0}', [Engine.loomDef(g, loom).helperName])
          : tr('Hire the {0}', [tr(keeper)]),
    UpKind.train => tr('Train the {0}', [tr(keeper)]),
    UpKind.carrier => 'One more carrier',
    UpKind.slippers => 'Faster slippers',
    UpKind.machine => switch (u.machine!) {
      Machine.polisher => 'Polisher',
      Machine.bottler => 'Bottler',
      Machine.ribboner => 'Ribboner',
    },
    UpKind.study => Research.byId[u.study]?.name ?? '',
  };
}

/// Buys [u].
void buyUpgrade(GameController c, Upgrade u) {
  final id = u.building;
  final loom = Roster.loomOf(id);
  final station = Roster.stationOf(id);
  switch (u.kind) {
    case UpKind.level:
      if (loom >= 0) {
        c.buyLoom(loom, mode: BuyMode.x1);
      } else if (Landmarks.of(id) case final d?) {
        c.levelLandmark(d);
      } else if (Roster.venueOf(id) case final v?) {
        c.buildVenue(v);
      } else {
        c.upgradeStation(station!);
      }
    case UpKind.hire:
      loom >= 0 ? c.hireHelper(loom) : c.hireKeeper(station!);
    case UpKind.train:
      c.trainKeeper(station!);
    case UpKind.carrier:
      c.buyCarrier();
    case UpKind.slippers:
      c.buyCarrierSpeed();
    case UpKind.machine:
      c.buyMachine(u.machine!);
    case UpKind.study:
      c.startResearch(u.study!);
  }
}

/// What it brings in plain words: "+20% dreams" (2.0).
String upgradeGain(GameState g, Upgrade u) {
  if (u.kind == UpKind.hire) return tr('Works without your taps');
  if (u.unit == UpUnit.none || u.after == null || u.before <= 0) {
    return upgradeWhat(g, u);
  }
  final p = (u.then / u.before - 1) * 100;
  if (p < 0.005) return '';
  final more = p >= 100
      ? formatCount(p.round())
      : p.toStringAsFixed(p < 1 ? 2 : 1).replaceFirst(RegExp(r'\.0$'), '');
  final what = u.unit == UpUnit.rate
      ? switch (Roster.stationOf(u.building)) {
          StationId.well => 'moonlight',
          StationId.post => 'deliveries',
          _ => 'dreams',
        }
      : 'dreamlight';
  return tr('+{0}% {1}', [more, tr(what)]);
}

/// What it brings: the number now and then, or words.
String upgradeWhat(GameState g, Upgrade u) {
  if (u.unit == UpUnit.none || u.after == null) {
    return switch (u.kind) {
      UpKind.hire => 'Works without your taps',
      UpKind.train => 'Does the job better',
      UpKind.machine => 'More helper cards',
      UpKind.study => Research.byId[u.study]?.description ?? '',
      _ => '',
    };
  }
  String show(double v) => switch (u.unit) {
    UpUnit.times => 'x${v.toStringAsFixed(2)}',
    UpUnit.light => Economy.format(v, g),
    _ => formatNumber(v),
  };
  final a = show(u.before), b = show(u.then);
  if (a == b) {
    final p = u.before <= 0 ? 0.0 : (u.then / u.before - 1) * 100;
    return p < 0.005 ? '' : '+${p.toStringAsFixed(p < 1 ? 2 : 1)}%';
  }
  return u.unit == UpUnit.times ? '$a → $b' : tr('{0} → {1}/s', [a, b]);
}

/// One building with all there is to buy for it.
class UpgradeCard extends ConsumerWidget {
  const UpgradeCard({super.key, required this.id, this.canOnly = false});

  final String id;
  final bool canOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final list = [
      for (final u in Upgrades.of(g, id, c.now))
        if ((!canOnly || u.ready(g)) && _near(g, u)) u,
    ];
    final level = buildingLevel(g, id);
    final job = GrowthRules.jobAt(g, id);
    final look = _look(g, level);
    final color = Upgrades.tabOf(id).color;
    return TileCard(
      accent: color,
      lit: list.any((u) => u.ready(g)),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  container: true,
                  child: InkWell(
                    key: Key('station-row-$id'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _open(context, ref),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 78,
                          child: IslandPic(buildingPicture(g, id), height: 66),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Txt(
                                buildingName(g, id),
                                style: baloo(17, weight: 800, height: 1.1),
                              ),
                              if (level != null)
                                Txt(
                                  look == null
                                      ? tr('Lv {0}', [formatCount(level)])
                                      : tr('Lv {0}, next look at {1}', [
                                          formatCount(level),
                                          look.$2,
                                        ]),
                                  style: baloo(
                                    14,
                                    weight: 600,
                                    color: Palette.textDim,
                                    height: 1.2,
                                  ),
                                ),
                              if (look != null) ...[
                                const SizedBox(height: 4),
                                SoftBar(value: look.$1, color: color),
                              ],
                              if (NewTag.show(g, id, level ?? 2))
                                const NewTag(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (refOf(id) case final r?) ShowOnMap(station: r),
            ],
          ),
          if (job != null)
            _Line(
              name: tr('Builders at work, {0} left', [
                formatDuration(GrowthRules.left(job, c.now)),
              ]),
              button: PopButton(
                key: Key('job-hurry-$id'),
                onPressed: () => BuildSheet.open(context, id),
                child: const Txt('Hurry'),
              ),
            ),
          for (final u in list)
            if (job == null || u.kind != UpKind.level) _UpgradeLine(upgrade: u),
        ],
      ),
    );
  }

  /// A machine far out of reach stays out of sight (2.0): it would only be
  /// one more price.
  static bool _near(GameState g, Upgrade u) =>
      u.kind != UpKind.machine ||
      u.machine == StationRules.nextMachine(g) ||
      (u.cost ?? 0) <= g.dreamlight * 4;

  /// The way to the next look, for what has looks.
  (double, int)? _look(GameState g, int? level) {
    if (level == null || Roster.venueOf(id) != null) return null;
    final loom = Roster.loomOf(id);
    final station = loom >= 0 ? StationId.looms : Roster.stationOf(id);
    if (station != StationId.looms &&
        station != StationId.well &&
        station != StationId.post) {
      return null;
    }
    final (share, next) = StepUps.star(g, station!, loom: loom < 0 ? 0 : loom);
    return next == null ? null : (share, next);
  }

  void _open(BuildContext context, WidgetRef ref) {
    if (Landmarks.of(id) case final d?) {
      LandmarkSheet.open(context, d);
      return;
    }
    if (Roster.venueOf(id) case final v?) {
      VenueSheet.open(context, v);
      return;
    }
    ref.read(gameProvider.notifier).markHint(NewTag.hint(id));
    showGameSheet<void>(
      context,
      // With "More" it is longer than a small phone's sheet.
      (ctx) => SingleChildScrollView(
        child: StationCard(
          selected: refOf(id)!,
          onClose: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }
}

class _UpgradeLine extends ConsumerWidget {
  const _UpgradeLine({required this.upgrade});

  final Upgrade upgrade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final u = upgrade;
    final id = u.building;
    final loom = Roster.loomOf(id);
    final station = Roster.stationOf(id);
    final name = upgradeName(g, u);
    return _Line(
      name: name,
      what: upgradeGain(g, u),
      dim: !u.ready(g),
      picture: switch (u.kind) {
        UpKind.hire || UpKind.train when loom < 0 => keeperPicture(
          station!,
          g.station(station).keeper ? g.station(station).keeperLevel : 1,
        ),
        UpKind.machine => 'props/machine_${u.machine!.name}',
        _ => null,
      },
      button: BuyButton(
        key: Key(switch (u.kind) {
          UpKind.level => 'station-up-$id',
          UpKind.machine => 'up-${u.machine!.name}',
          UpKind.study => 'up-${u.study}',
          final k => 'up-${k.name}-$id',
        }),
        label: '',
        semanticLabel: u.kind == UpKind.level
            ? tr('Upgrade the {0}', [tr(buildingName(g, id))])
            : name,
        cost: u.cost,
        have: g.dreamlight,
        format: (v) => Economy.format(v, g),
        lockedText: !u.busy || (u.cost ?? 0) > g.dreamlight
            ? null
            : u.kind == UpKind.study
            ? 'Studying'
            : u.kind == UpKind.hire
            ? 'Not yet'
            : 'Builders busy',
        onBuy: () => buyUpgrade(c, u),
      ),
    );
  }
}

/// A line of an [UpgradeCard]: words on the left, the button on the right;
/// one above the other where the text is large.
class _Line extends StatelessWidget {
  const _Line({
    required this.name,
    required this.button,
    this.what = '',
    this.picture,
    this.dim = false,
  });

  final String name;
  final String what;
  final String? picture;
  final Widget button;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final words = Semantics(
      container: true,
      child: Opacity(
        opacity: dim ? 0.72 : 1,
        child: Row(
          children: [
            if (picture != null) ...[
              SizedBox(width: 38, child: IslandPic(picture!, height: 36)),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Txt(name, style: baloo(15, weight: 700, height: 1.15)),
                  if (what.isNotEmpty)
                    Txt(
                      what,
                      style: baloo(
                        14,
                        weight: 700,
                        color: Palette.moonGold,
                        height: 1.2,
                      ).tabular,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: LayoutBuilder(
        builder: (context, box) {
          final large =
              box.maxWidth / (MediaQuery.textScalerOf(context).scale(14) / 14) <
              250;
          return large
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    words,
                    const SizedBox(height: 4),
                    Center(child: button),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: words),
                    const SizedBox(width: 8),
                    button,
                  ],
                );
        },
      ),
    );
  }
}

class _TreeTile extends ConsumerWidget {
  const _TreeTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final open = SkillRules.treeOpen(g);
    return PicTile(
      picture: IslandPic('menu_tree', height: 88, silhouette: !open),
      height: 88,
      accent: Palette.aurora[1],
      lit: open && Claimables.of(g).skillReady,
      name: 'Moon Tree',
      line: open
          ? tr('{0} of {1} grown', [g.skills.length, MoonTree.nodes.length])
          : tr('Town Level {0}', [MoonTree.unlockLevel]),
      extra: [if (open) Center(child: ShardAmount(g.shards))],
      button: open
          ? PopButton(
              key: const Key('open-tree'),
              color: Palette.aurora[1],
              semanticLabel: 'Open the Moon Tree',
              onPressed: () => MoonTreeScreen.open(context),
              child: const Txt('Open'),
            )
          : null,
    );
  }
}

/// The town's rank, for good.
class _RankCard extends StatelessWidget {
  const _RankCard({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final rank = TownRanks.rank(level);
    return PicTile(
      key: const Key('town-rank'),
      picture: IslandPic('menu_rank', height: 86, silhouette: rank == 0),
      height: 88,
      name: TownRanks.name(rank),
      line: rank > 0
          ? tr('+{0}% income', [(TownRanks.incomePerRank * 100 * rank).round()])
          : null,
      lineColor: Palette.moonGold,
      extra: [
        const SizedBox(height: 6),
        SoftBar(
          value: (level % TownRanks.every) / TownRanks.every,
          color: Palette.moonGold,
          height: 8,
        ),
        const SizedBox(height: 3),
        Txt(
          tr('Next at Town Level {0}', [TownRanks.nextAt(level)]),
          textAlign: TextAlign.center,
          style: baloo(14, color: Palette.textDim, height: 1.2),
        ),
      ],
    );
  }
}
