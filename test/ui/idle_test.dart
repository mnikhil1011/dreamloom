import 'package:dreamloom/ui/widgets/idle.dart';
import 'package:flutter_test/flutter_test.dart';

/// Frames drawn in [seconds] of a 60 Hz ticker that starts at [from].
int _drawn(IdlePace p, double from, double seconds, {bool saver = false}) {
  var n = 0;
  for (var i = 0; i < seconds * 60; i++) {
    final at = Duration(microseconds: ((from + i / 60) * 1e6).round());
    if (!p.skip(at, saver: saver)) n++;
  }
  return n;
}

void main() {
  test('every frame while touched, half of them after ten seconds', () {
    final p = IdlePace();
    IdleWatch.touches++;
    expect(_drawn(p, 1, 9), closeTo(540, 2));
    expect(_drawn(p, 12, 10), closeTo(300, 5));
    IdleWatch.touches++;
    expect(_drawn(p, 22, 5), closeTo(300, 2), reason: 'a touch wakes it');
  });

  test('the battery saver halves it from the start', () {
    IdleWatch.touches++;
    expect(_drawn(IdlePace(), 1, 5, saver: true), closeTo(150, 3));
  });

  test('a ticker that starts again is not stuck', () {
    final p = IdlePace();
    _drawn(p, 0, 30);
    expect(_drawn(p, 0, 5), closeTo(300, 2));
  });
}
