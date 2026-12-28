import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../shop/short_sheet.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/growth.dart';
import '../../config/landmarks.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../config/venues.dart';
import '../../core/number_format.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../home/station_cards.dart';
import '../home/station_pictures.dart';
import '../home/town_map.dart';
import '../islands/island_art.dart';
import '../screens/dialogs.dart';
import '../widgets/common.dart';
import '../widgets/content_widgets.dart';
import '../widgets/tiles.dart';
import '../widgets/txt.dart';

/// The picture of a building of the roster, for [IslandPic]: as it stands,
/// or as it will.
String buildingPicture(GameState g, String id) {
  if (Landmarks.of(id) case final d?) {
    return TownMap.landmarkPicture(
      d,
      LandmarkRules.stateOf(g, d.id)?.level ?? 1,
    );
  }
  // Its next look, while builders are at it.
  if (GrowthRules.jobAt(g, id)?.kind == BuildKind.look) {
    final loom = Roster.loomOf(id);
    final station = loom >= 0 ? StationId.looms : Roster.stationOf(id);
    if (station != null) {
      final level = loom >= 0 ? g.looms[loom].level : g.station(station).level;
      return lookPicture(g, station, level + 1, loom: loom < 0 ? 0 : loom);
    }
  }
  if (Roster.loomOf(id) case final i when i >= 0) {
    return stationPicture(g, StationRef.loom(i));
  }
  if (Roster.venueOf(id) case final v?) {
    return choicePicture(g, id, GrowthRules.jobAt(g, id)?.to) ??
        venuePicture(g, VenueRules.face(g, v));
  }
  if (id == Unlocks.boardId) return 'market/request_board';
  if (Roster.gameOf(id) case final m?) {
    return m.id == 'nightmare_run'
        ? 'edge/watchtower_1'
        : 'edge/nightmare_lab_1';
  }
  return stationPicture(g, StationRef(Roster.stationOf(id) ?? StationId.well));
}

/// A place at work, as it stands or as it will at first.
String venuePicture(GameState g, VenueDef d) {
  final level = g.venues.venue(d.id).level;
  return 'venues/${TownMap.venueSprite(d, level < 1 ? 1 : level, 0, on: true)}';
}

/// What choice [pick] on the plot of building [id] looks like.
String? choicePicture(GameState g, String id, String? pick) {
  if (pick == null || pick.isEmpty) return null;
  if (Roster.venueOf(id) case final v?) {
    for (final c in v.choices) {
      if (c.pick == pick) return venuePicture(g, c);
    }
    return null;
  }
  return 'props/machine_$pick';
}

/// Its name, also for the well and the Post, which always stood. A plot
/// with a choice has the name of what stands there, or is being built.
String buildingName(GameState g, String id) =>
    (Landmarks.of(id) == null
        ? null
        : LandmarkRules.nameOf(g, Landmarks.of(id)!)) ??
    (Roster.venueOf(id) != null &&
            (GrowthRules.isBuilt(g, id) || GrowthRules.jobAt(g, id) != null)
        ? VenueRules.face(g, Roster.venueOf(id)!).name
        : null) ??
    Roster.byId[id]?.name ??
    stationName(
      g,
      Roster.loomOf(id) >= 0
          ? StationRef.loom(Roster.loomOf(id))
          : StationRef(Roster.stationOf(id) ?? StationId.well),
    );

/// Its level, where it has one.
int? buildingLevel(GameState g, String id) {
  if (Landmarks.of(id) case final d?) {
    return LandmarkRules.stateOf(g, d.id)?.level;
  }
  final loom = Roster.loomOf(id);
  if (loom >= 0) return g.looms[loom].level;
  if (Roster.venueOf(id) case final v?) return g.venues.venue(v.id).level;
  if (Roster.gameOf(id) != null || id == Unlocks.boardId) return null;
  return switch (Roster.stationOf(id)) {
    null || StationId.gate || StationId.works => null,
    final s => StationRules.level(g, s),
  };
}

