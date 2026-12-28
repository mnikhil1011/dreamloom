import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart' show Icons;

import '../../game/engine/offers.dart';
import '../../app/theme.dart' show Palette;
import '../../config/decor.dart';
import '../../config/folk.dart';
import '../../game/engine/folk.dart';
import '../../config/goals.dart';
import '../../config/landmarks.dart';
import '../../config/venues.dart';
import '../../config/balance.dart';
import '../../config/roster.dart';
import '../../config/stations.dart';
import '../../config/towns.dart';
import '../../config/week.dart';
import '../../core/number_format.dart';
import '../../game/engine/economy.dart';
import '../../game/engine/engine.dart';
import '../../game/engine/islands.dart';
import '../../game/model/game_state.dart';
import 'luma_guide.dart' show LumaGuideState;
import '../world/clock_hands.dart';
import '../world/crew.dart';
import '../world/sprite_catalog.dart';
import '../world/sprite_manifest.dart';
import '../world/world_camera.dart';
import '../world/world_scene.dart';
import 'calm.dart';
import 'station_cards.dart' show StationRef, stationName;
import '../../ui/widgets/txt.dart';

/// Where everything stands on the big night map, and how the scene is
/// kept in step with the game.
///
/// The map is Districts.width x Districts.height cells (12 x 9). Cells
/// map to the projected plane (u = x − z across the screen, v = x + z
/// down it), so the district grid reads as a grid on screen: three
/// columns and three rows of districts, Lantern Square in the middle.
/// At zoom 1 that is about four phone screens across and two down; at
/// the 0.6 zoom-out a little over two by one.
abstract final class TownMap {
  /// The building of the flow worker [crew] works in, by map id; null for
  /// everyone else.
  static String? workplace(String crew) => crew.startsWith('helper_')
      ? 'loom_${crew.substring(7)}'
      : crew == 'keeper_well' || crew == 'keeper_post'
      ? crew.substring(7)
      : null;

  /// Projected units per map cell, across and down.
  static const double cellU = 4.2;
  static const double cellV = 9.0;

  /// The world point at projected (u, v).
  static WorldPoint uv(double u, double v, [double y = 0]) =>
      WorldPoint((u + v) / 2, (v - u) / 2, y);

  /// The centre of district [d] in the world.
  static WorldPoint centreOf(DistrictId d) {
    final def = Districts.byId(d);
    final cx = def.x + def.w / 2 - Districts.width / 2;
    final cy = def.y + def.h / 2 - Districts.height / 2;
    return uv(cx * cellU, cy * cellV);
  }

  /// How far a district's buildings reach from its centre (world units).
  static double radiusOf(DistrictId d) => d == DistrictId.square ? 6.2 : 4.3;

  /// Camera bounds (projected units): the whole map plus a margin, more
  /// at the top and bottom so the northern edge scrolls clear of the top
  /// bar and the southern edge clear of a station card.
  static const Rect bounds = Rect.fromLTRB(-27, -50, 27, 44);

  /// The night meadow under everything.
  static const double groundRadius = 28;

  /// Hex cell centres, as in the renderer's layouts: `[2q + r, √3·r]`.
  static WorldPoint hex(double q, double r) =>
      WorldPoint(2 * q + r, math.sqrt(3) * r);

  /// The eight loom workshops around the Moon Well, in loom order: the
  /// first four share the opening view with the well and the Post (1.8).
  /// The sixth stands clear of the Dream Theater, which hid it whole.
  static final List<WorldPoint> loomPlots = [
    hex(-1, -1),
    const WorldPoint(1.15, -2.55),
    hex(-1, 2),
    hex(2, 0),
    hex(-2, 1),
    const WorldPoint(-5.6, 1.3),
    hex(-2, 2),
    hex(3, -2),
  ];

  static const WorldPoint well = WorldPoint(0, 0);
  static final WorldPoint post = hex(0, -2.6);
  static const WorldPoint lantern = WorldPoint(-5.0, -1.4);

  /// The little bay where the Dream Boat lies wrecked, later its pier
  /// (1.6).
  static const WorldPoint cove = WorldPoint(2.4, 5.6);

  /// The first-nighters' lantern, on the square (1.6 launch).
  static const WorldPoint keepsake = WorldPoint(-0.4, 1.5);

  /// What the town's folk made, each by its maker's place (1.9).
  static final Map<Folk, List<WorldPoint>> keepsakes = {
    Folk.dewey: const [WorldPoint(-1.9, 0.5), WorldPoint(-2.2, -1.9)],
    Folk.pell: [
      WorldPoint(post.x - 2.3, post.z + 0.2),
      WorldPoint(post.x + 2.4, post.z - 0.8),
    ],
  };

  /// The Festival Lawn (2.0), on the open ground south of the town: where
  /// each prize of [Week.prizes] stands, in rows, and how big it is.
  static final Map<String, (WorldPoint, double)> lawn = {
    for (final (i, p) in Week.prizes.keys.indexed)
      p: (
        i < 4
            ? uv(1.4 + 1.82 * i, 24.3)
            : uv(3.22 + 1.82 * ((i - 4) % 3), 27.4 + 3.25 * ((i - 4) ~/ 3)),
        lawnScale[p] ?? 1,
      ),
  };

  static final WorldPoint lawnCentre = uv(4.4, 30.3);

  static const Map<String, double> lawnScale = {
    'parade_float_star': 0.66,
    'parade_float_moon': 0.63,
    'harbour_boat_small': 1.04,
    'street_wheel': 1.1,
    'show_gala': 0.52,
    'isles_kite': 0.8,
    'parade_float_sheep': 0.61,
    'chest_star': 0.87,
    'street_lullaby': 1.1,
    'harbour_lighthouse': 0.44,
    'street_frog': 1.1,
    'street_coaster': 1.1,
    'show_cat': 0.7,
  };

  /// The Kindred Lantern of friends brought to the game (1.7).
  static const WorldPoint kindred = WorldPoint(1.9, 1.3);

  /// The bench for two, once a friendship is as close as it gets.
  static const WorldPoint bench = WorldPoint(0.9, 1.7);

  /// Where dream drops float: open ground between the buildings, all in
  /// the opening view and in sight of the biggest town too.
  static final drops = [
    uv(-2.0, 3.9, 1.5),
    uv(3.6, 4.5, 1.5),
    uv(-2.6, -4.1, 1.1),
    uv(-3.4, 5.0, 0.7),
    uv(1.6, -6.8, 1.1),
  ];

  /// Where a worker stands at the building on [p]: just in front.
  static WorldPoint door(WorldPoint p) => WorldPoint(p.x + 0.45, p.z + 1.0);

  /// Where dreams are handed over at the Post, and the pile beside it.
  static final WorldPoint porch = WorldPoint(post.x + 0.9, post.z + 0.7);
  static final WorldPoint pile = WorldPoint(post.x + 1.35, post.z + 0.15);

  /// The sleepers' cottages. The first is right behind the Post: what a
  /// letter pays is seen where it was sent from.
  static const homes = [
    (WorldPoint(-5.4, -4.3), 'a'),
    (WorldPoint(5.4, -1.0), 'b'),
    (WorldPoint(-4.6, 4.0), 'b'),
    (WorldPoint(6.4, -4.4), 'a'),
  ];

  /// Where the places people visit stand (1.8), by venue id.
  static final venues = {
    'theater': const WorldPoint(4.7, 3.7),
    'fountain': uv(4.4, 10.4),
    'bakery': uv(-2.7, 13),
    'bandstand': uv(2.7, 14.6),
    'clock': uv(-6.6, 13.4),
    // Round C: down the street, and the pier by the water.
    'teahouse': uv(8.8, 13.6),
    'menagerie': uv(-2.8, 19.2),
    'inn': uv(6.4, 19.8),
    'pier': uv(-8.4, 6.6),
    'mender': uv(2.0, 20.8),
    'museum': uv(-7.6, 19.4),
    'fairground': uv(11.2, 18.6),
    // 1.9: behind the square, and on either side of the street.
    'well2': uv(-7.2, -12.5),
    'post2': uv(7.4, -12.8),
    'hammocks': uv(-13.2, 11),
    'grove': uv(-12.8, -9.6),
    'lodge': uv(12.8, -9.6),
    'dyes': uv(14.4, 11.2),
    'planes': uv(13.6, -18.8),
    'houses': uv(-14, 19.4),
    'net': uv(-13.6, -18.8),
    'mill': uv(17.4, 19.2),
    // The late town: rings further out, kind by kind.
    'lofts': uv(-20.5, 15),
    'apartments': uv(-20.5, 24),
    'towers': uv(-14.5, 27.5),
    'palace': uv(-20.5, 32),
    'dairy': uv(-20.5, -14),
    'orchard': uv(-8, -19.5),
    'comets': uv(-8.2, -34),
    'pillows': uv(21.5, 14),
    'studio': uv(23, 22.5),
    'moonmill': uv(16, 26.5),
    'forge': uv(22.5, 30.5),
    'couriers': uv(20.5, -14),
    'train': uv(8, -19.5),
    'balloons': uv(8.6, -27.5),
    'airship': uv(22, -20.5),
    'bridge': uv(8.2, -35),
    'maze': uv(-7.5, 26.5),
    'nightstage': uv(-7.5, 34),
    'aurora': uv(0, -36.5),
    'archive': uv(22, 7),
  };

  /// Where landmarks rise (1.9). The spring and the tower take the place of
  /// the well and the Post; here stands the present beside them.
  static final landmarks = {
    'hall_1': uv(9.5, 26.5),
    'hall_2': uv(9.5, 34),
    'hall_3': uv(16, 34),
    'great': uv(0, 36.5),
    'spring': const WorldPoint(1.75, 0.55),
    'tower': WorldPoint(post.x + 1.9, post.z - 0.5),
    'spire': uv(-14, 35),
    'carnival': uv(-22, 6.5),
  };

  /// Where decorations go round a building.
  static const decorSpots = [
    (1.35, -0.35),
    (-1.35, 0.55),
    (0.55, 1.45),
    (-0.45, -1.35),
  ];

  /// The landmarks whose own pictures are painted
  /// (`landmark_<id>_<look>`). The rest borrow one until then.
  static const Set<String> landmarksPainted = {
    'hall_1',
    'hall_2',
    'hall_3',
    'spring',
    'tower',
    'spire',
    'carnival',
    'great',
  };

  static const _borrowed = {
    'spring': ('showpieces', 'moon_well_t5', 700.0),
    'tower': ('showpieces', 'dream_post_t5', 720.0),
    'spire': ('venues', 'houses_3_on', 0.0),
    'carnival': ('venues', 'fairground_3_show1', 0.0),
  };

  /// The sprite of landmark [d] at [level], its pack, and the width it is
  /// drawn at (0: as painted, a little bigger than a building).
  static (String pack, String sprite, double width) landmarkArt(
    GrandWorkDef d,
    int level,
  ) => landmarksPainted.contains(d.id)
      ? ('landmarks', 'landmark_${d.id}_${Landmarks.look(level)}', 0)
      : _borrowed[d.id] ??
            ('showpieces', 'loom_workshop_t5', d.id == 'great' ? 1000 : 860);

  static String landmarkPicture(GrandWorkDef d, int level) {
    final (pack, sprite, _) = landmarkArt(d, level);
    return '$pack/$sprite';
  }

  static double landmarkScale(
    GrandWorkDef d,
    int level,
    SpriteManifest? manifest,
  ) {
    final (_, sprite, width) = landmarkArt(d, level);
    final own = manifest?.sprites[sprite]?.width;
    final grow = 1 + tierGrowth * (Landmarks.look(level) - 1);
    return width > 0 && own != null ? width / own * grow : 1.35 * grow;
  }

  /// The Request Board, on the square beside the well.
  static const WorldPoint board = WorldPoint(2.55, 2.45);

