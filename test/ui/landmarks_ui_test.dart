import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/growth.dart';
import 'package:dreamloom/config/landmarks.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';

/// A town at level 31 with two finished looms.
GameState _town({int finished = 2}) {
  var g = playedFor(const Duration(minutes: 60));
  g = g.copyWith(growth: g.growth.copyWith(town: 31.4, jobs: []));
  for (final b in Roster.all.where((b) => b.level <= 30)) {
    g = GrowthRules.raise(g, b.id);
  }
  for (var i = 0; i < g.looms.length; i++) {
    g = g.withLoom(
      i,
      g.looms[i].copyWith(
        level: i < finished ? Balance.maxLevel : 120 - i,
        hasHelper: true,
      ),
    );
  }
  return g.copyWith(dreamlight: TownLevels.incomeAt(31) * 1e5, stars: 200);
}

void main() {
  testWidgets('two finished looms merge from the Build menu, then the hall '
      'gives presents and levels up', (tester) async {
    final h = AppHarness(save: _town(), asIs: true);
    await h.pump(tester);
    h.c.dismissChest();
    await h.settle(tester);
    // It opens at the kind with a landmark ready.
    await h.openTab(tester, 'Build');
    expect(find.byKey(const Key('landmark-hall_1')), findsOneWidget);
    await h.scrollTo(tester, find.byKey(const Key('landmark-open-hall_1')));
    await h.tap(tester, 'landmark-open-hall_1');
    expect(find.byKey(const Key('landmark-sheet')), findsOneWidget);
    expect(find.byKey(const Key('part-loom_0')), findsOneWidget);
    expect(find.byKey(const Key('part-loom_1')), findsOneWidget);
    expect(find.byKey(const Key('landmark-brings')), findsOneWidget);
    await h.scrollTo(tester, find.byKey(const Key('merge-hall_1')));
    await h.tap(tester, 'merge-hall_1');
    expect(LandmarkRules.job(h.game, 'hall_1'), isNotNull);
    // Builders are at it: the time and the ways to hurry.
    expect(find.byKey(const Key('job-panel')), findsOneWidget);
    final stones = h.game.moonstones;
    h.c.debugSetGame(
      h.game.copyWith(
        growth: h.game.growth.copyWith(
          jobs: [
            for (final j in h.game.growth.jobs)
              j.copyWith(endMs: h.c.now.millisecondsSinceEpoch),
          ],
        ),
      ),
    );
    await h.play(tester, const Duration(seconds: 2));
    await h.settle(tester);
    expect(LandmarkRules.stands(h.game, 'hall_1'), isTrue);
    expect(h.game.moonstones, stones + Landmarks.moonstones);
    // The sheet closed by itself; the hall is in the town now.
    expect(find.byKey(const Key('landmark-sheet')), findsNothing);

    await h.openTab(tester, 'Upgrades');
    await h.tap(tester, 'group-weave');
    await h.scrollTo(tester, find.byKey(const Key('station-row-land_hall_1')));
    await h.tap(tester, 'station-row-land_hall_1');
    await h.tap(tester, 'landmark-take');
    expect(
      LandmarkRules.presentReady(h.game, Landmarks.hall1, h.c.now),
      isFalse,
    );
    expect(find.byKey(const Key('landmark-next')), findsOneWidget);
    final level = LandmarkRules.stateOf(h.game, 'hall_1')!.level;
    await h.tap(tester, 'landmark-up');
    expect(LandmarkRules.stateOf(h.game, 'hall_1')!.level, greaterThan(level));
  });

  testWidgets('one finished loom: the preview says what is missing', (
    tester,
  ) async {
    final h = AppHarness(save: _town(finished: 1), asIs: true);
    await h.pump(tester);
    h.c.dismissChest();
    await h.settle(tester);
    expect(h.world.openCard('land_hall_1'), isTrue);
    await h.settle(tester);
    expect(find.byKey(const Key('merge-waits')), findsOneWidget);
    expect(find.text('1 of 2 finished'), findsOneWidget);
    expect(find.byKey(const Key('merge-hall_1')), findsNothing);
  });

  testWidgets('a tap on a landmark in town takes its present, the next one '
      'opens its card', (tester) async {
    var g = _town();
    g = LandmarkRules.finish(g, Landmarks.hall1, 'loom_0,loom_1', 0);
    final h = AppHarness(save: g, asIs: true);
    await h.pump(tester);
    h.c.dismissChest();
    await h.settle(tester);
    h.world.tapSprite('land_hall_1');
    await h.settle(tester);
    expect(find.byKey(const Key('landmark-sheet')), findsNothing);
    expect(
      LandmarkRules.presentReady(h.game, Landmarks.hall1, h.c.now),
      isFalse,
    );
    h.world.tapSprite('land_hall_1');
    await h.settle(tester);
    expect(find.byKey(const Key('landmark-sheet')), findsOneWidget);
  });

  test('every building and landmark has its own ground', () {
    final spots = {
      for (final b in Roster.all) b.id: TownMap.sitePoint(b.id),
      for (final d in Landmarks.all)
        if (d.flow == null)
          Landmarks.mapId(d.id): TownMap.sitePoint(Landmarks.mapId(d.id)),
    };
    final ids = spots.keys.toList();
    for (var i = 0; i < ids.length; i++) {
      final a = spots[ids[i]]!;
      final u = a.x - a.z, v = a.x + a.z;
      expect(u.abs(), lessThan(24), reason: ids[i]);
      expect(v, inInclusiveRange(-42, 38), reason: ids[i]);
      for (var j = i + 1; j < ids.length; j++) {
        // The old square is packed on purpose.
        final late =
            ids[i].startsWith('land_') ||
            ids[j].startsWith('land_') ||
            (Roster.byId[ids[i]]?.level ?? 0) >= 22 &&
                Roster.byId[ids[i]]!.id.startsWith('venue_') &&
                Roster.byId[ids[j]]?.id.startsWith('venue_') == true;
        if (!late) continue;
        expect(
          a.distanceTo(spots[ids[j]]!),
          greaterThan(2.6),
          reason: '${ids[i]} and ${ids[j]}',
        );
      }
    }
  });
}
