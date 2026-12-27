// Usage: dart run tool/simulate.dart [days] [--verbose] [--only=free,short]
// Plays the players of long_sim.dart and checks the pacing. Exits with code
// 1 when it misses its targets (DECISIONS.md).

import 'dart:io';

import 'long_sim.dart';

void main(List<String> args) {
  final days = int.tryParse(args.firstOrNull ?? '') ?? 30;
  final only = args
      .where((a) => a.startsWith('--only='))
      .map((a) => a.substring(7).split(','))
      .firstOrNull;
  final results = <String, LongSimResult>{};
  for (final p in PlayerProfile.all) {
    if (only != null && !only.contains(p.name)) continue;
    final sw = Stopwatch()..start();
    final sim = LongSimulator(p, verbose: args.contains('--verbose'));
    final r = results[p.name] = sim.run(days: days);
    String at(int l) {
      final e = r.levels[l];
      return e == null
          ? '-'
          : e.play < 3600
          ? '${(e.play / 60).toStringAsFixed(0)}min'
          : 'd${e.days.toStringAsFixed(1)}';
    }

    int gems(int a, int b) {
      final v = r.days.where((d) => d.day >= a && d.day <= b);
      return v.isEmpty ? 0 : v.fold(0, (n, d) => n + d.gems) ~/ v.length;
    }

    double pick(List<double> v, double q) =>
        v.isEmpty ? 0 : v[(v.length * q).floor()];
    final early = r.gaps(0, 600);
    final day1 = r.gaps(3600, 3 * 3600);
    final later = r.gaps(3 * 3600, 1e9);
    stdout
      ..writeln('== ${p.name} (${sw.elapsed.inSeconds} s)')
      ..writeln(
        '  levels: ${[
          for (final l in [2, 5, 8, 10, 12, 15, 20, 25, 30, 35, 40, 45, 50, 60]) 'TL$l ${at(l)}',
        ].join('  ')}',
      )
      ..writeln(
        '  end: TL ${r.s.growth.town.toStringAsFixed(1)}, built '
        '${r.s.growth.built}, looks ${r.s.growth.looks}, builders '
        '${r.s.growth.builders}, looms '
        '${r.s.looms.map((l) => l.level).join(',')}, well ${r.s.well.level}, '
        'post ${r.s.post.level}',
      )
      ..writeln(
        '  first look ${r.first('look') == null ? '-' : (r.first('look')!.play / 60).toStringAsFixed(1)} min, '
        'gaps: first 10 min ${pick(early, .5)}/${pick(early, .9)} s, day 1 '
        '${pick(day1, .5)}/${pick(day1, .9)} s, later '
        '${pick(later, .5)}/${pick(later, .9)} s; nothing to buy: '
        '${r.firstHourGap.round()} s in hour 1, ${r.longestGap.round()} s after',
      )
      ..writeln(
        '  gems a day: ${gems(1, 7)} in week 1, ${gems(8, 30)} after; ads '
        '${(sim.watched / days).toStringAsFixed(1)} a day ${sim.watchedKinds}',
      )
      ..writeln('  gems from: ${sim.gemsFrom}')
      ..writeln('  empty days: ${r.emptyDays(days)}');
  }
  final free = results['free'];
  if (free == null) return;
  for (final e in results.entries) {
    if (e.key == 'free') continue;
    stdout.writeln(
      '${e.key}: ${Pacing.speed(e.value, free).toStringAsFixed(2)}x as fast '
      'from Town Level 25 to 45',
    );
  }
  final wrong = Pacing.freeFailures(free);
  if (wrong.isEmpty) {
    stdout.writeln('All pacing targets met.');
  } else {
    wrong.forEach(stderr.writeln);
    exitCode = 1;
  }
}
