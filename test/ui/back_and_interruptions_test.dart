import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/screens/missions_sheet.dart';
import 'package:dreamloom/ui/screens/settings_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// The Android back button (and predictive back), double taps, and the
/// app being paused and resumed while something is open.
void main() {
  GameState veteran() => quietGame(dreamlight: 4e12).copyWith(
    stars: 300,
    shards: 500,
    dawnCount: 5,
    totalEarned: 1e20,
    looms: [
      for (var i = 0; i < 8; i++) const LoomState(level: 60, hasHelper: true),
    ],
  );

  /// Presses back. Returns whether the app would have closed.
  Future<bool> back(WidgetTester tester, AppHarness h) async {
    var exited = false;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exited = true;
        return null;
      },
    );
    await tester.binding.handlePopRoute();
    await h.settle(tester);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    );
    return exited;
  }

  group('back', () {
    testWidgets('closes sheets one at a time, then stays home', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await tester.tap(find.byTooltip('Journal'));
      await h.settle(tester);
      await h.tap(tester, 'journal-missions');
      expect(find.byType(MissionsSheet), findsOneWidget);
      expect(await back(tester, h), isFalse);
      expect(find.byType(MissionsSheet), findsNothing);
      expect(find.byKey(const Key('journal-list')), findsOneWidget);
      expect(await back(tester, h), isFalse);
      expect(find.byKey(const Key('journal-list')), findsNothing);
      expect(find.byKey(const Key('world-home')), findsOneWidget);
    });

    testWidgets('closes the skill sheet, then the Moon Tree', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await h.openTab(tester, 'Upgrades');
      await h.tap(tester, 'open-tree');
      await h.tap(tester, 'node-inc_warm');
      expect(find.byKey(const Key('skill-detail')), findsOneWidget);
      expect(await back(tester, h), isFalse);
      expect(find.byKey(const Key('skill-detail')), findsNothing);
      expect(find.byKey(const Key('moon-tree')), findsOneWidget);
      expect(await back(tester, h), isFalse);
      expect(find.byKey(const Key('moon-tree')), findsNothing);
      expect(find.byKey(const Key('open-tree')), findsOneWidget);
    });

    testWidgets('closes the event screen', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      h.c.setEventPreview(true);
      await h.settle(tester);
      await h.openEvent(tester);
      expect(await back(tester, h), isFalse);
      expect(find.byKey(const Key('event-screen')), findsNothing);
      expect(find.byKey(const Key('world-home')), findsOneWidget);
    });

    testWidgets('closes a dialog before the sheet under it', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await tester.tap(find.byTooltip('Settings'));
      await h.settle(tester);
      await h.tap(tester, 'delete-save');
      expect(find.byKey(const Key('delete-field')), findsOneWidget);
      expect(await back(tester, h), isFalse);
      expect(find.byKey(const Key('delete-field')), findsNothing);
      expect(find.byType(SettingsSheet), findsOneWidget);
      expect(h.game.dreamlight, 4e12, reason: 'nothing deleted');
    });

    testWidgets('on another tab returns to the Town first', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      expect(await back(tester, h), isFalse);
      expect(h.container.read(gameProvider).tab, 0);
      expect(find.byKey(const Key('world-home')), findsOneWidget);
      // From the Town, Back closes the open card, then asks before
      // leaving; it never quits by surprise (1.5).
      h.world.openCard('well');
      await h.settle(tester);
      expect(await back(tester, h), isFalse);
      expect(find.byKey(const Key('station-panel')), findsNothing);
      expect(find.byKey(const Key('leave-dialog')), findsNothing);
      expect(await back(tester, h), isFalse);
      expect(find.byKey(const Key('leave-dialog')), findsOneWidget);
      // Back again closes the question.
      expect(await back(tester, h), isFalse);
      expect(find.byKey(const Key('leave-dialog')), findsNothing);
      expect(await back(tester, h), isFalse);
      var left = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') left = true;
          return null;
        },
      );
      await tester.tap(find.byKey(const Key('leave-go')));
      await h.settle(tester);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
      expect(left, isTrue);
    });

    testWidgets('on Welcome back collects it, and it does not come back', (
      tester,
    ) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      final before = h.game.dreamlight;
      h.clock.advance(const Duration(hours: 2));
      h.c.onResume();
      await h.settle(tester);
      expect(find.byKey(const Key('welcome-back')), findsOneWidget);
      expect(await back(tester, h), isFalse);
      await h.settle(tester);
      expect(find.byKey(const Key('welcome-back')), findsNothing);
      expect(h.game.dreamlight, greaterThan(before));
    });

    testWidgets('on the daily chest puts it off', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      h.clock.advance(const Duration(days: 1));
      h.c.onResume();
      await h.settle(tester);
      if (find.byKey(const Key('collect')).evaluate().isNotEmpty) {
        await tester.tap(find.byKey(const Key('collect')));
        await h.settle(tester);
      }
      await h.playSteps(tester);
      expect(find.byKey(const Key('chest')), findsOneWidget);
      expect(await back(tester, h), isFalse);
      await h.settle(tester);
      expect(find.byKey(const Key('chest')), findsNothing);
    });

    testWidgets('the nightmare bonus is a strip: Not now takes it away', (
      tester,
    ) async {
      final g = veteran().copyWith(
        nightmareLeft: 10,
        // Past the first half hour (no offers before).
        stats: const Stats(playSeconds: 3600),
      );
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.tapMap(tester, 'moment_${MomentView.nightmareSeq}');
      await h.settle(tester);
      expect(find.byKey(const Key('offer-nightmare')), findsOneWidget);
      await tester.tap(find.byKey(const Key('offer-no')));
      await h.settle(tester);
      expect(find.byKey(const Key('offer-nightmare')), findsNothing);
      expect(h.ads.shown, isEmpty);
    });
  });

  group('double taps open one thing', () {
    Future<void> doubleTap(WidgetTester tester, Finder f) async {
      await tester.tap(f);
      await tester.tap(f, warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('top bar sheets', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await doubleTap(tester, find.byTooltip('Settings'));
      expect(find.byType(SettingsSheet), findsOneWidget);
      expect(await back(tester, h), isFalse);
      expect(find.byType(SettingsSheet), findsNothing);
    });

    testWidgets('a Journal page', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await tester.tap(find.byTooltip('Journal'));
      await h.settle(tester);
      await doubleTap(tester, find.byKey(const Key('journal-missions')));
      expect(find.byType(MissionsSheet), findsOneWidget);
      await back(tester, h);
      expect(find.byType(MissionsSheet), findsNothing);
      expect(find.byKey(const Key('journal-list')), findsOneWidget);
    });

    testWidgets('the Moon Tree and its nodes', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await h.openTab(tester, 'Upgrades');
      await h.scrollTo(tester, find.byKey(const Key('open-tree')));
      await doubleTap(tester, find.byKey(const Key('open-tree')));
      expect(find.byKey(const Key('moon-tree')), findsOneWidget);
      await doubleTap(tester, find.byKey(const Key('node-inc_warm')));
      expect(find.byKey(const Key('skill-detail')), findsOneWidget);
      await back(tester, h);
      await back(tester, h);
      expect(find.byKey(const Key('moon-tree')), findsNothing);
    });

    testWidgets('the event screen and the Dawn dialog', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      h.c.setEventPreview(true);
      await h.settle(tester);
      await h.tap(tester, 'journal');
      await h.settle(tester, frames: 16);
      await doubleTap(tester, find.byKey(const Key('journal-event')));
      expect(find.byKey(const Key('event-screen')), findsOneWidget);
      await back(tester, h);
      expect(find.byKey(const Key('event-screen')), findsNothing);
      // The Journal it came from.
      await back(tester, h);
      await h.openTab(tester, 'Build');
      final plot = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('plan-tap-'),
      );
      await h.scrollTo(tester, plot.first);
      await doubleTap(tester, plot.first);
      expect(find.byKey(const Key('build-sheet')), findsOneWidget);
      await back(tester, h);
      expect(find.byKey(const Key('build-sheet')), findsNothing);
      expect(h.game.growth.jobs, isEmpty);
    });
  });

  group('pause and resume while something is open', () {
    Future<void> away(WidgetTester tester, AppHarness h) async {
      await h.c.onPause();
      h.clock.advance(const Duration(hours: 3));
      h.c.onResume();
      await h.settle(tester);
    }

    // Welcome back is the town's own show, on the map: whatever was open
    // stays open and keeps working, and the show waits underneath.
    testWidgets('a sheet stays open over Welcome back', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await tester.tap(find.byTooltip('Settings'));
      await h.settle(tester);
      await away(tester, h);
      expect(find.byType(SettingsSheet), findsOneWidget);
      expect(find.byKey(const Key('welcome-back')), findsOneWidget);
      await back(tester, h);
      expect(find.byType(SettingsSheet), findsNothing);
      await tester.tap(find.byKey(const Key('collect')));
      await h.settle(tester);
      expect(find.byKey(const Key('welcome-back')), findsNothing);
    });

    testWidgets('the event screen keeps running', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      h.c.setEventPreview(true);
      await h.settle(tester);
      await h.openEvent(tester);
      await away(tester, h);
      expect(find.byKey(const Key('event-screen')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await back(tester, h);
      expect(find.byKey(const Key('event-screen')), findsNothing);
      // The Journal it came from.
      await back(tester, h);
      await tester.tap(find.byKey(const Key('collect')));
      await h.settle(tester);
      expect(find.byKey(const Key('welcome-back')), findsNothing);
    });

    testWidgets('a dialog over Welcome back still works', (tester) async {
      final h = AppHarness(save: veteran());
      await h.pump(tester);
      await tester.tap(find.byTooltip('Settings'));
      await h.settle(tester);
      await h.tap(tester, 'delete-save');
      await away(tester, h);
      expect(find.byKey(const Key('delete-field')), findsOneWidget);
      await tester.tap(find.text('Keep my town'));
      await h.settle(tester);
      expect(find.byKey(const Key('delete-field')), findsNothing);
      expect(find.byType(SettingsSheet), findsOneWidget);
      await back(tester, h);
      expect(find.byKey(const Key('welcome-back')), findsOneWidget);
    });
  });
}
