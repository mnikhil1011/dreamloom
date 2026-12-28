import 'package:dreamloom/config/bedtime.dart';
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/bedtime_state.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// The dream picked in the evening and opened in the morning.
void main() {
  DateTime day(int n) => t0.add(Duration(days: n));

  GameState town() {
    final s = gameWithLooms(level: 10, helpers: true)
        .withStation(
          StationId.well,
          gameWithLooms().well.copyWith(level: 5, keeper: true),
        )
        .withStation(
          StationId.post,
          gameWithLooms().post.copyWith(level: 5, keeper: true),
        );
    return s.copyWith(growth: s.growth.copyWith(town: 12.0));
  }

  GameState tucked([GameState? s]) =>
      BedtimeRules.pick(s ?? town(), BuildGroup.weave, day(0));

  test('not in the first steps, nor before its Town Level', () {
    expect(BedtimeRules.open(GameState.initial(0)), isFalse);
    final s = town();
    final small = s.copyWith(growth: s.growth.copyWith(town: 4.9));
    expect(BedtimeRules.open(small), isFalse);
    expect(BedtimeRules.pick(small, BuildGroup.weave, t0), same(small));
    expect(BedtimeRules.open(s), isTrue);
  });

  test('three different dreams, the same all day, others tomorrow', () {
    final s = town();
    final seen = <BuildGroup>{};
    for (var d = 0; d < 14; d++) {
      final three = BedtimeRules.offered(s, day(d));
      expect(three.toSet(), hasLength(Bedtime.choices));
      expect(three, BedtimeRules.offered(s, day(d)));
      seen.addAll(three);
    }
    expect(seen.length, greaterThan(3));
  });

  test('a brand-new town at the first evening has three too', () {
    var s = GameState.initial(0);
    s = s.copyWith(tutorialStep: GameState.tutorialDone);
    expect(BedtimeRules.offered(s, t0), hasLength(Bedtime.choices));
  });

  test('picked, changed before the morning, opened once', () {
    final now = day(0);
    final three = BedtimeRules.offered(town(), now);
    var s = BedtimeRules.pick(town(), three.first, now);
    expect(BedtimeRules.tucked(s, now), isTrue);
    expect(BedtimeRules.ready(s, now), isFalse);
    expect(BedtimeRules.wake(s, now), same(s));
    s = BedtimeRules.pick(s, three.last, now);
    expect(s.bedtime.dream, three.last);

    final morning = day(1);
    expect(BedtimeRules.ready(s, morning), isTrue);
    // The one to open comes first, then the next is picked.
    expect(BedtimeRules.pick(s, three.first, morning), same(s));
    final found = BedtimeRules.found(s, morning);
    expect(found, greaterThan(0));
    final up = BedtimeRules.wake(s, morning);
    expect(up.dreamlight, closeTo(s.dreamlight + found, found * 1e-6));
    expect(up.shards, s.shards + Bedtime.shards);
    expect(up.bedtime.cards.single.dream, three.last);
    expect(up.bedtime.cards.single.places, isNotEmpty);
    expect(BedtimeRules.wake(up, morning), same(up));
    expect(BedtimeRules.canPick(up, morning), isTrue);
  });

  test('a dream waits as long as it takes', () {
    final s = BedtimeRules.tick(tucked(), day(30));
    expect(BedtimeRules.ready(s, day(30)), isTrue);
  });

  test('a night goes on after midnight', () {
    // The button calls until four, so a night owl picks at half past twelve.
    DateTime at(int d, int h, int m) => DateTime(2027, 6, d, h, m);
    GameState pick(DateTime now) =>
        BedtimeRules.pick(town(), BedtimeRules.offered(town(), now).first, now);
    final late = pick(at(11, 0, 30));
    expect(BedtimeRules.tucked(late, at(11, 3, 59)), isTrue);
    expect(BedtimeRules.ready(late, at(11, 8, 0)), isTrue);
    // Ten to twelve: no morning at midnight.
    final s = pick(at(10, 23, 50));
    expect(BedtimeRules.ready(s, at(11, 0, 1)), isFalse);
    expect(BedtimeRules.tucked(s, at(11, 0, 1)), isTrue);
    expect(BedtimeRules.ready(s, at(11, 7, 0)), isTrue);
    // Opened, it lasts all day, and the next is picked that evening.
    final up = BedtimeRules.wake(s, at(11, 7, 0));
    expect(BedtimeRules.canPick(up, at(11, 18, 0)), isTrue);
    expect(BedtimeRules.income(BedtimeRules.tick(up, at(11, 23, 59))), 1.1);
    expect(BedtimeRules.income(BedtimeRules.tick(up, at(12, 7, 0))), 1);
  });

  test('its day: a little more for all, its kind goes up faster', () {
    final s = tucked();
    final up = BedtimeRules.wake(s, day(1));
    expect(
      Economy.globalMultiplier(up, boosted: false),
      closeTo(
        Economy.globalMultiplier(s, boosted: false) * Bedtime.income,
        1e-9,
      ),
    );
    final loom = Roster.all.firstWhere((b) => b.id == 'loom_4');
    final home = Roster.all.firstWhere((b) => b.tab == BuildGroup.homes);
    final many = s.copyWith(growth: s.growth.copyWith(built: 50));
    final manyUp = up.copyWith(growth: up.growth.copyWith(built: 50));
    expect(
      GrowthRules.buildSeconds(manyUp, loom),
      closeTo(GrowthRules.buildSeconds(many, loom) / Bedtime.speed, 1e-6),
    );
    expect(
      GrowthRules.buildSeconds(manyUp, home),
      GrowthRules.buildSeconds(many, home),
    );
    expect(
      GrowthRules.lookSeconds(up, 'loom_0'),
      closeTo(GrowthRules.lookSeconds(s) / Bedtime.speed, 1e-6),
    );
    expect(GrowthRules.lookSeconds(up, 'well'), GrowthRules.lookSeconds(s));

    // Over the next morning.
    final same_ = BedtimeRules.tick(up, day(1));
    expect(same_, same(up));
    final later = BedtimeRules.tick(up, day(2));
    expect(BedtimeRules.income(later), 1);
    expect(later.bedtime.cards, hasLength(1));
  });

  test('a clock set back brings no second one that day', () {
    final far = BedtimeRules.offered(town(), day(100)).first;
    var s = BedtimeRules.pick(town(), far, day(100));
    s = BedtimeRules.tick(s, day(0));
    expect(s.bedtime.picked, BedtimeRules.dayOf(day(0)));
    expect(BedtimeRules.ready(s, day(0)), isFalse);
    expect(BedtimeRules.ready(BedtimeRules.tick(s, day(1)), day(1)), isTrue);
    // The day of a dream can't be stretched to months.
    s = BedtimeRules.tick(BedtimeRules.wake(tucked(), day(100)), day(1));
    expect(BedtimeRules.income(BedtimeRules.tick(s, day(2))), 1);
  });

  test('the album keeps the newest', () {
    var s = town();
    for (var d = 0; d < Bedtime.album + 5; d++) {
      final now = day(d);
      s = BedtimeRules.wake(s, now);
      s = BedtimeRules.pick(s, BedtimeRules.offered(s, now).first, now);
    }
    expect(s.bedtime.cards, hasLength(Bedtime.album));
    expect(
      s.bedtime.cards.last.day,
      BedtimeRules.dayOf(day(Bedtime.album + 4)),
    );
  });

  test('a broken save loses the card, not the game', () {
    final b = BedtimeState.fromJson({
      'dream': 'nonsense',
      'picked': 'x',
      'cards': [
        7,
        {
          'dream': 'fun',
          'day': 3,
          'places': ['loom_0', 'gone', 5],
        },
        {'dream': 'gone', 'day': 3},
      ],
    });
    expect(b.dream, isNull);
    expect(b.picked, -1);
    expect(b.cards.single.places, ['loom_0']);
  });
}