  /// Where building [id] of the roster stands, or will.
  static WorldPoint sitePoint(String id) {
    final loom = Roster.loomOf(id);
    if (loom >= 0) return loomPlots[loom.clamp(0, loomPlots.length - 1)];
    if (Roster.venueOf(id) case final v?) return venues[v.id]!;
    if (Landmarks.of(id) case final d?) return landmarks[d.id]!;
    if (id == Unlocks.boardId) return board;
    if (Roster.gameOf(id) case final m?) {
      return m.id == 'nightmare_run'
          ? _at(DistrictId.edge, -1.9, 0)
          : _at(DistrictId.edge, 1.7, -0.3);
    }
    return stationPoint(Roster.stationOf(id) ?? StationId.well);
  }

  /// The district building [id] opens, if it is one that does.
  static DistrictId? districtOf(String id) {
    final station = Roster.stationOf(id);
    if (station == null || station == StationId.lantern) return null;
    for (final d in DistrictId.values) {
      if (d != DistrictId.square &&
          Districts.byId(d).stations.firstOrNull == station) {
        return d;
      }
    }
    return null;
  }

  /// How building [id] will look once it stands.
  static (String sprite, double scale) siteLook(
    GameState g,
    String id,
    SpriteManifest? manifest,
  ) {
    if (Roster.loomOf(id) >= 0) {
      final look = tierLook(
        StationId.looms,
        1,
        fallback: workshopSprite(g, 1),
        manifest: manifest,
        village: g.townDef.twist == TownTwist.hearth,
      );
      return (look.sprite, look.scale);
    }
    if (Roster.venueOf(id) case final v?) {
      return (venueSprite(VenueRules.face(g, v), 1, null, on: true), 1.05);
    }
    if (id == Unlocks.boardId) return ('request_board', 1);
    if (Roster.gameOf(id) case final m?) {
      return (m.id == 'nightmare_run' ? 'watchtower_1' : 'nightmare_lab_1', 1);
    }
    return switch (Roster.stationOf(id)) {
      StationId.works => ('loomworks_hall_1', 1),
      StationId.boulevard => (cottage(g, 'b'), 1),
      StationId.market => ('market_stall_1', 1),
      StationId.library => ('observatory_closed', 1),
      StationId.edge => ('ward_wall', 0.94),
      StationId.gate => ('moon_gate_0', 1),
      _ => (lanternSprite(1), 1),
    };
  }

  /// A venue's art: its look for its level, with what is on (null = shut).
  static String venueSprite(
    VenueDef d,
    int level,
    int? show, {
    bool on = false,
  }) {
    if (level <= 0) return 'street_plot';
    final tier = level >= 6
        ? 3
        : level >= 3
        ? 2
        : 1;
    // What a plot with a choice shows before anything was picked.
    final pick = d.pick.isEmpty ? d.choices.firstOrNull?.pick ?? '' : d.pick;
    if (d.id == Venues.theater.id) {
      // Each troupe has its own play on the stage.
      final act = switch (pick) {
        'shadow' => 1,
        'opera' => 2,
        _ => 0,
      };
      return '${d.art}_${tier}_${show == null ? 'closed' : 'show$act'}';
    }
    if (d.id == Venues.fairground.id) {
      return '${d.id}_${tier}_${show == null ? 'closed' : 'show$show'}';
    }
    final lit = on || show != null || d.kind.steady;
    return '${d.art}_${pick.isEmpty ? '' : '${pick}_'}${tier}_'
        '${lit ? 'on' : 'idle'}';
  }

  /// Where the camera starts: the well, a little up so the looms behind
  /// it are in view.
  static const WorldPoint home = WorldPoint(-0.9, -0.9);

  static WorldPoint _at(DistrictId d, double dx, double dz, [double y = 0]) {
    final c = centreOf(d);
    return WorldPoint(c.x + dx, c.z + dz, y);
  }

  /// The world point to fly to or point at for a station.
  static WorldPoint stationPoint(StationId id, {int loom = 0}) => switch (id) {
    StationId.well => well,
    StationId.looms => loomPlots[loom.clamp(0, 7)],
    StationId.post => post,
    StationId.lantern => lantern,
    StationId.works => _at(DistrictId.works, -1, -1.2),
    StationId.boulevard => _at(DistrictId.boulevard, 1.4, -1.8),
    StationId.market => _at(DistrictId.market, -1.6, -0.6),
    StationId.library => _at(DistrictId.hill, 0, -0.8),
    StationId.edge => _at(DistrictId.edge, 0, -2.4),
    StationId.gate => centreOf(DistrictId.gate),
  };

  /// The layout point of map sprite [id] when it is a station (before the
  /// scene has placed it), else null.
  static WorldPoint? stationPointOf(String id) {
    if (id.startsWith('loom_')) {
      final i = int.tryParse(id.substring(5));
      return i == null ? null : stationPoint(StationId.looms, loom: i);
    }
    for (final s in StationId.values) {
      if (stationSprite(s) == id) return stationPoint(s);
    }
    return null;
  }

  /// The sprite id of a station on the map.
  static String stationSprite(StationId id, {int loom = 0}) => switch (id) {
    StationId.looms => 'loom_$loom',
    StationId.works => 'works',
    StationId.edge => 'edge',
    _ => id.name,
  };

  /// Workshop tier (1-4) for a loom level: a storey at 10, 25 and 50.
  static int loomTier(int level) => level >= 50
      ? 4
      : level >= 25
      ? 3
      : level >= 10
      ? 2
      : 1;

  /// Building tier (1-3) for a station or machine level.
  static int tier3(int level) => level >= 30
      ? 3
      : level >= 10
      ? 2
      : 1;

  /// A keeper's house grows at keeper levels 10 and 25, with the outfit.
  static int tier3Keeper(int level) => level >= 25
      ? 3
      : level >= 10
      ? 2
      : 1;

  /// Town buildings (max level 5) grow at levels 3 and 5.
  static int townTier(int level) => level >= 5
      ? 3
      : level >= 3
      ? 2
      : 1;

  /// Moon Well look without the tier art: the plain well until level 10.
  static String wellSprite(int level) =>
      level >= 10 ? 'moon_well' : 'moon_well_basic';

  /// On-map width (full-size pixels) of each station's first look; every
  /// later look is [tierGrowth] wider. The tier art itself grows much
  /// more than that (a loom's fifth look is almost three times its first),
  /// which would swallow the neighbouring plots, so it is drawn at this
  /// size instead.
  static const Map<StationId, double> tierBaseWidth = {
    StationId.well: 560,
    StationId.looms: 540,
    StationId.post: 580,
  };
  static const double tierGrowth = 0.07;

  /// The look of flow station [id] at [level]: `<base>_t<tier>` when the
  /// art is in [manifest] (Village only; other towns keep their own
  /// workshops), else [fallback] drawn [Tiers.fallbackScaleStep] bigger
  /// per tier. Returns the sprite, its scale and its turning layer (crank
  /// or wheel), if any.
  static ({String sprite, double scale, String? turning}) tierLook(
    StationId id,
    int level, {
    required String fallback,
    double fallbackScale = 1,
    SpriteManifest? manifest,
    bool village = true,
  }) {
    final tier = Tiers.of(level);
    final name = '${Tiers.spriteBase[id]}_t${math.min(tier, Tiers.drawn)}';
    final info = village ? manifest?.sprites[name] : null;
    if (info == null) {
      return (
        sprite: fallback,
        scale: fallbackScale * (1 + Tiers.fallbackScaleStep * (tier - 1)),
        turning: null,
      );
    }
    final want = tierBaseWidth[id]! * (1 + tierGrowth * (tier - 1));
    final layer = switch (id) {
      StationId.well => '${name}_crank',
      StationId.looms => '${name}_wheel',
      _ => null,
    };
    return (
      sprite: name,
      scale: want / info.width,
      turning: layer != null && manifest!.contains(layer) ? layer : null,
    );
  }

  /// Where a building's decorations stand, round its front.
  static const List<(double, double)> _propSpots = [
    (0.15, 0.95),
    (-0.75, 0.85),
    (0.95, -0.55),
    (0.6, 1.15),
    (-0.95, 0.25),
    (-0.35, 1.25),
  ];

  /// The decorations of building [id] at [level]: sprite, place, scale,
  /// and whether it is a gilded second-round one.
  static List<
    ({String id, String sprite, WorldPoint at, double scale, bool gold})
  >
  propsOf(String id, WorldPoint c, int level) {
    final n = Tiers.propCount(level);
    final kinds = Tiers.props;
    return [
      for (var i = 0; i < math.min(n, kinds.length); i++)
        (
          id: '${id}_prop_$i',
          sprite: kinds[i].$1,
          at: WorldPoint(c.x + _propSpots[i].$1, c.z + _propSpots[i].$2),
          scale: 0.55 + 0.1 * ((n - 1 - i) ~/ kinds.length),
          gold: n > kinds.length + i,
        ),
    ];
  }

  /// The Lantern Workshop grows at levels 3 and 5.
  static String lanternSprite(int level) =>
      'village_workshop_t${1 + townTier(level)}';

  /// The loom workshop sprite for [town] at [tier].
  static String workshopSprite(GameState g, int tier) =>
      switch (g.townDef.twist) {
        TownTwist.hearth => 'loom_workshop_$tier',
        TownTwist.tides => 'harbour_workshop_t$tier',
        TownTwist.winds => 'isles_workshop_t$tier',
      };

  static String cottage(GameState g, String variant) =>
      '${switch (g.townDef.twist) {
        TownTwist.hearth => 'village',
        TownTwist.tides => 'harbour',
        TownTwist.winds => 'isles',
      }}_cottage_$variant';

  /// Moon Gate power: 0 locked, then one for every town it leads to.
  static int gatePower(GameState g, bool open) =>
      open ? Engine.unlockedTowns(g).length.clamp(1, 3) : 0;

  static KeeperRole? roleOf(StationId id) => switch (id) {
    StationId.well => KeeperRole.wellkeeper,
    StationId.post => KeeperRole.postmaster,
    StationId.works => KeeperRole.foreman,
    StationId.boulevard => KeeperRole.usher,
    StationId.market => KeeperRole.stallkeeper,
    StationId.library => KeeperRole.astronomer,
    StationId.edge => KeeperRole.warden,
    _ => null,
  };

  static DistrictId? districtForSprites(WorldDistrict d) => switch (d) {
    WorldDistrict.lanternSquare => DistrictId.square,
    WorldDistrict.loomworks => DistrictId.works,
    WorldDistrict.boulevard => DistrictId.boulevard,
    WorldDistrict.market => DistrictId.market,
    WorldDistrict.hill => DistrictId.hill,
    WorldDistrict.edge => DistrictId.edge,
    WorldDistrict.gate => DistrictId.gate,
    _ => null,
  };

  static WorldDistrict worldDistrict(DistrictId d) => switch (d) {
    DistrictId.square => WorldDistrict.lanternSquare,
    DistrictId.works => WorldDistrict.loomworks,
    DistrictId.boulevard => WorldDistrict.boulevard,
    DistrictId.market => WorldDistrict.market,
    DistrictId.hill => WorldDistrict.hill,
    DistrictId.edge => WorldDistrict.edge,
    DistrictId.gate => WorldDistrict.gate,
  };

  static String groundOf(DistrictId d) => switch (d) {
    DistrictId.square => 'ground_meadow',
    DistrictId.works => 'ground_loomworks',
    DistrictId.boulevard => 'ground_boulevard',
    DistrictId.market => 'ground_market',
    DistrictId.hill => 'ground_hill',
    DistrictId.edge => 'ground_edge',
    DistrictId.gate => 'ground_hill',
  };
}

/// One sprite the scene should show now (the sync turns it into a
/// [WorldSprite], or updates the one it already has).
class _Want {
  _Want(
    this.id,
    this.pos, {
    this.sprite,
    this.frames,
    this.fps = 10,
    this.scale = 1,
    this.tint,
    this.glow = 1,
    this.pulse = 0,
    this.bob = 0,
    this.tappable = false,
    this.silhouette = false,
    this.overMist = false,
    this.opacity = 1,
    this.label,
    this.fx,
  });

  final StationFx? fx;
  final String id;
  final WorldPoint pos;
  final String? sprite;
  final List<String>? frames;
  final double fps;
  final double scale;
  final Color? tint;
  final double glow;
  final double pulse;
  final double bob;
  final bool tappable;
  final bool silhouette;
  final bool overMist;
  final double opacity;
  final String? label;
}

