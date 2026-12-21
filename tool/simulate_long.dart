// Usage: dart run tool/simulate_long.dart [days]
// Prints the day-by-day pacing table for an active and a casual player.
// The targets are checked by test/balance_long_test.dart.

import 'dart:io';

import 'long_sim.dart';

void main(List<String> args) {
  final days = args.isEmpty ? 30 : int.parse(args.first);
  for (final p in [PlayerProfile.active, PlayerProfile.casual]) {
    final sw = Stopwatch()..start();
    final r = LongSimulator(p).run(days: days);
    stdout
      ..writeln(LongSimulator.table(r))
      ..writeln('(${sw.elapsedMilliseconds} ms)')
      ..writeln();
  }
}