/// What to fly to for building [id]; null for the games, which open from
/// their button.
StationRef? refOf(String id) => Roster.venueOf(id) != null
    ? StationRef.venue(id.substring(6))
    : id == Unlocks.boardId
    ? const StationRef.board()
    : StationRef.fromSprite(id);

/// Everyone who builds: who is busy with what, and who sleeps.
class BuildersRow extends ConsumerWidget {
  const BuildersRow({super.key, this.onJob});

  final void Function(String id)? onJob;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final c = ref.read(gameProvider.notifier);
    final jobs = g.growth.jobs;
    final gems = GrowthRules.builderGems(g);
    return SingleChildScrollView(
      key: const Key('builders'),
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < g.growth.builders; i++)
            _Builder(
              key: Key('builder-$i'),
              top: i < jobs.length
                  ? IslandPic(buildingPicture(g, jobs[i].id), height: 34)
                  : const Icon(
                      Icons.bedtime_rounded,
                      size: 22,
                      color: Palette.textDim,
                    ),
              line: i < jobs.length
                  ? formatDuration(GrowthRules.left(jobs[i], c.now))
                  : tr('Ready'),
              busy: i < jobs.length,
              onTap: i < jobs.length && onJob != null
                  ? () => onJob!(jobs[i].id)
                  : null,
            ),
          if (gems != null)
            _Builder(
              key: const Key('hire-builder'),
              top: const Icon(
                Icons.add_circle_rounded,
                size: 28,
                color: Palette.moonGold,
              ),
              gems: gems,
              line: formatCount(gems),
              busy: false,
              onTap: () async {
                if (g.stars < gems) {
                  await ShortSheet.open(
                    context,
                    cost: gems.toDouble(),
                    gems: true,
                    what: tr('One more builder, for good.'),
                  );
                  return;
                }
                if (await confirmSpend(
                  context,
                  ref,
                  what: tr('One more builder, for good.'),
                  price: tr('{0} gems', [gems]),
                  big: true,
                )) {
                  c.hireBuilder();
                }
              },
            ),
        ],
      ),
    );
  }
}

class _Builder extends StatelessWidget {
  const _Builder({
    super.key,
    required this.top,
    required this.line,
    required this.busy,
    this.gems,
    this.onTap,
  });

