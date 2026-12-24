import 'package:dreamloom/services/practice_social.dart';
import 'package:flutter_test/flutter_test.dart';

/// QA (1.7.1, on six Android versions): the league page says "Mission +10",
/// the practice league of the test builds gave 8 for everything.
void main() {
  test('practice pays what the league page promises', () async {
    const promised = {
      'missions': 10,
      'orders': 8,
      'dives': 8,
      'trips': 4,
      'harvests': 6,
      'caravans': 8,
    };
    for (final MapEntry(key: deed, value: points) in promised.entries) {
      final server = PracticeSocial();
      final none = {for (final k in promised.keys) k: 0};
      await server.call('score', {'totals': none});
      await server.call('score', {
        'totals': {...none, deed: 1},
      });
      expect(server.leaguePoints, points, reason: deed);
    }
  });
}
