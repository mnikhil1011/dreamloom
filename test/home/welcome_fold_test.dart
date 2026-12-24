import 'package:dreamloom/ui/home/welcome_show.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';
import 'home_test_utils.dart';

/// QA on Test build 1.6.5: after a long absence ten lines of keepers hid
/// what matters. The total and the longest the keepers can work come
/// first; the rest is one tap away.
void main() {
  final first = find.byKey(const Key('welcome-keeper-0'));
  final more = find.byKey(const Key('welcome-more'));

  for (final (w, h, text) in [
    (360.0, 760.0, 1.0),
    (320.0, 568.0, 2.0),
    (800.0, 1280.0, 1.0),
  ]) {
    testWidgets('who made what is folded, ${w.round()} at $text', (
      tester,
    ) async {
      await tester.runAsync(loadFonts);
      final app = AppHarness(save: playedFor(const Duration(hours: 60)));
      app.clock.advance(const Duration(hours: 24));
      await app.pump(tester, width: w, height: h, textScale: text);
      app.c.dismissChest();
      await app.settle(tester, frames: 20);
      expect(app.c.state.welcomeBack, isNotNull);
      expect(find.byKey(const Key('welcome-amount')), findsOneWidget);
      expect(find.textContaining('the longest they can'), findsOneWidget);
      expect(more, findsOneWidget);
      expect(first, findsNothing);
      await capture(tester, const Key('screen'), 'welcome_fold_${w.round()}');

      await tester.ensureVisible(more);
      await app.settle(tester);
      expect(tester.getSize(more).height, greaterThanOrEqualTo(48));
      await tester.tap(more);
      await app.settle(tester);
      expect(first, findsOneWidget);
      expect(
        find.byKey(const Key('welcome-keeper-${WelcomeBackCard.fewLines}')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('collect')).hitTestable(), findsOneWidget);
      await tester.ensureVisible(more);
      await app.settle(tester);
      await tester.tap(more);
      await app.settle(tester);
      expect(first, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
