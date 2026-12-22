import 'package:dreamloom/services/invite_service.dart';
import 'package:dreamloom/services/real/firebase_invites.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Play install referrer parsing', () {
    test('plain referrer key', () {
      expect(
        FirebaseInvites.parseReferrer('referrer=DREAM-7K2Q'),
        'DREAM-7K2Q',
      );
    });
    test('with utm fields and url encoding', () {
      expect(
        FirebaseInvites.parseReferrer(
          'utm_source%3Dshare%26referrer%3Ddream-7k2q',
        ),
        'DREAM-7K2Q',
      );
    });
    test('bare code', () {
      expect(FirebaseInvites.parseReferrer('7K2Q'), 'DREAM-7K2Q');
    });
    test('organic installs give no code', () {
      expect(FirebaseInvites.parseReferrer(null), isNull);
      expect(FirebaseInvites.parseReferrer(''), isNull);
      expect(
        FirebaseInvites.parseReferrer(
          'utm_source=google-play&utm_medium=organic',
        ),
        isNull,
      );
    });
  });

  group('typed code normalising', () {
    test('accepts common spellings', () {
      expect(normaliseInviteCode(' dream-7k2q '), 'DREAM-7K2Q');
      expect(normaliseInviteCode('DREAM7K2Q'), 'DREAM-7K2Q');
      expect(normaliseInviteCode('7k 2q'), 'DREAM-7K2Q');
    });
    test('refuses junk', () {
      expect(normaliseInviteCode(''), isNull);
      expect(normaliseInviteCode('DREAM-'), isNull);
      expect(normaliseInviteCode('DREAM-!!!!'), isNull);
      expect(normaliseInviteCode('DREAM-ABCDEFGHIJ'), isNull);
    });
  });

  group('server errors are not mistaken for success', () {
    // What _call returns when the plugin throws while offline.
    Future<Map<String, Object?>?> offline(
      String name,
      Map<String, Object?> data,
    ) async => {'error': 'internal', 'reason': null};

    test('first Dawn report offline stays queued', () async {
      final inv = FirebaseInvites(call: offline);
      await expectLater(
        inv.reportFirstDawn(),
        throwsA(isA<OfflineException>()),
      );
    });

    test('reward claim offline stays queued', () async {
      final inv = FirebaseInvites(call: offline);
      await expectLater(inv.claimRewards(3), throwsA(isA<OfflineException>()));
    });

    test('a real answer counts as recorded', () async {
      final calls = <String>[];
      final inv = FirebaseInvites(
        call: (name, data) async {
          calls.add(name);
          return {'qualified': false};
        },
      );
      await inv.reportFirstDawn();
      await inv.claimRewards(1);
      expect(calls, ['reportFirstDawn', 'claimReward']);
    });

    test('offline apply stays queued, status is unknown', () async {
      final inv = FirebaseInvites(call: offline);
      expect(
        await inv.applyCode('DREAM-7K2Q', InviteSource.typed),
        ApplyCodeResult.queued,
      );
      expect(await inv.status(), isNull);
      expect(await inv.ensureCode(), isNull);
    });
  });

  group('applying a code', () {
    test('any call error keeps the code queued, never drops it', () async {
      // App Check failing on a first launch, a contended transaction, quota:
      // none of these says anything about the code itself.
      for (final code in [
        'unauthenticated',
        'permission-denied',
        'failed-precondition',
        'resource-exhausted',
        'aborted',
        'cancelled',
        'unknown',
        'invalid-argument',
      ]) {
        final inv = FirebaseInvites(
          call: (name, data) async => {'error': code, 'reason': null},
        );
        expect(
          await inv.applyCode('DREAM-7K2Q', InviteSource.link),
          ApplyCodeResult.queued,
          reason: code,
        );
      }
    });

    test('the server\'s own answers are read as they are', () async {
      Future<ApplyCodeResult> answer(Map<String, Object?> r) =>
          FirebaseInvites(call: (name, data) async => r)
              .applyCode('DREAM-7K2Q', InviteSource.typed);
      expect(await answer({'ok': true, 'inviter': 'x'}), ApplyCodeResult.ok);
      expect(
        await answer({'ok': false, 'reason': 'invalid'}),
        ApplyCodeResult.invalid,
      );
      expect(
        await answer({'ok': false, 'reason': 'own-code'}),
        ApplyCodeResult.ownCode,
      );
      expect(
        await answer({'ok': false, 'reason': 'already-applied'}),
        ApplyCodeResult.alreadyApplied,
      );
      expect(
        await answer({'ok': false, 'reason': 'window-closed'}),
        ApplyCodeResult.windowClosed,
      );
    });
  });
}
