import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA (1.5 weekly chest): "Level up helpers 2 times with cards" was still
/// set for a player whose helpers are all at their last level. It can't be
/// finished, so neither could the weekly chest, in about 2 weeks of 5.
void main() {
  GameState cards({int belowMax = 0}) {
    final s = quietGame();
    const gold = CardState(rarity: 3, level: 1);
    final top = HelperCards.maxLevel(s, gold);
    final looms = Towns.allLooms;
    return s.copyWith(
      cards: {
        for (final l in looms) l.id: CardState(rarity: 3, level: top),
        looms.first.id: CardState(rarity: 3, level: top - belowMax),
      },
    );
  }

  int weeksWithCards(GameState s) {
    var n = 0;
    for (var w = 0; w < 60; w++) {
      final now = DateTime(2027, 1, 4 + 7 * w, 12);
      final weekly = Engine.refreshMissions(s, now).missions.weekly;
      expect(weekly, hasLength(MissionPool.weeklyCount), reason: 'week $w');
      if (weekly.any((m) => m.templateId == 'w_cards')) n++;
    }
    return n;
  }

  test('no card level mission once the helpers can not level twice more', () {
    expect(weeksWithCards(cards()), 0);
    expect(weeksWithCards(cards(belowMax: 1)), 0);
    expect(weeksWithCards(cards(belowMax: 2)), greaterThan(0));
  });

  test('helpers without a card yet still count as levels to come', () {
    expect(weeksWithCards(quietGame()), greaterThan(0));
  });

  test('steps left count levels and promotions', () {
    final s = quietGame();
    final id = Towns.allLooms.first.id;
    var g = s.copyWith(cards: {id: const CardState(level: 3, copies: 100000)});
    final left = HelperCards.stepsLeft(g, id);
    var n = 0;
    while (HelperCards.canLevelUp(g, id)) {
      g = HelperCards.levelUp(g, id);
      n++;
    }
    expect(HelperCards.isMaxed(g, id), isTrue);
    expect(left, n);
    expect(HelperCards.stepsLeft(g, id), 0);
  });
}