/// What a sync noticed: districts that just opened (to reveal), and
/// station tiers that grew (to celebrate).
class SyncEvents {
  final opened = <DistrictId>[];
  final grew = <String>[];
  bool namesChanged = false;
}

/// Keeps one [WorldScene] in step with the game state: buildings at
/// their tier, keepers in their outfits, carriers on the lanes, map
/// moments, and mist over locked districts. Sprites are updated in place
/// so walkers keep walking and tapped buildings keep their squash.
class TownScene {
  TownScene() {
    scene = WorldScene(
      grounds: _grounds,
      bounds: TownMap.bounds,
      home: TownMap.home,
      groundRadius: TownMap.groundRadius,
      districts: {WorldDistrict.lanternSquare},
    );
  }

  late final WorldScene scene;

  /// The sprite manifest, once the bank is loaded: tier art is used when
  /// it is listed here.
  SpriteManifest? manifest;
  final _grounds = <GroundPatch>[];
  final _open = <DistrictId>{};
  final _tiers = <String, String>{};
  bool _first = true;
  int _namesHash = 0;

  /// Districts open at the last sync.
  Set<DistrictId> get openDistricts => _open;

  /// Brings the scene up to date with [g] at [now].
  SyncEvents sync(GameState g, DateTime now) {
    ClockHands.tell(now);
    _syncedAt = now;
    final ev = SyncEvents();
    final views = Engine.districts(g);
    final open = {
      for (final v in views)
        if (v.open) v.def.id,
    };
    if (!_first) {
      for (final d in open) {
        if (!_open.contains(d)) ev.opened.add(d);
      }
    }
    _open
      ..clear()
      ..addAll(open);

    final wants = <_Want>[];
    final walkers = <_WalkerWant>[];
    _crew.clear();
    _square(g, now, wants, walkers);
    _sited = _sites(g, now, open, wants);
    _landmarks(g, now, wants);
    _decor(g, wants);
    for (final v in views) {
      if (v.def.id == DistrictId.square) continue;
      if (v.open) {
        _district(g, now, v.def.id, wants, walkers);
      } else {
        _locked(g, v, wants);
      }
    }
    final bay = _cove(g, now, wants);
    if (g.launch.keepsake) {
      wants.add(
        _Want(
          'keepsake',
          TownMap.keepsake,
          sprite: 'opening_lantern',
          scale: 0.95,
        ),
      );
    }
    // What the town's folk made with the player's help (1.9).
    for (final f in const [Folk.dewey, Folk.pell]) {
      for (final (i, c) in FolkRules.keepsakes(g, f).indexed) {
        wants.add(
          _Want(
            c.keepsake,
            TownMap.keepsakes[f]![i],
            sprite: c.keepsake,
            scale: 0.8,
          ),
        );
      }
    }
    for (final p in g.week.prizes) {
      final (at, scale) = TownMap.lawn[p]!;
      wants.add(
        _Want(
          'lawn_$p',
          at,
          sprite: p,
          scale: scale,
          tappable: true,
          label: tr(Week.prizes[p]!.name),
        ),
      );
    }
    if (g.social.lanterns > 0) {
      // Brighter with every friend who came all the way.
      wants.add(
        _Want(
          'kindred',
          TownMap.kindred,
          sprite: 'opening_lantern',
          tint: const Color(0xFFFFB7DC),
          scale: 0.6 + 0.03 * math.min(6, g.social.lanterns),
        ),
      );
    }
    if (g.social.bestFriend) {
      wants.add(_Want('friends_bench', TownMap.bench, sprite: 'prop_bench'));
    }
    _scenery(g, open, wants, bay: bay);
    _hurry = VenueRules.hurrying(g, now.millisecondsSinceEpoch);
    _venues(g, now, wants);
    if (g.tutorialStep >= GameState.tutorialDone) _toHire(g, wants);
    _moments(g, now, open, wants);
    final learning = g.tutorialStep < GameState.tutorialDone;
    scene.crewTaps = !learning;
    _pointAt = const {};
    scene.handOn = null;
    _boosts(g, now, wants);
    _pointOut(g, now, wants);
    _dots(g, now, wants);
    scene.hands = _handShows(g, now);
    _apply(wants);
    _applyWalkers(walkers);
    _applyCrew();
    _mists(views);

    // Tier changes (a workshop grew a storey) for the celebration.
    for (final w in wants) {
      if (!w.tappable || w.sprite == null) continue;
      final before = _tiers[w.id];
      if (before != null && before != w.sprite && !_first) ev.grew.add(w.id);
      _tiers[w.id] = w.sprite!;
    }

    _grounds
      ..clear()
      ..addAll([
        for (final d in DistrictId.values)
          if (d != DistrictId.gate)
            GroundPatch(
              TownMap.groundOf(d),
              TownMap.centreOf(d),
              opacity: open.contains(d) ? 1 : 0.55,
            ),
        // Stones under the Festival Lawn, from its first prize on.
        if (g.week.prizes.isNotEmpty)
          GroundPatch('ground_hill', TownMap.lawnCentre, scale: 1.28),
      ]);
    final hash = Object.hashAllUnordered(scene.spriteNames.toSet());
    ev.namesChanged = hash != _namesHash;
    _namesHash = hash;
    _first = false;
    return ev;
  }

  // --------------------------------------------------------------- sites

  Set<String> _sited = const {};

  /// How many buildings of the next Town Levels show as dark shapes.
  static const int shapesAhead = 2;

  /// The plots (1.9): what can be built stands there as a ghost with its
  /// price, what is being built has its scaffolding and the time left, and
  /// the next two to come are shapes with their Town Level. Returns the
  /// ids that show.
  Set<String> _sites(
    GameState g,
    DateTime now,
    Set<DistrictId> open,
    List<_Want> out,
  ) {
    final shown = <String>{};
    for (final j in g.growth.jobs) {
      if (j.kind == BuildKind.build) continue;
      _scaffold(j, now, out);
    }
    if (g.tutorialStep < GameState.tutorialDone) return shown;
    var ahead = 0;
    for (final b in Roster.all) {
      final stage = GrowthRules.stage(g, b);
      if (stage == BuildingStage.built) continue;
      final locked = stage == BuildingStage.locked;
      if (locked && ++ahead > shapesAhead) continue;
      shown.add(b.id);
      final at = TownMap.sitePoint(b.id);
      final (sprite, scale) = TownMap.siteLook(g, b.id, manifest);
      final d = TownMap.districtOf(b.id);
      final misted = d != null && !open.contains(d);
      final loom = Roster.loomOf(b.id);
      final can = GrowthRules.canBuild(g, b);
      out.add(
        _Want(
          b.id,
          at,
          sprite: sprite,
          scale: scale,
          tint: loom < 0 ? null : Color(Engine.loomDef(g, loom).color),
          opacity: locked
              ? 0.8
              : stage == BuildingStage.building
              ? 0.35
              : can
              ? 0.62
              : 0.45,
          glow: 0,
          silhouette: locked,
          overMist: misted,
          tappable: true,
          label: locked
              ? tr('{0}: opens at Town Level {1}', [tr(b.name), b.level])
              : stage == BuildingStage.building
              ? tr('{0}: being built', [tr(b.name)])
              : tr('Empty plot: build the {0}', [tr(b.name)]),
          fx: StationFx(StationFxKind.venue)
            ..color = locked ? const Color(0xFF9A96C8) : Palette.moonGold
            ..makes = stage == BuildingStage.open ? Goods.light : null
            ..rate = locked
                ? tr('Opens at Town Level {0}', [b.level])
                : stage == BuildingStage.open
                ? Economy.format(GrowthRules.buildCost(g, b), g)
                : null
            ..plot = true
            ..offer(can),
        ),
      );
      if (GrowthRules.jobAt(g, b.id) case final job?) {
        _scaffold(job, now, out, misted: misted);
      }
    }
    return shown;
  }

  /// Builders at work: scaffolding, the time left and a ring that fills.
  /// Round a new building it is big; for a new look it stands beside.
  static void _scaffold(
    BuildJob j,
    DateTime now,
    List<_Want> out, {
    bool misted = false,
  }) {
    final at = TownMap.sitePoint(j.id);
    final look = j.kind == BuildKind.look || j.kind == BuildKind.swap;
    out.add(
      _Want(
        siteId(j.id),
        look
            ? WorldPoint(at.x + 0.95, at.z + 0.35)
            : WorldPoint(at.x + 0.02, at.z + 0.02),
        sprite: 'prop_scaffold',
        scale: look ? 0.6 : 1,
        overMist: misted,
        tappable: true,
        label: tr('Builders at work, {0} left', [
          formatDuration(GrowthRules.left(j, now)),
        ]),
        fx: StationFx(StationFxKind.venue)
          ..working = true
          ..progress = GrowthRules.progress(j, now)
          // How long still is on its bubble (TownBubbles).
          ..color = Palette.moonGold,
      ),
    );
  }

  /// Decorations stand round the buildings of their kind that are up.
  void _decor(GameState g, List<_Want> out) {
    for (final group in BuildGroup.values) {
      final n = DecorRules.count(g, group);
      if (n == 0) continue;
      final at = [
        for (final b in Roster.all)
          if (b.tab == group && GrowthRules.isBuilt(g, b.id))
            TownMap.sitePoint(b.id),
      ];
      if (at.isEmpty) continue;
      for (var i = 0; i < n; i++) {
        final c = at[i % at.length];
        final (dx, dz) = TownMap.decorSpots[i ~/ at.length % 4];
        final piece = Decor.pieces[i];
        out.add(
          _Want(
            'decor_${group.name}_$i',
            WorldPoint(c.x + dx, c.z + dz),
            sprite: piece.sprite,
            scale: piece.scale,
          ),
        );
      }
    }
  }

  /// Landmarks: a golden shape where one can be merged, then the landmark
  /// with its present. The spring and the tower stand where the well and
  /// the Post stood; only their present is a sprite of its own.
  void _landmarks(GameState g, DateTime now, List<_Want> out) {
    for (final d in Landmarks.all) {
      if (LandmarkRules.gone(g, d.id)) continue;
      final id = Landmarks.mapId(d.id);
      final at = TownMap.landmarks[d.id]!;
      final name = LandmarkRules.nameOf(g, d);
      final state = LandmarkRules.stateOf(g, d.id);
      if (state == null) {
        if (!LandmarkRules.ready(g, d)) continue;
        final can = LandmarkRules.canMerge(g, d);
        out.add(
          _Want(
            id,
            at,
            sprite: d.flow != null
                ? 'street_gift'
                : TownMap.landmarkArt(d, 1).$2,
            scale: d.flow != null ? 1.6 : TownMap.landmarkScale(d, 1, manifest),
            opacity: can ? 0.62 : 0.45,
            glow: 0,
            tappable: true,
            label: tr('Merge into the {0}', [tr(name)]),
            fx: StationFx(StationFxKind.venue)
              ..color = Palette.moonGold
              ..makes = Goods.light
              ..rate = Economy.format(LandmarkRules.cost(g, d), g)
              ..offer(can),
          ),
        );
        continue;
      }
      final ready = LandmarkRules.presentReady(g, d, now);
      final left = LandmarkRules.presentLeft(g, d, now).inSeconds;
      out.add(
        _Want(
          id,
          at,
          sprite: d.flow != null
              ? 'street_gift'
              : TownMap.landmarkArt(d, state.level).$2,
          scale: d.flow != null
              ? 1.3
              : TownMap.landmarkScale(d, state.level, manifest),
          tint: d.looms > 0 || d.id == 'great' ? const Color(0xFFFFD27A) : null,
          glow: ready ? 1 : 0.7,
          tappable: true,
          label: tr('{0}, level {1}', [tr(name), state.level]),
          fx: StationFx(StationFxKind.venue)
            ..working = !ready
            ..progress = ready
                ? 0
                : (1 - left / Landmarks.presentSeconds).clamp(0.0, 1.0)
            ..color = Palette.moonGold
            ..makes = ready && d.flow == null ? 'street_gift' : null
            ..ready = ready ? ReadyKind.ready : ReadyKind.none
            ..offer(
              g.dreamlight >=
                  (LandmarkRules.levelCost(g, d) ?? double.infinity),
            ),
        ),
      );
    }
  }

