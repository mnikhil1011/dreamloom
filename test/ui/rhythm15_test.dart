import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/guide/luma_lessons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// The daily rhythm of 1.5: chest strip, daily bonus, weekly chest, the
/// Welcome back list and the stars that fly to the counter.
/// The gems in the first [steps] steps of the weekly chest.
int gems(int steps) => MissionPool.weeklyChest
    .take(steps)
    .fold(0, (sum, s) => sum + s.reward.stars);

int shardsOf(int steps) => MissionPool.weeklyChest
    .take(steps)
    .fold(0, (sum, s) => sum + s.reward.shards);

void main() {
  Finder key(String k) => find.byKey(Key(k));

  Future<void> openTile(WidgetTester t, AppHarness h, String tile) async {
    await t.tap(find.byTooltip('Journal'));
    await h.settle(t);
    await h.tap(t, tile);
  }

  MissionBoard claimed(MissionBoard b, {int daily = 0, int weekly = 0}) =>
      b.copyWith(
        daily: [
          for (final (i, m) in b.daily.indexed)
            i < daily ? m.copyWith(claimed: true) : m,
        ],
        weekly: [
          for (final (i, m) in b.weekly.indexed)
            i < weekly ? m.copyWith(claimed: true) : m,
        ],
      );

  testWidgets('the chest strip opens any time and shows the next 6 days', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await openTile(tester, h, 'journal-chest');
    for (var i = 0; i < 7; i++) {
      expect(key('chest-day-$i'), findsOneWidget);
    }
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('+ rare card'), findsOneWidget);
    await h.tap(tester, 'dialog-close');
    expect(key('chest'), findsNothing);
    expect(key('journal-list'), findsOneWidget);
  });

  testWidgets('finishing every daily mission pays the bonus once', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    h.c.debugSetGame(
      h.game.copyWith(missions: claimed(h.game.missions, daily: 3)),
    );
    await openTile(tester, h, 'journal-missions');
    final before = h.game.stars;
    await h.tap(tester, 'daily-bonus-claim');
    expect(h.game.stars, before + MissionPool.dailyBonus.stars);
    expect(key('daily-bonus-claim'), findsNothing);
    h.c.claimDailyBonus();
    expect(h.game.stars, before + MissionPool.dailyBonus.stars);
  });

  testWidgets('the weekly chest opens a step for each weekly mission', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    h.c.debugSetGame(
      h.game.copyWith(missions: claimed(h.game.missions, weekly: 2)),
    );
    await openTile(tester, h, 'journal-missions');
    await tester.tap(find.text('Weekly'));
    await h.settle(tester);
    final (stars, shards) = (h.game.stars, h.game.shards);
    await h.tap(tester, 'weekly-chest-open');
    await h.tap(tester, 'weekly-chest-open');
    expect(h.game.stars, stars + gems(2));
    expect(h.game.shards, shards + shardsOf(2));
    expect(h.game.missions.chestSteps, 2);
    h.c.openWeeklyChest();
    expect(h.game.missions.chestSteps, 2);
  });

  test('all five steps pay, then a new week starts over', () {
    final now = DateTime(2027, 3, 10, 12);
    var g = Engine.refreshMissions(quietGame(), now);
    g = g.copyWith(missions: claimed(g.missions, weekly: 5));
    final before = g;
    for (var i = 0; i < 9; i++) {
      g = Engine.openWeeklyChest(g);
    }
    expect(g.missions.chestSteps, 5);
    expect(g.stars, before.stars + gems(5));
    expect(g.shards, before.shards + shardsOf(5));
    expect(g.companions.essence, greaterThan(before.companions.essence));
    g = Engine.refreshMissions(g, now.add(const Duration(days: 7)));
    expect(g.missions.chestSteps, 0);
  });

  testWidgets('Welcome back lists each keeper and the capped time as a bar', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    var g = h.game;
    g = g
        .withLoom(0, g.looms[0].copyWith(level: 20, hasHelper: true))
        .withStation(StationId.well, g.well.copyWith(keeper: true))
        .withStation(StationId.post, g.post.copyWith(level: 1, keeper: true));
    h.c.debugSetGame(g);
    await h.c.onPause();
    h.clock.advance(const Duration(hours: 40));
    h.c.onResume();
    await h.settle(tester);
    expect(key('welcome-back'), findsOneWidget);
    // Three lines are few enough to stand open.
    expect(key('welcome-more'), findsNothing);
    expect(find.text('Well-keeper'), findsOneWidget);
    expect(find.text('Postmaster'), findsOneWidget);
    expect(find.text(g.townDef.looms[0].helperName), findsOneWidget);
    expect(key('welcome-jar'), findsOneWidget);
    expect(find.text('Full!'), findsOneWidget);
    expect(find.text('The night jar holds 8 hours.'), findsOneWidget);
  });

  testWidgets('stars coming in fly to the counter', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    h.c.debugSetGame(h.game.copyWith(stars: h.game.stars + 4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('+4 gems'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(key('star-gain'), findsNothing);
    // Spending them shows nothing.
    h.c.debugSetGame(h.game.copyWith(stars: 0));
    await tester.pump();
    expect(key('star-gain'), findsNothing);
  });

  test('Luma names the real price and length of the boost', () {
    final text = lessons['shop']!.lines.map((l) => l.text).join(' ');
    expect(text, contains('${Balance.boostStarCost}'));
    expect(Balance.boostHours, 1);
    expect(text, contains('an hour'));
  });
}
