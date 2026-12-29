import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/companions.dart';
import 'package:dreamloom/config/minigames.dart';
import 'package:dreamloom/game/engine/companions.dart';
import 'package:dreamloom/game/engine/minigames.dart';
import 'package:dreamloom/game/engine/rare_dreams.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/widgets/play_odds.dart';
import 'package:flutter_test/flutter_test.dart';

import '../minigames/mini_harness.dart';

/// The chances a player reads before paying are the ones the game uses.
void main() {
  final bottle = Minigames.byId['bottle']!;

  GameState levelled(int level) {
    final g = edgeGame();
    return g.copyWith(
      rareNextAt: 1e12,
      minigames: {
        ...g.minigames,
        'bottle': MinigameState(level: level, plays: 4),
      },
    );
  }

  test('a better building brings the rare dream as often as it says', () {
    final g = levelled(5);
    final said = MinigameRules.rareChance(g, bottle, bottle.rewards.last);
    expect(said, closeTo(0.1, 1e-9));
    expect(playOdds(g, bottle), contains('silver 4%, gold 10%'));
    var hits = 0;
    const n = 4000;
    final day = DateTime(2027, 3, 10, 12);
    for (var i = 0; i < n; i++) {
      final now = day.add(Duration(seconds: 97 * i));
      final done = MinigameRules.simulatePlay(g, 'bottle', now, scoreShare: 1);
      if (done.rareMeter >= g.rareNextAt) hits++;
    }
    expect(hits / n, closeTo(said, 0.02));
  });

  test('the companions wake as often as it says', () {
    final g = levelled(1);
    final woke = <String, int>{};
    const n = 20000;
    for (var i = 0; i < n; i++) {
      final id = CompanionRules.pick(g, i).id;
      woke[id] = (woke[id] ?? 0) + 1;
    }
    for (final c in Companions.all) {
      final family = Companions.all.where((o) => o.family == c.family).length;
      expect(
        woke[c.id]! / n,
        closeTo(Companions.odds[c.family]! / family, 0.01),
        reason: c.id,
      );
    }
    expect(playOdds(g, bottle), contains('(15% each)'));
    expect(playOdds(g, bottle), contains('(3.3% each)'));
  });

  test('how often a rare dream is a new one', () {
    final g = levelled(1);
    expect(RareDreams.newShare(g), 1);
    final half = Collections.earlyDreams
        .take(Collections.earlyDreams.length ~/ 2)
        .map((d) => d.id)
        .toSet();
    expect(
      RareDreams.newShare(g.copyWith(collection: half)),
      closeTo(0.8, 0.02),
    );
    expect(
      RareDreams.newShare(
        g.copyWith(collection: {for (final d in Collections.allDreams) d.id}),
      ),
      0,
    );
  });

  test('a game whose prizes are all fixed has no odds', () {
    expect(playOdds(levelled(1), Minigames.byId['haggle']!), isNull);
  });
}
