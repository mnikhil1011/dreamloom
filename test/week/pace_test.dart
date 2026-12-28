import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/week.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// A relaxed free player: three sittings of ten minutes a day from Thursday
/// to Sunday, no ads, no money. They look at the event now and then, tap
/// what stands still and buy what pays back soonest.
(int, double) relaxed(
  EventDef e, {
  int tier = 0,
  List<int> hours = const [9, 14, 21],
}) {
  final theme = GameEvents.themeOf(e.id);
  var s = gameWithLooms(level: 10, helpers: true);
  s = s.copyWith(week: s.week.copyWith(tiers: {theme: tier}));
  final first = DateTime.fromMillisecondsSinceEpoch(e.startMs);
  for (var day = 0; day < GameEvents.days; day++) {
    for (final h in hours) {
      var now = DateTime(first.year, first.month, first.day + day, h);
      for (var t = 0; t < 600; t += 2) {
        now = now.add(const Duration(seconds: 2));
        s = EventRules.tick(s, 2, now);
        if (t % 6 == 0) s = _play(s, now);
      }
    }
  }
  final end = DateTime.fromMillisecondsSinceEpoch(e.endMs + 1000);
  s = EventRules.tick(s, 0, end);
  return (s.event!.goalsReached, s.event!.earned);
}

GameState _play(GameState s, DateTime now) {
  final e = EventRules.active(now, s)!;
  for (var i = 0; i < e.looms.length; i++) {
    s = EventRules.hireHelper(EventRules.tapLoom(s, i, now), i, now);
  }
  // A few buys at a look, not a machine's hundred.
  for (var n = 0; n < 4; n++) {
    final p = s.event!;
    var best = -1;
    var soonest = double.infinity;
    for (final (i, l) in p.looms.indexed) {
      if (i > 0 && !l.owned && !p.looms[i - 1].owned) continue;
      final gain =
          EventRules.rate(e, l.copyWith(level: l.level + 1), i) -
          EventRules.rate(e, l, i);
      final back = EventRules.levelCost(s, i, 1, now) / gain;
      if (gain > 0 && back < soonest) {
        soonest = back;
        best = i;
      }
    }
    if (best < 0) break;
    final many = EventRules.levelCost(s, best, 10, now) <= p.currency ? 10 : 1;
    final next = EventRules.buyLevels(s, best, many, now);
    if (identical(next, s)) break;
    s = next;
  }
  return s;
}

void main() {
  final gold = Week.badgeAt[EventBadge.gold.index];

  test('three short sittings a day reach gold in every main event', () {
    for (var n = 1; n <= GameEvents.themes.length; n++) {
      final e = GameEvents.edition(n);
      for (var tier = 0; tier <= GameEvents.topTier; tier++) {
        final (goals, _) = relaxed(e, tier: tier);
        expect(goals, greaterThanOrEqualTo(gold), reason: '${e.id} $tier');
      }
    }
  });
}
