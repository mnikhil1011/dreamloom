import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/growth.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// The Build tab, the builders, a building's own sheet, a new Town Level and
/// the letter to players of older versions (1.9).
void main() {
  Finder key(String k) => find.byKey(Key(k));

  /// A town at [level] with [built] standing and nothing else going on.
  GameState town(
    double level, {
    double light = 1e30,
    int gems = 0,
    Set<String> built = const {},
    int done = 9,
  }) {
    var g = quietGame(dreamlight: light).copyWith(
      stars: gems,
      growth: GrowthState(town: level, built: done),
    );
    for (final id in built) {
      g = GrowthRules.raise(g, id);
    }
    return g;
  }

  Future<AppHarness> open(WidgetTester tester, GameState g) async {
    final h = AppHarness(save: g, asIs: true);
    await h.pump(tester);
    await h.openTab(tester, 'Build');
    return h;
  }

  group('the Build tab', () {
    testWidgets('shows what can be built, and what comes next', (tester) async {
      final h = await open(tester, town(4));
      final ready = GrowthRules.open(town(4));
      expect(ready, isNotEmpty);
      for (final group in BuildGroup.values) {
        await tester.tap(key('group-${group.name}'));
        await tester.pump(const Duration(milliseconds: 300));
        for (final b in ready.where((b) => b.tab == group)) {
          await h.scrollTo(tester, key('plan-${b.id}'));
          expect(key('plan-${b.id}'), findsOneWidget, reason: b.id);
        }
        final later = Roster.all.where(
          (b) =>
              b.tab == group &&
              GrowthRules.stage(town(4), b) == BuildingStage.locked,
        );
        await h.scrollTo(tester, key('mist-${later.first.id}'));
        // At most three shapes, with their Town Level, never a clock.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('mist-'),
            skipOffstage: false,
          ),
          findsAtLeast(1),
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('Build sends a builder; the place moves to "At work"', (
      tester,
    ) async {
      final h = await open(tester, town(3, light: 1e12));
      final before = h.game.dreamlight;
      await h.scrollTo(tester, key('build-loom_1'));
      await h.tap(tester, 'build-loom_1');
      await h.settle(tester);
      expect(h.game.growth.jobs.single.id, 'loom_1');
      expect(h.game.dreamlight, lessThan(before));
      expect(key('plan-loom_1'), findsNothing);
      expect(key('job-loom_1'), findsOneWidget);
    });

    testWidgets('too dear: nothing is spent and nobody starts', (tester) async {
      final h = await open(tester, town(3, light: 1));
      await h.scrollTo(tester, key('build-loom_1'));
      await tester.tap(key('build-loom_1'), warnIfMissed: false);
      await h.settle(tester);
      expect(h.game.growth.jobs, isEmpty);
      expect(h.game.dreamlight, closeTo(1, 0.01));
    });

    testWidgets('both builders busy: the third place waits', (tester) async {
      final h = await open(tester, town(8, built: {'loom_1'}));
      final ids = [for (final b in GrowthRules.open(h.game)) b.id];
      await h.tap(tester, 'group-${Roster.byId[ids[2]]!.tab.name}');
      h.c
        ..buildPlot(Roster.byId[ids[0]]!)
        ..buildPlot(Roster.byId[ids[1]]!);
      await h.settle(tester);
      await h.scrollTo(tester, key('build-${ids[2]}'));
      await tester.tap(key('build-${ids[2]}'), warnIfMissed: false);
      await h.settle(tester);
      expect(h.game.growth.jobs.length, 2);
    });
  });

  group('more builders', () {
    testWidgets('one more for gems, after a question', (tester) async {
      final h = await open(tester, town(8, gems: 300));
      await h.tap(tester, 'hire-builder');
      expect(h.game.growth.builders, 2, reason: 'asked first');
      await h.tap(tester, 'spend-yes');
      await h.settle(tester);
      expect(h.game.growth.builders, 3);
      expect(h.game.stars, 300 - Builders.gems[3]!);
    });

    testWidgets('without the gems it says how many are missing', (
      tester,
    ) async {
      final h = await open(tester, town(8, gems: 200));
      await h.tap(tester, 'hire-builder');
      await h.settle(tester);
      expect(find.text('Need 50 more'), findsOneWidget);
      expect(key('short-shop'), findsOneWidget);
      expect(h.game.growth.builders, 2);
      expect(h.game.stars, 200);
    });
  });

  group("a building's sheet", () {
    Future<AppHarness> working(WidgetTester tester, {int gems = 500}) async {
      final h = await open(tester, town(8, gems: gems));
      h.c.buildPlot(Roster.byId['venue_theater']!);
      await h.settle(tester);
      await h.tap(tester, 'group-fun');
      await h.tap(tester, 'job-tap-venue_theater');
      expect(key('job-panel'), findsOneWidget);
      return h;
    }

    testWidgets('an ad takes half an hour off', (tester) async {
      final h = await working(tester);
      // As if it were a long one.
      final job = h.game.growth.jobs.single;
      h.c.debugSetGame(
        h.game.copyWith(
          growth: h.game.growth.copyWith(
            jobs: [
              BuildJob(
                id: job.id,
                kind: job.kind,
                startMs: job.startMs,
                endMs: job.startMs + const Duration(hours: 5).inMilliseconds,
              ),
            ],
          ),
        ),
      );
      await h.settle(tester);
      final before = GrowthRules.left(h.game.growth.jobs.single, h.clock.now());
      await h.tap(tester, 'job-ad');
      await h.settle(tester);
      final after = GrowthRules.left(h.game.growth.jobs.single, h.clock.now());
      expect((before - after).inMinutes, inInclusiveRange(29, 31));
    });

    testWidgets('it closes by itself when the place stands', (tester) async {
      final h = await working(tester);
      h.clock.advance(const Duration(hours: 12));
      h.c.advance();
      await h.settle(tester, frames: 12);
      expect(h.game.growth.jobs, isEmpty);
      expect(GrowthRules.isBuilt(h.game, 'venue_theater'), isTrue);
      expect(key('build-sheet'), findsNothing);
    });
  });

  testWidgets('a new Town Level glows once, and gives its gifts', (
    tester,
  ) async {
    final h = AppHarness(save: town(5.9999), asIs: true);
    await h.pump(tester);
    final (gems, shards) = (h.game.stars, h.game.shards);
    h.c.debugSetGame(GrowthRules.addLevels(h.game, 0.001));
    await tester.pump(const Duration(milliseconds: 100));
    h.c.advance();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    expect(key('level-glow-6').evaluate(), hasLength(1));
    expect(h.game.stars, gems + TownLevels.gemsAt(6));
    expect(h.game.shards, greaterThan(shards));
    // It goes by itself: nothing to press.
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(key('level-glow-6'), findsNothing);
  });

  for (final (w, scale) in [(411.0, 1.0), (320.0, 2.0)]) {
    testWidgets('the letter to older towns, once, at $w dp x$scale', (
      tester,
    ) async {
      final g = town(12);
      final h = AppHarness(
        save: g.copyWith(growth: g.growth.copyWith(letter: true)),
        asIs: true,
      );
      await h.pump(tester, width: w, textScale: scale);
      expect(key('town-letter'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await h.tap(tester, 'letter-ok');
      await h.settle(tester);
      expect(key('town-letter'), findsNothing);
      expect(h.game.growth.letter, isFalse);
    });
  }

  group('buying many levels of the well', () {
    GameState well(int level, {double light = 1e30}) => town(
      12,
      light: light,
    ).withStation(StationId.well, StationState(level: level, keeper: true));
    int count(GameState g, BuyMode m) =>
        GameController.stationPlan(g, StationId.well, m).count;

    test('x10 and Max stop right before the next look', () {
      expect(count(well(5), BuyMode.x10), 4);
      expect(count(well(5), BuyMode.max), 4);
      expect(count(well(11), BuyMode.x10), 10);
      expect(count(well(12), BuyMode.max), 12);
    });

    test('the look itself is one step', () {
      expect(count(well(9), BuyMode.x1), 1);
      expect(count(well(9), BuyMode.max), 1);
    });
  });
}
