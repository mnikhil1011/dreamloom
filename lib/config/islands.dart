/// The islands beyond the town (1.6): what each is, when it opens and how
/// it announces itself before that. Every one is reached by the Dream Boat
/// to [Islands.station], then by a ride of its own.
library;

import 'growth.dart';
import 'dunes.dart';
import 'sleepsea.dart';
import 'stargarden.dart';

enum IslandId { sleepsea, stargarden, dunes }

/// How close an island is to opening, in order.
enum IslandStage {
  /// Nothing shows yet.
  hidden,

  /// Its teaser shows (the wreck on the shore, the sky-whale's shadow, the
  /// trickling hourglass).
  teaser,

  /// Everything it needs is done; the player can set off.
  ready,

  /// The player has been there: one tap travels.
  open,
}

class IslandDef {
  const IslandDef({
    required this.id,
    required this.name,
    required this.what,
    required this.guide,
    required this.ride,
    required this.teaserLevel,
    required this.level,
    required this.teaser,
    required this.color,
    this.built = false,
  });

  final IslandId id;
  final String name;

  /// One line on the world map.
  final String what;

  /// Who meets the player there.
  final String guide;

  /// The vehicle from the station onward.
  final String ride;

  /// The Town Level it is first heard of, and the one that opens it.
  final int teaserLevel;
  final int level;

  final String teaser;

  final int color;

  /// Finished enough to show in the game. An island that isn't stays out
  /// of sight, so the main branch can always be shipped.
  final bool built;
}

abstract final class Islands {
  static const String station = 'Driftlight Station';

  /// The bottle with the call for help washes up at this Town Level.
  static const int bottleLevel = 10;

  /// The Dream Boat costs as much as a building of its Town Level.
  static double get boatCost => TownLevels.price(all.first.level);

  static const List<IslandDef> all = [
    IslandDef(
      id: IslandId.sleepsea,
      name: 'The Sleepsea',
      what: 'The ocean under all dreams',
      guide: 'Mossback',
      ride: 'Nautilus Bell',
      teaserLevel: 8,
      level: 12,
      teaser: 'Something is wrecked on the shore.',
      color: 0xFF3FA9C9,
      built: true,
    ),
    IslandDef(
      id: IslandId.stargarden,
      name: 'The Stargarden',
      what: 'A farm of wishing stars above the clouds',
      guide: 'Ondo',
      ride: 'Whale gondola',
      teaserLevel: 15,
      level: 18,
      teaser: 'Something sings above the clouds.',
      color: 0xFFF2A7D8,
      built: true,
    ),
    IslandDef(
      id: IslandId.dunes,
      name: 'The Hourglass Dunes',
      what: 'Where sleep sand comes from',
      guide: 'Grain',
      ride: 'Sandglass Railway',
      teaserLevel: 22,
      level: 25,
      teaser: 'An hourglass has started to trickle.',
      color: 0xFFE9B44C,
      built: true,
    ),
  ];

  /// Tests turn this on to try islands before they are [IslandDef.built].
  static bool previewUnbuilt = false;

  static IslandDef of(IslandId id) => all[id.index];

  /// Whether [id] is the card of someone who works on an island.
  static bool isCrew(String id) =>
      Sleepsea.isCrew(id) || Stargarden.isGardener(id) || Dunes.isCrew(id);
}