  /// The scaffolding at building [id], and the building of a scaffolding.
  static String siteId(String id) => 'site_$id';
  static String? siteOf(String sprite) =>
      sprite.startsWith('site_') ? sprite.substring(5) : null;

  // -------------------------------------------------------------- venues

  /// The places people visit: a plot, then the building with its show on
  /// and a crowd before it while one plays.
  void _venues(GameState g, DateTime now, List<_Want> out) {
    for (final base in Venues.all) {
      if (g.venues.venue(base.id).level <= 0) continue;
      final d = VenueRules.face(g, base);
      final at = TownMap.venues[d.id]!;
      final v = g.venues.venue(d.id);
      final ready = VenueRules.ready(g, d, now);
      if (d.kind != VenueKind.show) {
        _place(g, now, d, at, out);
        continue;
      }
      final total = math.max(1, v.endMs - v.startMs);
      final fx = StationFx(StationFxKind.venue)
        ..working = v.playing && !ready
        ..progress = v.playing
            ? (1 - VenueRules.left(g, d, now).inMilliseconds / total).clamp(
                0.0,
                1.0,
              )
            : 0
        ..color = const Color(0xFFFF9AC8)
        ..icon = Icons.play_arrow_rounded.codePoint
        ..makes = ready
            ? Goods.light
            : d
                  .shows[v.playing
                      ? v.show.clamp(0, d.shows.length - 1)
                      : _bestShow(d, v.level)]
                  .icon
        ..ready = ready || !v.playing ? ReadyKind.ready : ReadyKind.none
        ..offer(VenueRules.canBuild(g, d));
      out.add(
        _Want(
          'venue_${d.id}',
          at,
          sprite: TownMap.venueSprite(d, v.level, v.playing ? v.show : null),
          scale: 1.05,
          glow: v.playing ? 1 : 0.6,
          tappable: true,
          label: tr('{0}, level {1}', [d.name, v.level]),
          fx: fx,
        ),
      );
      if (!v.playing) continue;
      // The crowd before the stage, a few more with every level.
      final n = math.min(7, 3 + v.level ~/ 2);
      for (var i = 0; i < n; i++) {
        final side = (i - (n - 1) / 2) * 0.42;
        final deep = 1.25 + (i.isOdd ? 0.35 : 0);
        out.add(
          _Want(
            'guest_${d.id}_$i',
            WorldPoint(at.x + deep + side, at.z + deep - side),
            sprite: SpriteAnims.villagerIdle(
              villagerPalettes[i % villagerPalettes.length],
            ),
            scale: 1.5,
            bob: ready ? 0.16 : 0.07,
          ),
        );
      }
    }
  }

  /// The places without shows: a wish or a tray gets ready, or the band
  /// plays all night.
  void _place(
    GameState g,
    DateTime now,
    VenueDef d,
    WorldPoint at,
    List<_Want> out,
  ) {
    final v = g.venues.venue(d.id);
    final steady = d.kind.steady;
    // The day's chest waits in the fountain too.
    final ready =
        VenueRules.ready(g, d, now) ||
        d.id == Venues.fountain.id && Engine.chestStatus(g, now).available;
    final busy = !ready && !steady;
    final total = math.max(1, v.endMs - v.startMs);
    out.add(
      _Want(
        'venue_${d.id}',
        at,
        sprite: TownMap.venueSprite(d, v.level, null, on: ready || steady),
        scale: 1.05,
        glow: ready || steady ? 1 : 0.6,
        tappable: true,
        label: tr('{0}, level {1}', [d.name, v.level]),
        fx: StationFx(StationFxKind.venue)
          ..working = busy
          ..progress = busy
              ? (1 - VenueRules.left(g, d, now).inMilliseconds / total).clamp(
                  0.0,
                  1.0,
                )
              : 0
          ..color = switch (d.kind) {
            VenueKind.wish => const Color(0xFF7AD0FF),
            VenueKind.treat => const Color(0xFFFFB45A),
            VenueKind.shards => const Color(0xFF9AE8FF),
            VenueKind.guests => const Color(0xFFFF9AC8),
            _ => const Color(0xFFFFE070),
          }
          ..makes = ready || steady ? d.icon : null
          ..rate = steady && VenueRules.percentText(g, d) != '0'
              ? '+${VenueRules.percentText(g, d)}%'
              : null
          ..ready = ready ? ReadyKind.ready : ReadyKind.none
          ..offer(VenueRules.canBuild(g, d)),
      ),
    );
    // Townsfolk sway to the music.
    if (d.icon != Venues.bandstand.icon) return;
    final n = math.min(6, 3 + v.level ~/ 2);
    for (var i = 0; i < n; i++) {
      final side = (i - (n - 1) / 2) * 0.5;
      final deep = 1.1 + (i.isOdd ? 0.35 : 0);
      out.add(
        _Want(
          'guest_${d.id}_$i',
          WorldPoint(at.x + deep + side, at.z + deep - side),
          sprite: SpriteAnims.villagerIdle(
            villagerPalettes[(i + 2) % villagerPalettes.length],
          ),
          scale: 1.5,
          bob: 0.12,
        ),
      );
    }
  }

  static int _bestShow(VenueDef d, int level) =>
      d.shows.lastIndexWhere((s) => level >= s.level).clamp(0, 99);

  /// Taps, motes and the building a rush would help most.
  void _boosts(GameState g, DateTime now, List<_Want> wants) {
    final ms = now.millisecondsSinceEpoch;
    final help = OfferRules.rushHelps(g, now);
    final rush = help == null
        ? null
        : help == StationId.looms
        ? TapRules.working(g).where((id) => id.startsWith('loom_')).firstOrNull
        : help.name;
    if (g.venues.boosts.isEmpty && g.venues.mote.isEmpty && rush == null) {
      return;
    }
    for (final w in wants) {
      w.fx
        ?..taps = TapRules.stack(g, w.id, ms)
        ..moted = TapRules.moteActive(g, w.id, ms)
        ..mote = g.venues.mote == w.id
        ..moteLight = TapRules.moteIsLight(g)
        ..skillReady = rush == w.id;
    }
  }

  /// One thing stands out: what the mission wants a tap on (1.8), else
  /// what is worth buying now. Never both: the hand used to sit on an
  /// upgrade while the mission said "Tap a worker".
  void _pointOut(GameState g, DateTime now, List<_Want> wants) {
    if (g.tutorialStep < GameState.tutorialDone) {
      // Luma waits for light ("Send dreams, earn light!"): a hand shows
      // which building wants the next tap. Else her own finger points.
      if (LumaGuideState.canDo(g, g.tutorialStep)) return;
      for (final id in const ['post', 'loom_0', 'well']) {
        final fx = wants.where((w) => w.id == id).firstOrNull?.fx;
        if (fx?.ready != ReadyKind.ready) continue;
        fx!.point = true;
        return;
      }
      return;
    }
    final goal = GoalRules.current(g);
    final kind = goal == null || goal.done ? null : goal.def.kind;
    final place = kind == null || !GoalRules.canAct(g)
        ? null
        : GoalRules.place(g);
    var tapNow = false;
    if (kind == GoalKind.cheer) {
      const who = {'helper_0', 'keeper_well', 'keeper_post'};
      tapNow = _crew.any((c) => who.contains(c.id));
      if (tapNow) _pointAt = who;
    } else if (kind == GoalKind.drops) {
      scene.handOn = wants
          .where((w) => w.id.startsWith('drop_'))
          .firstOrNull
          ?.id;
      tapNow = scene.handOn != null;
    } else if (kind == GoalKind.shows || kind == GoalKind.treat) {
      tapNow = wants.any(
        (w) =>
            w.id == place && (w.fx?.ready ?? ReadyKind.none) != ReadyKind.none,
      );
    }
    final best = tapNow ? null : GoalRules.bestBuy(g, now);
    for (final w in wants) {
      final fx = w.fx;
      if (fx == null) continue;
      if (w.id == best) {
        fx
          ..offer(true)
          ..best = true
          ..gain = _gain(g, now, w.id, goal);
      } else if (w.id == place && fx.ready != ReadyKind.none) {
        fx.point = kind != GoalKind.cheer;
      }
    }
    if (best == null && !tapNow) _whileWaiting(g, now, wants);
  }

  /// At most three arrows (1.9): the best buy and the next two by price,
  /// cheapest first. The rest are dots.
  void _dots(GameState g, DateTime now, List<_Want> wants) {
    final rest = [
      for (final w in wants)
        if ((w.fx?.badge ?? false) && !w.fx!.best) w,
    ];
    final shown = wants.any((w) => w.fx?.best ?? false)
        ? maxArrows - 1
        : maxArrows;
    if (rest.length <= shown) return;
    final at = {
      for (final (i, w) in rest.indexed) w.id: (_price(g, now, w.id), i),
    };
    rest.sort((a, b) {
      final (pa, ia) = at[a.id]!;
      final (pb, ib) = at[b.id]!;
      final p = pa.compareTo(pb);
      return p != 0 ? p : ia - ib;
    });
    for (final w in rest.skip(shown)) {
      w.fx!.dot = true;
    }
  }

  /// A request that just came, or a finished one.
  static bool _knocked(GameState g, DateTime now) => g.commissions.any(
    (c) =>
        c.done ||
        (c.accepted &&
            (now.millisecondsSinceEpoch - c.acceptedMs).abs() < knockMs),
  );

  /// How long the letter hangs over the board.
  static const int knockMs = 3 * 60000;

  static const int maxArrows = 3;

  static double _price(GameState g, DateTime now, String id) {
    if (Roster.byId[id] case final b? when !GrowthRules.isBuilt(g, id)) {
      return GrowthRules.buildCost(g, b);
    }
    if (Landmarks.of(id) case final d?) {
      return (LandmarkRules.stands(g, d.id)
              ? LandmarkRules.levelCost(g, d)
              : LandmarkRules.cost(g, d)) ??
          double.infinity;
    }
    if (id.startsWith('venue_')) {
      return VenueRules.cost(g, Venues.byId[id.substring(6)]!) ??
          double.infinity;
    }
    final r = StationRef.fromSprite(id);
    if (r == null) return double.infinity;
    if (r.station == StationId.looms) {
      return Engine.costFor(g, r.loom, BuyMode.x1);
    }
    return StepUps.next(g, r.station, now)?.cost ??
        StationRules.levelCost(g, r.station) ??
        double.infinity;
  }

  /// The first chapter is still part of learning: the hand helps.
  bool _handShows(GameState g, DateTime now) =>
      g.tutorialStep < GameState.tutorialDone ||
      Goals.chapterOf(g.venues.goal) == 0 ||
      now.isBefore(_handUntil);

  DateTime _handUntil = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _syncedAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// The hand comes out for a few seconds: a mission's Go.
  void showHand() => _handUntil = _syncedAt.add(const Duration(seconds: 8));

  /// Nothing to buy, and the mission is a while away: the hand shows what
  /// there is to do meanwhile: a show to put on, a wish, buns or a star.
  void _whileWaiting(GameState g, DateTime now, List<_Want> wants) {
    if ((GoalRules.waitSeconds(g, now) ?? 0) < waitWorthFilling) return;
    if (wants.any((w) => w.fx?.point ?? false)) return;
    for (final d in Venues.all) {
      final fx = wants.where((w) => w.id == 'venue_${d.id}').firstOrNull?.fx;
      if (fx == null || fx.ready == ReadyKind.none) continue;
      fx.point = true;
      return;
    }
    scene.handOn = wants.where((w) => w.id.startsWith('drop_')).firstOrNull?.id;
  }

  /// Shorter waits than this (in seconds) stay quiet: the hand would hop.
  static const double waitWorthFilling = 20;

  /// The workers a hand may point at; the first one there gets it.
  Set<String> _pointAt = const {};

