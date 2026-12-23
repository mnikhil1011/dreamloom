import 'package:dreamloom/config/sleepsea.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/sea_sim.dart';

/// The Sleepsea's pacing (1.6): the plan says when each layer opens, and
/// that the first half hour always has something new.
void main() {
  final regular = SeaSimulator(SeaPlayer.regular)..run(120);
  final casual = SeaSimulator(SeaPlayer.casual)..run(120);

  double day(SeaSimulator s, String what) => s.firsts[what]! / 1440;

  test('the first half hour: something new every few minutes', () {
    final f = regular.firsts;
    expect(f['sunken dream'], lessThan(3));
    expect(f['buy air'], lessThan(5));
    expect(f['layer 1'], inInclusiveRange(3, 12));
    expect(f['buy berths'], lessThan(20));
    expect(f['bubblefin'], lessThan(10));
    expect(f['first inlay'], lessThan(25));
    expect(f['rank 2'], inInclusiveRange(10, 60));
    final times = f.values.where((m) => m <= 30).toList()..sort();
    for (var i = 1; i < times.length; i++) {
      expect(times[i] - times[i - 1], lessThanOrEqualTo(12));
    }
  });

  test('a layer opens on about the day the plan says', () {
    expect(day(regular, 'layer 2'), inInclusiveRange(3, 7));
    expect(day(regular, 'layer 3'), inInclusiveRange(9, 15));
    expect(day(regular, 'layer 4'), inInclusiveRange(18, 27));
    expect(day(regular, 'layer 5'), inInclusiveRange(29, 40));
    // Three short visits a day: longer, but never twice as long.
    for (final l in ['layer 2', 'layer 3', 'layer 4', 'layer 5']) {
      expect(day(casual, l), greaterThan(day(regular, l)));
      expect(day(casual, l), lessThan(day(regular, l) * 2));
    }
  });

  test('something to buy or find nearly every day until the Heart', () {
    final heart = day(regular, 'layer 5').floor();
    var dull = 0;
    for (final d in regular.days.take(heart)) {
      dull = d.bought == 0 && d.news == 0 ? dull + 1 : 0;
      expect(dull, lessThanOrEqualTo(4), reason: 'day ${d.day}');
    }
  });

  test('Deep Records keep coming', () {
    expect(regular.days.last.state.records, inInclusiveRange(8, 25));
  });

  test('everything there is to collect can be collected', () {
    final s = regular.days.last.state;
    expect(s.dreams, hasLength(Sleepsea.dreams.length));
    expect(s.pages.values.every((p) => p == 31), isTrue);
    expect(s.companions, hasLength(Sleepsea.companions.length));
    expect(s.whales, greaterThan(0));
  });
}
