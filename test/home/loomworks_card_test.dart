import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

/// 1.8, QA: the Loomworks was the last card with a control panel. One
/// button now, like every building.
void main() {
  for (final (w, h, text) in [(360.0, 780.0, 1.0), (320.0, 568.0, 2.0)]) {
    testWidgets('one Upgrade button, ${w.round()} at $text', (tester) async {
      await tester.runAsync(loadFonts);
      final g = GrowthRules.raise(
        playedFor(const Duration(minutes: 12)),
        'works',
      );
      final app = AppHarness(save: g.copyWith(dreamlight: 1e6));
      await app.pump(tester, width: w, height: h, textScale: text);
      app.world.widget.home.select(const StationRef(StationId.works));
      await app.settle(tester, frames: 20);
      final button = find.byKey(const Key('card-up-x1'));
      expect(button, findsOneWidget);
      expect(find.byKey(const Key('card-machine-ribboner')), findsNothing);
      final before = StepUps.makes(app.game, StationId.works, 0, app.c.now);
      await tester.ensureVisible(button);
      await capture(tester, const Key('screen'), 'loomworks_${w.round()}');
      app.c.stepUp(StationId.works);
      expect(
        StepUps.makes(app.game, StationId.works, 0, app.c.now),
        greaterThan(before),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
