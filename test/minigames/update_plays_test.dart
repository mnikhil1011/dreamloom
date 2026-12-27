import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// 1.9 gives every game a stash of plays. Someone who played Bottle the
/// Nightmare in 1.8, where it had no limit, updates and finds a full one.
void main() {
  const id = 'bottle';
  final def = Minigames.byId[id]!;

  GameState reload(GameState s) => GameState.fromJson(s.toJson());

  // A 1.8 save: no plays, and the end of the last four-minute cooldown.
  GameState from18(Duration sinceCooldown) {
    final json = freshGame().toJson();
    json['minigames'] = {
      id: {
        'level': 1,
        'plays': 0,
        'rechargeMs': t0.subtract(sinceCooldown).millisecondsSinceEpoch,
        'best': 7,
        'startedMs': 0,
        'runScore': 0,
      },
    };
    return GameState.fromJson(json);
  }

  for (final (name, ago) in [
    ('a minute ago', const Duration(minutes: 1)),
    ('yesterday', const Duration(days: 1)),
    ('just now, still resting', const Duration(minutes: -3)),
  ]) {
    test('played in 1.8 $name: a full stash after the update', () {
      final s = from18(ago);
      expect(
        MinigameRules.playsLeft(s, id, t0),
        MinigameRules.maxPlays(s, def),
      );
      expect(s.minigame(id).best, 7);
    });
  }

  test('only once: plays used in 1.9 stay used', () {
    var s = freshGame().copyWith(
      minigames: {
        id: MinigameState(
          level: 1,
          plays: 1,
          rechargeMs: t0.add(const Duration(hours: 2)).millisecondsSinceEpoch,
        ),
      },
    );
    s = reload(s);
    expect(MinigameRules.playsLeft(s, id, t0), 1);
    expect(reload(s).minigame(id), s.minigame(id));
  });

  test('the first game after the update is counted', () {
    final open = from18(const Duration(minutes: 1))
        .copyWith(unlocked: {'edge'});
    final s = MinigameRules.start(open, id, t0);
    expect(s.minigame(id).playing, isTrue);
    final left = MinigameRules.maxPlays(s, def) - 1;
    expect(MinigameRules.playsLeft(s, id, t0), left);
    expect(MinigameRules.playsLeft(reload(s), id, t0), left);
  });
}
