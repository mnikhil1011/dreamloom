import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/config/tuning.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// The main events: their order, and half an hour of their
/// takings for an ad.
void main() {
  tearDown(() {
    GameEvents.reset();
    Tuning.reset();
  });

  group('another order from the server', () {
    test('the themes take their turns in it', () {
      final built = GameEvents.edition(3);
      GameEvents.apply('{"weekends": {"order": ["theater", "sea"]}}');
      expect(GameEvents.edition(1).id, 'theater_2027-02-04');
      expect(GameEvents.edition(2).id, 'sea_2027-02-11');
      expect(GameEvents.edition(3).id, 'theater_2027-02-18');
      // An id means the same event whatever the order is.
      expect(GameEvents.byId(built.id), same(built));
      GameEvents.reset();
      expect(GameEvents.edition(1).id, 'star_2027-02-04');
    });

    test('what cannot be read stays as built', () {
      for (final bad in [
        '',
        'nonsense',
        '[]',
        '{"weekends": 3}',
        '{"weekends": {"order": []}}',
        '{"weekends": {"order": ["pirates"]}}',
        '{"weekends": {"order": [1, null]}}',
      ]) {
        GameEvents.apply(bad);
        expect(GameEvents.edition(1).id, 'star_2027-02-04', reason: bad);
      }
    });
  });

  test('every theme can be told apart and has its own looms', () {
    final all = GameEvents.themes.values;
    expect(all.map((e) => e.currency).toSet(), hasLength(all.length));
    expect(
      all.expand((e) => e.looms).map((l) => l.id).toSet(),
      hasLength(4 * all.length),
    );
    for (final e in all) {
      expect(e.goals, hasLength(10));
    }
    expect(GameEvents.order.toSet(), GameEvents.themes.keys.toSet());
  });

  group('double for half an hour, for an ad', () {
    final e = GameEvents.edition(5);
    final now = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);

    GameState at({int goals = 0}) {
      final g = gameWithLooms();
      return g.copyWith(
        lastSeenMs: now.millisecondsSinceEpoch,
        stats: g.stats.copyWith(playSeconds: 3600),
        event: EventProgress(
          id: e.id,
          looms: const [
            EventLoom(level: 5, hasHelper: true),
            EventLoom(),
            EventLoom(),
            EventLoom(),
          ],
          goalsReached: goals,
          lastMs: now.millisecondsSinceEpoch,
        ),
      );
    }

    /// A minute of play, from [now] on.
    GameState minute(GameState s) {
      for (var i = 1; i <= 60; i++) {
        s = EventRules.tick(s, 1, now.add(Duration(seconds: i)));
      }
      return s;
    }

    test('twice as much while playing, and it waits while away', () {
      final s = at();
      final lit = EventRules.takeHaste(s, now);
      expect(lit.event!.twice, Offers.festivalMinutes * 60);
      expect(lit.event!.earned, 0);
      final played = minute(lit);
      expect(played.event!.earned, minute(s).event!.earned * 2);
      expect(played.event!.twice, Offers.festivalMinutes * 60 - 60);
      final away = EventRules.tick(lit, 1, now.add(const Duration(hours: 3)));
      final plain = EventRules.tick(s, 1, now.add(const Duration(hours: 3)));
      expect(away.event!.earned, plain.event!.earned);
      expect(away.event!.twice, lit.event!.twice);
    });

    test('three a day, inside the day’s and the sitting’s limits', () {
      var s = at();
      for (var i = 0; i < Offers.perDay[AdPlacement.festivalHaste]!; i++) {
        expect(EventRules.canHaste(s, now), isTrue);
        s = EventRules.takeHaste(s, now);
      }
      expect(s.event!.twice, 3 * Offers.festivalMinutes * 60);
      expect(EventRules.canHaste(s, now), isFalse);
      expect(EventRules.canHaste(s, now.add(const Duration(days: 1))), isTrue);
      final sat = at().copyWith(
        offers: at().offers.copyWith(session: Offers.perSession),
      );
      expect(EventRules.canHaste(sat, now), isFalse);
    });

    test('not offered with every goal reached, or outside the event', () {
      expect(EventRules.canHaste(at(goals: e.goals.length), now), isFalse);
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
