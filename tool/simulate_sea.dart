// Usage: dart run tool/simulate_sea.dart [days]
// The Sleepsea's pacing, for a regular and a casual player. The targets
// are checked by test/game/sea_balance_test.dart.
import 'dart:io';

import 'sea_sim.dart';

void main(List<String> args) {
  final count = args.isEmpty ? 60 : int.parse(args.first);
  for (final p in [SeaPlayer.regular, SeaPlayer.casual]) {
    final sim = SeaSimulator(p)..run(count);
    stdout.writeln('== ${p.name}');
    for (final e in sim.firsts.entries) {
      final m = e.value;
      stdout.writeln(
        '${m < 90 ? '${m.toStringAsFixed(1)} min' : 'day ${(m / 1440).toStringAsFixed(1)}'}  ${e.key}',
      );
    }
    var dull = 0;
    for (final d in sim.days) {
      if (d.bought == 0 && d.news == 0) dull++;
      if (d.day < 10 || d.day % 5 == 0) {
        final s = d.state;
        stdout.writeln(
          'day ${d.day}: layer ${s.reached} rec ${s.records} dives ${s.dives} '
          'glow ${s.deepglow.toStringAsExponential(1)} planted ${s.planted} '
          'inlay ${s.inlay.toStringAsExponential(1)} dreams ${s.dreams.length} '
          'bought ${d.bought} lv ${{for (final e in s.levels.entries) e.key.name: e.value}}',
        );
      }
    }
    stdout.writeln('days with nothing new: $dull of ${sim.days.length}');
  }
}
