import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// Building looks (1.4): five tiers at levels 1, 10, 25, 50 and 100, each
/// a real x2 at that station.
void main() {
  test('levels map to tiers 1 to 5', () {
    final cases = {
      0: 1,
      1: 1,
      9: 1,
      10: 2,
      24: 2,
      25: 3,
      49: 3,
      50: 4,
      99: 4,
      100: 5,
      5000: 5,
    };
    cases.forEach((level, tier) {
      expect(Tiers.of(level), tier, reason: 'level $level');
    });
  });

  test('the next look and its level', () {
    expect(Tiers.nextLevel(1), 10);
    expect(Tiers.nextLevel(10), 25);
    expect(Tiers.nextLevel(99), 100);
    expect(Tiers.nextLevel(100), isNull);
  });

  test('every station has five names, a sprite base and what it doubles', () {
    for (final id in flowStations) {
      expect(Tiers.names[id], hasLength(5));
      expect(Tiers.spriteBase[id], isNotEmpty);
      expect(Tiers.doubles[id], isNotEmpty);
    }
    expect(Tiers.name(StationId.well, 2), 'Stone Well');
  });

  test('a tier-up doubles the well and the Post on top of the level', () {
    final g = withTown(gameWithOneLoom(0, level: 1));
    GameState well(int l) =>
        g.withStation(StationId.well, g.well.copyWith(level: l));
    GameState post(int l) =>
        g.withStation(StationId.post, g.post.copyWith(level: l));
    final w9 = Pipeline.wellRate(well(9)), w10 = Pipeline.wellRate(well(10));
    expect(w10 / w9, closeTo(Stations.wellLevelRate * 2, 1e-9));
    final w11 = Pipeline.wellRate(well(11));
    expect(w11 / w10, closeTo(Stations.wellLevelRate, 1e-9));
    final p24 = Pipeline.carrierLoad(post(24));
    final p25 = Pipeline.carrierLoad(post(25));
    expect(p25 / p24, closeTo(Stations.postLevelLoad * 2, 1e-9));
  });

  test('every early level is worth at least +20%', () {
    expect(Stations.wellLevelRate, greaterThanOrEqualTo(1.2));
    expect(Stations.postLevelLoad, greaterThanOrEqualTo(1.2));
  });
}
