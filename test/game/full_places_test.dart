import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// 1.8: the Tea House went on selling "taps earn +10%" after its bonus was
/// full, for six times the light each time. A level is only sold while it
/// gives something.
void main() {
  GameState at(VenueDef d, int level) {
    final g = gameWithLooms(
      level: 20,
      helpers: true,
    ).copyWith(dawnCount: 30, dreamlight: 1e300);
    return g.copyWith(
      venues: g.venues.withVenue(d.id, VenueState(level: level)),
    );
  }

  // What a level is bought for; higher is better.
  double gives(VenueDef d, int level) => switch (d.kind) {
    VenueKind.tea => VenueRules.tea(at(d, level)),
    VenueKind.treat => VenueRules.hurrySeconds(level).toDouble(),
    VenueKind.stars ||
    VenueKind.shards => -VenueRules.waitOf(d, level).toDouble(),
    _ => throw StateError(d.id),
  };

  for (final d in [
    Venues.bakery,
    Venues.teahouse,
    Venues.pier,
    Venues.mender,
  ]) {
    test('${d.id}: every level on sale helps, and then it is full', () {
      var level = 1;
      while (VenueRules.cost(at(d, level), d) != null) {
        expect(
          gives(d, level + 1),
          greaterThan(gives(d, level)),
          reason: 'level ${level + 1}',
        );
        level++;
      }
      // Nothing held back either: the top level is the best there is.
      expect(gives(d, level), gives(d, VenueState.maxLevel));
      expect(VenueRules.canBuild(at(d, level), d), isFalse);
    });
  }
}
