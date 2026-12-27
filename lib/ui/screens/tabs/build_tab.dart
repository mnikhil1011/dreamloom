import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/decor.dart';
import '../../../config/landmarks.dart';
import '../../../config/roster.dart';
import '../../../config/stations.dart';
import '../../../core/number_format.dart';
import '../../../game/engine/economy.dart';
import '../../../game/engine/engine.dart';
import '../../../game/model/game_state.dart';
import '../../build/build_sheet.dart';
import '../../build/builder_look.dart';
import '../../build/group_tabs.dart';
import '../../build/landmark_sheet.dart';
import '../../home/station_cards.dart' show mapRequestProvider;
import '../../islands/island_art.dart';
import '../../widgets/common.dart';
import '../../widgets/tiles.dart';
import '../../widgets/txt.dart';
import '../event_screen.dart';
import 'upgrades_tab.dart' show tabPadding;

/// What to build (1.9): the builders, then the six kinds of buildings. Of
/// each kind: what is being built, what can be, what stands, and the shapes
/// of what comes next.
class BuildTab extends ConsumerStatefulWidget {
  const BuildTab({super.key});

  /// How many shapes of buildings to come show in a kind.
  static const int misty = 3;

  /// Buildings whose kind was looked at while they could be built: no dot
  /// for them any more.
  static final Set<String> _seen = {};

  @override
  ConsumerState<BuildTab> createState() => _BuildTabState();
}

class _BuildTabState extends ConsumerState<BuildTab> {
  BuildGroup? _group;

