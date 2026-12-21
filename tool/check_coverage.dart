// Fails when line coverage of a folder drops below a threshold.
// Usage: dart run tool/check_coverage.dart [lcov=coverage/lcov.info]
//        [prefix=lib/game/] [min=90]
import 'dart:io';

void main(List<String> args) {
  final path = args.isNotEmpty ? args[0] : 'coverage/lcov.info';
  final prefix = args.length > 1 ? args[1] : 'lib/game/';
  final min = args.length > 2 ? double.parse(args[2]) : 90.0;

  var file = '';
  var found = 0;
  var hit = 0;
  final perFile = <String, List<int>>{};
  for (final line in File(path).readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      file = line.substring(3).replaceAll('\\', '/');
    } else if (line.startsWith('DA:') && file.contains(prefix)) {
      final count = int.parse(line.substring(3).split(',')[1]);
      found++;
      if (count > 0) hit++;
      final f = perFile.putIfAbsent(file, () => [0, 0]);
      f[0]++;
      if (count > 0) f[1]++;
    }
  }
  if (found == 0) {
    stderr.writeln('No lines found under $prefix in $path');
    exit(1);
  }
  for (final e in perFile.entries) {
    final pct = 100 * e.value[1] / e.value[0];
    stdout.writeln('${pct.toStringAsFixed(1).padLeft(6)}%  ${e.key}');
  }
  final pct = 100 * hit / found;
  stdout.writeln('$prefix: ${pct.toStringAsFixed(1)}% ($hit/$found lines)');
  if (pct < min) {
    stderr.writeln('Coverage below $min%');
    exit(1);
  }
}
