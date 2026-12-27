import '../../config/stations.dart';
import 'station_cards.dart';
import '../../config/towns.dart';
import '../../game/engine/engine.dart';
import '../../game/model/game_state.dart';
import '../islands/island_art.dart';
import 'building_album.dart';
import 'town_map.dart';

/// The picture of a station as it looks now, for [IslandPic].
String stationPicture(GameState g, StationRef r) {
  final id = r.station;
  final level = id == StationId.looms
      ? g.looms[r.loom].level
      : g.station(id).level;
  String tier(String base) => '${base}_${TownMap.townTier(level)}';
  return switch (id) {
    StationId.market => tier('market/market_stall'),
    StationId.library => 'hill/observatory_open',
    StationId.edge => tier('edge/watchtower'),
    StationId.boulevard => 'boulevard/parade_float_moon',
    StationId.gate => 'showpieces/moon_gate_${TownMap.gatePower(g, true)}',
    StationId.well ||
    StationId.looms ||
    StationId.post ||
    StationId.lantern ||
    StationId.works => _looks(
      g,
      id,
      id == StationId.works ? BuildingAlbum.worksLevel(g) : level,
      r.loom,
    ),
  };
}

/// The picture of [id] from [level] on; a loom's has its own roof colour,
/// as on the map.
String lookPicture(GameState g, StationId id, int level, {int loom = 0}) =>
    _looks(g, id, level, loom);

String _looks(GameState g, StationId id, int level, int loom) {
  final all = BuildingAlbum.looks(g, id);
  final now = all.lastWhere((l) => level >= l.level, orElse: () => all.first);
  final name = now.asset.replaceFirst('assets/3d/webp/', '').split('.').first;
  return id == StationId.looms
      ? IslandPic.roofed(name, Engine.loomDef(g, loom).color)
      : name;
}

/// The keeper of [id] in the clothes of [level].
String keeperPicture(StationId id, int level) =>
    'portraits/portrait_${TownMap.roleOf(id)?.name ?? 'wellkeeper'}_'
    '${level >= 25 ? 'l25' : 'l1'}';

/// A town on the map of nights.
String townPicture(TownTwist twist) => switch (twist) {
  TownTwist.hearth => 'village/village_cottage_a',
  TownTwist.tides => 'harbour/harbour_lighthouse',
  TownTwist.winds => 'isles/isles_workshop_t2',
};
