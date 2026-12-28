import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/moon.dart';
import 'package:dreamloom/config/nights.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// Evenings with nothing else on: a full moon, a new moon, a quiet one.
final _full = DateTime(2027, 6, 18, 20);
final _new = DateTime(2027, 6, 4, 20);
final _quiet = DateTime(2027, 6, 11, 20);
final _holi = DateTime(2027, 3, 22, 20);

/// A player of a week, an hour of play behind them.
GameState _player(DateTime now) {
  final s = freshGame(at: now.subtract(const Duration(days: 7)));
  return s.copyWith(
    lastSeenMs: now.millisecondsSinceEpoch,
    stats: s.stats.copyWith(playSeconds: 3600),
  );
}

GameState _play(GameState s, double seconds) => s.copyWith(
  stats: s.stats.copyWith(playSeconds: s.stats.playSeconds + seconds),
);

/// Catches [n] lights, playing on whenever none is there.
GameState _catch(GameState s, int n, DateTime now) {
  var g = NightRules.tick(s, now);
  for (var i = 0; i < n; i++) {
    if (NightRules.lights(g, now) == 0) g = _play(g, Nights.lightMax);
    final next = NightRules.catchLight(g, now);
    expect(identical(next, g), isFalse, reason: 'light $i');
    g = next;
  }
  return g;
}

