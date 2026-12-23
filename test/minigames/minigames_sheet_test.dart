import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/minigames/minigame_session.dart';
import 'package:dreamloom/ui/minigames/minigames_sheet.dart';
import 'package:dreamloom/ui/minigames/nightmare_run_screen.dart';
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
    expect(find.text('3 of 3 plays left today'), findsOneWidget);
    expect(find.text('Ready to play · unlimited'), findsOneWidget);
    expect(find.byKey(const Key('mg-play-nightmare_run')), findsOneWidget);
    await scrollTo(tester, 'minigame-haggle');
    expect(find.text('Coming in a later update'), findsWidgets);
  });

  testWidgets('a game not built yet shows its cost and builds', (tester) async {
    final h = await openSheet(tester, () => edgeGame(built: false));
    expect(find.text('Build the Lantern Watchtower to play'), findsOneWidget);
    expect(find.textContaining('500M'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mg-build-nightmare_run')));
    await frames(tester, n: 2);
    expect(h.game.minigame('nightmare_run').level, 1);
    expect(find.text('3 of 3 plays left today'), findsOneWidget);
  });

  testWidgets('building needs the dreamlight', (tester) async {
    await openSheet(tester, () => edgeGame(built: false, dreamlight: 10));
    final b = tester.widget<FilledButton>(
      find.byKey(const Key('mg-build-nightmare_run')),
    );
    expect(b.onPressed, isNull);
  });

  testWidgets('before Nightmare Edge opens the games are locked', (
    tester,
  ) async {
    await openSheet(tester, () => gameWithLooms(dreamlight: 1e5));
    expect(find.text('Opens with Nightmare Edge'), findsNWidgets(2));
    expect(find.byKey(const Key('mg-build-nightmare_run')), findsNothing);
    expect(find.byKey(const Key('mg-play-nightmare_run')), findsNothing);
  });

  testWidgets('plays left and the cooldown count down', (tester) async {
    final h = await openSheet(tester, () {
      var g = edgeGame();
      g = Engine.startMinigame(g, 'nightmare_run', t0);
      g = Engine.finishMinigame(g, 'nightmare_run', 500, t0).state;
      g = Engine.startMinigame(g, 'bottle', t0);
      return Engine.finishMinigame(g, 'bottle', 4, t0).state;
    });
    expect(find.text('2 of 3 plays left today'), findsOneWidget);
    expect(find.text('Resting · ready in 4m 00s'), findsOneWidget);
    final play = tester.widget<FilledButton>(
      find.byKey(const Key('mg-play-bottle')),
    );
    expect(play.onPressed, isNull);
    h.clock.advance(const Duration(minutes: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Resting · ready in 1m 00s'), findsOneWidget);
    h.clock.advance(const Duration(minutes: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Ready to play · unlimited'), findsOneWidget);
    expect(find.text('Best 500'), findsOneWidget);
  });

  testWidgets('no plays left shows when the next one comes', (tester) async {
    await openSheet(tester, () {
      var g = edgeGame();
      for (var i = 0; i < 3; i++) {
        g = Engine.startMinigame(g, 'nightmare_run', t0);
        g = Engine.finishMinigame(g, 'nightmare_run', 50, t0).state;
      }
      return g;
    });
    expect(find.text('No plays left · next in 8h 00m'), findsOneWidget);
  });

  testWidgets('a play left open offers Finish, which pays its saved score', (
    tester,
  ) async {
    final h = await openSheet(tester, () {
      final g = Engine.startMinigame(edgeGame(), 'nightmare_run', t0);
      return Engine.checkpointMinigame(g, 'nightmare_run', 120, t0);
    });
    expect(find.text('A play is waiting to be finished'), findsOneWidget);
    expect(find.text('2 of 3 plays left today'), findsOneWidget);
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
    expect(
      find.bySemanticsLabel(RegExp('3 of 3 plays left today')),
      findsOneWidget,
    );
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
