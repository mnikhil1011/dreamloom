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
}
