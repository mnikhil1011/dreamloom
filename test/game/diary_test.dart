import 'package:dreamloom/config/diary.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  DateTime day(int n) => t0.add(Duration(days: n));

  test('a page for every helper, in their order', () {
    expect(
      [for (final p in Diary.pages) p.name],
      [for (final l in Towns.allLooms) l.helperName],
    );
    for (final p in Diary.pages) {
      expect(p.dream.length, lessThan(75), reason: p.name);
      expect(p.trait.length, lessThan(34), reason: p.name);
    }
  });

  test('one page a day, never on the first, none lost, none twice', () {
    var g = gameWithLooms(helpers: true);
    expect(DiaryRules.due(g, t0), isFalse);
    g = DiaryRules.turn(g, day(1));
    expect(DiaryRules.pages(g), 1);
    expect(identical(DiaryRules.turn(g, day(1)), g), isTrue);
    // A week away: still the next page.
    g = DiaryRules.turn(g, day(8));
    expect(DiaryRules.pages(g), 2);
    for (var i = 9; i < 60; i++) {
      g = DiaryRules.turn(g, day(i));
    }
    expect(DiaryRules.pages(g), Diary.pages.length);
    expect(DiaryRules.due(g, day(61)), isFalse);
  });

  test('every page helps the town, and is saved', () {
    final g = gameWithLooms(helpers: true);
    final told = DiaryRules.turn(g, day(1));
    expect(
      Economy.globalMultiplier(told, boosted: false),
      closeTo(Economy.globalMultiplier(g, boosted: false) * 1.01, 1e-6),
    );
    final back = GameState.fromJson(told.toJson());
    expect(back.venues.diary, 1);
    expect(back.venues.diaryDay, told.venues.diaryDay);
  });
}
