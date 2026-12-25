import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime.utc(2026, 12, 24, 12);

GameState fresh({double light = 0}) {
  final g = Engine.skipTutorial(
    GameState.initial(now.millisecondsSinceEpoch),
    now,
  );
  return GoalRules.tick(g.copyWith(dreamlight: light));
}

void main() {
  const theater = Venues.theater;
  final later = now.add(Duration(seconds: theater.shows.first.seconds));

  group('missions', () {
    test('none while Luma leads; then the first thing not done yet', () {
      expect(
        GoalRules.current(GameState.initial(now.millisecondsSinceEpoch)),
        isNull,
      );
      final g = fresh();
      expect(GoalRules.current(g), isNotNull);
      expect(GoalRules.current(g)!.done, isFalse);
    });

    test('a player from an older version is not asked for old steps', () {
      final g = Engine.skipTutorial(
        GameState.initial(now.millisecondsSinceEpoch),
        now,
      );
      final loom = g.looms[0].copyWith(level: 12);
      final old = GoalRules.tick(g.copyWith(looms: [loom, ...g.looms.skip(1)]));
      expect(old.venues.goal, greaterThan(0));
      final dawned = GoalRules.tick(g.copyWith(dawnCount: 1));
      expect(dawned.venues.goal, Goals.chain.length);
      expect(GoalRules.current(dawned)!.done, isFalse);
    });

    test('a finished one pays once and the next follows', () {
      var g = fresh();
      final loom = g.looms[0].copyWith(level: 5);
      g = g.copyWith(
        looms: [loom, ...g.looms.skip(1)],
        venues: g.venues.copyWith(goal: 0),
      );
      expect(GoalRules.current(g)!.done, isTrue);
      final pay = GoalRules.reward(g, now);
      final paid = GoalRules.claim(g, now);
      expect(paid.dreamlight - g.dreamlight, closeTo(pay, 1e-6));
      expect(paid.venues.goal, 1);
      expect(identical(GoalRules.claim(paid, now), paid), isTrue);
    });

    test('they never run out, and rewards never shrink below the last', () {
      var g = fresh();
      for (var i = 0; i < Goals.chain.length + 9; i++) {
        g = g.copyWith(venues: g.venues.copyWith(goal: i, mark: 0));
        final v = GoalRules.current(g)!;
        expect(v.def.text, isNotEmpty);
        expect(v.need, greaterThan(0), reason: '$i');
        expect(GoalRules.reward(g, now), greaterThan(0));
        if (i > 0) expect(Goals.least(i), greaterThan(Goals.least(i - 1)));
      }
    });

    test('endless ones count from when they begin', () {
      var g = fresh();
      g = g.copyWith(
        dawnCount: 1,
        venues: g.venues.copyWith(goal: Goals.chain.length, shows: 3),
      );
      expect(GoalRules.current(g)!.done, isTrue);
      g = GoalRules.claim(g, now); // now: cheers
      g = g.copyWith(venues: g.venues.copyWith(cheers: 25));
      g = GoalRules.claim(g, now); // now: levels
      expect(GoalRules.current(g)!.have, 0);
      expect(GoalRules.current(g)!.done, isFalse);
    });
  });

  group('best buy', () {
    test('is the mission when it can be paid, else nothing dear', () {
      final rich = fresh(light: 1e6);
      expect(GoalRules.bestBuy(rich, now), GoalRules.place(rich));
      expect(GoalRules.bestBuy(fresh(), now), isNull);
    });
  });

  group('chapters', () {
    test('cover the whole chain, in order', () {
      final total = Goals.chapters.fold(0, (n, c) => n + c.goals);
      expect(total, Goals.chain.length);
      expect(Goals.chapterOf(0), 0);
      expect(Goals.chapterOf(total - 1), Goals.chapters.length - 1);
      expect(Goals.chapterOf(total), Goals.chapters.length);
      for (var i = 1; i < total; i++) {
        expect(
          Goals.chapterOf(i) - Goals.chapterOf(i - 1),
          inInclusiveRange(0, 1),
        );
      }
    });

    test('a place opens at the end of its chapter, right before the mission '
        'to build it', () {
      for (final d in Venues.all) {
        final n = VenueRules.opens(d);
        expect(n, greaterThanOrEqualTo(0), reason: d.id);
        final build = Goals.chain.indexWhere(
          (g) => g.kind == GoalKind.venue && g.id == d.id,
        );
        expect(Goals.chapterOf(build), n + 1, reason: d.id);
        var g = fresh();
        g = g.copyWith(venues: g.venues.copyWith(goal: build - 1));
        expect(VenueRules.seen(g, d), Goals.chapterOf(build - 1) > n);
        g = g.copyWith(venues: g.venues.copyWith(goal: build));
        expect(VenueRules.seen(g, d), isTrue);
      }
    });
  });

  group('one Upgrade button', () {
    test('always has a next step that makes more, until all is bought', () {
      var g = fresh(light: 1e12).copyWith(
        unlocked: {'well', 'loom', 'post', 'loom_helper', 'well_keeper'},
      );
      for (final id in [StationId.well, StationId.looms, StationId.post]) {
        for (var i = 0; i < 30; i++) {
          final step = StepUps.next(g, id, now);
          if (step == null) break;
          expect(step.after, greaterThanOrEqualTo(step.before), reason: '$id');
          expect(step.cost, greaterThan(0));
          g = step.next.copyWith(dreamlight: 1e12);
        }
      }
      expect(g.looms[0].level, greaterThan(10));
      expect(g.well.level, greaterThan(10));
    });

    test('nothing to step up where nothing stands', () {
      expect(StepUps.next(fresh(), StationId.looms, now, loom: 3), isNull);
    });
  });

  group('the theater', () {
    test('is built, plays, waits to be collected and pays once', () {
      var g = fresh(light: 1000).copyWith(dawnCount: 1);
      expect(VenueRules.seen(g, theater), isTrue);
      g = VenueRules.build(g, theater);
      expect(g.dreamlight, 1000 - theater.cost);
      // Not the shows of later levels.
      expect(identical(VenueRules.start(g, theater, 1, now), g), isTrue);
      g = VenueRules.start(g, theater, 0, now);
      expect(VenueRules.ready(g, theater, now), isFalse);
      expect(identical(VenueRules.collect(g, theater, now), g), isTrue);
      expect(identical(VenueRules.start(g, theater, 0, now), g), isTrue);
      final before = g.dreamlight;
      final pay = VenueRules.pay(g, theater, 0, later);
      final done = VenueRules.collect(g, theater, later);
      expect(done.dreamlight - before, closeTo(pay, 1e-6));
      expect(done.venues.shows, 1);
      expect(identical(VenueRules.collect(done, theater, later), done), isTrue);
    });

    test('a clock set back never locks a show', () {
      var g = fresh(light: 1e6).copyWith(dawnCount: 1);
      g = VenueRules.start(VenueRules.build(g, theater), theater, 0, now);
      final back = now.subtract(const Duration(days: 3));
      expect(VenueRules.ready(g, theater, back), isTrue);
    });

    test('stands on through a Dawn', () {
      var g = fresh(light: 1e6).copyWith(dawnCount: 1);
      g = VenueRules.build(g, theater);
      expect(g.copyWith(dawnCount: 1).venues.venue('theater').level, 1);
    });
  });

  test('cheering pays, but not faster than a hand can enjoy', () {
    final g = VenueRules.cheer(fresh(), now);
    expect(g.venues.cheers, 1);
    expect(g.dreamlight, greaterThan(fresh().dreamlight));
    expect(identical(VenueRules.cheer(g, now), g), isTrue);
    final again = now.add(const Duration(milliseconds: Venues.cheerGapMs));
    expect(VenueRules.cheer(g, again).venues.cheers, 2);
  });

  test('a broken save of it reads as something playable', () {
    final v = VenuesState.fromJson({
      'goal': 'x',
      'mark': double.nan,
      'cheers': -4,
      'venues': {
        'theater': {'level': 1e9, 'show': 99, 'endMs': 'no'},
        'gone': {'level': 3},
        '3': 4,
      },
    }, Venues.byId.containsKey);
    expect(v.venues.keys, ['theater']);
    expect(v.venue('theater').show, lessThan(theater.shows.length));
    expect(v.cheers, greaterThanOrEqualTo(0));
    expect(StationId.values, isNotEmpty);
  });
}
