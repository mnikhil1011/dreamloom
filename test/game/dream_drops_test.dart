import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final now = DateTime(2027, 3, 10, 12);
  GameState town() => gameWithLooms(level: 10, helpers: true);
  int ready(GameState s, DateTime at) => [
    for (var i = 0; i < Venues.dropSlots; i++)
      if (VenueRules.drop(s, i, at)) i,
  ].length;

  test('none while Luma teaches, all of them right after', () {
    final s = town();
    expect(ready(s.copyWith(tutorialStep: 2), now), 0);
    expect(ready(s, now), Venues.dropSlots);
  });

  test('a caught one pays once and is back after its time, however late', () {
    var s = town();
    final before = s.dreamlight;
    s = VenueRules.catchDrop(s, 2, now);
    expect(s.dreamlight, greaterThan(before));
    expect(s.venues.drops, 1);
    expect(VenueRules.drop(s, 2, now), isFalse);
    expect(identical(VenueRules.catchDrop(s, 2, now), s), isTrue);
    expect(ready(s, now), Venues.dropSlots - 1);
    const wait = Duration(seconds: Venues.dropSeconds);
    expect(ready(s, now.add(wait)), Venues.dropSlots);
    expect(ready(s, now.add(const Duration(days: 40))), Venues.dropSlots);
    // A clock set back does not lock the place.
    expect(
      VenueRules.drop(s, 2, now.subtract(const Duration(days: 2))),
      isTrue,
    );
  });

  test('the fifth is golden, then every fifteenth, and pays far more', () {
    var s = town();
    var at = now;
    final gold = <int>[];
    for (var n = 1; n <= 40; n++) {
      final slot = VenueRules.golden(s, 0) ? 0 : (n % Venues.dropSlots);
      final pick = s.venues.golden >= 0 ? s.venues.golden : slot;
      if (VenueRules.golden(s, pick)) {
        gold.add(n);
        final other = (pick + 1) % Venues.dropSlots;
        expect(
          VenueRules.dropPay(s, pick, at),
          greaterThan(VenueRules.dropPay(s, other, at) * 5),
        );
      }
      s = VenueRules.catchDrop(s, pick, at);
      expect(s.venues.drops, n);
      at = at.add(const Duration(minutes: 1));
    }
    expect(gold, [5, 20, 35]);
  });

  test('strange slots change nothing, and it all survives a save', () {
    var s = town();
    for (final slot in [-1, Venues.dropSlots, 99]) {
      expect(identical(VenueRules.catchDrop(s, slot, now), s), isTrue);
    }
    for (var i = 0; i < 4; i++) {
      s = VenueRules.catchDrop(s, i, now);
    }
    final back = VenuesState.fromJson(
      s.venues.toJson(),
      Venues.byId.containsKey,
    );
    expect(back.toJson(), s.venues.toJson());
    expect(back.golden, 3);
  });

  test('a lucid moment does not multiply shows, missions and drops', () {
    final s = town();
    final lucid = s.copyWith(
      lucid: LucidState(endMs: now.millisecondsSinceEpoch + 30000),
    );
    expect(
      Engine.stationRates(lucid, now).income,
      greaterThan(Engine.stationRates(s, now).income * 2),
    );
    expect(VenueRules.dropPay(lucid, 0, now), VenueRules.dropPay(s, 0, now));
    expect(
      VenueRules.pay(lucid, Venues.theater, 0, now),
      VenueRules.pay(s, Venues.theater, 0, now),
    );
    expect(GoalRules.reward(lucid, now), GoalRules.reward(s, now));
  });

  test('no show pays more than half an hour of income, at any level', () {
    final s = town();
    final income = Engine.stationRates(s, now).income;
    for (final level in [1, 22, Balance.maxSupportLevel]) {
      final g = s.copyWith(
        venues: s.venues.withVenue('theater', VenueState(level: level)),
      );
      for (var i = 0; i < Venues.theater.shows.length; i++) {
        expect(
          VenueRules.pay(g, Venues.theater, i, now),
          lessThanOrEqualTo(income * 1800 + 200),
          reason: 'show $i at $level',
        );
      }
    }
  });
}
