import 'dart:async';

import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/screens/event_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart' show capture, captureScreens, loadFonts;

/// Dream Theater Night, and half an hour of a festival for an ad.
void main() {
  setUpAll(loadFonts);
  final e = GameEvents.edition(5);
  final now = DateTime.fromMillisecondsSinceEpoch(e.startMs + 36000000);

  Future<AppHarness> open(WidgetTester tester, {double scale = 1}) async {
    final g = quietGame(now: now);
    final h = AppHarness(
      save: g.copyWith(
        installMs: now.subtract(const Duration(days: 9)).millisecondsSinceEpoch,
        stats: g.stats.copyWith(playSeconds: 7200),
        event: EventProgress(
          id: e.id,
          looms: const [
            EventLoom(level: 12, hasHelper: true),
            EventLoom(level: 3),
            EventLoom(),
            EventLoom(),
          ],
          currency: 900,
          earned: 5000,
          goalsReached: 1,
          lastMs: now.millisecondsSinceEpoch,
        ),
      ),
    )..clock.set(now);
    await h.pump(tester, width: scale > 1 ? 320 : 411, textScale: scale);
    unawaited(EventScreen.open(tester.element(find.byTooltip('Journal'))));
    await h.settle(tester, frames: 16);
    return h;
  }

  testWidgets('Dream Theater Night: its words, and twice the roses for an ad', (
    tester,
  ) async {
    final h = await open(tester);
    expect(find.text('Dream Theater Night'), findsWidgets);
    expect(find.textContaining('Sock puppets'), findsWidgets);
    expect(find.textContaining('lantern'), findsNothing);
    if (captureScreens) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await h.settle(tester);
      await capture(
        tester,
        const Key('screen'),
        'theater_night',
        dir: 'docs/screens19',
        pixelRatio: 1.5,
      );
    }
    await h.tap(tester, 'event-haste');
    await h.settle(tester);
    expect(h.ads.shown, [AdPlacement.festivalHaste]);
    expect(h.game.event!.twice, greaterThan(Offers.festivalMinutes * 60 - 5));
  });

  testWidgets('fits a small phone with big text', (tester) async {
    final h = await open(tester, scale: 2);
    expect(tester.takeException(), isNull);
    await h.scrollTo(tester, find.byKey(const Key('event-goal-9')));
    expect(tester.takeException(), isNull);
  });
}
