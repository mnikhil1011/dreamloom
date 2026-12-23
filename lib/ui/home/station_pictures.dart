import '../../config/stations.dart';
import 'station_cards.dart';
import '../../config/towns.dart';
import '../../game/model/game_state.dart';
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
    ),
  };
}

/// The picture of [id] from [level] on.
String lookPicture(GameState g, StationId id, int level) =>
    _looks(g, id, level);

String _looks(GameState g, StationId id, int level) {
  final all = BuildingAlbum.looks(g, id);
  final now = all.lastWhere((l) => level >= l.level, orElse: () => all.first);
  return now.asset.replaceFirst('assets/3d/webp/', '').split('.').first;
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
