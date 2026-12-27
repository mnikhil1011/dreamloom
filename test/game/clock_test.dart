import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

const _rng = FixedRandomSource(0.5);

/// Numeric integral of the tide over [seconds] from [startMs].
double _sampledTide(int startMs, double seconds) {
  const step = 0.25;
  var total = 0.0;
  for (var t = step / 2; t < seconds; t += step) {
    total += TownRules.tideAt(startMs + (t * 1000).round()) * step;
  }
  return total;
}

void main() {
  group('long absences', () {
    test('tides are integrated exactly over many hours', () {
      final start = ms(t0) + 123457;
      for (final hours in [0.1, 1.0, 7.3, 18.0]) {
        final seconds = hours * 3600;
        expect(
          TownRules.tideIntegral(start, seconds),
          closeTo(_sampledTide(start, seconds), seconds * 1e-6 + 0.01),
          reason: '$hours h',
        );
      }
    });

    test('a Harbour absence with a boost ending partway', () {
      final h = gameWithLooms(
        level: 10,
        helpers: true,
      ).copyWith(town: Towns.harbour, boostEndMs: ms(t0) + 1800 * 1000);
      final secs = Economy.offlineCapSeconds(h);
      final got = Engine.offlineMultiplierSeconds(h, ms(t0), secs);
      final want =
          2 * _sampledTide(ms(t0), 1800) +
          _sampledTide(ms(t0) + 1800 * 1000, secs - 1800);
      expect(got, closeTo(want, 0.5));
    });

    test('a jump of years forward is capped and leaves a sane game', () {
      var s = gameWithLooms(level: 50, helpers: true);
      s = Engine.tick(s, 1, t0, _rng);
      final later = t0.add(const Duration(days: 3 * 365));
      final report = Engine.computeOffline(s, later);
      expect(report.creditedSeconds, Economy.offlineCapSeconds(s));
      expect(report.awaySeconds, greaterThan(9e7));
      s = Engine.applyOffline(s, report, later);
      s = Engine.tick(s, 1, later, _rng);
      expect(s.missions.day, localDayIndex(later));
      expect(Engine.chestStatus(s, later).available, isTrue);
      expect(Engine.chestStatus(s, later).day, 1); // none opened yet
      expect(() => encodeSave(s), returnsNormally);
    });

    test('an accepted commission expires after the absence', () {
      var s = gameWithLooms(level: 10, helpers: true);
      s = Engine.tick(s, 1, t0, _rng);
      final offerAt = t0.add(const Duration(minutes: 3));
      s = Engine.tick(s, 1, offerAt, _rng);
      expect(s.commissions, isNotEmpty);
      s = Engine.acceptCommission(s, 0, offerAt);
      final c = s.commissions.single;
      final back = offerAt.add(const Duration(days: 2));
      s = Engine.applyOffline(s, Engine.computeOffline(s, back), back);
      s = Engine.tick(s, 1, back, _rng);
      final still = s.commissions.where((x) => x.seq == c.seq);
      // Either finished by the helpers before the deadline, or gone.
      expect(still.every((x) => x.done), isTrue);
    });
  });

  group('events and time away', () {
    final e = GameEvents.lanternFestival;
    DateTime at(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);

    GameState joined() {
      final s = freshGame(at: at(e.startMs)).copyWith(lastSeenMs: e.startMs);
      final j = EventRules.tick(s, 0.1, at(e.startMs));
      return j.copyWith(
        event: j.event!.copyWith(
          looms: [
            const EventLoom(level: 5, hasHelper: true),
            for (var i = 1; i < e.looms.length; i++) const EventLoom(),
          ],
        ),
      );
    }

    test('an absence across the end is credited only up to the end', () {
      final s = joined();
      final rate = EventRules.automatedRate(e, s.event!);
      final from = e.endMs - 3600 * 1000;
      final before = s.copyWith(event: s.event!.copyWith(lastMs: from));
      final after = EventRules.tick(before, 0.1, at(e.endMs + 5 * 3600 * 1000));
      expect(
        after.event!.earned - before.event!.earned,
        closeTo(rate * 3600 * Balance.eventOfflineShare, 1e-6),
      );
    });

    test('an absence across the start joins on return, without back pay', () {
      final s = freshGame(at: at(e.startMs - 3600 * 1000));
      final back = at(e.startMs + 2 * 3600 * 1000);
      final j = EventRules.tick(s, 0.1, back);
      expect(j.event!.id, e.id);
      expect(j.event!.earned, 0);
      expect(j.event!.lastMs, back.millisecondsSinceEpoch);
    });

    test('a clock moved back during the event credits nothing', () {
      final s = joined();
      final t = at(e.startMs + 3600 * 1000);
      final a = EventRules.tick(s, 0.1, t);
      final b = EventRules.tick(a, 0.1, t.subtract(const Duration(minutes: 5)));
      expect(b.event!.earned, a.event!.earned);
    });
  });
}
