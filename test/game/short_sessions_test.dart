import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/collections.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// Helpers on every loom, nothing time-dependent running.
GameState _idle({int town = 0}) =>
    gameWithLooms(level: 25, helpers: true).copyWith(
      town: town,
      lastSeenMs: ms(t0),
      lucid: const LucidState(nextMs: 1 << 50),
      nightmareTimer: 1e9,
      rareNextAt: 1e18,
      commissionNextMs: 1 << 50,
    );

double _rate(GameState s) {
  var r = 0.0;
  for (var i = 0; i < s.looms.length; i++) {
    r += Economy.loomRate(s, i, boosted: false);
  }
  return s.town == 0 ? r * home : r;
}

/// Leaves for [seconds] and comes back, as the app does for short breaks.
GameState _away(GameState s, double seconds) {
  final back = DateTime.fromMillisecondsSinceEpoch(
    s.lastSeenMs + (seconds * 1000).round(),
  );
  return Engine.applyOffline(s, Engine.computeOffline(s, back), back);
}

const _share = Balance.offlineShare;

void main() {
  group('very short absences', () {
    test('5 seconds away earns 5 seconds at the rate for being away', () {
      final s = _idle();
      final back = _away(s, 5);
      expect(back.dreamlight - s.dreamlight, closeTo(_rate(s) * 5 * _share, 1));
      expect(back.lastSeenMs, ms(t0) + 5000);
    });

    test('one second, and even a millisecond, are credited', () {
      final s = _idle();
      expect(
        _away(s, 1).dreamlight - s.dreamlight,
        closeTo(_rate(s) * _share, 1),
      );
      expect(
        _away(s, 0.001).dreamlight - s.dreamlight,
        closeTo(_rate(s) * _share / 1000, 1),
      );
    });

    test('no time or negative time gives nothing', () {
      final s = _idle();
      expect(Engine.computeOffline(s, t0).earned, 0);
      final back = t0.subtract(const Duration(minutes: 5));
      final r = Engine.computeOffline(s, back);
      expect(r.earned, 0);
      expect(r.awaySeconds, 0);
      final a = Engine.applyOffline(s, r, back);
      expect(a.dreamlight, s.dreamlight);
      expect(a.lastSeenMs, ms(back));
    });

    test('many quick switches pay the same as one long absence', () {
      for (final town in [0, 1, 2]) {
        final s = _idle(town: town);
        var hops = s;
        for (var k = 0; k < 40; k++) {
          hops = _away(hops, 15);
        }
        final once = _away(s, 600);
        expect(
          hops.dreamlight,
          closeTo(once.dreamlight, once.dreamlight * 1e-9),
          reason: Towns.all[town].name,
        );
      }
    });

    test('short breaks pay the away share of playing through', () {
      final s = _idle();
      var played = s;
      for (var k = 0; k < 600; k++) {
        played = Engine.tick(
          played,
          0.5,
          t0.add(Duration(milliseconds: 500 * (k + 1))),
          const FixedRandomSource(0.5),
        );
      }
      var hops = s;
      for (var k = 0; k < 30; k++) {
        hops = _away(hops, 10);
      }
      var cycleSlack = 0.0;
      for (var i = 0; i < s.looms.length; i++) {
        cycleSlack += Economy.payoutPerCycle(s, i, boosted: false);
      }
      expect(
        hops.dreamlight - s.dreamlight,
        closeTo((played.dreamlight - s.dreamlight) * _share, cycleSlack),
      );
    });

    test('a boost ending mid-absence counts only while it ran', () {
      final s = _idle().copyWith(boostEndMs: ms(t0) + 4000);
      final r = Engine.computeOffline(s, t0.add(const Duration(seconds: 10)));
      expect(
        r.earned,
        closeTo(_rate(s) * _share * (4 * Balance.boostMultiplier + 6), 1),
      );
    });

    test('a lucid bonus ending mid-absence counts only while it ran', () {
      final s = _idle().copyWith(
        lucid: LucidState(nextMs: 1 << 50, endMs: ms(t0) + 3000),
      );
      final r = Engine.computeOffline(s, t0.add(const Duration(seconds: 10)));
      expect(
        r.earned,
        closeTo(_rate(s) * _share * (3 * Lucid.multiplier + 7), 1),
      );
    });

    test('boost and lucid together, ending at different times', () {
      final s = _idle().copyWith(
        boostEndMs: ms(t0) + 8000,
        lucid: LucidState(nextMs: 1 << 50, endMs: ms(t0) + 3000),
      );
      final b = Balance.boostMultiplier;
      final l = Lucid.multiplier;
      expect(
        Engine.offlineMultiplierSeconds(s, ms(t0), 10),
        closeTo((3 * b * l + 5 * b + 2) * home, 1e-9),
      );
      expect(Engine.offlineMultiplierSeconds(s, ms(t0), 0), 0);
      expect(Engine.offlineMultiplierSeconds(s, ms(t0), -5), 0);
    });

    test('Harbour tides follow the clock during short absences', () {
      final s = _idle(town: 1);
      final start = ms(t0);
      expect(
        Engine.offlineMultiplierSeconds(s, start, 5),
        closeTo(TownRules.tideIntegral(start, 5), 1e-9),
      );
      final r = Engine.computeOffline(s, t0.add(const Duration(seconds: 5)));
      expect(
        r.earned,
        closeTo(
          _rate(s) * _share * TownRules.tideIntegral(start, 5),
          r.earned * 1e-9,
        ),
      );
    });

    test('the offline cap still applies', () {
      final s = _idle();
      final cap = Economy.offlineCapSeconds(s);
      final r = Engine.computeOffline(
        s,
        t0.add(Duration(seconds: cap.round() * 3)),
      );
      expect(r.creditedSeconds, cap);
      expect(r.earned, closeTo(_rate(s) * _share * cap, r.earned * 1e-9));
    });

    test('collectOffline leaves last-seen alone; applyOffline moves it', () {
      final s = _idle();
      final later = t0.add(const Duration(minutes: 5));
      final r = Engine.computeOffline(s, later);
      final c = Engine.collectOffline(s, r, multiplier: 2);
      expect(c.lastSeenMs, s.lastSeenMs);
      expect(c.dreamlight - s.dreamlight, closeTo(r.earned * 2, 1e-6));
      // Helpers fill the rare-dream meter a little while away.
      expect(
        c.rareMeter,
        closeTo(300 * 8 * Collections.offlineMeterFactor, 1e-9),
      );
    });

    test('reports add up; the earlier start wins', () {
      final a = const OfflineReport(
        awaySeconds: 5,
        creditedSeconds: 5,
        earned: 10,
        startMs: 2000,
        loomEarned: [4, 6],
      );
      final b = const OfflineReport(
        awaySeconds: 7,
        creditedSeconds: 6,
        earned: 1,
        startMs: 1000,
        loomEarned: [1],
      );
      final c = a.plus(b);
      expect(c.awaySeconds, 12);
      expect(c.creditedSeconds, 11);
      expect(c.earned, 11);
      expect(c.startMs, 1000);
      expect(c.loomEarned, [5, 6]);
      expect(OfflineReport.none.plus(a).startMs, 2000);
    });

    test('offline production counts toward a request, however long '
        'the player is away', () {
      var seq = 1;
      final base = _idle();
      while (CommissionRules.generate(base, seq)!.kind !=
          CommissionKind.produce) {
        seq++;
      }
      var s = base.copyWith(
        commissions: [CommissionRules.generate(base, seq)!],
      );
      s = CommissionRules.tick(s, t0);
      final c = s.commissions.single;
      final over = c.durationMs ~/ 1000 * 2; // away twice as long as allowed
      final back = t0.add(Duration(seconds: over));
      final r = Engine.computeOffline(s, back);
      final got = Engine.collectOffline(s, r);
      expect(
        got.commissions.single.progress,
        closeTo(r.loomEarned[c.loom], r.loomEarned[c.loom] * 1e-9),
      );
    });

    test('huge incomes stay finite', () {
      final s = _idle().copyWith(
        moonstones: 1 << 40,
        cards: {
          for (final l in Towns.all.first.looms)
            l.id: const CardState(rarity: 3, level: 2000),
        },
      );
      final r = Engine.computeOffline(s, t0.add(const Duration(hours: 8)));
      expect(r.earned.isFinite, isTrue);
      final back = Engine.applyOffline(s, r, t0.add(const Duration(hours: 8)));
      expect(back.dreamlight.isFinite, isTrue);
    });
  });
}
