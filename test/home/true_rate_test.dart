import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/core/number_format.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/growth_state.dart';
import 'package:dreamloom/game/model/homecoming_state.dart';
import 'package:dreamloom/ui/home/breakdown.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

/// 1.8: "+758M/s" under the light, while the town made more than twice as
/// much: the bar left out the Loomworks, the Market and fresh buns. So the
/// mission "Upgrade the Loomworks" seemed to change nothing.
void main() {
  String shown(WidgetTester tester) => tester
      .renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('income')),
          matching: find.byType(RichText),
        ),
      )
      .text
      .toPlainText();

  testWidgets('the bar shows what really comes in', (tester) async {
    // Five quiet minutes on: taps and lanterns have worn off.
    final played = appStart.subtract(const Duration(minutes: 5));
    var resting = playedFor(const Duration(minutes: 90), end: played);
    for (var t = 1; t <= 300; t++) {
      resting = Engine.tick(
        resting,
        1,
        played.add(Duration(seconds: t)),
        const FixedRandomSource(0.5),
      );
    }
    final h = AppHarness(save: resting);
    await h.pump(tester);
    final now = h.clock.now();
    final sheet = Breakdown.income(h.game, now, byHand: false).total;
    expect(shown(tester), startsWith('+${formatNumber(sheet)}/s'));

    // And the town makes that without a tap: the middle one of three
    // minutes, as a present now and then falls into one of them.
    var s = h.game;
    final minutes = <double>[];
    for (var m = 0; m < 3; m++) {
      final before = s.totalEarned;
      for (var t = 1; t <= 60; t++) {
        s = Engine.tick(
          s,
          1,
          now.add(Duration(seconds: m * 60 + t)),
          const FixedRandomSource(0.5),
        );
      }
      minutes.add((s.totalEarned - before) / 60);
    }
    minutes.sort();
    expect(minutes[1] / sheet, closeTo(1, 0.05));
  });

  testWidgets('twice as much after a homecoming shows', (tester) async {
    final h = AppHarness(save: playedFor(const Duration(minutes: 90)));
    await h.pump(tester);
    final now = h.clock.now();
    final plain = Breakdown.income(h.game, now, byHand: false).total;
    h.c.debugSetGame(
      h.game.copyWith(homecoming: const HomecomingState(glow: 600)),
    );
    await h.settle(tester, frames: 1);
    final lit = Breakdown.income(h.game, h.clock.now(), byHand: false);
    expect(lit.total / plain, closeTo(2, 0.1));
    expect(lit.factors.map((f) => f.label), contains('Welcome home'));
    expect(shown(tester), startsWith('+${formatNumber(lit.total)}/s'));
  });

  test('and the wait for the next step counts it', () {
    final q = playedFor(const Duration(minutes: 13));
    final loom = Goals.chain.indexWhere((d) => d.text == 'Build a fifth loom');
    final s = q.copyWith(
      dreamlight: 0,
      growth: const GrowthState(town: 9),
      venues: q.venues.copyWith(goal: loom),
    );
    final wait = GoalRules.waitSeconds(s, appStart)!;
    double lit(double glow) => GoalRules.waitSeconds(
      s.copyWith(homecoming: HomecomingState(glow: glow)),
      appStart,
    )!;
    expect(lit(wait), closeTo(wait / 2, 1e-6 * wait));
    // It ends on the way: what it doubled is saved, no more.
    expect(lit(wait / 4), closeTo(wait * 3 / 4, 1e-6 * wait));
  });

  testWidgets('a better Loomworks moves it', (tester) async {
    final h = AppHarness(save: playedFor(const Duration(minutes: 90)));
    await h.pump(tester);
    final before = shown(tester);
    h.c.debugSetGame(
      h.game.withStation(
        StationId.works,
        h.game
            .station(StationId.works)
            .copyWith(
              tracks: [
                for (final t in h.game.station(StationId.works).tracks) t + 40,
              ],
            ),
      ),
    );
    await h.settle(tester);
    expect(shown(tester), isNot(before));
  });
}
