import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/goal_card.dart';
import 'package:dreamloom/ui/home/venue_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

GameState beginner({double light = 0, int goal = 0}) {
  final g = quietGame();
  return g.copyWith(
    dreamlight: light,
    totalEarned: 500,
    venues: VenuesState(goal: goal),
  );
}

void main() {
  for (final (width, scale) in [(320.0, 1.0), (360.0, 1.5), (800.0, 1.0)]) {
    testWidgets('every mission fits the town at $width dp x$scale', (
      tester,
    ) async {
      final h = AppHarness(save: beginner(light: 3), asIs: true);
      await h.pump(tester, width: width, textScale: scale);
      for (final goal in [0, 2, 3, 6, 7, 16, 24, 36, 37, 38, 39]) {
        h.container
            .read(gameProvider.notifier)
            .debugSetGame(
              h.game.copyWith(venues: h.game.venues.copyWith(goal: goal)),
            );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(GoalCard), findsWidgets, reason: '$goal');
        expect(tester.takeException(), isNull, reason: 'mission $goal');
      }
    });
  }

  testWidgets('a mission leads to its card; done, a tap takes the reward', (
    tester,
  ) async {
    final h = AppHarness(save: beginner(light: 500), asIs: true);
    await h.pump(tester, width: 360, height: 800);
    await tester.tap(find.byKey(const Key('goal-card')));
    await h.settle(tester);
    expect(find.byKey(const Key('card-loom_0')), findsOneWidget);
    h.world.widget.home.select(null);
    final g = h.game;
    h.container
        .read(gameProvider.notifier)
        .debugSetGame(
          g.copyWith(
            looms: [g.looms[0].copyWith(level: 5), ...g.looms.skip(1)],
          ),
        );
    await h.settle(tester);
    expect(find.byKey(const Key('goal-take')), findsOneWidget);
    final before = h.game.dreamlight;
    await tester.tap(find.byKey(const Key('goal-card')));
    await h.settle(tester);
    expect(h.game.venues.goal, 1);
    expect(h.game.dreamlight, greaterThan(before));
  });

  testWidgets('only one building carries the big arrow', (tester) async {
    final h = AppHarness(save: beginner(light: 500), asIs: true);
    await h.pump(tester, width: 360, height: 800);
    await h.play(tester, const Duration(seconds: 1));
    final best = [
      for (final s in h.world.town.scene.sprites)
        if (s.fx?.best ?? false) s.id,
    ];
    expect(best, ['loom_0']);
  });

  testWidgets('the theater: build, curtain up, wait, collect', (tester) async {
    final h = AppHarness(save: beginner(light: 5000, goal: 6), asIs: true);
    await h.pump(tester, width: 360, height: 800);
    await tester.tap(find.byKey(const Key('goal-card')));
    await h.settle(tester);
    expect(find.byType(VenueSheet), findsOneWidget);
    await tester.tap(find.byKey(const Key('venue-buy')));
    await h.settle(tester);
    expect(h.game.venues.venue('theater').level, 1);
    expect(find.byType(VenueSheet), findsNothing);
    // One tap opens the curtain, and a crowd comes.
    await h.tapMap(tester, 'venue_theater');
    expect(h.game.venues.venue('theater').playing, isTrue);
    await h.play(tester, const Duration(seconds: 1));
    expect(h.world.town.scene.byId('guest_theater_0'), isNotNull);
    await h.play(tester, Duration(seconds: Venues.theater.shows.first.seconds));
    final before = h.game.dreamlight;
    await h.tapMap(tester, 'venue_theater');
    expect(h.game.venues.shows, 1);
    expect(h.game.dreamlight, greaterThan(before));
    // Its badge shows the picture list with what comes later.
    h.world.openCard('venue_theater');
    await h.settle(tester);
    expect(find.text('Nightmare play'), findsOneWidget);
    expect(find.text('At level 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('someone at work is cheered on; their building opens its card', (
    tester,
  ) async {
    final g = beginner(goal: 3);
    final h = AppHarness(
      save: g.copyWith(
        looms: [
          g.looms[0].copyWith(hasHelper: true, running: true),
          ...g.looms.skip(1),
        ],
      ),
      asIs: true,
    );
    await h.pump(tester, width: 360, height: 800);
    await h.play(tester, const Duration(seconds: 1));
    final before = h.game.dreamlight;
    h.world.cheer('helper_0');
    expect(h.game.venues.cheers, 1);
    expect(h.game.dreamlight, greaterThan(before));
    expect(h.world.town.scene.crew.any((c) => c.cheered), isTrue);
    await h.tapMap(tester, 'loom_0');
    await h.settle(tester);
    expect(find.byKey(const Key('station-panel')), findsOneWidget);
    expect(h.game.venues.cheers, 1);
  });
}
