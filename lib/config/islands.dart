/// The islands beyond the town (1.6): what each is, when it opens and how
/// it announces itself before that. Every one is reached by the Dream Boat
/// to [Islands.station], then by a ride of its own.
library;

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
    required this.teaserDay,
    required this.openDay,
    required this.teaser,
    required this.needs,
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

  /// Days since install (the first day is 1).
  final int teaserDay;
  final int openDay;

  final String teaser;

  /// What it takes besides the day, in words.
  final String needs;
  final int color;

  /// Finished enough to show in the game. An island that isn't stays out
  /// of sight, so the main branch can always be shipped.
  final bool built;
}

abstract final class Islands {
  static const String station = 'Driftlight Station';

  /// Dawns before the Dream Boat can be repaired.
  static const int boatDawns = 3;

  /// The bottle with the call for help washes up on this day.
  static const int bottleDay = 2;

  /// Repairing the boat costs this many seconds of income, and at least
  /// [boatCostMin]: a small amount at any point of the game.
  static const double boatCostSeconds = 300;
  static const double boatCostMin = 5000;

  /// Layers of the Sleepsea reached before the Stargarden opens.
  static const int gardenNeedsLayer = 3;

  /// Constellations finished before the Dunes open.
  static const int dunesNeedConstellations = 1;

  static const List<IslandDef> all = [
    IslandDef(
      id: IslandId.sleepsea,
      name: 'The Sleepsea',
      what: 'The ocean under all dreams',
      guide: 'Mossback',
      ride: 'Nautilus Bell',
      teaserDay: 1,
      openDay: 3,
      teaser: 'Something is wrecked on the shore.',
      needs: 'Finish 3 Dawns',
      color: 0xFF3FA9C9,
      built: true,
    ),
    IslandDef(
      id: IslandId.stargarden,
      name: 'The Stargarden',
      what: 'A farm of wishing stars above the clouds',
      guide: 'Ondo',
      ride: 'Whale gondola',
      teaserDay: 14,
      openDay: 21,
      teaser: 'Something sings above the clouds.',
      needs: 'Reach the third layer of the Sleepsea',
      color: 0xFFF2A7D8,
      built: true,
    ),
    IslandDef(
      id: IslandId.dunes,
      name: 'The Hourglass Dunes',
      what: 'Where sleep sand comes from',
      guide: 'Grain',
      ride: 'Sandglass Railway',
      teaserDay: 35,
      openDay: 45,
      teaser: 'An hourglass has started to trickle.',
      needs: 'Finish a constellation in the Stargarden',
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
