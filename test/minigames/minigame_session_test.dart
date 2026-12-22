import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/minigames/minigame_session.dart';
import 'package:flutter_test/flutter_test.dart';

import 'mini_harness.dart';

void main() {
  group('MinigameSession', () {
    late MiniHarness h;
    setUp(() => h = MiniHarness(edgeGame()));
    tearDown(() => h.dispose());

    int? runPlays() =>
        MinigameRules.playsLeft(h.game, 'nightmare_run', h.clock.now());

    test('begin uses a play; finish pays its tier once', () {
      final s = MinigameSession(h.c, MinigameKind.nightmareRun);
      expect(runPlays(), 3);
      expect(s.begin(), isTrue);
      expect(s.resumed, isFalse);
      expect(runPlays(), 2);
      final shards = h.game.shards;
      final r = s.finish(950);
      expect(r?.tier, MinigameTier.gold);
      final paid = h.game;
      expect(paid.shards, greaterThan(shards));
      // A double tap, back, and the screen closing all finish again.
      expect(identical(s.finish(950), r), isTrue);
      expect(identical(s.finish(10), r), isTrue);
      expect(identical(h.game, paid), isTrue);
    });

    test('a second begin on the same session uses no extra play', () {
      final s = MinigameSession(h.c, MinigameKind.nightmareRun);
      s.begin();
      s.begin();
      expect(runPlays(), 2);
    });

    test('three plays a day, then refused until one recharges', () {
      for (var i = 0; i < 3; i++) {
        final s = MinigameSession(h.c, MinigameKind.nightmareRun);
        expect(s.begin(), isTrue);
        s.finish(500);
      }
      expect(runPlays(), 0);
      final refused = MinigameSession(h.c, MinigameKind.nightmareRun);
      expect(refused.begin(), isFalse);
      expect(refused.finish(900), isNull);
      // A third of a day later one play is back.
      h.clock.advance(const Duration(hours: 8, minutes: 1));
      expect(runPlays(), 1);
      expect(MinigameSession(h.c, MinigameKind.nightmareRun).begin(), isTrue);
    });

    test('Bottle the Nightmare rests 4 minutes between plays', () {
      final s = MinigameSession(h.c, MinigameKind.bottle);
      expect(s.begin(), isTrue);
      s.finish(9);
      h.clock.advance(const Duration(minutes: 3, seconds: 59));
      expect(MinigameSession(h.c, MinigameKind.bottle).begin(), isFalse);
      h.clock.advance(const Duration(seconds: 2));
      expect(MinigameSession(h.c, MinigameKind.bottle).begin(), isTrue);
    });

    test('a gold bottle pays essence and a tamed nightmare', () {
      final s = MinigameSession(h.c, MinigameKind.bottle)..begin();
      final essence = h.game.companions.essence;
      expect(s.finish(9)?.tier, MinigameTier.gold);
      expect(h.game.companions.essence, greaterThan(essence));
      expect(h.game.companions.nook.length, 1);
    });

    test('a play left open (app killed) resumes without a new play', () {
      MinigameSession(h.c, MinigameKind.nightmareRun).begin();
      expect(runPlays(), 2);
      // The app comes back later with the saved, unfinished play.
      h.clock.advance(const Duration(minutes: 5));
      expect(MinigameSession.hasOpenPlay(h.c, MinigameKind.nightmareRun), true);
      final again = MinigameSession(h.c, MinigameKind.nightmareRun);
      expect(again.begin(), isTrue);
      expect(again.resumed, isTrue);
      expect(runPlays(), 2);
      expect(again.finish(450)?.tier, MinigameTier.silver);
      expect(
        MinigameSession.hasOpenPlay(h.c, MinigameKind.nightmareRun),
        false,
      );
    });

    test('a play finished after 30 minutes is forfeit, paying nothing', () {
      final s = MinigameSession(h.c, MinigameKind.nightmareRun)..begin();
      h.clock.advance(
        const Duration(minutes: Minigames.playTimeoutMinutes + 1),
      );
      final shards = h.game.shards;
      final r = s.finish(2000);
      expect(r?.tier, isNull);
      expect(h.game.shards, shards);
      expect(h.game.minigame('nightmare_run').playing, isFalse);
    });

    test('an old, forgotten play does not block a new one', () {
      MinigameSession(h.c, MinigameKind.nightmareRun).begin();
      h.clock.advance(const Duration(hours: 1));
      final s = MinigameSession(h.c, MinigameKind.nightmareRun);
      expect(s.begin(), isTrue);
      expect(s.resumed, isFalse);
    });

    test('nothing can be played before the building is built', () {
      final g = MiniHarness(edgeGame(built: false));
      addTearDown(g.dispose);
      expect(MinigameSession(g.c, MinigameKind.nightmareRun).begin(), isFalse);
    });
  });
}
