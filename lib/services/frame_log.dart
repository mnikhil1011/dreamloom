import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Writes how smoothly the game runs to the phone's log, in the testers'
/// build only (TestTools): one line every ten seconds of drawing with the
/// place, the frames that took longer than a 30th of a second, and the
/// slowest twentieth. `adb logcat | grep DREAMLOOM` shows it.
class FrameLog {
  FrameLog(this.place, {this.write = _print, this.every = 10});

  static void _print(String s) => debugPrint(s);

  final String Function() place;
  final void Function(String) write;

  /// Seconds of frames in a line.
  final int every;

  static const _slow = Duration(microseconds: 33334);

  final _took = <int>[];
  int _slowOnes = 0;
  int? _since;
  String? _where;
  final _start = Stopwatch()..start();
  bool _first = true;

  void attach() => SchedulerBinding.instance.addTimingsCallback(add);

  void add(List<FrameTiming> frames) {
    if (_first && frames.isNotEmpty) {
      _first = false;
      write('DREAMLOOM start ${_start.elapsedMilliseconds} ms to first frame');
    }
    for (final f in frames) {
      final at = place();
      final end = f.timestampInMicroseconds(FramePhase.rasterFinish);
      // Moving elsewhere closes the line.
      if (at != _where) {
        _flush();
        _where = at;
      }
      _since ??= end;
      // Drawing and pictures run side by side: the slower one sets the pace.
      final took = f.buildDuration > f.rasterDuration
          ? f.buildDuration
          : f.rasterDuration;
      _took.add(took.inMicroseconds);
      if (took > _slow) _slowOnes++;
      if (end - _since! >= every * 1000000) _flush();
    }
  }

  void _flush() {
    if (_took.length > 1) {
      _took.sort();
      String ms(int us) => (us / 1000).toStringAsFixed(1);
      write(
        'DREAMLOOM frames $_where: ${_took.length}, '
        'over 33 ms $_slowOnes, middle ${ms(_took[_took.length ~/ 2])} ms, '
        'slowest 5% ${ms(_took[_took.length * 95 ~/ 100])} ms',
      );
    }
    _took.clear();
    _slowOnes = 0;
    _since = null;
  }
}
