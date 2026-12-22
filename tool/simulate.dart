// Usage: dart run tool/simulate.dart [--verbose]
// Exits with code 1 if any balance target from SPEC.md is missed.

import 'dart:io';

import 'simulator.dart';

void main(List<String> args) {
  final trace = args.contains('--trace') ? 10.0 : 0.0;
  final playtest = args.contains('--playtest');
  final result = Simulator(
    verbose: args.contains('--verbose'),
    tapIntervalSeconds: playtest ? 3 : 2,
    readSecondsPerBuy: playtest ? 2 : 0,
    traceMinutes: trace,
    dawnFraction: double.parse(
      args
          .firstWhere(
            (a) => a.startsWith('--frac='),
            orElse: () => '--frac=0.25',
          )
          .substring(7),
    ),
  ).run(dawns: args.contains('--trace') ? 1 : SimTargets.dawnsToCheck);
  for (final line in result.log) {
    stdout.writeln(line);
  }
  String m(double? s) =>
      s == null ? 'never' : '${(s / 60).toStringAsFixed(1)} min';
  stdout.writeln('Unlock timeline (first two hours):');
  for (final line in result.timeline()) {
    stdout.writeln(line);
  }
  stdout
    ..writeln('3 looms:      ${m(result.threeLoomsAt)}')
    ..writeln('first helper: ${m(result.firstHelperAt)}')
    ..writeln('first buy:    ${m(result.firstUpgradeAt)}')
    ..writeln('first look:   ${m(result.lookChanges.firstOrNull)}')
    ..writeln('6 looms:      ${m(result.sixLoomsAt)}')
    ..writeln('ready idle:   ${result.readyIdleMax.round()} s')
    ..writeln('nights:       ${result.dawnTimes.map(m).join(', ')}')
    ..writeln('longest wait: ${m(result.maxGapSeconds)}');
  final failures = [...result.failures(), ...result.pacingFailures()];
  if (failures.isEmpty) {
    stdout.writeln('All balance targets met.');
  } else {
    stderr.writeln('Balance targets missed:');
    for (final f in failures) {
      stderr.writeln('  - $f');
    }
    exitCode = 1;
  }
}