  /// What the big arrow over [id] brings: a word for something new, the
  /// light a second it adds for the rest.
  static String? _gain(GameState g, DateTime now, String id, GoalView? goal) {
    final what = goal != null && GoalRules.place(g) == id
        ? goal.def.kind
        : null;
    if (what == GoalKind.helper || what == GoalKind.keeper) return tr('Hire!');
    if (Roster.byId.containsKey(id) && !GrowthRules.isBuilt(g, id)) {
      return tr('Build!');
    }
    if (id.startsWith('land_') && !GrowthRules.isBuilt(g, id)) {
      return tr('Merge!');
    }
    if (id.startsWith('venue_') || id.startsWith('land_')) return null;
    final r = StationRef.fromSprite(id);
    if (r == null || !flowStations.contains(r.station)) return null;
    final step = StepUps.next(g, r.station, now, loom: r.loom);
    if (step == null) return null;
    // More light; or, while another step holds the light back, more of
    // what it makes.
    final light = StepUps.income(g, step, now);
    final more = light > 0 ? light : step.after - step.before;
    return more <= 0 ? null : '+${formatRate(more)}/s';
  }

  // ----------------------------------------------------------- the square

  /// The sprite and scale of a landmark that took a station's place.
  (String, double)? _grand(GameState g, GrandWorkDef d) {
    final level = LandmarkRules.stateOf(g, d.id)?.level;
    return level == null
        ? null
        : (
            TownMap.landmarkArt(d, level).$2,
            TownMap.landmarkScale(d, level, manifest),
          );
  }

  void _square(
    GameState g,
    DateTime now,
    List<_Want> out,
    List<_WalkerWant> walkers,
  ) {
    final wellLevel = StationRules.level(g, StationId.well);
    final village = g.townDef.twist == TownTwist.hearth;
    final wellLook = TownMap.tierLook(
      StationId.well,
      wellLevel,
      fallback: TownMap.wellSprite(wellLevel),
      manifest: manifest,
      village: village,
    );
    final spring = _grand(g, Landmarks.spring);
    out.add(
      _Want(
        'well',
        TownMap.well,
        sprite: spring?.$1 ?? wellLook.sprite,
        scale: spring?.$2 ?? wellLook.scale,
        glow: 0.55,
        pulse: 0.2,
        tappable: true,
        label: tr('Moon Well, level {0}, {1}', [
          wellLevel,
          Tiers.name(StationId.well, Tiers.of(wellLevel)),
        ]),
        fx: _wellFx(g, now)
          ..turning =
              spring != null &&
                  TownMap.landmarksPainted.contains(Landmarks.spring.id)
              ? null
              : wellLook.turning,
      ),
    );
    // Small dreams that got away wait for a tap.
    for (var i = 0; i < TownMap.drops.length; i++) {
      if (!VenueRules.drop(g, i, now)) continue;
      final gold = VenueRules.golden(g, i);
      out.add(
        _Want(
          'drop_$i',
          TownMap.drops[i],
          frames: gold
              ? const ['gold_star_0', 'gold_star_1']
              : const ['drop_star_0', 'drop_star_1'],
          fps: 3,
          scale: gold ? 0.95 : 0.62,
          bob: 0.18,
          glow: gold ? 0.6 : 0.25,
          pulse: gold ? 0.4 : 0.2,
          tappable: true,
          label: gold ? 'A golden star: tap it!' : 'A little star: tap it',
        ),
      );
    }
    for (var i = 0; i < g.looms.length; i++) {
      final l = g.looms[i];
      final def = Engine.loomDef(g, i);
      if (!l.owned) continue;
      final look = TownMap.tierLook(
        StationId.looms,
        l.level,
        fallback: TownMap.workshopSprite(g, TownMap.loomTier(l.level)),
        manifest: manifest,
        village: village,
      );
      out.add(
        _Want(
          'loom_$i',
          TownMap.loomPlots[i],
          sprite: look.sprite,
          scale: look.scale,
          tint: Color(def.color),
          glow: l.running || l.hasHelper ? 1 : 0.7,
          tappable: true,
          label: tr('{0}, level {1}, {2}', [
            def.title,
            l.level,
            Tiers.name(StationId.looms, Tiers.of(l.level)),
          ]),
          fx: _loomFx(g, i)..turning = look.turning,
        ),
      );
    }
    if (Pipeline.postOpen(g)) {
      final level = StationRules.level(g, StationId.post);
      final tower = _grand(g, Landmarks.tower);
      final look = TownMap.tierLook(
        StationId.post,
        level,
        fallback: 'dream_post',
        fallbackScale: 0.82,
        manifest: manifest,
        village: village,
      );
      out.add(
        _Want(
          'post',
          TownMap.post,
          sprite: tower?.$1 ?? look.sprite,
          scale: tower?.$2 ?? look.scale,
          tappable: true,
          label: tr('{0}, level {1}, {2}', [
            stationName(g, const StationRef(StationId.post)),
            level,
            Tiers.name(StationId.post, Tiers.of(level)),
          ]),
          fx: _postFx(g),
        ),
      );
    } else {
      out.add(
        _Want(
          'post',
          TownMap.post,
          sprite: TownMap.tierLook(
            StationId.post,
            1,
            fallback: 'dream_post',
            fallbackScale: 0.82,
            manifest: manifest,
            village: village,
          ).sprite,
          silhouette: true,
          scale: TownMap.tierLook(
            StationId.post,
            1,
            fallback: 'dream_post',
            fallbackScale: 0.82,
            manifest: manifest,
            village: village,
          ).scale,
          label: 'The Dream Post (soon)',
        ),
      );
    }
    if (StationRules.isOpen(g, StationId.lantern)) {
      out.add(
        _Want(
          'lantern',
          TownMap.lantern,
          sprite: TownMap.lanternSprite(
            StationRules.level(g, StationId.lantern),
          ),
          tint: const Color(0xFFFFC46B),
          tappable: true,
          label: tr('Lantern Workshop, level {0}', [
            StationRules.level(g, StationId.lantern),
          ]),
        ),
      );
    }

    if (UnlockRules.isOpen(g, Unlocks.boardId)) {
      out.add(
        _Want(
          'board',
          TownMap.board,
          sprite: 'request_board',
          tappable: true,
          label: 'Request Board',
          // Someone knocked a moment ago, or there is something to take.
          fx: StationFx(StationFxKind.venue)
            ..color = const Color(0xFFFFC94D)
            ..icon = Icons.mail_rounded.codePoint
            ..ready = _knocked(g, now) ? ReadyKind.ready : ReadyKind.none,
        ),
      );
    }

    // A decoration every five levels between looks (1.5).
    void props(String id, WorldPoint c, int level) {
      for (final p in TownMap.propsOf(id, c, level)) {
        out.add(
          _Want(
            p.id,
            p.at,
            sprite: p.sprite,
            scale: p.scale,
            tint: p.gold ? const Color(0xFFFFD98A) : null,
          ),
        );
      }
    }

    props('well', TownMap.well, StationRules.level(g, StationId.well));
    for (var i = 0; i < g.looms.length; i++) {
      if (g.looms[i].owned) {
        props('loom_$i', TownMap.loomPlots[i], g.looms[i].level);
      }
    }
    if (Pipeline.postOpen(g)) {
      props('post', TownMap.post, StationRules.level(g, StationId.post));
    }

    _squareCrew(g);
    _stores(g, out);
    // Townsfolk strolling round the well.
    final ring = [
      for (var i = 0; i < 8; i++)
        WorldPoint(
          math.cos(i / 8 * math.pi * 2) * 2.05,
          math.sin(i / 8 * math.pi * 2) * 2.05,
        ),
    ];
    walkers
      ..add(_WalkerWant('folk_0', palette: 'pink', path: ring, start: 0.4))
      ..add(
        _WalkerWant(
          'folk_1',
          palette: 'lavender',
          path: ring.reversed.toList(),
          start: 5.1,
        ),
      )
      ..add(
        _WalkerWant(
          'folk_2',
          palette: 'mint',
          path: const [
            WorldPoint(-0.6, 1.4),
            WorldPoint(-0.3, 3.0),
            WorldPoint(-2.0, 2.6),
            WorldPoint(-1.8, 1.0),
          ],
          start: 1.2,
        ),
      );
    // The dream visitor strolls in along the boulevard with a gift.
    if (g.offers.open.any((o) => o.kind == AdPlacement.dreamVisitor)) {
      walkers.add(
        _WalkerWant(
          'visitor',
          palette: 'blue',
          path: const [
            WorldPoint(-3.4, 3.2),
            WorldPoint(-0.4, 3.4),
            WorldPoint(1.8, 2.4),
            WorldPoint(-0.4, 2.8),
          ],
          speed: 0.45,
          label: 'A dream visitor',
        ),
      );
    }
    // Luma hovers by the well. During the tutorial she sits inside the
    // circle round the well, so she takes no taps then: they reach the
    // well (a tap on her opens Ask Luma, which would steal the first step).
    out.add(
      _Want(
        'luma',
        const WorldPoint(1.2, 1.9, 1.4),
        frames: SpriteAnims.lumaHover,
        bob: 0.12,
        glow: 1,
        tappable: g.tutorialStep >= GameState.tutorialDone,
        label: 'Luma',
      ),
    );
  }

  // --------------------------------------------------------------- crew

  final _crew = <_CrewWant>[];

  /// The square's workers (1.8). Each round shows the job: the
  /// Well-keeper brings moonlight to the looms, helpers bring dreams to
  /// the Post, the Postmaster makes letters of them, and carriers bring
  /// those to sleepers, where the dreamlight comes from.
  void _squareCrew(GameState g) {
    final owned = [
      for (var i = 0; i < g.looms.length; i++)
        if (g.looms[i].owned) i,
    ];
    if (g.well.keeper) {
      const by = WorldPoint(0.75, 1.15);
      _crew.add(
        _CrewWant.keeper(
          StationId.well,
          g.well.keeperLevel,
          stops: [
            for (final i in owned) ...[
              const CrewStop(by, wait: 1.8, works: true, take: Goods.moon),
              CrewStop(TownMap.door(TownMap.loomPlots[i]), into: 'loom_$i'),
            ],
          ],
        ),
      );
    }
    final post = Pipeline.postOpen(g);
    for (final i in owned) {
      if (!g.looms[i].hasHelper) continue;
      _crew.add(
        _CrewWant(
          'helper_$i',
          palette: villagerPalettes[i % villagerPalettes.length],
          stops: [
            CrewStop(
              TownMap.door(TownMap.loomPlots[i]),
              wait: 2.4,
              works: true,
              take: Goods.dream,
            ),
            CrewStop(TownMap.porch, into: post ? 'post' : null),
          ],
          start: i * 1.7,
          label: tr('{0}, spinning', [Engine.loomDef(g, i).helperName]),
        ),
      );
    }
    if (!post) return;
    final busy = g.post.running || (g.post.keeper && g.porch > 0);
    if (g.post.keeper) {
      final desk = WorldPoint(TownMap.post.x - 0.5, TownMap.post.z + 1.25);
      _crew.add(
        _CrewWant.keeper(
          StationId.post,
          g.post.keeperLevel,
          stops: [
            CrewStop(TownMap.porch, wait: 0.4, take: Goods.dream),
            CrewStop(desk, wait: 1.6, works: true, into: 'post'),
          ],
        ),
      );
    }
    final carriers = math.min(Pipeline.carriers(g), Stations.maxCarriers);
    for (var i = 0; i < carriers; i++) {
      _crew.add(
        _CrewWant(
          'carrier_$i',
          palette: villagerPalettes[(i + 2) % villagerPalettes.length],
          stops: [
            CrewStop(
              WorldPoint(
                TownMap.post.x - 0.9 + 0.35 * (i % 3),
                TownMap.post.z + 0.9 + 0.35 * (i ~/ 3),
              ),
              take: Goods.letter,
            ),
            CrewStop(
              TownMap.door(TownMap.homes[i % TownMap.homes.length].$1),
              wait: 0.8,
              into: 'home_${i % TownMap.homes.length}',
              pays: Goods.light,
            ),
          ],
          speed: 1.5 + 0.08 * math.min(g.post.speed, 10),
          active: busy,
          start: i * 1.3,
          label: 'Carrier',
        ),
      );
    }
  }

