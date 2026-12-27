import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/venue_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

/// 1.8: what the Upgrade button of a place promises is what one more level
/// gives.
void main() {
  Future<AppHarness> card(WidgetTester tester, VenueDef d, int level) async {
    final q = playedFor(const Duration(minutes: 30));
    final h = AppHarness(
      save: q.copyWith(
        dawnCount: 30,
        dreamlight: 1e60,
        venues: q.venues.withVenue(d.id, VenueState(level: level)),
      ),
    );
    await h.pump(tester);
    showModalBottomSheet<void>(
      context: tester.element(find.byKey(const Key('dreamlight'))),
      builder: (_) => VenueSheet(venue: d),
    ).ignore();
    await h.settle(tester);
    return h;
  }

  testWidgets('a full Tea House has nothing more to sell', (tester) async {
    await card(tester, Venues.teahouse, 30);
    expect(find.text('Upgrade: taps earn +10%'), findsNothing);
    expect(find.text('Max'), findsOneWidget);
  });

  testWidgets('the bandstand promises what a level brings', (tester) async {
    final h = await card(tester, Venues.bandstand, 3);
    final g = h.game;
    final next = g.copyWith(
      venues: g.venues.withVenue(
        Venues.bandstand.id,
        const VenueState(level: 4),
      ),
    );
    String share(GameState s) => VenueRules.percentText(s, Venues.bandstand);
    expect(
      find.text('Upgrade: +${share(g)}% → +${share(next)}%'),
      findsOneWidget,
    );
  });
}
