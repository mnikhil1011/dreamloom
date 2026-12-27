import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  group('offline earnings', () {
    GameState automated({DateTime? lastSeen}) {
      final s = gameWithOneLoom(1, level: 3, helper: true); // 9 per second
      return s.copyWith(lastSeenMs: ms(lastSeen ?? t0));
    }

    const playing = 9.0 * grown * home;
    const rate = playing * Balance.offlineShare;

    test('0 s away earns nothing and is not shown', () {
      final r = Engine.computeOffline(automated(), t0);
      expect(r.earned, 0);
      expect(r.worthShowing, isFalse);
    });

    test('59 s away earns but is not shown', () {
      final now = t0.add(const Duration(seconds: 59));
      final r = Engine.computeOffline(automated(), now);
      expect(r.earned, closeTo(59 * rate, 1e-6));
      expect(r.worthShowing, isFalse);
    });

    test('2 h away earns clearly less than 2 h of play', () {
      final now = t0.add(const Duration(hours: 2));
      final r = Engine.computeOffline(automated(), now);
      expect(r.creditedSeconds, 7200);
      expect(r.earned, closeTo(7200 * rate, 1e-6));
      expect(r.earned, lessThan(7200 * playing / 2));
      expect(r.worthShowing, isTrue);
    });

    test('30 h away is capped at the offline cap', () {
      final now = t0.add(const Duration(hours: 30));
      final r = Engine.computeOffline(automated(), now);
      expect(r.awaySeconds, 30 * 3600);
      expect(r.creditedSeconds, 8 * 3600);
      expect(r.earned, closeTo(8 * 3600 * rate, 1e-4));
    });

    test('a clock moved backwards gives nothing and resets last-seen', () {
      final s = automated();
      final past = t0.subtract(const Duration(hours: 5));
      final r = Engine.computeOffline(s, past);
      expect(r.earned, 0);
      expect(r.awaySeconds, 0);
      final applied = Engine.applyOffline(s, r, past);
      expect(applied.lastSeenMs, ms(past));
      expect(applied.dreamlight, s.dreamlight);
    });

    test('only looms with helpers earn', () {
      final s = gameWithLooms(level: 10).copyWith(lastSeenMs: ms(t0));
      final r = Engine.computeOffline(s, t0.add(const Duration(hours: 1)));
      expect(r.earned, 0);
    });

    test('boost counts only while it was running', () {
      final now = t0.add(const Duration(hours: 2));
      final s = automated().copyWith(boostEndMs: ms(t0) + 30 * 60000);
      final r = Engine.computeOffline(s, now);
      // 2 h base + 30 min extra.
      expect(r.earned, closeTo((7200 + 1800) * rate, 1e-6));
    });

    test('a boost that ended before the player left adds nothing', () {
      final s = automated().copyWith(boostEndMs: ms(t0) - 1000);
      final r = Engine.computeOffline(s, t0.add(const Duration(hours: 1)));
      expect(r.earned, closeTo(3600 * rate, 1e-6));
    });

    test('a boost longer than the away time counts the whole time', () {
      final s = automated().copyWith(boostEndMs: ms(t0) + 10 * 3600000);
      final r = Engine.computeOffline(s, t0.add(const Duration(hours: 1)));
      expect(r.earned, closeTo(3600 * rate * 2, 1e-6));
    });

    test('applying credits earnings, doubled when asked', () {
      final s = automated();
      final now = t0.add(const Duration(hours: 1));
      final r = Engine.computeOffline(s, now);
      final once = Engine.applyOffline(s, r, now);
      final twice = Engine.applyOffline(s, r, now, multiplier: 2);
      expect(once.dreamlight, closeTo(r.earned, 1e-6));
      expect(twice.dreamlight, closeTo(r.earned * 2, 1e-6));
      expect(once.lastSeenMs, ms(now));
      expect(once.totalEarned, closeTo(r.earned, 1e-6));
    });
  });
}
