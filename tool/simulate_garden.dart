// Usage: dart run tool/simulate_garden.dart [days]
// The Stargarden's pacing, for a regular and a casual player, counted from
// the day they arrive. Targets: test/game/garden_balance_test.dart.
import 'dart:io';

import 'garden_sim.dart';
import 'sea_sim.dart';

void main(List<String> args) {
  final count = args.isEmpty ? 100 : int.parse(args.first);
  for (final p in [SeaPlayer.regular, SeaPlayer.casual]) {
    final sim = GardenSimulator(p)..run(count);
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
          'day ${d.day}: kinds ${s.known.length} dust ${s.dust.toStringAsExponential(1)} '
          'life ${s.lifetimeDust.toStringAsExponential(1)} fruit ${s.fruit} looms ${s.starLooms} '
          'harv ${s.harvests} bought ${d.bought} lv ${{for (final e in s.levels.entries) e.key.name: e.value}}',
        );
      }
    }
    stdout.writeln('days with nothing new: $dull of ${sim.days.length}');
  }
}
