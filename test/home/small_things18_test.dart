import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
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
