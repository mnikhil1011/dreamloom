import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/minigames/bottle_logic.dart';
import 'package:dreamloom/ui/minigames/bottle_screen.dart';
import 'package:dreamloom/ui/minigames/minigame_play.dart';
import 'package:dreamloom/ui/minigames/nightmare_run_logic.dart';
import 'package:dreamloom/ui/minigames/nightmare_run_screen.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'mini_harness.dart';

void main() {
  late MiniHarness h;
  setUp(() => h = MiniHarness(edgeGame()));
  tearDown(() => h.dispose());

  int? runPlays() =>
      MinigameRules.playsLeft(h.game, 'nightmare_run', h.clock.now());

  /// Opens the Run from a home page, like the sheet does.
  Future<NightmareRunState> openRun(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) async {
    await h.pump(
      tester,
      Opener(
        (c, _) => Navigator.of(c).push(
          MaterialPageRoute<void>(
            builder: (_) => NightmareRunScreen(random: DartRandomSource(2)),
          ),
        ),
      ),
      reduceMotion: reduceMotion,
    );
    await tester.tap(find.byKey(const Key('open')));
    await frames(tester, n: 4);
    return tester.state<NightmareRunState>(find.byType(NightmareRunScreen));
  }

  /// Runs the game past "Ready... go!".
  void go(NightmareRunState s) {
    for (var i = 0; i < 100; i++) {
      s.advance(1 / 60);
    }
    expect(s.phase, PlayPhase.playing);
  }

  group('Nightmare Run screen', () {
    testWidgets('opening uses one play; game over pays once', (tester) async {
      final s = await openRun(tester);
      expect(runPlays(), 2);
      go(s);
      final shards = h.game.shards;
      s.run.score = 950;
      s.run.endNow();
      s.advance(1 / 60);
      await frames(tester, n: 4);
      expect(s.phase, PlayPhase.done);
      expect(find.byKey(const Key('mg-result')), findsOneWidget);
      expect(find.text('Gold!'), findsOneWidget);
      final paid = h.game;
      expect(paid.shards, greaterThan(shards));
      // A double tap on the button, then the screen closing: no more pay.
      await tester.tap(find.byKey(const Key('mg-collect')));
      await tester.tap(
        find.byKey(const Key('mg-collect')),
        warnIfMissed: false,
      );
      await frames(tester, n: 10);
      expect(find.byType(NightmareRunScreen), findsNothing);
      expect(identical(h.game, paid), isTrue);
      expect(h.game.minigame('nightmare_run').playing, isFalse);
      expect(runPlays(), 2);
    });

    testWidgets('back mid-run asks first, then pays the score so far once', (
      tester,
    ) async {
      final s = await openRun(tester);
      go(s);
      s.run.score = 450;
      final shards = h.game.shards;
      // System back: the run pauses and asks.
      await tester.binding.handlePopRoute();
      await frames(tester, n: 2);
      expect(s.phase, PlayPhase.leaving);
      expect(find.byKey(const Key('mg-leaving')), findsOneWidget);
      expect(h.game.shards, shards, reason: 'nothing paid while asking');
      // Keep playing goes back to the run.
      await tester.tap(find.byKey(const Key('mg-keep playing')));
      await frames(tester, n: 2);
      expect(s.phase, PlayPhase.ready);
      // Back again, and leave.
      await tester.binding.handlePopRoute();
      await frames(tester, n: 2);
      await tester.tap(find.byKey(const Key('mg-leave')));
      await frames(tester, n: 4);
      // What it earned shows, and closes the screen.
      expect(find.byKey(const Key('mg-result')), findsOneWidget);
      expect(find.text('Silver!'), findsOneWidget);
      final paid = h.game;
      await tester.binding.handlePopRoute();
      await frames(tester, n: 30);
      expect(find.byType(NightmareRunScreen), findsNothing);
      expect(paid.shards, greaterThan(shards));
      expect(paid.minigame('nightmare_run').best, 450);
      expect(paid.minigame('nightmare_run').playing, isFalse);
      await frames(tester, n: 10);
      expect(identical(h.game, paid), isTrue, reason: 'paid once');
    });

    testWidgets('the close button goes through the same question', (
      tester,
    ) async {
      final s = await openRun(tester);
      go(s);
      await tester.tap(find.byKey(const Key('run-close')));
      await frames(tester, n: 2);
      expect(s.phase, PlayPhase.leaving);
    });

    testWidgets('the running score is saved as it plays and on pause', (
      tester,
    ) async {
      final s = await openRun(tester);
      go(s);
      s.run.score = 60;
      for (var i = 0; i < 70; i++) {
        s.advance(1 / 60);
      }
      final kept = h.game.minigame('nightmare_run').runScore;
      expect(kept, greaterThanOrEqualTo(60), reason: 'saved each second');
      s.run.score = kept.round() + 300;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await frames(tester, n: 2);
      final st = h.game.minigame('nightmare_run');
      expect(st.playing, isTrue, reason: 'nothing paid yet');
      expect(st.runScore, kept.round() + 300, reason: 'saved on pause');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets(
      'app pause pauses without paying; resume and finish pays once',
      (tester) async {
        final s = await openRun(tester);
        go(s);
        final time = s.run.time;
        final before = h.game;
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await frames(tester, n: 4);
        expect(s.phase, PlayPhase.paused);
        expect(find.byKey(const Key('mg-paused')), findsOneWidget);
        for (var i = 0; i < 30; i++) {
          s.advance(1 / 60);
        }
        expect(s.run.time, time, reason: 'frozen while paused');
        expect(identical(h.game, before), isTrue, reason: 'nothing paid');
        expect(h.game.minigame('nightmare_run').playing, isTrue);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.tap(find.byKey(const Key('mg-resume')));
        await frames(tester, n: 2);
        go(s);
        s.run.score = 120;
        s.finishNow();
        s.finishNow();
        await frames(tester, n: 4);
        expect(s.summary?.tier, MinigameTier.bronze);
        final paid = h.game;
        expect(paid.minigame('nightmare_run').playing, isFalse);
        await tester.tap(find.byKey(const Key('mg-collect')));
        await frames(tester, n: 10);
        expect(identical(h.game, paid), isTrue);
      },
    );

    testWidgets('a hit shakes the screen, but not with reduced motion', (
      tester,
    ) async {
      for (final reduce in [false, true]) {
        final s = await openRun(tester, reduceMotion: reduce);
        go(s);
        s.run.pool.first
          ..alive = true
          ..kind = RunThing.nightmare
          ..x = s.run.x
          ..y = s.run.playerY;
        s.advance(1 / 60);
        expect(s.run.hearts, NightmareRun.maxHearts - 1);
        expect(s.shake > 0, !reduce);
        expect(s.run.reducedMotion, reduce);
        expect(h.haptics.medium_, greaterThan(0));
        s.finishNow();
        await frames(tester, n: 2);
        await tester.tap(find.byKey(const Key('mg-collect')));
        await frames(tester, n: 10);
        h.clock.advance(const Duration(hours: 9));
      }
    });

    testWidgets('dragging steers Luma', (tester) async {
      final s = await openRun(tester);
      go(s);
      final x = s.run.targetX;
      await tester.drag(
        find.byKey(const Key('run-lane')),
        const Offset(120, 0),
      );
      await frames(tester, n: 2);
      expect(s.run.targetX, greaterThan(x));
    });

    testWidgets('with no plays left the screen says so and pays nothing', (
      tester,
    ) async {
      var g = h.game;
      for (var i = 0; i < 3; i++) {
        g = Engine.startMinigame(g, 'nightmare_run', h.clock.now());
        g = Engine.finishMinigame(g, 'nightmare_run', 10, h.clock.now()).state;
      }
      h.c.debugSetGame(g);
      final s = await openRun(tester);
      expect(s.phase, PlayPhase.refused);
      expect(find.byKey(const Key('mg-refused')), findsOneWidget);
      expect(find.textContaining('Next play in'), findsOneWidget);
      expect(identical(h.game, g), isTrue);
    });

    testWidgets('screen reader: the lane can be moved and read', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final s = await openRun(tester);
      go(s);
      await tester.pump();
      final node = tester.getSemantics(find.byKey(const Key('run-lane')));
      expect(node.label, contains('Drag left and right'));
      expect(node.value, 'Luma in the middle');
      final before = s.run.targetX;
      tester.semantics.performAction(
        find.semantics.byLabel(RegExp('Nightmare Run lane')),
        SemanticsAction.increase,
      );
      expect(s.run.targetX, greaterThan(before));
      expect(find.bySemanticsLabel(RegExp('of 3 hearts')), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('Bottle the Nightmare screen', () {
    Future<BottleState> openBottle(WidgetTester tester) async {
      await h.pump(
        tester,
        Opener(
          (c, _) => Navigator.of(c).push(
            MaterialPageRoute<void>(
              builder: (_) => BottleScreen(random: DartRandomSource(5)),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open')));
      await frames(tester, n: 4);
      return tester.state<BottleState>(find.byType(BottleScreen));
    }

    testWidgets('a tap on the beat bottles; the round pays essence once', (
      tester,
    ) async {
      final s = await openBottle(tester);
      // Opening starts the 4-minute rest.
      expect(MinigameRules.readyAt(h.game, 'bottle', h.clock.now()), isNotNull);
      for (var i = 0; i < 100; i++) {
        s.advance(1 / 60);
      }
      expect(s.phase, PlayPhase.playing);
      // Wait for a nightmare whose ring is snug, then tap it on screen.
      Drifter? d;
      for (var i = 0; i < 600 && d == null; i++) {
        s.advance(1 / 60);
        for (final x in s.game.drifters) {
          final r = s.game.ringOf(x);
          if (x.state == DrifterState.drifting && r > 0.97 && r < 1.05) d = x;
        }
      }
      expect(d, isNotNull);
      final box = tester.getTopLeft(find.byKey(const Key('bottle-field')));
      final w = tester.getSize(find.byKey(const Key('bottle-field'))).width;
      await tester.tapAt(box + Offset(d!.x * w, d.y * w));
      expect(s.game.caught, 1);
      s.advance(1 / 60);
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('bottle-score'))).data,
        '1',
      );
      final essence = h.game.companions.essence;
      s.game.caught = 9;
      s.finishNow();
      await frames(tester, n: 4);
      expect(s.summary?.tier, MinigameTier.gold);
      expect(h.game.companions.essence, greaterThan(essence));
      expect(h.game.companions.nook.length, 1);
      final paid = h.game;
      s.finishNow();
      await tester.tap(find.byKey(const Key('mg-collect')));
      await frames(tester, n: 10);
      expect(identical(h.game, paid), isTrue);
    });

    testWidgets('screen readers can catch the nightmare nearest the beat', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final s = await openBottle(tester);
      for (var i = 0; i < 100; i++) {
        s.advance(1 / 60);
      }
      Drifter? d;
      for (var i = 0; i < 600 && d == null; i++) {
        s.advance(1 / 60);
        for (final x in s.game.drifters) {
          final r = s.game.ringOf(x);
          if (x.state == DrifterState.drifting && r > 0.97 && r < 1.05) d = x;
        }
      }
      await tester.pump();
      tester.semantics.tap(find.semantics.byLabel(RegExp('Bottle the Night')));
      expect(s.game.caught, 1);
      handle.dispose();
    });
  });
}
