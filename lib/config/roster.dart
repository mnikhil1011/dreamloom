/// Every building of the town: when it opens, what it costs and which tab
/// of the Build menu it stands in (1.9). A building opens at its Town
/// Level and is then bought and built; nothing opens on a clock.
library;

import 'balance.dart';
import 'growth.dart';
import 'minigames.dart';
import 'stations.dart';
import 'venues.dart';

/// The tabs of the Build and Upgrades menus.
enum BuildGroup {
  homes('Homes'),
  gather('Gather'),
  weave('Weave'),
  deliver('Deliver'),
  fun('Fun'),
  helpers('Helpers');

  const BuildGroup(this.label);

  final String label;
}

class BuildingDef {
  const BuildingDef({
    required this.id,
    required this.name,
    required this.line,
    required this.tab,
    required this.level,
    this.dear = 1,
  });

  /// Its place on the map ('loom_3', 'works', 'venue_inn', 'game_bottle').
  /// Saved: never rename.
  final String id;
  final String name;

  /// What it does, in a few words.
  final String line;
  final BuildGroup tab;

  /// The Town Level it opens at.
  final int level;

  /// The second and third building of one level cost a little more.
  final double dear;

  double get cost => TownLevels.price(level) * dear;
  double get seconds => Builders.buildSeconds(level);
}

abstract final class Roster {
  static String loomId(int i) => 'loom_$i';
  static String venueId(String id) => 'venue_$id';
  static String gameId(String id) => 'game_$id';

  /// The loom of a map id, or -1.
  static int loomOf(String id) =>
      id.startsWith('loom_') ? int.tryParse(id.substring(5)) ?? -1 : -1;

  static VenueDef? venueOf(String id) =>
      id.startsWith('venue_') ? Venues.byId[id.substring(6)] : null;

  static MinigameDef? gameOf(String id) =>
      id.startsWith('game_') ? Minigames.byId[id.substring(5)] : null;

  /// The station of a map id: 'well', 'post', 'works'...
  static StationId? stationOf(String id) =>
      id == Unlocks.boardId ? null : StationId.values.asNameMap()[id];

  static BuildingDef _station(StationId id, String unlock, BuildGroup tab) {
    final u = Unlocks.byId[unlock]!;
    return BuildingDef(
      id: id.name,
      name: u.title,
      line: u.blurb,
      tab: tab,
      level: u.level,
    );
  }

  static BuildGroup _venueTab(VenueDef v) => switch (v.kind) {
    VenueKind.treat ||
    VenueKind.tea ||
    VenueKind.away ||
    VenueKind.guests ||
    VenueKind.shards => BuildGroup.helpers,
    _ => BuildGroup.fun,
  };

  /// In the order they open.
  static final List<BuildingDef> all = _sorted([
    for (final (i, l) in Balance.looms.indexed)
      if (i > 0)
        BuildingDef(
          id: loomId(i),
          name: l.title,
          line: 'Spins a new kind of dream.',
          tab: BuildGroup.weave,
          level: l.townLevel,
        ),
    _station(StationId.works, 'works', BuildGroup.weave),
    _station(StationId.lantern, 'lantern', BuildGroup.helpers),
    _station(StationId.boulevard, 'boulevard', BuildGroup.homes),
    _station(StationId.market, 'market', BuildGroup.deliver),
    _station(StationId.library, 'library', BuildGroup.helpers),
    _station(StationId.edge, 'edge', BuildGroup.helpers),
    _station(StationId.gate, 'gate', BuildGroup.fun),
    BuildingDef(
      id: Unlocks.boardId,
      name: Unlocks.byId[Unlocks.boardId]!.title,
      line: Unlocks.byId[Unlocks.boardId]!.blurb,
      tab: BuildGroup.helpers,
      level: Unlocks.byId[Unlocks.boardId]!.level,
    ),
    for (final v in Venues.all)
      BuildingDef(
        id: venueId(v.id),
        name: v.name,
        line: v.line,
        tab: _venueTab(v),
        level: v.level,
      ),
    for (final m in Minigames.shipped)
      BuildingDef(
        id: gameId(m.id),
        name: m.building,
        line: m.line,
        tab: BuildGroup.fun,
        level: m.level,
      ),
  ]);

  /// By level; the second building of a level costs 15% more, the third
  /// 30%.
  static List<BuildingDef> _sorted(List<BuildingDef> list) {
    final byLevel = [for (final (i, b) in list.indexed) (b, i)]
      ..sort((a, b) {
        final d = a.$1.level.compareTo(b.$1.level);
        return d != 0 ? d : a.$2.compareTo(b.$2);
      });
    final out = <BuildingDef>[];
    var same = 0;
    for (final (b, _) in byLevel) {
      same = out.isNotEmpty && out.last.level == b.level ? same + 1 : 0;
      out.add(
        BuildingDef(
          id: b.id,
          name: b.name,
          line: b.line,
          tab: b.tab,
          level: b.level,
          dear: 1 + 0.15 * same,
        ),
      );
    }
    return List.unmodifiable(out);
  }

  static final Map<String, BuildingDef> byId = {for (final b in all) b.id: b};
}
