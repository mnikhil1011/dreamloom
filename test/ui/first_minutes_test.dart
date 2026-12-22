import 'package:dreamloom/services/analytics_service.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:dreamloom/ui/screens/dialogs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';

import '../helpers/app_harness.dart';
import '../helpers/first_minutes.dart';

/// A brand-new player's first fifteen minutes, played only through the screen.
/// These are the minutes that decide whether someone keeps the game.
void main() {
  for (final (width, scale) in [(411.0, 1.0), (360.0, 1.5)]) {
    testWidgets('first fifteen minutes at $width dp, font x$scale', (
      tester,
    ) async {
      final h = AppHarness();
      await h.pump(tester, width: width, textScale: scale);
      final log = await playFirstMinutes(tester, h, minutes: 15);

      // Pacing for a player who only taps what the screen shows. In 1.3
      // the well and the Post come first and the tutorial's helper and
      // upgrade cost a few minutes of saving (was: tutorial in 5 min,
      // third loom in 10, helper in 8, a purchase every 90 s; the
      // simulator's player, tool/simulator.dart, still meets those).
      expect(log.tutorialDoneAt, isNotNull, reason: 'tutorial finished');
      expect(log.tutorialDoneAt!, lessThan(12 * 60));
      expect(log.thirdLoomAt, isNotNull);
      expect(log.thirdLoomAt!, lessThan(15 * 60));
      expect(log.firstHelperAt, isNotNull);
      expect(log.firstHelperAt!, lessThan(8 * 60));
      // Something to buy at least every four minutes early on.
      expect(log.longestWait, lessThanOrEqualTo(240));
      // Progress grows every minute: never fewer looms than the minute
      // before, and the tutorial only moves forward.
      for (var i = 1; i < log.minutes.length; i++) {
        expect(
          log.minutes[i].looms,
          greaterThanOrEqualTo(log.minutes[i - 1].looms),
        );
        expect(
          log.minutes[i].step,
          greaterThanOrEqualTo(log.minutes[i - 1].step),
        );
      }
      expect(log.minutes.length, 15);

      // A nightmare showed up after the tutorial and was chased.
      expect(log.nightmaresTapped, greaterThanOrEqualTo(1));

      // Feedback fired for taps and purchases.
      expect(h.audio.played.where((s) => s == Sfx.tap), isNotEmpty);
      expect(h.audio.played.where((s) => s == Sfx.buy), isNotEmpty);
      expect(h.audio.played.where((s) => s == Sfx.helper), isNotEmpty);

      // All five tutorial steps logged, none skipped.
      final steps = h.analytics.named(Events.tutorialStep);
      expect(steps.length, 5);
      expect(steps.every((e) => e.params['skipped'] == 0), isTrue);

      // Autosave ran along the way (every 30 s).
      expect(h.saveService.saves, greaterThanOrEqualTo(15));

      // Nothing is left covering the screen, and nothing threw.
      expect(find.byKey(const Key('welcome-back')), findsNothing);
      expect(find.byType(ChestDialog), findsNothing);
      expect(tester.takeException(), isNull);
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
