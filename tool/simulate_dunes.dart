// Usage: dart run tool/simulate_dunes.dart [days]
// The Hourglass Dunes' pacing, counted from the day of arrival. Targets:
// test/game/dunes_balance_test.dart.
import 'dart:io';

import 'package:dreamloom/game/engine/dunes.dart';

import 'dune_sim.dart';
import 'sea_sim.dart';

void main(List<String> args) {
  final count = args.isEmpty ? 100 : int.parse(args.first);
  for (final p in [SeaPlayer.regular, SeaPlayer.casual]) {
    final sim = DuneSimulator(p)..run(count);
    stdout.writeln('== ${p.name}');
    stdout.writeln(
      [
        for (final e in sim.firsts.entries)
          '${e.key}: ${e.value < 90 ? '${e.value.toStringAsFixed(1)}m' : 'd${(e.value / 1440).toStringAsFixed(1)}'}',
      ].join(', '),
    );
    var dull = 0;
    for (final d in sim.days) {
      if (d.bought == 0 && d.news == 0) dull++;
      if (d.day < 8 || d.day % 7 == 0) {
        final s = d.state;
        stdout.writeln(
          'day ${d.day}: oases ${s.opened.length} clues ${DunesRules.clues(s)} '
          'life ${s.lifetimeSand.toStringAsExponential(1)} sleep ${s.lifetimeSleep}/${s.sleepers} '
          'have ${s.sleep} loads ${s.loads} contr ${s.contractsDone} finds ${s.finds} flips ${s.flips} '
          'bought ${d.bought} lv ${{for (final e in s.levels.entries) e.key.name: e.value}}',
        );
      }
    }
    stdout.writeln('days with nothing new: $dull of ${sim.days.length}');
  }
}
