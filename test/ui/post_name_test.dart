import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA (1.5 UX review, "one name per thing"): the second town's post is the
/// Tide Dock and the third's the Wind Lift on their cards, but the
/// explainer, the info sheets and the map's label still said Dream Post.
void main() {
  for (final (town, name) in [
    (0, 'Dream Post'),
    (1, 'Tide Dock'),
    (2, 'Wind Lift'),
  ]) {
    testWidgets('the post is the $name everywhere', (tester) async {
      final h = AppHarness(
        save: quietGame().copyWith(town: town, dawnCount: 1),
      );
      await h.pump(tester);
      expect(stationName(h.game, const StationRef(StationId.post)), name);
      expect(
        h.world.town.scene.byId('post')!.semanticLabel,
        startsWith('$name, level'),
      );
      await tester.tap(find.byKey(const Key('flow-strip')));
      await h.settle(tester, frames: 16);
      expect(find.text('3. The $name'), findsOneWidget);
      await tester.tap(find.text('3. The $name'));
      await h.settle(tester, frames: 16);
      final sheet = find.byKey(const Key('resource-dreamlight'));
      expect(
        find.descendant(
          of: sheet,
          matching: find.textContaining('The $name delivers dreams'),
        ),
        findsOneWidget,
      );
    });
  }
}
