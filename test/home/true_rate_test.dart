import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/core/number_format.dart';
import 'package:dreamloom/game/engine/engine.dart';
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

    // And the town makes that in the next minute, without a tap.
    var s = h.game;
    for (var t = 1; t <= 60; t++) {
      s = Engine.tick(
        s,
        1,
        now.add(Duration(seconds: t)),
        const FixedRandomSource(0.5),
      );
    }
    expect((s.totalEarned - h.game.totalEarned) / 60 / sheet, closeTo(1, 0.15));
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
