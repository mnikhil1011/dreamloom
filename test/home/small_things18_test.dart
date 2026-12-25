import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/home/venue_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

/// The smaller things of QA's 1.8 playtest.
void main() {
  Finder key(String k) => find.byKey(Key(k));

  testWidgets('the Wish Fountain says when the next wish comes', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    var g = playedFor(const Duration(minutes: 15));
    const d = Venues.fountain;
    final now = appStart;
    g = g.copyWith(
      venues: g.venues.withVenue(
        d.id,
        g.venues
            .venue(d.id)
            .copyWith(
              level: 1,
              startMs: now.millisecondsSinceEpoch,
              endMs: now.millisecondsSinceEpoch + 90000,
            ),
      ),
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    VenueSheet.open(tester.element(key('goal-card')), d);
    await h.settle(tester, frames: 20);
    expect(find.textContaining(RegExp(r'^Next in 1m')), findsOneWidget);
    await h.play(tester, const Duration(seconds: 95));
    await h.settle(tester);
    expect(find.text('Ready! Tap it in town.'), findsOneWidget);
    await capture(tester, const Key('screen'), 'wish_next');
  });

  testWidgets('a chapter shows its new place, then the next mission', (
    tester,
  ) async {
    // The first chapter that opens a place, on its last mission.
    final last = [
      for (var i = 0; i + 1 < Goals.chain.length; i++)
        if (Goals.chapterOf(i) != Goals.chapterOf(i + 1) &&
            Goals.chapters[Goals.chapterOf(i)].venue != null)
          i,
    ].first;
    final venue = Goals.chapters[Goals.chapterOf(last)].venue!;
    final q = playedFor(const Duration(minutes: 15));
    final h = AppHarness(
      save: q.copyWith(venues: q.venues.copyWith(goal: last + 1)),
    );
    await h.pump(tester);
    final home = h.world.widget.home;
    h.world.showChapter('venue_$venue');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 100));
    final at = TownMap.venues[venue]!;
    double far() =>
        (home.camera.centre.x - at.x).abs() +
        (home.camera.centre.z - at.z).abs();
    final id = GoalRules.place(h.game);
    await tester.pump(const Duration(seconds: 3));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (id != null && id != 'venue_$venue') expect(far(), greaterThan(0.5));
    // Whoever opened something in the meantime is left alone.
    h.world.showChapter('venue_$venue');
    await tester.pump(const Duration(seconds: 1));
    VenueSheet.open(tester.element(key('goal-card')), Venues.byId[venue]!);
    for (var i = 0; i < 50; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(key('venue-sheet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('cards are in the daily chest from day 3 on', () {
    final now = DateTime(2026, 6, 1, 12);
    var g = freshGame(at: now);
    int cards() => g.cards.values.fold(0, (a, c) => a + c.copies + c.level);
    final none = cards();
    g = Engine.claimChest(g, now);
    g = Engine.claimChest(g, now.add(const Duration(days: 1)));
    expect(g.stars, greaterThan(0));
    expect(cards(), none);
    g = Engine.claimChest(g, now.add(const Duration(days: 2)));
    expect(cards(), greaterThan(none));
  });
}
