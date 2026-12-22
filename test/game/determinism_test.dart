import 'dart:convert';
import 'dart:math' as math;

import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/seeded.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// A scripted session: the same inputs must always give the same save.
String _run(int seed) {
  final r = math.Random(seed);
  final rng = DartRandomSource(seed);
  var now = t0;
  var g = freshGame().copyWith(dreamlight: 1e6);
  for (var step = 0; step < 4000; step++) {
    final i = r.nextInt(8);
    switch (r.nextInt(10)) {
      case 0 || 1 || 2 || 3:
        now = now.add(const Duration(milliseconds: 500));
        g = Engine.tick(g, 0.5, now, rng);
      case 4:
        g = Engine.tapLoom(g, i, now);
      case 5:
        g = Engine.buyLevels(g, i, BuyMode.max, now);
      case 6:
        g = Engine.hireHelper(g, i, now);
      case 7:
        for (var k = 0; k < g.commissions.length; k++) {
          g = Engine.acceptCommission(g, k, now);
          g = Engine.claimCommission(g, k, now);
        }
        g = Engine.tapLucid(g, now);
      case 8:
        for (var k = 0; k < g.missions.daily.length; k++) {
          g = Engine.claimMission(g, weekly: false, index: k);
        }
      default:
        now = now.add(Duration(minutes: r.nextInt(600)));
        g = Engine.applyOffline(g, Engine.computeOffline(g, now), now);
    }
  }
  return jsonEncode(g.toJson());
}

void main() {
  test('the same inputs give the same game', () {
    expect(_run(5), _run(5));
    expect(_run(5), isNot(_run(6)));
  });

  test('seeded picks are stable across runs and builds', () {
    // Missions, commissions and reward cards are derived from these, so
    // changing them changes everyone's missions: keep them fixed.
    expect(Seeded.hash(0), 822605122);
    expect(Seeded.hash(1, 2, 3), 590401150);
    expect(Seeded.hash(-5, 1 << 40), 67999319);
    expect(Seeded.ofString('lantern_2027'), 729075739);
    expect(Seeded.pick(11, 11, Seeded.hash(20000, 101)), [
      5,
      10,
      6,
      9,
      7,
      3,
      2,
      4,
      8,
      1,
      0,
    ]);
    // A shorter pick is a prefix of the full order.
    expect(Seeded.pick(11, 3, Seeded.hash(20000, 101)), [5, 10, 6]);
  });

  test('two players with different installs get the same missions', () {
    final a = Engine.refreshMissions(gameWithLooms(level: 3), t0);
    final b = Engine.refreshMissions(
      gameWithLooms(level: 3).copyWith(installMs: 12345),
      t0,
    );
    expect(
      a.missions.toJson()['daily'].toString(),
      b.missions.toJson()['daily'].toString(),
    );
  });
}
