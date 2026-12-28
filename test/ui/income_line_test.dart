import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart' show loadFonts;

/// 2.0: the line under the dreamlight shrinks to fit. With 2x running it must
/// still be big enough to read, on every phone.
void main() {
  setUpAll(loadFonts);

  for (final width in [320.0, 360.0, 393.0, 400.0, 411.0, 430.0]) {
    testWidgets('readable at $width wide', (tester) async {
      var g = quietGame();
      for (final id in [StationId.well, StationId.post]) {
        g = g.withStation(id, g.station(id).copyWith(level: 40, keeper: true));
      }
      final h = AppHarness(
        save: g.copyWith(
          dreamlight: 911234,
          boostEndMs: appStart
              .add(const Duration(hours: 3, minutes: 52, seconds: 30))
              .millisecondsSinceEpoch,
          looms: [
            const LoomState(level: 40, hasHelper: true),
            for (var i = 1; i < g.looms.length; i++) const LoomState(),
          ],
        ),
      );
      await h.pump(tester, width: width);
      final line = find.byKey(const Key('income'));
      final drawn = tester.getRect(line).height;
      final own = tester.getSize(line).height;
      // 14 logical pixels when it fits.
      expect(14 * drawn / own, greaterThanOrEqualTo(9));
    });
  }
}
