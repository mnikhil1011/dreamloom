import 'package:dreamloom/config/stargarden.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/garden_sim.dart';
import '../../tool/sea_sim.dart';

/// The Stargarden's pacing (1.6), counted from the day it opens (21).
void main() {
  final regular = GardenSimulator(SeaPlayer.regular)..run(90);
  final casual = GardenSimulator(SeaPlayer.casual)..run(90);

  double day(GardenSimulator s, String what) => s.firsts[what]! / 1440;

  test('the first half hour: something new every few minutes', () {
    final f = regular.firsts;
    expect(f['kind 3'], lessThan(8));
    expect(f['constellation 1'], lessThan(25));
    expect(f['buy gardener 1'], lessThan(40));
    final times = f.values.where((m) => m <= 30).toList()..sort();
    for (var i = 1; i < times.length; i++) {
      expect(times[i] - times[i - 1], lessThanOrEqualTo(8));
    }
  });

  test('a greenhouse opens on about the day the plan says', () {
    expect(day(regular, 'buy greenhouse 2'), inInclusiveRange(1, 3));
    expect(day(regular, 'buy greenhouse 4'), inInclusiveRange(6, 12));
    expect(day(regular, 'buy greenhouse 6'), inInclusiveRange(22, 35));
    expect(day(casual, 'buy greenhouse 6'), inInclusiveRange(30, 50));
  });

  test('the Starbook and the sky fill up in about two months', () {
    expect(day(regular, 'kind 96'), inInclusiveRange(45, 75));
    expect(
      day(regular, 'constellation ${Stargarden.sky.length}'),
      inInclusiveRange(45, 80),
    );
    expect(day(casual, 'kind 96'), inInclusiveRange(50, 90));
  });

  test('something new nearly every day until then', () {
    var dull = 0;
    for (final d in regular.days.take(55)) {
      dull = d.bought == 0 && d.news == 0 ? dull + 1 : 0;
      expect(dull, lessThanOrEqualTo(3), reason: 'day ${d.day}');
    }
  });
}