  /// Where there is something to build; else where work goes on, or where
  /// the next building comes.
  static BuildGroup _start(GameState g) {
    final open = GrowthRules.open(g);
    final can = open.where((b) => GrowthRules.canBuild(g, b));
    final job = g.growth.jobs
        .map((j) => Roster.byId[j.id])
        .nonNulls
        .firstOrNull;
    if (LandmarkRules.next(g) case final d?) return d.tab;
    return (can.firstOrNull ?? open.firstOrNull ?? job ?? GrowthRules.next(g))
            ?.tab ??
        BuildGroup.homes;
  }

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final now = ref.read(gameProvider.notifier).now;
    final group = _group ??= _start(g);
    final can = [
      for (final b in Roster.all)
        if (GrowthRules.canBuild(g, b)) b,
    ];
    for (final b in can) {
      if (b.tab == group) BuildTab._seen.add(b.id);
    }
    final c = ref.read(gameProvider.notifier);
    final dots = {
      for (final b in can)
        if (!BuildTab._seen.contains(b.id)) b.tab,
      for (final d in Landmarks.all)
        if (d.tab != group && LandmarkRules.canMerge(g, d)) d.tab,
      if (DecorRules.ready(g, c.now) case final b? when b != group) b,
    };
    final works = [
      for (final d in Landmarks.all)
        if (d.tab == group &&
            LandmarkRules.shown(g, d) &&
            LandmarkRules.job(g, d.id) == null)
          d,
    ];
    final mine = [
      for (final b in Roster.all)
        if (b.tab == group) (b, GrowthRules.stage(g, b)),
    ];
    List<BuildingDef> at(BuildingStage s) => [
      for (final (b, stage) in mine)
        if (stage == s) b,
    ];
    final jobs = [
      for (final j in g.growth.jobs)
        if (Upgrades.tabOf(j.id) == group) j,
    ];
    final open = at(BuildingStage.open);
    final next = at(BuildingStage.locked).take(BuildTab.misty).toList();
    final built = [
      for (final d in Landmarks.all)
        if (d.tab == group &&
            LandmarkRules.stands(g, d.id) &&
            !LandmarkRules.gone(g, d.id))
          Landmarks.mapId(d.id),
      if (group == BuildGroup.gather) StationId.well.name,
      if (group == BuildGroup.deliver && Pipeline.postOpen(g))
        StationId.post.name,
      for (final b in at(BuildingStage.built)) b.id,
    ];
    void job(String id) => BuildSheet.open(context, id);
    return Column(
      children: [
        GroupTabs(
          selected: group,
          dots: dots,
          onTap: (b) => setState(() => _group = b),
        ),
        Expanded(
          child: ListView(
            key: const Key('build-tab'),
            padding: tabPadding(context),
            children: [
              const EventBanner(),
              BuildersRow(onJob: job),
              const SizedBox(height: 4),
              if (jobs.isNotEmpty) ...[
                const TileHeading('At work'),
                TileGrid(
                  children: [
                    for (final j in jobs)
                      PicTile(
                        key: Key('job-${j.id}'),
                        tapKey: Key('job-tap-${j.id}'),
                        onTap: () => job(j.id),
                        picture: IslandPic(
                          buildingPicture(g, j.id),
                          height: 86,
                        ),
                        height: 88,
                        lit: true,
                        accent: group.color,
                        name: buildingName(g, j.id),
                        line: formatDuration(GrowthRules.left(j, now)),
                        lineColor: Palette.moonGold,
                        extra: [
                          const SizedBox(height: 6),
                          SoftBar(value: GrowthRules.progress(j, now)),
                        ],
                        button: PopButton(
                          key: Key('job-hurry-${j.id}'),
                          onPressed: () => job(j.id),
                          child: const Txt('Hurry'),
                        ),
                      ),
                  ],
                ),
              ],
              if (works.isNotEmpty) LandmarkTiles(defs: works),
              if (open.isNotEmpty) ...[
                const TileHeading('Ready to build'),
                TileGrid(
                  children: [
                    for (final b in open)
                      PicTile(
                        key: Key('plan-${b.id}'),
                        tapKey: Key('plan-tap-${b.id}'),
                        onTap: () => job(b.id),
                        picture: IslandPic(
                          buildingPicture(g, b.id),
                          height: 86,
                        ),
                        height: 88,
                        lit: GrowthRules.canBuild(g, b),
                        accent: group.color,
                        name: b.name,
                        line: b.line,
                        extra: [
                          Txt(
                            formatDuration(
                              Duration(
                                seconds: GrowthRules.buildSeconds(g, b).ceil(),
                              ),
                            ),
                            textAlign: TextAlign.center,
                            style: baloo(14, weight: 700),
                          ),
                        ],
                        button: BuildButton(def: b),
                      ),
                  ],
                ),
              ],
              if (built.isNotEmpty) ...[
                const TileHeading('In your town'),
                TileGrid(
                  children: [
                    for (final id in built)
                      PicTile(
                        key: Key('built-$id'),
                        tapKey: Key('built-tap-$id'),
                        onTap: () => _show(id),
                        picture: IslandPic(buildingPicture(g, id), height: 80),
                        height: 82,
                        accent: group.color,
                        name: buildingName(g, id),
                        tag: switch (buildingLevel(g, id)) {
                          final l? => tr('Lv {0}', [formatCount(l)]),
                          null => null,
                        },
                      ),
                  ],
                ),
              ],
              if (DecorRules.next(g, group) case final piece?
                  when GrowthRules.level(g) >= Decor.opensAt(group, 0) - 3) ...[
                const TileHeading('Make it pretty'),
                TileGrid(
                  children: [
                    PicTile(
                      key: Key('decor-${group.name}'),
                      picture: IslandPic(
                        piece.picture,
                        height: 80,
                        silhouette: !DecorRules.open(g, group),
                        mist: const Color(0xFF6F66B8),
                      ),
                      height: 82,
                      accent: group.color,
                      lit:
                          !DecorRules.rests(g, c.now) &&
                          g.dreamlight >=
                              (DecorRules.cost(g, group) ?? double.infinity),
                      name: piece.name,
                      tag: '${DecorRules.count(g, group)}/${Decor.most}',
                      line: DecorRules.open(g, group)
                          ? tr('+{0}% for the town', [Decor.share * 100])
                          : tr('Town Level {0}', [
                              DecorRules.opensAt(g, group),
                            ]),
                      lineColor: Palette.moonGold,
                      button: DecorRules.open(g, group)
                          ? BuyButton(
                              key: Key('decor-buy-${group.name}'),
                              label: 'Add',
                              semanticLabel: tr('Add: {0}', [tr(piece.name)]),
                              cost: DecorRules.cost(g, group),
                              have: g.dreamlight,
                              format: (v) => Economy.format(v, g),
                              lockedText: DecorRules.rests(g, c.now)
                                  ? 'Tomorrow'
                                  : null,
                              onBuy: () => c.addDecor(group),
                            )
                          : null,
                    ),
                  ],
                ),
              ],
              if (next.isNotEmpty) ...[
                const TileHeading('Still in the mist'),
                TileGrid(
                  children: [for (final b in next) MistTile(building: b)],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// There, on the map.
  void _show(String id) {
    final r = refOf(id);
    if (r != null) ref.read(mapRequestProvider.notifier).show(r);
  }
}
