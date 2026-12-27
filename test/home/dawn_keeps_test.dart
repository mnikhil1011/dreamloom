import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/screens/dialogs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// 1.8: the first Dawn asks "End the night?" and lists what stays. The
/// theater and its neighbours stay too, and the list didn't say so.
void main() {
  for (final built in [true, false]) {
    testWidgets('the Dawn question names the theater, built $built', (
      tester,
    ) async {
      final q = quietGame();
      final h = AppHarness(
        save: q.copyWith(
          totalEarned: 1e13,
          venues: q.venues.copyWith(
            venues: {if (built) 'theater': const VenueState(level: 6)},
          ),
        ),
      );
      await h.pump(tester, width: 320, height: 568, textScale: 1.3);
      final context = tester.element(find.byKey(const Key('dreamlight')));
      late WidgetRef ref;
      showDialog<void>(
        context: context,
        builder: (_) => Consumer(
          builder: (_, r, _) {
            ref = r;
            return const SizedBox();
          },
        ),
      );
      await h.settle(tester);
      confirmDawn(tester.element(find.byKey(const Key('dreamlight'))), ref);
      await h.settle(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('dawn-keeps')),
          matching: find.text('The theater and other places like it'),
        ),
        built ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
      // And it is true.
      if (built) {
        final after = Engine.dawn(h.game, h.clock.now());
        expect(after.venues.venue(Venues.theater.id).level, 6);
      }
    });
  }
}
