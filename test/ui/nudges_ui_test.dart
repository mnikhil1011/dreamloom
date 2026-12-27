import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/services/nudge_service.dart';
import 'package:dreamloom/ui/screens/settings_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Opt-in notifications: asked once, after the first Welcome back.
void main() {
  Finder key(String k) => find.byKey(Key(k));

  Future<(AppHarness, FakeNudges)> back(
    WidgetTester tester, {
    bool allow = true,
  }) async {
    final nudges = FakeNudges()..allow = allow;
    final h = AppHarness(save: quietGame(), nudges: nudges);
    await h.pump(tester);
    final g = h.game;
    h.c.debugSetGame(
      g
          .withLoom(0, g.looms[0].copyWith(level: 20, hasHelper: true))
          .withStation(StationId.well, g.well.copyWith(keeper: true))
          .withStation(StationId.post, g.post.copyWith(level: 1, keeper: true)),
    );
    expect(key('nudge-ask'), findsNothing);
    await h.c.onPause();
    expect(nudges.scheduled, isEmpty, reason: 'not asked yet');
    h.clock.advance(const Duration(hours: 5));
    h.c.onResume();
    await h.settle(tester);
    await h.tap(tester, 'collect');
    await h.settle(tester);
    // One card at a time, each after something to do (1.9).
    expect(key('nudge-ask'), findsNothing);
    await h.playSteps(tester);
    return (h, nudges);
  }

  testWidgets('yes asks Android, then leaving plans a nudge', (tester) async {
    final (h, nudges) = await back(tester);
    expect(key('nudge-ask'), findsOneWidget);
    expect(nudges.asked, 0);
    await h.tap(tester, 'nudge-yes');
    await h.settle(tester);
    expect(key('nudge-ask'), findsNothing);
    expect(nudges.asked, 1);
    expect(h.game.settings.notifyStorage, isTrue);
    await h.c.onPause();
    expect(nudges.scheduled, isNotEmpty);
    expect(h.game.nudgeTimes, hasLength(nudges.scheduled.length));
    h.c.onResume();
    expect(nudges.scheduled, isEmpty);
    expect(h.game.nudgeTimes, isEmpty);
  });

  testWidgets('no never asks Android, and is not asked again', (tester) async {
    final (h, nudges) = await back(tester);
    await h.tap(tester, 'nudge-no');
    await h.settle(tester);
    expect(nudges.asked, 0);
    expect(h.game.settings.anyNotifications, isFalse);
    await h.c.onPause();
    h.clock.advance(const Duration(hours: 5));
    h.c.onResume();
    await h.settle(tester);
    await h.tap(tester, 'collect');
    await h.settle(tester);
    expect(key('nudge-ask'), findsNothing);
  });

  testWidgets('Android says no: the switches stay off and it says why', (
    tester,
  ) async {
    final (h, _) = await back(tester, allow: false);
    await h.tap(tester, 'nudge-yes');
    await h.settle(tester);
    expect(h.game.settings.anyNotifications, isFalse);
    // It may wait for an earlier message to leave.
    for (var i = 0; i < 40; i++) {
      if (find.text(Messages.nudgesBlocked).evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.text(Messages.nudgesBlocked), findsOneWidget);
  });

  testWidgets('each kind has its switch in Settings', (tester) async {
    final (h, nudges) = await back(tester);
    await h.tap(tester, 'nudge-yes');
    await h.settle(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    expect(find.byType(SettingsSheet), findsOneWidget);
    for (final k in [
      'storage',
      'town',
      'islands',
      'chest',
      'tries',
      'events',
    ]) {
      await h.tap(tester, 'set-nudge-$k');
    }
    expect(h.game.settings.anyNotifications, isFalse);
    await h.c.onPause();
    expect(nudges.scheduled, isEmpty);
  });
}