  final Widget top;
  final String line;
  final bool busy;
  final int? gems;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: gems != null
        ? tr('Hire a builder for {0} gems', [gems])
        : busy
        ? tr('Builder at work, {0} left', [line])
        : tr('Builder: ready to work'),
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Container(
          width: 84,
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
          decoration: BoxDecoration(
            color: busy ? const Color(0x33F6C75A) : const Color(0x22F4F1FF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: busy ? Palette.moonGold : const Color(0x44F4F1FF),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    if (gems == null)
                      Align(
                        alignment: Alignment.bottomLeft,
                        child: Opacity(
                          opacity: busy ? 1 : 0.75,
                          child: const IslandPic(
                            'folk/villager_mint_idle',
                            height: 46,
                          ),
                        ),
                      ),
                    Align(
                      alignment: gems == null
                          ? Alignment.topRight
                          : Alignment.center,
                      child: top,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (gems != null) ...[
                      const GameIcon('cur_star', size: 16),
                      const SizedBox(width: 3),
                    ],
                    Txt(
                      line,
                      maxLines: 1,
                      style: baloo(
                        14,
                        weight: 700,
                        color: busy ? Palette.moonGold : Palette.text,
                      ).tabular,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The Town Level beside the light: the number in a ring that fills.
class TownLevelBadge extends ConsumerWidget {
  const TownLevelBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (level, share, rested) = ref.watch(
      gameProvider.select(
        (m) => (
          GrowthRules.level(m.game!),
          (GrowthRules.fraction(m.game!) * 200).floor() / 200,
          m.game!.growth.rest > 0,
        ),
      ),
    );
    return Semantics(
      button: true,
      label: tr('Town Level {0}, {1}% to the next', [
        level,
        (share * 100).floor(),
      ]),
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('town-level'),
        behavior: HitTestBehavior.opaque,
        onTap: () => TownLevelSheet.open(context),
        child: SizedBox.square(
          dimension: 50,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF6A55C4), Color(0xFF2F2468)],
                  ),
                  boxShadow: [
                    BoxShadow(color: Color(0x66000010), blurRadius: 8),
                  ],
                ),
              ),
              SizedBox.square(
                dimension: 44,
                child: CircularProgressIndicator(
                  value: share,
                  strokeWidth: 5,
                  strokeCap: StrokeCap.round,
                  color: Palette.moonGold,
                  backgroundColor: const Color(0x44F4F1FF),
                ),
              ),
              // Well rested: the bar fills twice as fast.
              if (rested)
                const Positioned(
                  key: Key('town-rested'),
                  right: 0,
                  top: 0,
                  child: Icon(
                    Icons.keyboard_double_arrow_up_rounded,
                    size: 17,
                    color: Palette.moonGold,
                    shadows: [Shadow(color: Color(0xFF2F2468), blurRadius: 4)],
                  ),
                ),
              MediaQuery.withNoTextScaling(
                child: Txt(
                  '$level',
                  key: const Key('town-level-number'),
                  style: baloo(18, weight: 800, height: 1).tabular,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the Town Level is, how far the next one is, and what it opens.
class TownLevelSheet extends ConsumerWidget {
  const TownLevelSheet({super.key});

  static Future<void> open(BuildContext context) =>
      showGameSheet<void>(context, (_) => const TownLevelSheet());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final level = GrowthRules.level(g);
    final last = level >= TownLevels.max;
    final next = [
      for (final b in Roster.all)
        if (b.level > level) b,
    ].take(4).toList();
    return SingleChildScrollView(
      key: const Key('town-level-sheet'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetTitle(tr('Town Level {0}', [level])),
          const SizedBox(height: 4),
          SoftBar(value: GrowthRules.fraction(g), height: 14),
          const SizedBox(height: 8),
          Txt(
            last
                ? 'The brightest town there is!'
                : 'Everything you buy fills the bar.',
            textAlign: TextAlign.center,
            style: baloo(16, weight: 700),
          ),
          if (!last && g.growth.rest > 0)
            Txt(
              'Well rested! It fills twice as fast.',
              key: const Key('town-rested-line'),
              textAlign: TextAlign.center,
              style: baloo(16, weight: 700, color: Palette.moonGold),
            ),
          if (!last) ...[
            const SizedBox(height: 8),
            // On two lines where big text needs it.
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              children: [
                Txt(
                  tr('Level {0} brings', [level + 1]),
                  style: baloo(15, color: Palette.textDim),
                ),
                Row(
                  key: const Key('town-level-brings'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ShardAmount(GrowthRules.levelShards(g, level + 1)),
                    if (TownLevels.gemsAt(level + 1) case final gems
                        when gems > 0) ...[
                      const SizedBox(width: 10),
                      const GameIcon('cur_star', size: 20),
                      const SizedBox(width: 3),
                      Txt('$gems', style: baloo(16, weight: 800)),
                    ],
                  ],
                ),
              ],
            ),
          ],
          if (next.isNotEmpty) ...[
            const TileHeading('Still in the mist'),
            TileGrid(
              tile: 130,
              children: [for (final b in next) MistTile(building: b)],
            ),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// A building of a level to come: its shape, its level and its price.
class MistTile extends ConsumerWidget {
  const MistTile({super.key, required this.building});

  final BuildingDef building;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    return PicTile(
      key: Key('mist-${building.id}'),
      picture: IslandPic(
        buildingPicture(g, building.id),
        height: 80,
        silhouette: true,
        mist: const Color(0xFF6F66B8),
      ),
      height: 82,
      name: building.name,
      line: tr('Town Level {0}', [building.level]),
      lineColor: Palette.moonGold,
    );
  }
}
