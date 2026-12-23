import 'dart:ui';

import 'package:dreamloom/services/frame_log.dart';
import 'package:flutter_test/flutter_test.dart';

FrameTiming frame(int endMs, int tookMs) => FrameTiming(
  vsyncStart: (endMs - tookMs) * 1000,
  buildStart: (endMs - tookMs) * 1000,
  buildFinish: (endMs - tookMs) * 1000 + 1000,
  rasterStart: (endMs - tookMs) * 1000,
  rasterFinish: endMs * 1000,
  rasterFinishWallTime: endMs * 1000,
);

void main() {
  test('a line for every stretch and every place', () {
    final lines = <String>[];
    var place = 'town';
    final log = FrameLog(() => place, write: lines.add, every: 1);
    log.add([
      for (var i = 0; i <= 20; i++) frame(i * 50 + 100, i < 5 ? 40 : 8),
    ]);
    expect(lines.first, startsWith('DREAMLOOM start'));
    expect(
      lines[1],
      'DREAMLOOM frames town: 21, over 33 ms 5, '
      'middle 8.0 ms, slowest 5% 40.0 ms',
    );
    log.add([frame(1200, 8), frame(1250, 8)]);
    expect(lines, hasLength(2));
    place = 'sleepsea';
    log.add([frame(1300, 8)]);
    expect(lines[2], startsWith('DREAMLOOM frames town: 2'));
  });
}
