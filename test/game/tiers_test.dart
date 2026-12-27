import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// Building looks (1.4): seven at levels 1, 10, 25, 50, 100,
/// 200 and 300 since 1.9, each
/// a real x2 at that station.
void main() {
  test('levels map to looks 1 to 7', () {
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
      199: 5,
      200: 6,
      300: 7,
      5000: 7,
    };
    cases.forEach((level, tier) {
      expect(Tiers.of(level), tier, reason: 'level $level');
    });
  });

  test('the next look and its level', () {
    expect(Tiers.nextLevel(1), 10);
    expect(Tiers.nextLevel(10), 25);
    expect(Tiers.nextLevel(99), 100);
    expect(Tiers.nextLevel(100), 200);
    expect(Tiers.nextLevel(300), isNull);
  });

  test(
    'every station has a name for each look, a sprite base and what it doubles',
    () {
      for (final id in flowStations) {
        expect(Tiers.names[id], hasLength(Tiers.count));
        expect(Tiers.spriteBase[id], isNotEmpty);
        expect(Tiers.doubles[id], isNotEmpty);
      }
      expect(Tiers.name(StationId.well, 2), 'Stone Well');
    },
  );

  test('a tier-up doubles the well and the Post on top of the level', () {
    final g = withTown(gameWithOneLoom(0, level: 1));
    GameState well(int l) =>
        g.withStation(StationId.well, g.well.copyWith(level: l));
    GameState post(int l) =>
        g.withStation(StationId.post, g.post.copyWith(level: l));
    double step(int l) => LevelCurves.rate[l + 1] / LevelCurves.rate[l];
    final w9 = Pipeline.wellRate(well(9)), w10 = Pipeline.wellRate(well(10));
    expect(w10 / w9, closeTo(step(9) * 2, 1e-9));
    final w11 = Pipeline.wellRate(well(11));
    expect(w11 / w10, closeTo(step(10), 1e-9));
    final p24 = Pipeline.carrierLoad(post(24));
    final p25 = Pipeline.carrierLoad(post(25));
    expect(p25 / p24, closeTo(step(24) * 2, 1e-9));
  });
}