  /// What waits in the open: pails of moonlight by the well, dreams on
  /// the Post's porch. A big pile says who can't keep up.
  void _stores(GameState g, List<_Want> out) {
    void pile(String id, String goods, WorldPoint at, double have, double cap) {
      if (have <= 0 || cap <= 0) return;
      final n = (have / cap * storeSpots.length).ceil().clamp(1, 6);
      for (var i = 0; i < n; i++) {
        final (dx, dz, y) = storeSpots[i];
        out.add(
          _Want(
            'store_${id}_$i',
            WorldPoint(at.x + dx, at.z + dz, y),
            sprite: goods,
            scale: 0.5,
            glow: 0,
          ),
        );
      }
    }

    pile(
      'moon',
      Goods.moon,
      const WorldPoint(-0.85, 0.95),
      g.well.stock,
      Pipeline.wellCap(g),
    );
    if (Pipeline.postOpen(g)) {
      pile('dream', Goods.dream, TownMap.pile, g.porch, Pipeline.porchCap(g));
    }
  }

  /// Three on the ground, two on those, one on top.
  static const storeSpots = [
    (0.0, 0.0, 0.0),
    (0.27, -0.27, 0.0),
    (-0.27, 0.27, 0.0),
    (0.14, -0.13, 0.36),
    (-0.13, 0.14, 0.36),
    (0.01, 0.01, 0.7),
  ];

  /// The keeper of district [d] at the job.
  void _districtCrew(GameState g, DistrictId d) {
    WorldPoint at(double dx, double dz) => TownMap._at(d, dx, dz);
    final station = Districts.byId(d).stations.firstOrNull;
    if (station == null || TownMap.roleOf(station) == null) return;
    final st = g.station(station);
    if (!st.keeper) return;
    final stops = switch (station) {
      // Dreams off the belt, polished, bottled and ribboned, to the hall.
      StationId.works => [
        CrewStop(at(-0.6, 2.2), take: Goods.dream),
        CrewStop(
          at(1.1, 1.0),
          wait: 1.6,
          works: true,
          into: 'works_polisher',
          take: Goods.jar,
        ),
        CrewStop(at(-0.2, 0.2), into: 'works'),
      ],
      // Sleepwalkers follow the lantern home, and leave a tip.
      StationId.boulevard => [
        CrewStop(at(2.4, 1.2), wait: 1.2),
        CrewStop(at(-1.4, -0.1), wait: 1, pays: Goods.light),
      ],
      // Dreams to the stall, sold for more.
      StationId.market => [
        CrewStop(at(1.0, 2.2), take: Goods.dream),
        CrewStop(
          at(-1.0, 0.4),
          wait: 1.8,
          works: true,
          into: 'market',
          pays: Goods.light,
        ),
      ],
      // Stars from the telescope to the library.
      StationId.library => [
        CrewStop(at(1.5, 1.5), wait: 2.2, works: true, take: Goods.star),
        CrewStop(at(0.4, 0.5), into: 'library'),
      ],
      // Nightmares caught at the wall, brought to the lab.
      StationId.edge => [
        CrewStop(at(0.2, -1.4), wait: 1.8, works: true, take: Goods.essence),
        CrewStop(at(1.5, 0.9), into: 'lab'),
      ],
      _ => const <CrewStop>[],
    };
    if (stops.isEmpty) return;
    _crew.add(_CrewWant.keeper(station, st.keeperLevel, stops: stops));
    if (station != StationId.boulevard) return;
    for (var i = 0; i < 2; i++) {
      final back = 0.55 * (i + 1);
      _crew.add(
        _CrewWant(
          'sleepwalker_$i',
          palette: villagerPalettes[i],
          scale: 1.6,
          stops: [
            for (final s in stops)
              CrewStop(WorldPoint(s.at.x + back, s.at.z - back), wait: s.wait),
          ],
        ),
      );
    }
  }

  /// The bakery's buns are at work.
  bool _hurry = false;

  /// Whether the building [crew] works in was tapped just now.
  bool _boosted(String crew) {
    final id = TownMap.workplace(crew);
    final fx = id == null ? null : scene.byId(id)?.fx;
    return fx != null && (fx.taps > 0 || fx.moted);
  }

  void _applyCrew() {
    final byId = {for (final c in scene.crew) c.id: c};
    final keep = <CrewMember>[];
    for (final w in _crew) {
      final old = byId[w.id];
      if (old != null &&
          old.idle == w.idle &&
          old.stops.length == w.stops.length) {
        keep.add(
          old
            ..speed = w.speed
            ..hurry = _hurry || _boosted(w.id)
            ..active = w.active,
        );
        continue;
      }
      keep.add(
        CrewMember(
          id: w.id,
          walk: w.walk,
          idle: w.idle,
          stops: w.stops,
          speed: w.speed,
          active: w.active,
          scale: w.scale,
          start: w.start,
          semanticLabel: w.label,
        ),
      );
    }
    scene.crew
      ..clear()
      ..addAll(keep);
    var pointed = false;
    for (final c in keep) {
      c.point = !pointed && _pointAt.contains(c.id);
      pointed |= c.point;
    }
  }

  // ------------------------------------------------------------ station fx

  /// Someone who could work here (1.8): a dreaming shape of them stands
  /// where they would work, and wakes when the money is there.
  void _toHire(GameState g, List<_Want> out) {
    void one(
      String id,
      WorldPoint at,
      String sprite,
      String name, {
      required bool ready,
      required double cost,
      double scale = 1.8,
    }) => out.add(
      _Want(
        'hire_$id',
        at,
        sprite: sprite,
        scale: scale,
        opacity: ready ? 1 : 0.6,
        glow: 0,
        bob: ready ? 0.12 : 0,
        tappable: true,
        label: tr('Hire {0}', [name]),
        fx: StationFx(StationFxKind.venue)
          ..color = ready ? const Color(0xFF8FE3B0) : const Color(0xFF9A96C8)
          ..makes = Goods.light
          ..rate = ready ? tr('Hire!') : Economy.format(cost, g),
      ),
    );

    for (final id in const [StationId.well, StationId.post]) {
      if (g.station(id).keeper || !StationRules.keeperAvailable(g, id)) {
        continue;
      }
      one(
        id.name,
        id == StationId.well
            ? const WorldPoint(0.75, 1.15)
            : WorldPoint(TownMap.post.x - 0.5, TownMap.post.z + 1.25),
        SpriteAnims.keeperIdle(TownMap.roleOf(id)!, 1),
        Stations.keeperName[id]!,
        ready: StationRules.canHireKeeper(g, id),
        cost: StationRules.keeperCost(g, id) ?? 0,
        scale: 2.1,
      );
    }
    if (!UnlockRules.isOpen(g, 'loom_helper')) return;
    for (var i = 0; i < g.looms.length; i++) {
      final l = g.looms[i];
      if (!l.owned || l.hasHelper) continue;
      one(
        'loom_$i',
        TownMap.door(TownMap.loomPlots[i]),
        SpriteAnims.villagerIdle(villagerPalettes[i % villagerPalettes.length]),
        Engine.loomDef(g, i).helperName,
        ready: Engine.canHire(g, i),
        cost: Economy.helperCostFor(g, i),
      );
    }
  }

  /// The Moon Well's live layer: drawing, its bucket, and whether it wants
  /// a tap.
  StationFx _wellFx(GameState g, DateTime now) {
    final w = g.well;
    final cap = Pipeline.wellCap(g);
    final fx = StationFx(StationFxKind.well)
      ..working = w.running || w.keeper
      ..progress = w.keeper
          ? 0
          : (w.progress / Stations.wellCycleSeconds).clamp(0.0, 1.0)
      ..fill = cap <= 0 ? 0 : (w.stock / cap).clamp(0.0, 1.0)
      ..color = const Color(0xFF8FD8FF)
      ..queued = w.keeper ? 0 : w.queued
      ..keeper = w.keeper
      ..star = _star(g, StationId.well)
      ..icon = Icons.water_drop_rounded.codePoint
      ..makes = Goods.moon
      ..rate = null
      // Hiring counts too: Luma's hire step points at this arrow.
      ..offer(
        StationRules.canBuyLevel(g, StationId.well) ||
            StationRules.canHireKeeper(g, StationId.well),
      );
    if (!w.keeper && !w.running && w.queued == 0 && w.stock < cap) {
      fx.ready = ReadyKind.ready;
    }
    return fx;
  }

  /// A loom's live layer: its wheel and the moonlight thread from the
  /// well, the spin ring, queued spins, and ready or "needs moonlight".
  StationFx _loomFx(GameState g, int i) {
    final l = g.looms[i];
    final cycle = Economy.milestoneEffect(
      Engine.loomDef(g, i),
      math.max(1, l.level),
    ).cycle;
    final fx = StationFx(StationFxKind.loom)
      ..working = l.running || l.hasHelper
      ..progress = l.hasHelper ? 0 : (l.progress / cycle).clamp(0.0, 1.0)
      ..color = Color(Engine.loomDef(g, i).color)
      ..queued = l.hasHelper ? 0 : l.queued
      ..keeper = l.hasHelper
      ..from = TownMap.well
      ..star = l.owned ? _star(g, StationId.looms, loom: i) : null
      ..icon = Icons.autorenew_rounded.codePoint
      ..makes = Goods.dream
      ..rate = null
      ..offer(Engine.canBuy(g, i, BuyMode.x1) || Engine.canHire(g, i));
    if (!l.hasHelper && !l.running && l.queued == 0) {
      if (g.well.stock > 0) {
        fx.ready = ReadyKind.ready;
      } else if (!g.well.running && g.well.queued == 0) {
        fx
          ..ready = ReadyKind.blocked
          ..need = 'Needs moonlight';
      }
    }
    return fx;
  }

  /// The Dream Post's live layer: letters flying, the round's ring, and
  /// ready or "needs dreams".
  StationFx _postFx(GameState g) {
    final p = g.post;
    final fx = StationFx(StationFxKind.post)
      ..working = p.running || (p.keeper && g.porch > 0)
      ..progress = p.keeper
          ? 0
          : (p.progress / Pipeline.tripSeconds(g)).clamp(0.0, 1.0)
      ..fill = (g.porch / math.max(1e-9, Pipeline.porchCap(g))).clamp(0.0, 1.0)
      ..color = const Color(0xFFF6C75A)
      ..queued = p.keeper ? 0 : p.queued
      ..keeper = p.keeper
      ..star = Pipeline.postOpen(g) ? _star(g, StationId.post) : null
      ..icon = Icons.mail_rounded.codePoint
      ..makes = Goods.letter
      ..rate = null
      ..offer(
        StationRules.canBuyLevel(g, StationId.post) ||
            StationRules.canHireKeeper(g, StationId.post) ||
            (StationRules.carrierCost(g) ?? double.infinity) <= g.dreamlight,
      );
    if (!p.keeper && !p.running && p.queued == 0) {
      if (g.porch > 0) {
        fx.ready = ReadyKind.ready;
      } else if (!g.looms.any((l) => l.running || l.hasHelper)) {
        fx
          ..ready = ReadyKind.blocked
          ..need = 'Needs dreams';
      }
    }
    return fx;
  }

  // ------------------------------------------------------------ districts

