import 'package:material_ui/material_ui.dart';

/// Knows when the last touch was, so that scenes nobody is steering draw
/// half as often: less heat and battery on a table or in a hand that only
/// watches (1.6 launch).
class IdleWatch extends StatelessWidget {
  const IdleWatch({super.key, required this.child});

  final Widget child;

  /// Goes up with every touch, anywhere.
  static int touches = 0;

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => touches++,
    onPointerMove: (_) => touches++,
    child: child,
  );
}

/// One ticker's pace: every frame while the player touches, every other
/// one after [after] without.
class IdlePace {
  static const Duration after = Duration(seconds: 10);

  /// A little under two frames at 60 Hz, for timer noise. (A 120 Hz screen
  /// drops to 30 too.)
  static const Duration step = Duration(milliseconds: 30);

  int _seen = -1;
  Duration _since = Duration.zero;
  Duration _drawn = Duration.zero;

  /// Whether to leave this frame out. [saver] halves the pace all the time.
  bool skip(Duration now, {bool saver = false, bool busy = false}) {
    // A ticker that starts again counts from zero.
    if (now < _drawn) {
      _since = _drawn = Duration.zero;
    }
    if (busy || IdleWatch.touches != _seen) {
      _seen = IdleWatch.touches;
      _since = now;
    }
    if ((saver || now - _since > after) && now - _drawn < step) return true;
    _drawn = now;
    return false;
  }
}
