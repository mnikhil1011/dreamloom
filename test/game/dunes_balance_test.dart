import 'package:dreamloom/config/dunes.dart';
import 'package:dreamloom/game/engine/dunes.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/dune_sim.dart';
import '../../tool/sea_sim.dart';

/// The Dunes' pace (dart run tool/simulate_dunes.dart shows all of it).
void main() {
  for (final (player, scale) in [
    (SeaPlayer.regular, 1.0),
    (SeaPlayer.casual, 2.0),
  ]) {
    group(player.name, () {
      late final DuneSimulator sim;
      setUpAll(() => sim = DuneSimulator(player)..run(90));
      double day(String first) => (sim.firsts[first] ?? 1e9) / 1440;

      test('the first half hour never stands still', () {
        final early = sim.firsts.values.where((m) => m <= 30).toList()..sort();
        expect(early.length, greaterThan(15));
        var last = 0.0;
        for (final m in early) {
          expect(m - last, lessThan(7.1));
          last = m;
        }
        expect(sim.firsts['ring 1'], lessThan(30));
      });

      test('new land keeps coming', () {
        expect(day('ring 2'), inInclusiveRange(1.5, 5 * scale));
        expect(day('ring 3'), inInclusiveRange(6, 14 * scale));
        expect(day('ring 4'), inInclusiveRange(12, 26 * scale));
        expect(day('ring 5'), inInclusiveRange(22, 42 * scale));
      });

      test('the Sandman is a long search, but he is found', () {
        expect(day('awake'), inInclusiveRange(28, 70));
        expect(sim.days.last.state.opened.length, Dunes.oases.length);
        expect(DunesRules.dunesKnown(sim.days.last.state), isTrue);
      });

      test('no two dull days in a row', () {
        for (var i = 1; i < sim.days.length; i++) {
          final quiet = [
            sim.days[i - 1],
            sim.days[i],
          ].every((d) => d.bought == 0 && d.news == 0);
          expect(quiet, isFalse, reason: 'day $i');
        }
      });

      test('sleep sand is still wanted after two months', () {
        expect(
          sim.days[60].state.sleepers,
          lessThan(Dunes.lulls[Lull.town]!.max),
        );
      });
    });
  }
}
