import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/homecoming.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart' show capture, captureScreens, loadFonts;

/// Coming home after days: the kept dream, the button, the five missions.
void main() {
  setUpAll(loadFonts);
  final now = DateTime(2027, 6, 11, 12);
  Finder key(String k) => find.byKey(Key(k));

  Future<AppHarness> back(
    WidgetTester tester, {
    int days = 4,
    double width = 411,
    double height = 860,
    double textScale = 1,
  }) async {
    final g = quietGame(now: now);
    final h = AppHarness(
      save: g.copyWith(
        installMs: now
            .subtract(const Duration(days: 30))
            .millisecondsSinceEpoch,
        lastSeenMs: now.subtract(Duration(days: days)).millisecondsSinceEpoch,
        dreamlight: 1e9,
      ),
    )..clock.set(now);
    await h.pump(tester, width: width, height: height, textScale: textScale);
    await h.play(tester, const Duration(milliseconds: 300));
    if (h.container.read(gameProvider).welcomeBack != null) {
      await h.c.collectWelcomeBack(doubled: false);
    }
    // Pop-ups come one by one, with something to do in between.
    for (var i = 0; i < 6 && key('homecoming').evaluate().isEmpty; i++) {
      h.c.steps++;
      await h.settle(tester, frames: 10);
    }
    return h;
  }

  testWidgets('home after four days: a dream, a glow, a mission', (
    tester,
  ) async {
    final h = await back(tester);
    expect(key('homecoming'), findsOneWidget);
    if (captureScreens) {
      await capture(
        tester,
        const Key('screen'),
        'homecoming',
        dir: 'docs/screens19',
        pixelRatio: 1.5,
      );
    }
    final gems = h.game.stars;
    await h.tap(tester, 'homecoming-open');
    await h.settle(tester, frames: 30);
    expect(h.game.stars, gems + Homecoming.kept.stars);
    expect(key('homecoming'), findsNothing);
    expect(key('home-button'), findsOneWidget);
    expect(find.text('2x 30m'), findsOneWidget);

    await tester.tap(key('home-button'));
    await h.settle(tester, frames: 16);
    expect(find.text('Buy 10 levels'), findsOneWidget);
    // Go leads to where it is done.
    await h.tap(tester, 'home-go');
    await h.settle(tester, frames: 16);
    expect(h.container.read(gameProvider).tab, 1);
    expect(key('home-sheet'), findsNothing);
    h.c.setTab(0);
    h.c.debugSetGame(
      h.game.copyWith(homecoming: h.game.homecoming.copyWith(baseline: -10)),
    );
    await h.settle(tester);
    expect(find.text('Open!'), findsOneWidget);
    await tester.tap(key('home-button'));
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'home-take');
    expect(h.game.homecoming.taken, 1);
    expect(key('home-tomorrow'), findsOneWidget);
  });

  testWidgets('closing the present opens it', (tester) async {
    final h = await back(tester);
    await h.tap(tester, 'dialog-close');
    await h.settle(tester);
    expect(h.game.homecoming.waiting, isFalse);
    expect(h.game.homecoming.glow, greaterThan(0));
  });

  testWidgets('two days away is an ordinary welcome', (tester) async {
    await back(tester, days: 2);
    expect(key('homecoming'), findsNothing);
    expect(key('home-button'), findsNothing);
  });

  testWidgets('the last day: one of three, on any phone', (tester) async {
    for (final (w, h0, scale) in [
      (411.0, 860.0, 1.0),
      (320.0, 568.0, 2.0),
      (800.0, 1280.0, 1.3),
    ]) {
      await tester.pumpWidget(const SizedBox());
      final h = await back(tester, width: w, height: h0, textScale: scale);
      expect(tester.takeException(), isNull, reason: '$w @$scale');
      h.c.openHomecoming();
      h.c.debugSetGame(
        h.game.copyWith(
          homecoming: h.game.homecoming.copyWith(
            taken: Homecoming.length - 1,
            baseline: -h.game.homecoming.target,
          ),
        ),
      );
      await h.settle(tester, frames: 30);
      await tester.tap(key('home-button'));
      await h.settle(tester, frames: 16);
      if (captureScreens && scale == 1) {
        await capture(
          tester,
          const Key('screen'),
          'homecoming_pick',
          dir: 'docs/screens19',
          pixelRatio: 1.5,
        );
      }
      final shards = h.game.shards;
      await h.tap(tester, 'home-pick-1');
      expect(h.game.shards, shards + Homecoming.choice[1].shards);
      expect(key('home-done'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$w @$scale');
    }
  });
}
