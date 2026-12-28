import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/game/model/week_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart' show capture, captureScreens, loadFonts;

/// The event button, the week, the Dream Rush and the Lantern Wheel.
void main() {
  setUpAll(loadFonts);
  Finder key(String k) => find.byKey(Key(k));
  // Monday 7 June 2027.
  DateTime at(int day) => DateTime(2027, 6, 6 + day, 12);

  Future<AppHarness> start(
    WidgetTester tester,
    DateTime now, {
    WeekState week = const WeekState(),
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
        stats: g.stats.copyWith(playSeconds: 7200),
        dreamlight: 1e9,
        // Opening Night is long over.
        launch: g.launch.copyWith(
          openingMs: now
              .subtract(const Duration(days: 20))
              .millisecondsSinceEpoch,
        ),
        week: week,
      ),
    )..clock.set(now);
    await h.pump(tester, width: width, height: height, textScale: textScale);
    await h.play(tester, const Duration(milliseconds: 400));
    return h;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (!captureScreens) return;
    await capture(
      tester,
      const Key('screen'),
      name,
      dir: 'docs/screens20',
      pixelRatio: 1.5,
    );
  }

  testWidgets('Monday: six tasks, and one that is done pays by itself', (
    tester,
  ) async {
    final h = await start(tester, at(1));
    expect(find.text('0/6'), findsOneWidget);
    await shot(tester, 'week_town');
    await tester.tap(key('week-button'));
    await h.settle(tester, frames: 16);
    expect(find.text('Dream Rush'), findsOneWidget);
    expect(key('rush-task-0'), findsOneWidget);
    await shot(tester, 'week_rush');
    final w = h.game.week;
    h.c.debugSetGame(
      h.game.copyWith(
        week: w.copyWith(
          tasks: [
            for (final (i, t) in w.tasks.indexed)
              i < 2
                  ? RushTask(id: t.id, baseline: -t.target, target: t.target)
                  : t,
          ],
        ),
      ),
    );
    await h.play(tester, const Duration(milliseconds: 300));
    expect(h.game.week.tasksDone, 2);
    expect(h.game.week.tickets, 2);
    await h.scrollTo(tester, key('week-day-0'));
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('the wheel shows how likely every prize is', (tester) async {
    final h = await start(tester, at(3), width: 320, height: 640, textScale: 2);
    await tester.tap(key('week-button'));
    await h.settle(tester, frames: 16);
    await h.scrollTo(tester, key('wheel-odds'));
    await h.tap(tester, 'wheel-odds');
    await h.settle(tester, frames: 16);
    expect(key('wheel-odds-sheet'), findsOneWidget);
    expect(find.text('22%'), findsOneWidget);
    expect(find.text('3%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the week says when the moon is full', (tester) async {
    final h = await start(tester, at(9));
    await tester.tap(key('week-button'));
    await h.settle(tester, frames: 16);
    await h.scrollTo(tester, key('week-day-6'));
    expect(find.textContaining('Full Moon Night'), findsOneWidget);
  });

  testWidgets('Wednesday: a free spin, then tickets, then an ad', (
    tester,
  ) async {
    final h = await start(tester, at(3), week: const WeekState(tickets: 1));
    expect(find.text('Spin!'), findsOneWidget);
    await tester.tap(key('week-button'));
    await h.settle(tester, frames: 16);
    expect(find.text('Free spin!'), findsOneWidget);
    await h.tap(tester, 'wheel-spin');
    // Paid at once, shown when it stands still.
    expect(h.game.week.spins, 1);
    await h.settle(tester, frames: 80);
    await shot(tester, 'week_wheel');
    expect(key('wheel-won'), findsOneWidget);
    expect(find.text('Spin (1 ticket)'), findsOneWidget);
    await h.tap(tester, 'wheel-spin');
    await h.settle(tester, frames: 80);
    expect((h.game.week.spins, h.game.week.tickets), (2, 0));
    await h.tap(tester, 'wheel-spin');
    expect(h.game.week.spins, 2, reason: 'no ticket, no spin');
    await h.tap(tester, 'wheel-ad');
    await h.settle(tester, frames: 80);
    expect(h.game.week.spins, 3);
    expect(key('wheel-ad'), findsNothing);
  });

  testWidgets('closed while it turns: the prize is there all the same', (
    tester,
  ) async {
    final h = await start(tester, at(3));
    await tester.tap(key('week-button'));
    await h.settle(tester, frames: 16);
    await h.tap(tester, 'wheel-spin');
    await tester.tap(find.byTooltip('Close').last);
    await h.settle(tester, frames: 60);
    expect(h.game.week.spins, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Thursday: the main event, one tap from playing', (tester) async {
    final h = await start(
      tester,
      at(4),
      week: const WeekState(badges: {'sea': 5, 'star': 2}),
    );
    final e = GameEvents.activeAt(at(4).millisecondsSinceEpoch)!;
    await tester.tap(key('week-button'));
    await h.settle(tester, frames: 16);
    expect(find.text(e.name), findsWidgets);
    await shot(tester, 'week_main');
    await h.scrollTo(tester, find.text('Your badges'));
    expect(find.text('Silver'), findsOneWidget);
    await h.tap(tester, 'week-play');
    await h.settle(tester, frames: 16);
    expect(key('event-screen'), findsOneWidget);
  });

  testWidgets('every day fits every phone', (tester) async {
    for (final (w, h0, scale) in [
      (320.0, 568.0, 2.0),
      (360.0, 640.0, 1.3),
      (800.0, 1280.0, 1.3),
      (860.0, 411.0, 1.0),
    ]) {
      for (final day in [1, 3, 5]) {
        await tester.pumpWidget(const SizedBox());
        final h = await start(
          tester,
          at(day),
          week: const WeekState(tickets: 12, badges: {'sea': 15}),
          width: w,
          height: h0,
          textScale: scale,
        );
        await tester.tap(key('week-button'));
        await h.settle(tester, frames: 16);
        expect(tester.takeException(), isNull, reason: '$w @$scale day $day');
        expect(key('week-sheet'), findsOneWidget);
        await h.scrollTo(tester, find.text('Your badges'));
        expect(tester.takeException(), isNull, reason: '$w @$scale day $day');
      }
    }
  });
}
