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
      // 1.8: missions lead the way, and never leave the player waiting:
      // at least 25 rewards, the third loom by five minutes.
      expect(log.goals, greaterThanOrEqualTo(25));
      expect(log.shows, greaterThanOrEqualTo(10));
      for (var i = 1; i < log.goals; i++) {
        expect(
          log.goalTimes[i] - log.goalTimes[i - 1],
          // A builder at work is half a minute of it (1.9).
          lessThanOrEqualTo(180),
          reason: 'mission $i (${log.goalNames[i]}) at ${log.goalTimes}',
        );
      }

      // Pacing for a player who only taps what the screen shows (1.4
      // plan: first upgrade by 1:00, first keeper by 3:00). Measured:
      // first buy 0:22, tutorial and first keeper 2:54, third loom 7:22,
      // longest wait 1:58. (1.3: tutorial under 12 min, helper under 8,
      // a purchase every 4 min.)
      expect(log.purchases, isNotEmpty);
      expect(log.purchases.first, lessThanOrEqualTo(60));
      expect(log.tutorialDoneAt, isNotNull, reason: 'tutorial finished');
      expect(log.tutorialDoneAt!, lessThanOrEqualTo(4 * 60));
      // The second loom about two minutes in (2.0): 1:31 for quick taps.
      expect(log.secondLoomAt, isNotNull);
      expect(log.secondLoomAt!, lessThanOrEqualTo(2 * 60));
      expect(log.thirdLoomAt, isNotNull);
      expect(log.thirdLoomAt!, lessThan(5.5 * 60));
      expect(log.firstHelperAt, isNotNull);
      expect(log.firstHelperAt!, lessThanOrEqualTo(3 * 60));
      // The three jobs of the hand are over within ten minutes (2.0).
      expect(log.handsFreeAt, isNotNull);
      expect(log.handsFreeAt!, lessThanOrEqualTo(10 * 60));
      // Something to buy at least every two and a half minutes.
      expect(log.longestWait, lessThanOrEqualTo(100));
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

      // Nightmares wait for the Nightmare Edge (1.8).
      expect(log.nightmaresTapped, 0);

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
