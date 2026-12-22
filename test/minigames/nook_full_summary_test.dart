import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/minigames/minigame_play.dart';
import 'package:dreamloom/ui/minigames/minigame_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import 'mini_harness.dart';

/// QA: Bottle the Nightmare can be played every 4 minutes, but the
/// Companion Nook holds only 3 tamed nightmares (8 h to hatch). A gold
/// play with a full Nook drops its tamed nightmare; the result must say
/// so instead of silently leaving it out.
void main() {
  test('a gold Bottle play with a full Nook reports the Nook is full', () {
    var g = edgeGame();
    final wake = t0.millisecondsSinceEpoch + 3600000;
    g = g.copyWith(
      companions: g.companions.copyWith(
        nook: List.filled(Companions.nookSize, wake),
      ),
    );
    final started = MinigameRules.start(g, 'bottle', t0);
    final r = MinigameRules.finish(started, 'bottle', 9, t0);
    expect(r.tier, MinigameTier.gold);
    final s = PlaySummary.of(MinigameKind.bottle, started, r.state, r, 9);
    expect(s.tamed, 0);
    expect(s.nookFull, isTrue);
    // It became essence instead of getting away.
    expect(
      r.state.companions.essence - started.companions.essence,
      greaterThanOrEqualTo(Companions.duplicateEssence),
    );
    expect(r.state.companions.nook.length, Companions.nookSize);
  });

  test('with room in the Nook the tamed nightmare is counted', () {
    final g = edgeGame();
    final started = MinigameRules.start(g, 'bottle', t0);
    final r = MinigameRules.finish(started, 'bottle', 9, t0);
    final s = PlaySummary.of(MinigameKind.bottle, started, r.state, r, 9);
    expect(s.tamed, 1);
    expect(s.nookFull, isFalse);
  });
}
