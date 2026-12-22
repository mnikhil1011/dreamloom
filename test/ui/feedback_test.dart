import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// The feel of the first minutes: what a tap, a payout, a milestone and an
/// unlock look and sound like.
void main() {
  GameState oneLoom({int level = 3, bool helper = false, double dl = 0}) =>
      quietGame(dreamlight: dl).withLoom(
        0,
        LoomState(level: level, hasHelper: helper, running: helper),
      );

  group('sound', () {
    testWidgets('tap, then a soft chime when the spin pays out', (
      tester,
    ) async {
      final h = AppHarness(save: oneLoom());
      await h.pump(tester);
      await h.tapMap(tester, 'loom_0');
      expect(h.audio.played, [Sfx.tap]);
      await h.play(tester, const Duration(milliseconds: 1200));
      expect(h.audio.played, [Sfx.tap, Sfx.collect]);
    });

    testWidgets('helper-run looms stay quiet', (tester) async {
      final h = AppHarness(save: oneLoom(level: 10, helper: true));
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 5));
      expect(h.audio.played, isEmpty);
    });
  });
}
