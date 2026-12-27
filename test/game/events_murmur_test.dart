import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/murmurs.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

final EventDef _e = GameEvents.lanternFestival;
final DateTime _start = DateTime.fromMillisecondsSinceEpoch(_e.startMs);
final DateTime _end = DateTime.fromMillisecondsSinceEpoch(_e.endMs);
const _rng = FixedRandomSource(0.5);

GameState _joined() {
  final s = freshGame(at: _start).copyWith(lastSeenMs: _e.startMs);
  return EventRules.tick(s, 0.1, _start);
}

GameState _withLooms(
  GameState s,
  List<EventLoom> looms, {
  double currency = 0,
}) => s.copyWith(
  event: s.event!.copyWith(looms: looms, currency: currency),
);

void main() {
  group('event data', () {
    test('the Lantern Festival runs three days in January 2027', () {
      expect(_e.length, const Duration(days: 3));
      expect(_start.toUtc(), DateTime.utc(2027, 1, 15));
      expect(_e.looms.length, 4);
      expect(_e.goals.length, 10);
      for (var i = 1; i < _e.goals.length; i++) {
        expect(_e.goals[i].target, greaterThan(_e.goals[i - 1].target));
      }
      final ids = _e.looms.map((l) => l.id).toSet();
      expect(ids.length, 4);
      expect(GameEvents.byId('lantern_2027'), same(_e));
      expect(GameEvents.byId('nope'), isNull);
    });

    test('active only inside its window', () {
      expect(Engine.activeEvent(_start), same(_e));
      expect(
        Engine.activeEvent(_end.subtract(const Duration(milliseconds: 1))),
        same(_e),
      );
      expect(Engine.activeEvent(_end), isNull);
      expect(Engine.activeEvent(t0), isNull);
      expect(EventRules.timeLeft(_start), const Duration(days: 3));
      expect(EventRules.timeLeft(t0), Duration.zero);
      expect(
        EventRules.upcoming(DateTime(2026, 12, 1)),
        same(GameEvents.edition(-1)),
      );
      expect(EventRules.upcoming(DateTime(2027, 1, 8)), same(_e));
      expect(EventRules.upcoming(_end), same(GameEvents.edition(1)));
    });
  });

  group('a second event', () {
    final next = EventDef(
      id: 'test_next',
      name: 'Next',
      currency: 'tokens',
      startMs: _e.endMs + 7 * Duration.millisecondsPerDay,
      endMs: _e.endMs + 10 * Duration.millisecondsPerDay,
      looms: _e.looms,
      goals: _e.goals,
      blurb: '',
    );

    test('joins after an earlier event was settled', () {
      GameEvents.all.add(next);
      addTearDown(() => GameEvents.all.remove(next));
      var s = _joined();
      expect(s.event!.id, _e.id);
      // Away until after the first event ended: settled on return.
      s = EventRules.tick(s, 0.1, _end.add(const Duration(days: 1)));
      expect(s.event!.id, _e.id);
      // The next event starts: the player joins it.
      final during = DateTime.fromMillisecondsSinceEpoch(next.startMs + 1000);
      s = EventRules.tick(s, 0.1, during);
      expect(s.event?.id, next.id);
      expect(s.event!.goalsReached, 0);
      expect(s.event!.looms.first.level, 1);
    });

    test('an unsettled old event is settled, then the new one joined', () {
      GameEvents.all.add(next);
      addTearDown(() => GameEvents.all.remove(next));
      var s = _withLooms(_joined(), [
        const EventLoom(level: 10, hasHelper: true),
        const EventLoom(),
        const EventLoom(),
        const EventLoom(),
      ]);
      final during = DateTime.fromMillisecondsSinceEpoch(next.startMs + 1000);
      s = EventRules.tick(s, 0.1, during);
      s = EventRules.tick(s, 0.1, during);
      expect(s.event?.id, next.id);
      expect(s.stats.eventGoals, greaterThan(0));
    });
  });

  group('playing the event', () {
    test('ticking during the event joins it with the first loom', () {
      final s = _joined();
      expect(s.event!.id, _e.id);
      expect(s.event!.looms.first.level, 1);
      expect(s.event!.looms.skip(1).every((l) => !l.owned), isTrue);
      expect(EventRules.progressIn(s, _e), isNotNull);
      // Outside the event nothing happens.
      final quiet = freshGame();
      expect(identical(EventRules.tick(quiet, 0.1, t0), quiet), isTrue);
      // Not during the tutorial.
      final tut = GameState.initial(_e.startMs);
      expect(identical(EventRules.tick(tut, 0.1, _start), tut), isTrue);
    });

    test('tap, earn, buy levels, hire', () {
      var s = _joined();
      s = Engine.eventTapLoom(s, 0, _start);
      expect(s.event!.looms.first.running, isTrue);
      expect(
        identical(Engine.eventTapLoom(s, 0, _start), s),
        isTrue,
      ); // running
      expect(
        identical(Engine.eventTapLoom(s, 1, _start), s),
        isTrue,
      ); // not owned
      expect(identical(Engine.eventTapLoom(s, 9, _start), s), isTrue);
      final later = _start.add(const Duration(seconds: 3));
      s = Engine.tick(s, 3, later, _rng);
      expect(s.event!.earned, _e.looms[0].output);
      expect(s.event!.currency, _e.looms[0].output);
      expect(s.stats.eventGoals, 0);
      // Can't afford a level yet.
      expect(identical(Engine.eventBuyLevels(s, 0, 1, later), s), isTrue);
      s = _withLooms(s, s.event!.looms, currency: 1e6);
      final bought = Engine.eventBuyLevels(s, 0, 5, later);
      expect(bought.event!.looms.first.level, 6);
      expect(
        bought.event!.currency,
        closeTo(1e6 - EventRules.levelCost(s, 0, 5, later), 1e-6),
      );
      expect(EventRules.maxAffordable(s, 0, later), greaterThan(5));
      expect(identical(Engine.eventBuyLevels(s, 0, 0, later), s), isTrue);
      final hired = Engine.eventHireHelper(bought, 0, later);
      expect(hired.event!.looms.first.hasHelper, isTrue);
      expect(
        hired.event!.currency,
        closeTo(bought.event!.currency - EventRules.helperCost(_e, 0), 1e-6),
      );
      expect(identical(Engine.eventHireHelper(hired, 0, later), hired), isTrue);
      expect(identical(Engine.eventHireHelper(hired, 1, later), hired), isTrue);
      // Buying the second loom.
      final second = Engine.eventBuyLevels(hired, 1, 1, later);
      expect(second.event!.looms[1].owned, isTrue);
    });

    test('event actions are refused outside the event', () {
      final s = _joined();
      expect(identical(Engine.eventTapLoom(s, 0, _end), s), isTrue);
      expect(identical(Engine.eventBuyLevels(s, 0, 1, _end), s), isTrue);
      expect(identical(Engine.eventHireHelper(s, 0, _end), s), isTrue);
      expect(EventRules.levelCost(s, 0, 1, _end), double.infinity);
      expect(EventRules.maxAffordable(s, 0, _end), 0);
    });

    test('goals pay out in order as they are reached', () {
      var s = _joined();
      s = s.copyWith(stars: 0, event: s.event!.copyWith(earned: 2.5e4));
      s = EventRules.tick(
        s,
        0.1,
        _start.add(const Duration(milliseconds: 100)),
      );
      expect(s.event!.goalsReached, 2);
      expect(s.stats.eventGoals, 2);
      expect(s.stars, 10);
      expect(s.shards, 5);
      s = s.copyWith(event: s.event!.copyWith(earned: 1e12));
      s = EventRules.tick(
        s,
        0.1,
        _start.add(const Duration(milliseconds: 200)),
      );
      expect(s.event!.goalsReached, 10);
      expect(s.cards.values.any((c) => c.rarity == 3), isTrue);
    });

    test('time away is credited to helper looms, capped', () {
      var s = _joined();
      s = _withLooms(s, const [
        EventLoom(level: 10, hasHelper: true, running: true),
        EventLoom(),
        EventLoom(),
        EventLoom(),
      ]);
      final rate = EventRules.automatedRate(_e, s.event!);
      expect(rate, greaterThan(0));
      final hour = _start.add(const Duration(hours: 1));
      final a = EventRules.tick(s, 0.1, hour);
      expect(
        a.event!.earned,
        closeTo(rate * 3600 * Balance.eventOfflineShare, 1e-6),
      );
      final day = _start.add(const Duration(hours: 30));
      final b = EventRules.tick(s, 0.1, day);
      expect(
        b.event!.earned,
        closeTo(
          rate * _e.offlineCapHours * 3600 * Balance.eventOfflineShare,
          1e-6,
        ),
      );
      // Clock moved back: just re-anchored.
      final back = EventRules.tick(a, 0.1, _start);
      expect(back.event!.earned, a.event!.earned);
      expect(back.event!.lastMs, _e.startMs);
      expect(identical(EventRules.tick(back, 0.1, _start), back), isTrue);
    });

    test('an event that ended while away is settled at its end', () {
      var s = _joined();
      s = _withLooms(s, const [
        EventLoom(level: 10, hasHelper: true, running: true),
        EventLoom(),
        EventLoom(),
        EventLoom(),
      ]);
      final late = s.copyWith(
        event: s.event!.copyWith(lastMs: _e.endMs - 3600000),
      );
      final rate = EventRules.automatedRate(_e, s.event!);
      final settled = EventRules.tick(late, 0.1, DateTime(2027, 3, 1));
      expect(
        settled.event!.earned,
        closeTo(rate * 3600 * Balance.eventOfflineShare, 1e-6),
      );
      expect(settled.event!.lastMs, _e.endMs);
      expect(
        identical(EventRules.tick(settled, 0.1, DateTime(2027, 3, 2)), settled),
        isTrue,
      );
    });

    test('after an event is settled, the next event is joined', () {
      // QA review: once the first event had been settled, tick returned
      // early and never joined a later event.
      final next = EventDef(
        id: 'qa_next_event',
        name: 'Next',
        currency: 'tokens',
        startMs: _e.endMs + 86400000,
        endMs: _e.endMs + 4 * 86400000,
        looms: _e.looms,
        goals: _e.goals,
        blurb: '',
      );
      GameEvents.all.add(next);
      addTearDown(() => GameEvents.all.remove(next));
      final settled = EventRules.tick(
        _joined(),
        0.1,
        DateTime.fromMillisecondsSinceEpoch(_e.endMs + 1000),
      );
      expect(settled.event!.id, _e.id);
      final during = DateTime.fromMillisecondsSinceEpoch(next.startMs + 1000);
      final joined = EventRules.tick(settled, 0.1, during);
      expect(joined.event?.id, next.id);
      expect(EventRules.progressIn(joined, next), isNotNull);
    });

    test('a save naming an unknown event is left alone', () {
      final s = freshGame().copyWith(
        event: const EventProgress(id: 'old_event', lastMs: 1),
      );
      expect(identical(EventRules.tick(s, 0.1, t0), s), isTrue);
    });

    test('a new event replaces the progress of an old one', () {
      final s = freshGame(at: _start)
          .copyWith(event: const EventProgress(id: 'old_event', lastMs: 1));
      expect(EventRules.tick(s, 0.1, _start).event!.id, _e.id);
    });

    test('event looms ignore perks, boosts and moonstones', () {
      final a = _withLooms(_joined(), const [
        EventLoom(level: 10, hasHelper: true),
        EventLoom(),
        EventLoom(),
        EventLoom(),
      ]);
      final b = a.copyWith(moonstones: 1000, skills: {'inc_warm'});
      expect(
        EventRules.automatedRate(_e, b.event!),
        EventRules.automatedRate(_e, a.event!),
      );
      expect(EventRules.rate(_e, const EventLoom(), 1), 0);
      expect(EventRules.payoutPerCycle(_e, const EventLoom(), 1), 0);
    });
  });

  group('Morning Murmur', () {
    test('60+ headlines, each fillable', () {
      expect(Murmurs.all.length, greaterThanOrEqualTo(60));
      expect(Murmurs.all.map((m) => m.text).toSet().length, Murmurs.all.length);
      final vet = gameWithLooms(
        level: 5,
        helpers: true,
      ).copyWith(dawnCount: 40, moonstones: 12, collection: {'x'});
      for (final m in Murmurs.all) {
        final text = MorningMurmur.fill(vet, m.text);
        expect(text, isNot(contains('{')), reason: m.text);
      }
    });

    test('picks only headlines that fit the game', () {
      final s = freshGame();
      final list = MorningMurmur.eligible(s, t0);
      expect(list, isNotEmpty);
      expect(
        list.every(
          (m) => m.when == MurmurWhen.always || m.when == MurmurWhen.inVillage,
        ),
        isTrue,
      );
      final harbour = s.copyWith(
        town: 1,
        dawnCount: 20,
        boostEndMs: ms(t0) + 1000,
      );
      final h = MorningMurmur.eligible(harbour, t0).map((m) => m.when).toSet();
      expect(
        h,
        containsAll([
          MurmurWhen.inHarbour,
          MurmurWhen.manyDawns,
          MurmurWhen.boosted,
        ]),
      );
      expect(h, isNot(contains(MurmurWhen.inVillage)));
      final isles = s.copyWith(town: 2);
      expect(
        MorningMurmur.eligible(isles, t0).map((m) => m.when),
        contains(MurmurWhen.inIsles),
      );
    });

    test('the headline holds for a while, then changes', () {
      final s = gameWithLooms(level: 3, helpers: true).copyWith(dawnCount: 3);
      final slot = Murmurs.changeMinutes * 60000;
      final start = DateTime.fromMillisecondsSinceEpoch(
        (ms(t0) ~/ slot) * slot,
      );
      final a = Engine.murmur(s, start);
      expect(Engine.murmur(s, start.add(const Duration(minutes: 179))), a);
      final seen = {
        for (var k = 0; k < 20; k++)
          Engine.murmur(
            s,
            start.add(Duration(minutes: Murmurs.changeMinutes * k)),
          ),
      };
      expect(seen.length, greaterThan(5));
    });

    test('fills in the player\'s newest helper and town', () {
      final s = gameWithOneLoom(2, helper: true).copyWith(dawnCount: 4);
      final text = MorningMurmur.fill(
        s,
        '{helper} of the {loom} in {town}, {dawns}',
      );
      expect(
        text,
        '${Balance.looms[2].helperName} of the ${Balance.looms[2].name} in Village, 4'
            .replaceAll('Village', s.townDef.name),
      );
    });
  });
}
