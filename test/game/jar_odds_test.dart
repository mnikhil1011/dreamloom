import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// Google Play: odds of a random item must show before it is bought, so
/// the odds on the jar must be the real ones.
void main() {
  GameState owning(int n) {
    final s = quietGame();
    return s.copyWith(
      jarStars: 20,
      looms: [
        for (var i = 0; i < s.looms.length; i++)
          s.looms[i].copyWith(level: i < n ? 1 : 0),
      ],
    );
  }

  for (final n in [1, 3, 8]) {
    test('the jar card goes to each of $n helpers equally often', () {
      final s = owning(n);
      expect(DreamJarRules.cardHelpers(s), hasLength(n));
      final got = <String, int>{};
      const opened = 8000;
      for (var i = 0; i < opened; i++) {
        final next = Engine.grantPurchase(
          s,
          'dream_jar',
          'GPA.33$i-token',
          DateTime(2027),
        );
        final id = next.cards.keys.singleWhere(
          (k) => next.cards[k] != s.cards[k],
        );
        got[id] = (got[id] ?? 0) + 1;
      }
      expect(got, hasLength(n));
      for (final c in got.values) {
        expect(c / opened, closeTo(1 / n, 0.02));
      }
    });
  }
}