  void _district(
    GameState g,
    DateTime now,
    DistrictId d,
    List<_Want> out,
    List<_WalkerWant> walkers,
  ) {
    WorldPoint at(double dx, double dz, [double y = 0]) =>
        TownMap._at(d, dx, dz, y);
    final ms = now.millisecondsSinceEpoch;
    switch (d) {
      case DistrictId.square:
        break;
      case DistrictId.works:
        final w = g.station(StationId.works);
        int track(Machine m) => w.track(m);
        final hallTier = TownMap.tier3(
          Machine.values.fold(0, (a, m) => a + track(m)) ~/ 3,
        );
        out.add(
          _Want(
            'works',
            at(-1, -1.2),
            sprite: 'loomworks_hall_$hallTier',
            tappable: true,
            label: 'Loomworks hall',
            fx: StationFx(StationFxKind.post)
              ..offer(
                Machine.values.any((m) {
                  final c = StationRules.machineCost(g, m);
                  return c != null && c <= g.dreamlight;
                }),
              ),
          ),
        );
        final spots = [at(1.7, 0.2), at(0.3, 1.7), at(-1.9, 1.0)];
        for (final m in Machine.values) {
          final level = track(m);
          out.add(
            _Want(
              'works_${m.name}',
              spots[m.index],
              sprite: 'machine_${m.name}_${TownMap.tier3(level)}',
              opacity: level > 0 ? 1 : 0.5,
              tappable: true,
              label: tr('{0} machine, level {1}', [m.name, level]),
            ),
          );
        }
        final running = Pipeline.lineRunning(g, ms) || w.keeper;
        out
          ..add(
            _Want(
              'works_belt_a',
              at(-0.6, 2.9),
              sprite: 'conveyor_x_${running ? 3 : 1}',
              tappable: true,
            ),
          )
          ..add(
            _Want(
              'works_belt_b',
              at(1.5, 2.9),
              sprite: 'conveyor_x_${running ? 2 : 1}',
              tappable: true,
            ),
          );
      case DistrictId.boulevard:
        final level = StationRules.level(g, StationId.boulevard);
        out
          ..add(
            _Want(
              'boulevard',
              at(1.4, -1.8),
              sprite: TownMap.cottage(g, 'b'),
              tappable: true,
              label: tr('Night Usher lodge, level {0}', [level]),
            ),
          )
          ..add(
            _Want(
              'blv_cottage',
              at(-2.0, -1.2),
              sprite: TownMap.cottage(g, 'a'),
            ),
          )
          ..add(_Want('blv_bunting', at(-0.2, 0.2), sprite: 'bunting'));
        final lamps = [
          'lamp_post_banner_pink',
          'lamp_post_banner_blue',
          'lamp_post_double',
          'lamp_post_banner_pink',
          'lamp_post_banner_blue',
        ];
        for (var i = 0; i < 2 + math.min(level, 3); i++) {
          out.add(
            _Want(
              'blv_lamp_$i',
              at(-2.6 + i * 1.3, 1.6 - i * 0.2),
              sprite: lamps[i],
            ),
          );
        }
      case DistrictId.market:
        final level = StationRules.level(g, StationId.market);
        final stalls = [at(-1.6, -0.6), at(0.6, -1.7), at(1.6, 0.6)];
        for (var i = 0; i < math.min(3, level); i++) {
          out.add(
            _Want(
              i == 0 ? 'market' : 'market_$i',
              stalls[i],
              sprite: 'market_stall_${i + 1}',
              tappable: true,
              label: 'Market stall',
            ),
          );
        }
        out.add(_Want('mkt_awning', at(-0.8, 1.5), sprite: 'market_awning'));
      case DistrictId.hill:
        out
          ..add(
            _Want(
              'library',
              at(0, -0.8),
              sprite: g.research.running
                  ? 'observatory_open'
                  : 'observatory_closed',
              tappable: true,
              label: 'Observatory and Dream Library',
            ),
          )
          ..add(_Want('hill_scope', at(2.0, 0.9), sprite: 'telescope'))
          ..add(_Want('hill_perch', at(-2.0, 0.7), sprite: 'luma_perch'));
      case DistrictId.edge:
        final level = StationRules.level(g, StationId.edge);
        final run = g.minigame('nightmare_run').level;
        final bottle = g.minigame('bottle').level;
        out
          ..add(
            _Want(
              'edge',
              at(0, -2.4),
              sprite: 'ward_wall',
              scale: 0.9 + 0.04 * level,
              tappable: true,
              label: tr('Ward wall, level {0}', [level]),
            ),
          )
          ..add(
            _Want(
              'nook',
              at(0.2, 1.9),
              sprite: 'companion_nook',
              tappable: true,
              label: 'Companion Nook',
            ),
          );
        if (run > 0) {
          out.add(
            _Want(
              'watchtower',
              at(-1.9, 0),
              sprite: 'watchtower_${TownMap.townTier(run)}',
              pulse: 0.3,
              tappable: true,
              label: 'Lantern Watchtower',
            ),
          );
        }
        if (bottle > 0) {
          out.add(
            _Want(
              'lab',
              at(1.7, -0.3),
              sprite: 'nightmare_lab_${TownMap.townTier(bottle)}',
              tappable: true,
              label: 'Nightmare Lab',
            ),
          );
        }
      case DistrictId.gate:
        out.add(
          _Want(
            'gate',
            TownMap.centreOf(d),
            sprite: 'moon_gate_${TownMap.gatePower(g, true)}',
            pulse: 0.35,
            tappable: true,
            label: 'The Moon Gate',
          ),
        );
    }
    _districtCrew(g, d);
    walkers.add(
      _WalkerWant(
        'folk_${d.name}',
        palette: villagerPalettes[d.index % villagerPalettes.length],
        path: [at(-2.2, 2.4), at(0.6, 2.6), at(2.4, 1.0), at(0.2, -0.2)],
        start: d.index * 1.3,
      ),
    );
  }

  /// A locked district: dark silhouettes under mist, and the "?" sign.
  void _locked(GameState g, DistrictView v, List<_Want> out) {
    final d = v.def.id;
    WorldPoint at(double dx, double dz) => TownMap._at(d, dx, dz);
    final shapes = switch (d) {
      DistrictId.works => [
        ('loomworks_hall_1', at(-1, -1.2)),
        ('machine_polisher_1', at(1.7, 0.2)),
        ('conveyor_x_1', at(-0.6, 2.9)),
      ],
      DistrictId.boulevard => [
        (TownMap.cottage(g, 'b'), at(1.4, -1.8)),
        ('lamp_post_double', at(-1.4, 1.4)),
        ('bunting', at(-0.2, 0.2)),
      ],
      DistrictId.market => [
        ('market_stall_1', at(-1.6, -0.6)),
        ('market_stall_2', at(0.6, -1.7)),
      ],
      DistrictId.hill => [
        ('observatory_closed', at(0, -0.8)),
        ('telescope', at(2.0, 0.9)),
      ],
      DistrictId.edge => [
        ('watchtower_1', at(-1.9, 0)),
        ('ward_wall', at(0, -2.4)),
      ],
      DistrictId.gate => [('moon_gate_0', TownMap.centreOf(d))],
      DistrictId.square => <(String, WorldPoint)>[],
    };
    // Its first building has a plot of its own on the map already.
    final main = Districts.byId(d).stations.firstOrNull;
    final sited = main != null && _sited.contains(main.name);
    for (var i = 0; i < shapes.length; i++) {
      if (sited && shapes[i].$2.distanceTo(TownMap.stationPoint(main)) < 0.1) {
        continue;
      }
      out.add(
        _Want(
          'locked_${d.name}_$i',
          shapes[i].$2,
          sprite: shapes[i].$1,
          silhouette: true,
        ),
      );
    }
    if (sited) return;
    out.add(
      _Want(
        'sign_${d.name}',
        at(0.6, 0.6),
        sprite: 'mist_sign',
        scale: 1.1,
        overMist: true,
        pulse: 0.3,
        tappable: true,
        label: tr('Locked: {0}', [v.def.name]),
      ),
    );
  }

  // -------------------------------------------------------------- scenery

  static List<(String, WorldPoint)>? _sceneryCache;

  /// Trees round the square, woods between districts, and stepping
  /// stones along the roads. Fixed (seeded) so they never jump.
  /// The wreck, the bottle washed up beside it, or the lit pier. Returns
  /// whether the bay shows at all.
  bool _cove(GameState g, DateTime now, List<_Want> out) {
    final wreck = IslandRules.wreckShows(g, now) && Calm.news(g);
    if (!wreck && !g.islands.boatRepaired) return false;
    out.add(
      _Want(
        'cove',
        TownMap.cove,
        sprite: wreck ? 'cove_wreck' : 'cove_pier',
        scale: 1.2,
        tappable: true,
        label: wreck
            ? 'A wrecked boat on the shore'
            : 'The pier: the Dream Boat to the islands',
      ),
    );
    if (IslandRules.bottleShows(g, now) && Calm.news(g)) {
      out.add(
        _Want(
          'bottle',
          WorldPoint(TownMap.cove.x + 1.1, TownMap.cove.z + 1.3, 0.1),
          sprite: 'bottle_note',
          scale: 0.8,
          bob: 0.05,
          pulse: 0.3,
          tappable: true,
          label: 'A message in a bottle',
        ),
      );
    }
    return true;
  }

  /// Piece [i] of the scenery as [month] has it.
  static (String, double) _dressed(String sprite, int i, MonthLook month) =>
      sprite.startsWith('tree_')
      ? (month.trees[i % month.trees.length], 1)
      : sprite == 'lamp_post_friendly' && i.isOdd
      ? (month.piece, month.scale)
      : (sprite, 1);

  void _scenery(
    GameState g,
    Set<DistrictId> open,
    List<_Want> out, {
    required bool bay,
  }) {
    final items = _sceneryCache ??= _buildScenery();
    final month = MonthLook.of(_syncedAt);
    for (var i = 0; i < items.length; i++) {
      // Nothing grows in the water.
      if (bay && items[i].$2.distanceTo(TownMap.cove) < 2.6) continue;
      final (sprite, scale) = _dressed(items[i].$1, i, month);
      out.add(_Want('scn_$i', items[i].$2, sprite: sprite, scale: scale));
    }
    // Cottages of the town (their look changes with the town).
    // Once hired, a keeper moves into one: it grows with their level (1.5).
    const owners = [
      StationId.well,
      StationId.post,
      StationId.works,
      StationId.boulevard,
    ];
    for (var i = 0; i < TownMap.homes.length; i++) {
      final (at, kind) = TownMap.homes[i];
      final st = g.station(owners[i]);
      final look = st.keeper ? TownMap.tier3Keeper(st.keeperLevel) : 0;
      out.add(
        _Want(
          'home_$i',
          at,
          sprite: TownMap.cottage(g, kind),
          scale: look == 0 ? 1 : 0.95 + 0.1 * look,
          label: look == 0
              ? null
              : tr('{0}’s house, look {1} of 3', [
                  Stations.keeperName[owners[i]],
                  look,
                ]),
        ),
      );
      final dress = [
        if (look >= 1) ('prop_flowerbox', 0.1, 0.9),
        if (look >= 2) ...[('prop_lamp', -0.8, 0.7), ('prop_bench', 0.75, 0.9)],
        if (look >= 3) ...[
          ('prop_weathervane', 0.95, -0.5),
          ('prop_bunting', -0.3, 1.2),
        ],
      ];
      for (final (sprite, dx, dz) in dress) {
        out.add(
          _Want(
            'home_${i}_$sprite',
            WorldPoint(at.x + dx, at.z + dz),
            sprite: sprite,
            scale: 0.6,
          ),
        );
      }
    }
  }

