import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// QA: with the Dawn chorus perk the Dawn tab asked for half as much again
/// as the next Dawn really needs.
void main() {
  final t0 = DateTime(2027, 6, 1, 9);
  for (final skills in [
    <String>{},
    {'dawn_song', 'dawn_chorus'},
  ]) {
    test('what the Dawn tab asks for is what a Dawn needs, $skills', () {
      final g = Engine.skipTutorial(
        GameState.initial(t0.millisecondsSinceEpoch),
        t0,
      ).copyWith(skills: skills, moonstones: 400);
      final need = Economy.earnedForDawn(g);
      expect(Economy.canDawn(g.copyWith(totalEarned: need * 0.999)), isFalse);
      final there = g.copyWith(totalEarned: need * 1.001);
      expect(Economy.dawnGain(there), Balance.dawnMinGain);
    });
  }
}
