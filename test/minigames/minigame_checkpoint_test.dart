import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/extras_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import 'mini_harness.dart';

/// QA round 6, #24: the running score of a play is saved, so killing the
/// app mid-run finishes the play with that score and can't retry it.
void main() {
  const id = 'nightmare_run';
  final later = t0.add(const Duration(seconds: 40));

  test('checkpoint keeps the best score so far, only while playing', () {
    var g = Engine.startMinigame(edgeGame(), id, t0);
    expect(g.minigame(id).runScore, 0);
    g = Engine.checkpointMinigame(g, id, 80, later);
    expect(g.minigame(id).runScore, 80);
    // It never goes down, and nonsense is ignored.
    g = Engine.checkpointMinigame(g, id, 30, later);
    g = Engine.checkpointMinigame(g, id, double.nan, later);
    expect(g.minigame(id).runScore, 80);

    final done = Engine.finishMinigame(g, id, 80, later).state;
    expect(done.minigame(id).runScore, 0);
    expect(
      identical(Engine.checkpointMinigame(done, id, 500, later), done),
      isTrue,
      reason: 'no play in progress',
    );
  });

  test('a new play starts from zero', () {
    var g = Engine.startMinigame(edgeGame(), id, t0);
    g = Engine.checkpointMinigame(g, id, 90, later);
    g = Engine.finishMinigame(g, id, 90, later).state;
    g = Engine.startMinigame(g, id, later);
    expect(g.minigame(id).runScore, 0);
  });

  test('the running score survives a save round trip', () {
    const st = MinigameState(level: 2, plays: 1, startedMs: 5, runScore: 77);
    final back = MinigameState.fromJson(st.toJson());
    expect(back, st);
    expect(back.runScore, 77);
    // Older saves have no runScore.
    final json = st.toJson()..remove('runScore');
    expect(MinigameState.fromJson(json).runScore, 0);
  });

  test('a Bottle play with a full Nook pays the overflow as essence', () {
    var g = edgeGame();
    final wake = t0.millisecondsSinceEpoch + 3600000;
    g = g.copyWith(
      companions: g.companions.copyWith(
        nook: List.filled(Companions.nookSize, wake),
      ),
    );
    final started = Engine.startMinigame(g, 'bottle', t0);
    final r = Engine.finishMinigame(started, 'bottle', 9, t0);
    expect(r.state.companions.nook.length, Companions.nookSize);
    expect(
      r.state.companions.essence - started.companions.essence,
      greaterThanOrEqualTo(Companions.duplicateEssence),
    );
  });
}