  static List<(String, WorldPoint)> _buildScenery() {
    final r = math.Random(21);
    final out = <(String, WorldPoint)>[];
    final centres = {for (final d in DistrictId.values) d: TownMap.centreOf(d)};
    bool clear(WorldPoint p, double pad) {
      for (final e in centres.entries) {
        if (p.distanceTo(e.value) < TownMap.radiusOf(e.key) + pad) {
          return false;
        }
      }
      // Off the roads.
      for (final c in centres.values) {
        final len = math.sqrt(c.x * c.x + c.z * c.z);
        if (len < 1e-6) continue;
        final t = (p.x * c.x + p.z * c.z) / (len * len);
        if (t <= 0 || t >= 1) continue;
        final dx = p.x - c.x * t, dz = p.z - c.z * t;
        if (math.sqrt(dx * dx + dz * dz) < 1.3) return false;
      }
      return true;
    }

    const trees = [
      'tree_pine',
      'tree_pine_small',
      'tree_blossom',
      'tree_pine',
      'tree_grove',
    ];
    // A ring round Lantern Square.
    for (var i = 0; i < 16; i++) {
      final a = i / 16 * math.pi * 2 + r.nextDouble() * 0.2;
      final rr = 6.8 + r.nextDouble() * 1.2;
      final p = WorldPoint(math.cos(a) * rr, math.sin(a) * rr);
      if (clear(p, -6.2 + 6.8)) out.add((trees[i % trees.length], p));
    }
    // Woods between the districts.
    var tries = 0;
    while (out.length < 90 && tries++ < 900) {
      final a = r.nextDouble() * math.pi * 2;
      final rr = 7 + r.nextDouble() * (TownMap.groundRadius - 8.5);
      final p = WorldPoint(math.cos(a) * rr, math.sin(a) * rr);
      if (!clear(p, 0.8)) continue;
      if (out.any((o) => o.$2.distanceTo(p) < 1.2)) continue;
      out.add((trees[r.nextInt(trees.length)], p));
    }
    // A few rocks and lamps.
    for (var i = 0; i < 10; i++) {
      final a = r.nextDouble() * math.pi * 2;
      final rr = 7 + r.nextDouble() * 14;
      final p = WorldPoint(math.cos(a) * rr, math.sin(a) * rr);
      if (clear(p, 0.5)) out.add((i.isEven ? 'rock' : 'crates', p));
    }
    // Nothing grows on Dream Street, nor just in front of its places.
    out.removeWhere(
      (o) => TownMap.venues.values.any((v) {
        final dx = o.$2.x - v.x, dz = o.$2.z - v.z;
        final side = (dx - dz).abs(), front = dx + dz;
        return side < 3.4 && front > -2 && front < 5.5;
      }),
    );
    // Roads: stepping stones and friendly lamps to each district.
    for (final e in centres.entries) {
      if (e.key == DistrictId.square) continue;
      final c = e.value;
      final len = math.sqrt(c.x * c.x + c.z * c.z);
      final from = 6.4, to = len - TownMap.radiusOf(e.key) - 0.3;
      var k = 0;
      for (var s = from; s < to; s += 1.5, k++) {
        final p = WorldPoint(c.x / len * s, c.z / len * s);
        // No stone on the theatre's doorstep: it lay over the door.
        final stage = TownMap.venues['theater']!;
        if (math.sqrt(math.pow(p.x - stage.x, 2) + math.pow(p.z - stage.z, 2)) >
            1.7) {
          out.add((k.isEven ? 'path_stones_a' : 'path_stones_b', p));
        }
        if (k % 3 == 1) {
          final nx = -c.z / len * 0.9, nz = c.x / len * 0.9;
          out.add(('lamp_post_friendly', WorldPoint(p.x + nx, p.z + nz)));
        }
      }
    }
    // Lamps round the well.
    out
      ..add(('lamp_post_friendly', const WorldPoint(1.3, 1.0)))
      ..add(('lamp_post_double', const WorldPoint(-1.4, -1.2)))
      ..add(('lamp_post_banner_pink', const WorldPoint(1.6, -1.4)))
      ..add(('lamp_post_friendly', const WorldPoint(-1.6, 1.3)));
    return out;
  }

  // -------------------------------------------------------------- moments

  /// The sprite id of map moment [seq] (parade floats add `_<i>`).
  static String momentId(int seq) => 'moment_$seq';

  /// Parses a moment sprite id back to its seq.
  static int? momentSeq(String id) {
    if (!id.startsWith('moment_')) return null;
    final rest = id.substring(7).split('_').first;
    return int.tryParse(rest);
  }

  void _moments(
    GameState g,
    DateTime now,
    Set<DistrictId> open,
    List<_Want> out,
  ) {
    for (final m in Engine.moments(g, now)) {
      if (m.kind == MomentKind.lucid) continue;
      final home = open.contains(m.district) ? m.district : DistrictId.square;
      final c = TownMap.centreOf(home);
      final a = (m.seq * 2.399963) % (math.pi * 2);
      final rr = home == DistrictId.square ? 3.0 : 2.4;
      var p = WorldPoint(c.x + math.cos(a) * rr, c.z + math.sin(a) * rr);
      final id = momentId(m.seq);
      final loom = m.target >= 100 ? m.target - 100 : null;
      switch (m.kind) {
        case MomentKind.fallingStar:
          out.add(
            _Want(
              id,
              WorldPoint(p.x, p.z, 1.1),
              sprite: 'moment_falling_star',
              bob: 0.15,
              tappable: true,
              label: 'A falling star: catch it!',
            ),
          );
        case MomentKind.sleepwalker:
          out.add(
            _Want(
              id,
              p,
              sprite: 'moment_lost_sleepwalker_${m.seq % 4}',
              bob: 0.04,
              tappable: true,
              label: 'A lost sleepwalker: guide them home',
            ),
          );
        case MomentKind.jammedLoom:
          if (loom != null && loom < 8 && g.looms[loom].owned) {
            final lp = TownMap.loomPlots[loom];
            p = WorldPoint(lp.x + 0.2, lp.z + 0.2, 0.6);
          } else {
            p = WorldPoint(p.x, p.z, 0.4);
          }
          out.add(
            _Want(
              id,
              p,
              frames: SpriteAnims.jamSparkle,
              fps: 8,
              tappable: true,
              label: 'A jam: tap to clear it',
            ),
          );
        case MomentKind.merchant:
          out.add(
            _Want(
              id,
              p,
              sprite: 'moment_merchant_cart',
              tappable: true,
              label: 'The dream merchant',
            ),
          );
        case MomentKind.townsfolk:
          out.add(
            _Want(
              id,
              p,
              sprite: SpriteAnims.villagerIdle('pink'),
              bob: 0.06,
              tappable: true,
              label: 'A townsperson with a request',
            ),
          );
        case MomentKind.parade:
          const floats = [
            'parade_float_moon',
            'parade_float_sheep',
            'parade_float_star',
          ];
          for (var i = 0; i < math.min(m.count, 3); i++) {
            out.add(
              _Want(
                '${id}_$i',
                WorldPoint(c.x - 2.4 + i * 1.8, c.z + 2.2 - i * 0.3),
                sprite: floats[(m.seq + i) % 3],
                tappable: true,
                label: 'A parade float: tap for a prize',
              ),
            );
          }
        case MomentKind.mist:
          const kinds = ['wisp', 'puff', 'kitten'];
          out.add(
            _Want(
              id,
              WorldPoint(p.x, p.z, 0.3),
              frames: SpriteAnims.mistling(kinds[m.seq % 3]),
              fps: 6,
              bob: 0.08,
              tappable: true,
              label: 'A mist creature: chase it off',
            ),
          );
        case MomentKind.nightmare:
          out.add(
            _Want(
              id,
              WorldPoint(p.x, p.z, 1.0),
              frames: SpriteAnims.nightmare,
              fps: 6,
              bob: 0.12,
              tappable: true,
              label: 'A nightmare: chase it away!',
            ),
          );
        case MomentKind.lucid:
          break;
      }
    }
  }

  // ---------------------------------------------------------------- apply

  void _apply(List<_Want> wants) {
    final byId = {for (final s in scene.sprites) s.id: s};
    final keep = <WorldSprite>[];
    for (final w in wants) {
      final s = byId.remove(w.id);
      if (s == null) {
        keep.add(
          WorldSprite(
            id: w.id,
            sprite: w.sprite,
            frames: w.frames,
            fps: w.fps,
            pos: w.pos,
            scale: w.scale,
            tint: w.tint,
            glow: w.glow,
            pulse: w.pulse,
            bob: w.bob,
            tappable: w.tappable,
            silhouette: w.silhouette,
            overMist: w.overMist,
            opacity: w.opacity,
            semanticLabel: w.label,
          )..fx = w.fx,
        );
        continue;
      }
      s
        ..sprite = w.sprite
        ..frames = w.frames
        ..fps = w.fps
        ..pos = w.pos
        ..scale = w.scale
        ..tint = w.tint
        ..glow = w.glow
        ..pulse = w.pulse
        ..bob = w.bob
        ..tappable = w.tappable
        ..silhouette = w.silhouette
        ..overMist = w.overMist
        ..opacity = w.opacity
        ..semanticLabel = w.label
        ..fx = _mergeFx(s.fx, w.fx);
      keep.add(s);
    }
    scene.sprites
      ..clear()
      ..addAll(keep);
  }

  /// How far to the next doubling; none once all are behind it, and none
  /// while Luma still teaches.
  static double? _star(GameState g, StationId id, {int loom = 0}) {
    if (Calm.learning(g)) return null;
    final (share, next) = StepUps.star(g, id, loom: loom);
    return next == null ? null : share;
  }

  /// Keeps the bubble's bounce clock when a station's fx is refreshed.
  static StationFx? _mergeFx(StationFx? old, StationFx? next) {
    if (next == null || old == null || old.kind != next.kind) return next;
    old
      ..working = next.working
      ..progress = next.progress
      ..fill = next.fill
      ..color = next.color
      ..queued = next.queued
      ..ready = next.ready
      ..icon = next.icon
      ..makes = next.makes
      ..rate = next.rate
      ..star = next.star
      ..plot = next.plot
      ..gain = next.gain
      ..need = next.need
      ..keeper = next.keeper
      ..skillReady = next.skillReady
      ..taps = next.taps
      ..moted = next.moted
      ..mote = next.mote
      ..moteLight = next.moteLight
      ..badge = next.badge
      ..best = next.best
      ..dot = next.dot
      ..point = next.point
      ..badgeGold = next.badgeGold
      ..from = next.from
      ..turning = next.turning;
    return old;
  }

  void _applyWalkers(List<_WalkerWant> wants) {
    final byId = {for (final w in scene.walkers) w.id: w};
    final keep = <Walker>[];
    for (final w in wants) {
      final old = byId.remove(w.id);
      if (old != null &&
          old.idle == w.idle &&
          old.path.length == w.path.length) {
        keep.add(old);
        continue;
      }
      keep.add(
        Walker(
          id: w.id,
          walk: w.walk,
          idle: w.idle,
          path: w.path,
          speed: w.speed,
          start: w.start,
          semanticLabel: w.label,
        ),
      );
    }
    scene.walkers
      ..clear()
      ..addAll(keep);
  }

  void _mists(List<DistrictView> views) {
    final byId = {for (final m in scene.mists) m.id: m};
    final keep = <MistZone>[];
    for (final v in views) {
      if (v.def.id == DistrictId.square) continue;
      final id = v.def.id.name;
      final m = byId[id];
      if (!v.open) {
        keep.add(
          m ??
              MistZone(
                id: id,
                centre: TownMap.centreOf(v.def.id),
                radius: TownMap.radiusOf(v.def.id),
                title: v.def.name,
                hint: v.def.teaser.replaceAll('...', '…'),
              ),
        );
      } else if (m != null) {
        // Just opened: roll the mist back, then drop it.
        if (!m.revealing && m.opacity > 0) {
          if (_first) continue;
          m.reveal();
        }
        if (m.opacity > 0) keep.add(m);
      }
    }
    scene.mists
      ..clear()
      ..addAll(keep);
  }
}

class _WalkerWant {
  _WalkerWant(
    this.id, {
    KeeperRole? role,
    int level = 1,
    String? palette,
    required this.path,
    this.speed = 0.55,
    this.start = 0,
    this.label,
  }) : walk = role != null
           ? SpriteAnims.keeperWalk(role, level)
           : SpriteAnims.villagerWalk(palette ?? 'blue'),
       idle = role != null
           ? SpriteAnims.keeperIdle(role, level)
           : SpriteAnims.villagerIdle(palette ?? 'blue');

  final String id;
  final List<String> walk;
  final String idle;
  final List<WorldPoint> path;
  final double speed;
  final double start;
  final String? label;
}

class _CrewWant {
  _CrewWant(
    this.id, {
    required String palette,
    required this.stops,
    this.speed = 1.25,
    this.active = true,
    this.start = 0,
    this.scale = 1.8,
    this.label,
  }) : walk = SpriteAnims.villagerWalk(palette),
       idle = SpriteAnims.villagerIdle(palette);

  _CrewWant.keeper(StationId station, int level, {required this.stops})
    : id = 'keeper_${station.name}',
      speed = 1.25,
      active = true,
      start = 0,
      scale = 2.1,
      label = tr('{0}, level {1}', [Stations.keeperName[station], level]),
      walk = SpriteAnims.keeperWalk(TownMap.roleOf(station)!, level),
      idle = SpriteAnims.keeperIdle(TownMap.roleOf(station)!, level);

  final String id;
  final List<String> walk;
  final String idle;
  final List<CrewStop> stops;
  final double speed;
  final bool active;
  final double start;
  final double scale;
  final String? label;
}
