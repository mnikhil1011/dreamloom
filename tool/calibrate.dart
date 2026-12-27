// Its first ten levels are a start, not an answer: it plays by the minute,
// so check them against test/game/follow_the_hand_test.dart.
// Usage: dart run tool/calibrate.dart [rounds] [days]
// Sets the two tables the whole economy hangs on (TownLevels.income and
// TownLevels.steps) by playing the free player over and over: prices are
// seconds of the income a town really has at a Town Level, and the bar
// takes as long as the pacing asks for. Prints the tables to paste into
// lib/config/growth.dart. Run it after any change to outputs or costs.

import 'dart:io';
import 'dart:math' as math;

import 'package:dreamloom/config/growth.dart';

import 'long_sim.dart';

/// When the free player should reach a Town Level: minutes of play on the
/// first evening, days from then on.
const minutes = <int, double>{2: 1, 3: 3, 5: 9.5, 7: 16, 9: 23, 10: 28};
const days = <int, double>{
  11: 0.16,
  12: 0.5,
  15: 0.95,
  20: 2.4,
  25: 4,
  30: 6,
  40: 15,
  45: 22.5,
  50: 32,
  60: 75,
};

double _at(LongSimResult r, int level) {
  final e = r.levels[level];
  if (e == null) return double.infinity;
  return level <= 10 ? e.play / 60 : e.days;
}

void main(List<String> args) {
  final rounds = int.tryParse(args.elementAtOrNull(0) ?? '') ?? 8;
  final span = int.tryParse(args.elementAtOrNull(1) ?? '') ?? 30;
  final targets = {...minutes, ...days};
  final marks = targets.keys.toList();
  // Written after every round: a run cut short keeps what it found.
  void write() {
    final file = File('lib/config/growth.dart');
    var text = file.readAsStringSync();
    for (final (name, points) in [
      ('income', TownLevels.income),
      ('steps', TownLevels.steps),
    ]) {
      final from = text.indexOf('static List<Point> $name = const [');
      final start = text.indexOf('[', from) + 1;
      text = text.replaceRange(
        start,
        text.indexOf('];', start),
        [
          '\n',
          for (final (l, v) in points)
            '    (${l.round()}, ${v < 1e5
                ? v.toStringAsPrecision(3).contains('e')
                      ? v.round()
                      : double.parse(v.toStringAsPrecision(3))
                : v.toStringAsExponential(1)}),\n',
          '  ',
        ].join(),
      );
    }
    file.writeAsStringSync(text);
  }

  for (var n = 0; n < rounds; n++) {
    final r = LongSimulator(PlayerProfile.free).run(days: span);
    // Income: half way (on a logarithmic scale) to what was played.
    final seen = r.incomes;
    final top = seen.keys.fold(1, math.max);
    final next = <Point>[(1, 1)];
    for (final (l, v) in TownLevels.income) {
      if (l < 2) continue;
      final real = seen[l.round()];
      next.add((
        l,
        real != null
            ? math.max(next.last.$2 * 1.05, math.sqrt(real * v))
            // Not reached: as steep as the line has been lately.
            : next.last.$2 *
                  math.pow(
                    math.max(
                      1.3,
                      math.pow(
                        TownLevels.incomeAt(top) /
                            TownLevels.incomeAt(math.max(1, top - 8)),
                        1 / 8,
                      ),
                    ),
                    l - next.last.$1,
                  ),
      ));
    }
    // Steps: each stretch of the bar longer or shorter by what it missed.
    double scale(double level) {
      for (var i = 1; i < marks.length; i++) {
        if (level >= marks[i] && i < marks.length - 1) continue;
        final a = marks[i - 1], b = marks[i];
        final sameUnit = (a <= 10) == (b <= 10);
        final want = targets[b]! - (sameUnit ? targets[a]! : 0);
        final got = _at(r, b) - (sameUnit ? _at(r, a) : 0);
        if (!got.isFinite) {
          return _at(r, a).isFinite && span < targets[b]! ? 1 : 0.8;
        }
        return math
            .pow((want / math.max(got, want * 0.05)), 0.5)
            .toDouble()
            .clamp(0.5, 2.0);
      }
      return 1;
    }

    // A point belongs to the stretch before it too, or they see-saw.
    final steps = [
      for (final (l, v) in TownLevels.steps)
        (l, l <= 11 ? v * scale(l) : v * math.sqrt(scale(l) * scale(l - 0.5))),
    ];
    stdout.writeln(
      'round $n: ${[for (final l in marks) 'TL$l ${_at(r, l).toStringAsFixed(l <= 10 ? 1 : 2)}'].join(' ')}'
      ' (income at $top: ${seen[top]?.toStringAsExponential(2)})',
    );
    TownLevels.income = next;
    TownLevels.steps = steps;
    if (args.contains('--write')) write();
  }
  String line(Point p, String Function(double) f) =>
      '    (${p.$1.round()}, ${f(p.$2)}),';
  stdout
    ..writeln('income:')
    ..writeln(
      TownLevels.income
          .map(
            (p) => line(
              p,
              (v) => v < 1e3 ? '${v.round()}' : v.toStringAsExponential(1),
            ),
          )
          .join('\n'),
    )
    ..writeln('steps:')
    ..writeln(
      TownLevels.steps.map((p) => line(p, (v) => '${v.round()}')).join('\n'),
    );
}
