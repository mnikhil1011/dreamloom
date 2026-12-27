import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/config/tuning.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// The weekend festivals of 1.9: their calendar, and half an hour of their
/// takings for an ad.
void main() {
  tearDown(() {
    GameEvents.reset();
    Tuning.reset();
  });

  int utc(int y, int m, int d) => DateTime.utc(y, m, d).millisecondsSinceEpoch;

  group('other weekends from the server', () {
    test('a first Friday and an order', () {
      GameEvents.apply(
        '{"weekends": {"first": "2027-03-12", "order": ["theater", "sea"]}}',
      );
      expect(GameEvents.edition(1).id, 'theater_2027-03-12');
      expect(GameEvents.edition(2).id, 'sea_2027-03-26');
      expect(GameEvents.edition(3).id, 'theater_2027-04-09');
      expect(GameEvents.activeAt(utc(2027, 3, 13))?.id, 'theater_2027-03-12');
      expect(GameEvents.activeAt(utc(2027, 2, 6)), isNull);
      expect(GameEvents.nextAfter(utc(2027, 2, 6))?.id, 'theater_2027-03-12');
      GameEvents.reset();
      expect(GameEvents.edition(1).id, 'star_2027-02-05');
    });

    test('an id means the same festival whatever the calendar says', () {
      final e = GameEvents.edition(3);
      GameEvents.apply('{"weekends": {"first": "2027-03-12"}}');
      expect(GameEvents.byId(e.id), same(e));
      expect(GameEvents.byId(e.id)!.startMs, utc(2027, 3, 5));
    });

    test('what cannot be read stays as built', () {
      for (final bad in [
        '',
        'nonsense',
        '[]',
        '{"weekends": 3}',
        '{"weekends": {"first": "soon", "order": []}}',
        '{"weekends": {"first": "2026-01-02", "order": ["pirates"]}}',
        '{"weekends": {"first": 5, "order": [1, null]}}',
      ]) {
        GameEvents.apply(bad);
        expect(GameEvents.edition(1).id, 'star_2027-02-05', reason: bad);
        expect(GameEvents.edition(6).name, 'Dream Theater Night');
      }
    });

    test('moved by days at both ends, every id is still known', () {
      for (final shift in [-13, 13]) {
        Tuning.apply({'festival_shift_days': shift.toDouble()});
        for (var n = 1; n < 10; n++) {
          final e = GameEvents.edition(n);
          expect(GameEvents.byId(e.id), same(e));
          expect(GameEvents.activeAt(e.startMs), same(e));
        }
        // The first Lantern Festival is over before they begin.
        expect(
          GameEvents.edition(1).startMs,
          greaterThan(GameEvents.lanternFestival.endMs),
        );
      }
    });
  });

  test('every theme can be told apart and has its own looms', () {
    final all = GameEvents.themes.values;
    expect(all.map((e) => e.currency).toSet(), hasLength(all.length));
    expect(all.expand((e) => e.looms).map((l) => l.id).toSet(), hasLength(20));
    for (final e in all) {
      expect(e.goals, hasLength(10));
    }
    expect(GameEvents.order.toSet(), GameEvents.themes.keys.toSet());
  });

  group('half an hour for an ad', () {
    final e = GameEvents.edition(6);
    final now = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);

    GameState at({bool helper = true, int goals = 0, bool noAds = false}) {
      final g = gameWithLooms();
      return g.copyWith(
        removeAds: noAds,
        lastSeenMs: now.millisecondsSinceEpoch,
        stats: g.stats.copyWith(playSeconds: 3600),
        event: EventProgress(
          id: e.id,
          looms: [
            EventLoom(level: 5, hasHelper: helper),
            const EventLoom(),
            const EventLoom(),
            const EventLoom(),
          ],
          goalsReached: goals,
          lastMs: now.millisecondsSinceEpoch,
        ),
      );
    }

    test('pays thirty minutes of the helpers, and goals on the way', () {
      final s = at();
      final gift = EventRules.haste(s, now);
      expect(gift, EventRules.automatedRate(e, s.event!) * 1800);
      expect(gift, greaterThan(e.goals.first.target));
      final next = EventRules.takeHaste(s, now);
      expect(next.event!.currency, gift);
      expect(next.event!.earned, gift);
      expect(next.event!.goalsReached, greaterThan(0));
      expect(next.shards, greaterThan(s.shards));
    });

    test('three a day, inside the day’s and the sitting’s limits', () {
      var s = at();
      for (var i = 0; i < Offers.perDay[AdPlacement.festivalHaste]!; i++) {
        expect(EventRules.canHaste(s, now), isTrue);
        s = EventRules.takeHaste(s, now);
      }
      expect(EventRules.canHaste(s, now), isFalse);
      expect(EventRules.canHaste(s, now.add(const Duration(days: 1))), isTrue);
      final sat = at().copyWith(
        offers: at().offers.copyWith(session: Offers.perSession),
      );
      expect(EventRules.canHaste(sat, now), isFalse);
    });

    test('not offered without a helper, a goal or half an hour of play', () {
      expect(EventRules.canHaste(at(helper: false), now), isFalse);
      expect(EventRules.canHaste(at(goals: e.goals.length), now), isFalse);
      final young = at();
      expect(
        EventRules.canHaste(
          young.copyWith(stats: young.stats.copyWith(playSeconds: 60)),
          now,
        ),
        isFalse,
      );
      expect(EventRules.canHaste(gameWithLooms(), now), isFalse);
    });

    test('over while the ad ran: some dreamlight instead', () {
      final after = DateTime.fromMillisecondsSinceEpoch(e.endMs + 1000);
      final s = at();
      final next = EventRules.takeHaste(s, after);
      expect(next.dreamlight, greaterThan(s.dreamlight));
      expect(next.event!.earned, s.event!.earned);
      expect(OfferRules.left(next, after, AdPlacement.festivalHaste), 2);
    });
  });
}