void main() {
  tearDown(Nights.reset);

  group('the moon', () {
    test('full and new moons of 2027 to within five minutes', () {
      // From published tables (UTC).
      for (final (y, m, d, h, min, full) in [
        (2027, 2, 20, 23, 23, true),
        (2027, 3, 22, 10, 44, true),
        (2027, 4, 20, 22, 27, true),
        (2027, 2, 6, 15, 56, false),
        // The total eclipse of the sun.
        (2027, 8, 2, 10, 5, false),
      ]) {
        final want = DateTime.utc(y, m, d, h, min);
        final got = Moon.nearest(want.add(const Duration(days: 3)), full: full);
        expect(got.difference(want).abs().inMinutes, lessThan(5));
      }
    });

    test('its phase goes round once a month', () {
      final f = DateTime.utc(2027, 3, 22, 10, 44);
      expect(Moon.phase(f), closeTo(0.5, 0.01));
      expect(Moon.light(Moon.phase(f)), greaterThan(0.99));
      expect(Moon.name(Moon.phase(f)), 'Full moon');
      final n = DateTime.utc(2027, 3, 8, 9, 40);
      expect(Moon.light(Moon.phase(n)), lessThan(0.01));
      expect(Moon.name(Moon.phase(n)), 'New moon');
      expect(Moon.phase(DateTime.utc(2027, 3, 15, 16)), closeTo(0.25, 0.03));
      expect(Moon.phase(DateTime.utc(2027, 3, 30)), closeTo(0.75, 0.03));
      // It never jumps, but for the new moon.
      var last = Moon.phase(DateTime.utc(2027));
      for (var h = 6; h < 24 * 400; h += 6) {
        final p = Moon.phase(DateTime.utc(2027).add(Duration(hours: h)));
        expect((p - last + 1) % 1, inExclusiveRange(0.004, 0.014));
        last = p;
      }
    });

    test('one full moon night a month, noon to noon', () {
      final runs = [
        for (final r in Nights.coming(DateTime(2027), days: 365))
          if (r.def.kind == NightKind.fullMoon) r,
      ];
      expect(runs.length, inInclusiveRange(12, 13));
      for (final r in runs) {
        expect(r.start.hour, 12);
        expect(r.end.hour, 12);
        expect(Nights.moonAt(r.start)?.id, r.id);
        expect(
          Nights.moonAt(r.start.subtract(const Duration(minutes: 1))),
          isNull,
        );
        expect(Nights.moonAt(r.end), isNull);
      }
    });
  });

  group('the calendar', () {
    test('festivals run on their days and come before the moon', () {
      expect(Nights.at(DateTime(2027, 3, 21, 23, 59))?.def, isNot(Nights.holi));
      expect(Nights.at(DateTime(2027, 3, 22))?.def, Nights.holi);
      expect(Nights.at(DateTime(2027, 3, 24, 23, 59))?.def, Nights.holi);
      expect(Nights.at(DateTime(2027, 3, 25))?.def, isNot(Nights.holi));
      expect(Nights.at(DateTime(2027, 10, 29, 12))?.def, Nights.diwali);
      // Holi is on a full moon: its rare dreams come all the same.
      // Holi morning or evening, by the player's time zone.
      final moon = Moon.nightOf(Moon.nearest(_holi, full: true))
          .add(const Duration(hours: 34));
      expect(Nights.at(moon)?.def, Nights.holi);
      expect(Nights.moonAt(moon)?.def, Nights.fullMoon);
      expect(NightRules.rareDreams(_player(moon), moon), 3);
    });

    test('New Year’s Night goes over the end of the year, every year', () {
      for (final y in [2026, 2030]) {
        final eve = Nights.at(DateTime(y, 12, 31, 23));
        final day = Nights.at(DateTime(y + 1, 1, 1, 1));
        expect(eve?.def, Nights.newYear);
        expect(day?.id, eve?.id);
      }
    });

    test('two festivals never meet', () {
      final runs = [
        for (final r in Nights.coming(DateTime(2026, 12, 27), days: 700))
          if (r.def.kind == NightKind.festival) r,
      ];
      expect(runs.length, greaterThan(15));
      for (var i = 1; i < runs.length; i++) {
        expect(
          runs[i].start.isBefore(runs[i - 1].end),
          isFalse,
          reason: '${runs[i - 1].id} ${runs[i].id}',
        );
      }
    });

    test('something special comes every sixteen days at least', () {
      final runs = Nights.coming(DateTime(2027), days: 365);
      for (var i = 1; i < runs.length; i++) {
        expect(
          runs[i].start.difference(runs[i - 1].start).inDays,
          lessThanOrEqualTo(16),
        );
      }
    });

    test('Remote Config moves, adds and switches off', () {
      Nights.apply(
        '{"festivals": [{"id": "holi", "from": "2027-03-23", "days": 1},'
        '{"id": "birthday", "from": "2027-06-11", "days": 2, '
        '"name": "Birthday", "line": "One year!", "look": "fireworks"}],'
        '"off": ["eid", "new_moon"]}',
      );
      expect(Nights.at(DateTime(2027, 3, 22, 1))?.def, isNot(Nights.holi));
      expect(Nights.at(DateTime(2027, 3, 23, 1))?.def.name, Nights.holi.name);
      expect(Nights.at(DateTime(2028, 3, 10, 1))?.def, Nights.holi);
      expect(Nights.at(_quiet)?.def.look, NightLook.fireworks);
      expect(Nights.at(DateTime(2027, 3, 10)), isNull);
      expect(Nights.moonAt(_new), isNull);
      Nights.reset();
      expect(Nights.at(_quiet), isNull);
    });

    test('nonsense from Remote Config changes nothing', () {
      for (final bad in [
        '',
        'x',
        '[]',
        '{"festivals": 3, "off": 1}',
        '{"festivals": [1, {}, {"id": "holi"}, '
            '{"id": "holi", "from": "2027-02-31"}, '
            '{"id": "holi", "from": "2027-06-11", "days": 99}, '
            '{"id": "holi", "from": "2027-06-11", "days": "2"}, '
            '{"id": "full_moon", "from": "2027-06-11"}, '
            '{"id": "new_one", "from": "2027-06-11"}, '
            '{"id": "new_one", "from": "2027-06-11", "name": "A", '
            '"line": "B", "look": "nope"}]}',
      ]) {
        Nights.apply(bad);
        expect(Nights.at(_quiet), isNull, reason: bad);
        expect(Nights.at(_holi)?.def, Nights.holi, reason: bad);
      }
    });
  });

  group('playing a night', () {
    test('nothing on a quiet evening, nor on the first day', () {
      final s = _player(_quiet);
      expect(NightRules.running(s, _quiet), isNull);
      expect(identical(NightRules.tick(s, _quiet), s), isTrue);
      expect(NightRules.lights(s, _quiet), 0);
      final first = freshGame(at: _full);
      expect(NightRules.running(first, _full), isNull);
      expect(NightRules.rareDreams(first, _full), 1);
    });

    test('a present for coming, then treats for lights', () {
      for (final now in [_full, _new, _holi]) {
        var s = NightRules.tick(_player(now), now);
        final list = Nights.treats(NightRules.running(s, now)!.def);
        expect(NightRules.next(s, now)!.$2, isTrue);
        s = NightRules.take(s, now);
        expect(s.nights.taken, 1);
        // The next one asks for three lights.
        expect(identical(NightRules.take(s, now), s), isTrue);
        s = _catch(s, list.last.at, now);
        for (var i = 1; i < list.length; i++) {
          s = NightRules.take(s, now);
        }
        expect(s.nights.taken, list.length);
        expect(NightRules.next(s, now), isNull);
        expect(s.nights.keepsakes, {NightRules.running(s, now)!.id});
        expect(s.stars, greaterThan(_player(now).stars));
        expect(s.shards, greaterThan(0));
        // All caught: no more lights.
        expect(NightRules.lights(_play(s, 100), now), 0);
      }
    });

    test('a festival’s present is half an hour of 2x', () {
      final s = NightRules.take(NightRules.tick(_player(_holi), _holi), _holi);
      expect(Engine.boostRemaining(s, _holi), const Duration(minutes: 30));
    });

    test('a light waits, and the next comes after ten to twenty seconds', () {
      var s = _play(NightRules.tick(_player(_full), _full), 500);
      expect(NightRules.lights(s, _full), 1);
      s = NightRules.catchLight(s, _full);
      expect(NightRules.lights(s, _full), 0);
      expect(identical(NightRules.catchLight(s, _full), s), isTrue);
      expect(NightRules.lights(_play(s, 9.9), _full), 0);
      expect(NightRules.lights(_play(s, 20.1), _full), 1);
    });

    test('a festival has new treats each day, a moon night has not', () {
      var s = _catch(_player(_holi), 3, _holi);
      s = NightRules.tick(s, _holi.add(const Duration(days: 1)));
      expect(s.nights.caught, 0);
      var m = _catch(_player(_full), 3, _full);
      m = NightRules.tick(m, _full.add(const Duration(hours: 10)));
      expect(m.nights.caught, 3);
    });

    test('a clock set back brings no treats again', () {
      final before = _new;
      var s = NightRules.take(NightRules.tick(_player(_full), _full), _full);
      s = NightRules.tick(s, before);
      expect(NightRules.next(s, before), isNull);
      expect(NightRules.lights(s, before), 0);
      expect(s.nights.taken, 1);
    });

    test('away, no lights gather', () {
      final s = NightRules.tick(_player(_full), _full);
      final later = _full.add(const Duration(hours: 8));
      final back = Engine.settleOffline(
        s,
        Engine.computeOffline(s, later),
        later,
      );
      expect(back.nights.caught, 0);
      expect(NightRules.lights(back, later), lessThanOrEqualTo(1));
    });

    test('rare dreams three times as fast, nightmares twice', () {
      const rng = FixedRandomSource(0.5);
      double meter(DateTime now) {
        final spun = gameWithLooms(
          level: 5,
          helpers: true,
          at: now.subtract(const Duration(days: 7)),
        ).copyWith(rareMeter: 0, rareNextAt: 1e9);
        return Engine.tick(
          spun,
          5,
          now.add(const Duration(seconds: 5)),
          rng,
        ).rareMeter;
      }

      expect(meter(_quiet), greaterThan(0));
      expect(meter(_full), closeTo(meter(_quiet) * 3, 1e-6));
      expect(NightRules.nightmares(_player(_new), _new), 2);
      expect(NightRules.nightmares(_player(_full), _full), 1);
    });
  });

  group('the ads', () {
    test('a shower: ten lights at once, twice a day', () {
      var s = NightRules.tick(_player(_full), _full);
      for (var i = 0; i < Offers.perDay[AdPlacement.nightShower]!; i++) {
        expect(NightRules.canShower(s, _full), isTrue);
        s = NightRules.shower(s, _full);
        expect(NightRules.canShower(s, _full), isFalse);
        expect(NightRules.lights(s, _full), 10);
        for (var k = 0; k < 10; k++) {
          s = NightRules.catchLight(s, _full);
        }
        expect(s.nights.caught, 10 * (i + 1));
      }
      expect(NightRules.canShower(s, _full), isFalse);
    });

    test('the last treat once more, once', () {
      var s = _catch(_player(_full), 40, _full);
      expect(NightRules.canTwice(s, _full), isFalse);
      while (NightRules.next(s, _full) != null) {
        s = NightRules.take(s, _full);
      }
      expect(NightRules.canTwice(s, _full), isTrue);
      final again = NightRules.twice(s, Nights.fullMoon, _full);
      expect(again.stars - s.stars, 3);
      expect(NightRules.canTwice(again, _full), isFalse);
    });

    test('an ad is paid even if the night ended, or it was the last one of '
        'the sitting', () {
      final s = NightRules.tick(_player(_full), _full);
      final late = DateTime(2027, 6, 21);
      final paid = NightRules.shower(s, late);
      expect(paid.dreamlight, greaterThanOrEqualTo(s.dreamlight));
      expect(paid.offers.total, s.offers.total + 1);
      expect(NightRules.twice(s, Nights.fullMoon, late).stars, s.stars + 3);
      final full = s.copyWith(
        offers: s.offers.copyWith(session: Offers.perSession),
      );
      expect(NightRules.canShower(full, _full), isFalse);
      expect(NightRules.shower(full, _full).nights.shower, 10);
    });

    test('none in a new player’s first minutes', () {
      final s = _player(_full);
      final fresh = NightRules.tick(
        s.copyWith(
          stats: s.stats.copyWith(playSeconds: Offers.quietSeconds - 1.0),
        ),
        _full,
      );
      expect(NightRules.canShower(fresh, _full), isFalse);
      expect(OfferRules.left(fresh, _full, AdPlacement.nightShower), 0);
    });
  });

  test('words fit their places', () {
    for (final d in Nights.all) {
      expect(d.name.length, lessThanOrEqualTo(28));
      expect(d.line.length, lessThanOrEqualTo(90));
    }
    expect({for (final d in Nights.all) d.id}.length, Nights.all.length);
  });
}
