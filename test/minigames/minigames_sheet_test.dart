import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/minigames/minigame_session.dart';
import 'package:dreamloom/ui/minigames/minigames_sheet.dart';
import 'package:dreamloom/ui/minigames/nightmare_run_screen.dart';
import 'package:dreamloom/ui/widgets/card_odds.dart';
import 'package:dreamloom/ui/widgets/txt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fixtures.dart';
import 'mini_harness.dart';

void main() {
  Future<MiniHarness> openSheet(
    WidgetTester tester,
    GameStateBuilder build, {
    MinigameKind? focus,
  }) async {
    final h = MiniHarness(build());
    addTearDown(h.dispose);
    await h.pump(
      tester,
      Opener((c, r) => showMinigamesSheet(c, r, focus: focus)),
    );
    await tester.tap(find.byKey(const Key('open')));
    await frames(tester);
    return h;
  }

  int tokens(WidgetTester tester, String id) => find
      .descendant(
        of: find.byKey(Key('mg-plays-$id')),
        matching: find.byIcon(Icons.star_rounded),
      )
      .evaluate()
      .length;

  Future<void> scrollTo(WidgetTester tester, String key) async {
    await tester.scrollUntilVisible(
      find.byKey(Key(key)),
      200,
      scrollable: find.descendant(
        of: find.byKey(const Key('minigames-list')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pump();
  }

  testWidgets('lists every game: playable, buildable, locked, to come', (
    tester,
  ) async {
    await openSheet(tester, () => edgeGame());
    expect(find.text('Minigames'), findsOneWidget);
    expect(find.byKey(const Key('minigame-nightmare_run')), findsOneWidget);
    expect(tokens(tester, 'nightmare_run'), 3);
    expect(find.byKey(const Key('mg-play-nightmare_run')), findsOneWidget);
    await scrollTo(tester, 'minigame-bottle');
    expect(tokens(tester, 'bottle'), 4);
    await scrollTo(tester, 'minigame-haggle');
    expect(find.text('Coming in a later update'), findsWidgets);
  });

  /// No play left today, and the one by ad is used up: gems are next.
  GameState soldOut() {
    var g = edgeGame().copyWith(stars: 50);
    for (final id in ['nightmare_run', 'bottle']) {
      g = OfferRules.addPlay(g, id, t0);
      g = g.copyWith(
        minigames: {
          ...g.minigames,
          id: MinigameState(
            level: 1,
            rechargeMs: t0.add(const Duration(hours: 3)).millisecondsSinceEpoch,
          ),
        },
      );
    }
    return g;
  }

  testWidgets('a play for gems shows its odds before it is bought', (
    tester,
  ) async {
    final h = await openSheet(tester, soldOut);
    expect(find.byKey(const Key('mg-gems-nightmare_run')), findsOneWidget);
    final run = tester.widget<Txt>(
      find.byKey(const Key('mg-odds-nightmare_run')),
    );
    expect(run.data, contains(cardOdds(h.game)));
    await scrollTo(tester, 'mg-gems-bottle');
    final bottle = tester
        .widget<Txt>(find.byKey(const Key('mg-odds-bottle')))
        .data;
    for (final c in Companions.all) {
      expect(bottle, contains(c.name));
    }
    expect(bottle, contains('silver 2%, gold 5%'));
  });

  testWidgets('no odds where nothing is sold', (tester) async {
    await openSheet(tester, () => edgeGame());
    expect(find.byKey(const Key('mg-gems-nightmare_run')), findsNothing);
    expect(find.byKey(const Key('mg-odds-nightmare_run')), findsNothing);
  });

  testWidgets('a game not built yet shows its cost; a builder makes it', (
    tester,
  ) async {
    final h = await openSheet(tester, () => edgeGame(built: false));
    expect(find.text('Lantern Watchtower'), findsOneWidget);
    await tester.tap(find.byKey(const Key('build-game_nightmare_run')));
    await frames(tester, n: 2);
    final job = h.game.growth.jobs.single;
    expect(job.id, 'game_nightmare_run');
    // No second "Build" while the builder is at it, but how long it takes.
    expect(find.byKey(const Key('build-game_nightmare_run')), findsNothing);
    expect(find.byKey(const Key('job-panel')), findsOneWidget);
    h.c.finishBuild(job.id);
    await frames(tester, n: 2);
    expect(h.game.minigame('nightmare_run').level, 1);
    expect(tokens(tester, 'nightmare_run'), 3);
  });

  testWidgets('building needs the dreamlight', (tester) async {
    final h = await openSheet(
      tester,
      () => edgeGame(built: false, dreamlight: 10),
    );
    await tester.tap(
      find.byKey(const Key('build-game_nightmare_run')),
      warnIfMissed: false,
    );
    await frames(tester, n: 2);
    expect(h.game.growth.jobs, isEmpty);
  });

  testWidgets('a game further up says its Town Level', (tester) async {
    await openSheet(
      tester,
      () =>
          edgeGame(built: false).copyWith(growth: const GrowthState(town: 15)),
    );
    await scrollTo(tester, 'minigame-nightmare_run');
    expect(find.text('Opens at Town Level 18'), findsOneWidget);
  });

  testWidgets('before Nightmare Edge opens the games are locked', (
    tester,
  ) async {
    await openSheet(tester, () => gameWithLooms(dreamlight: 1e5));
    expect(find.text('Opens with Nightmare Edge'), findsNWidgets(2));
    expect(find.byKey(const Key('mg-build-nightmare_run')), findsNothing);
    expect(find.byKey(const Key('mg-play-nightmare_run')), findsNothing);
  });

  testWidgets('plays left are tokens; one comes back in time', (tester) async {
    final h = await openSheet(tester, () {
      var g = edgeGame();
      g = Engine.startMinigame(g, 'nightmare_run', t0);
      return Engine.finishMinigame(g, 'nightmare_run', 500, t0).state;
    });
    expect(tokens(tester, 'nightmare_run'), 2);
    expect(find.text('Best 500'), findsOneWidget);
    h.clock.advance(const Duration(hours: 4, minutes: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(tokens(tester, 'nightmare_run'), 3);
  });

  testWidgets('no plays left: Back soon, and no clock', (tester) async {
    await openSheet(tester, () {
      var g = edgeGame();
      for (var i = 0; i < 3; i++) {
        g = Engine.startMinigame(g, 'nightmare_run', t0);
        g = Engine.finishMinigame(g, 'nightmare_run', 50, t0).state;
      }
      return g;
    });
    expect(find.byKey(const Key('mg-soon-nightmare_run')), findsOneWidget);
    expect(tokens(tester, 'nightmare_run'), 0);
    expect(find.textContaining(RegExp(r'\d+ ?(h|m|min)\b')), findsNothing);
    final play = tester.widget<FilledButton>(
      find.byKey(const Key('mg-play-nightmare_run')),
    );
    expect(play.onPressed, isNull);
  });

  testWidgets('a play left open offers Finish, which pays its saved score', (
    tester,
  ) async {
    final h = await openSheet(tester, () {
      final g = Engine.startMinigame(edgeGame(), 'nightmare_run', t0);
      return Engine.checkpointMinigame(g, 'nightmare_run', 120, t0);
    });
    expect(find.text('A play is waiting to be finished'), findsOneWidget);
    expect(tokens(tester, 'nightmare_run'), 2);
    expect(find.text('Finish'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mg-continue-nightmare_run')));
    await frames(tester, n: 6);
    final now = h.clock.now();
    expect(
      MinigameRules.playsLeft(h.game, 'nightmare_run', now),
      2,
      reason: 'finished, not charged again',
    );
    expect(
      MinigameRules.inProgress(h.game, 'nightmare_run', now),
      isFalse,
      reason: 'paid with the saved score, not replayed',
    );
    expect(h.game.minigame('nightmare_run').best, 120);
  });

  testWidgets('Play opens the game; the sheet shows the play used', (
    tester,
  ) async {
    await openSheet(tester, () => edgeGame());
    await tester.tap(find.byKey(const Key('mg-play-nightmare_run')));
    await frames(tester, n: 6);
    expect(find.byType(NightmareRunScreen), findsOneWidget);
  });

  testWidgets('how to play: Luma explains; focus opens it first', (
    tester,
  ) async {
    await openSheet(tester, () => edgeGame(), focus: MinigameKind.bottle);
    // The focused game is first, its how-to open.
    final bottle = tester.getTopLeft(find.byKey(const Key('minigame-bottle')));
    expect(find.byKey(const Key('mg-howto-bottle')), findsOneWidget);
    expect(find.textContaining('ring of light'), findsOneWidget);
    final before = find.byKey(const Key('minigame-nightmare_run'));
    if (before.evaluate().isNotEmpty) {
      expect(bottle.dy, lessThan(tester.getTopLeft(before).dy));
    }
    await tester.scrollUntilVisible(
      find.byKey(const Key('mg-how-nightmare_run')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('mg-howto-nightmare_run')), findsNothing);
    await tester.tap(find.byKey(const Key('mg-how-nightmare_run')));
    await frames(tester, n: 6);
    expect(find.textContaining('storm puffs'), findsOneWidget);
  });

  testWidgets('accessibility: labelled, big enough tap targets', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await openSheet(tester, () {
      final g = edgeGame();
      return Engine.finishMinigame(
        Engine.startMinigame(g, 'bottle', t0),
        'bottle',
        3,
        t0,
      ).state;
    });
    expect(find.bySemanticsLabel(RegExp('3 of 3 plays')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Upgrade to level 2 for')),
      findsWidgets,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });
}

typedef GameStateBuilder = GameState Function();
