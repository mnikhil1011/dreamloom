import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// What one buy of a held button did.
enum Bought {
  /// Nothing: no money, or nothing left. The hold ends.
  nothing,
  one,

  /// The next doubling was reached: a breath before it goes on.
  star,
}

/// Hold a price to keep buying (2.0): one tap buys once; held, it buys on,
/// faster and faster, stops for a breath at every doubling, and ends when
/// the money does.
class HoldBuy extends StatefulWidget {
  const HoldBuy({super.key, required this.onBuy, required this.builder});

  /// Buys once ([held]: the finger never left); null: nothing to buy now.
  final Bought Function(bool held)? onBuy;

  /// The button; what it gets is what a tap on it does.
  final Widget Function(BuildContext context, VoidCallback tap) builder;

  static const Duration first = Duration(milliseconds: 450);
  static const Duration slowest = Duration(milliseconds: 300);
  static const Duration fastest = Duration(milliseconds: 60);
  static const Duration breath = Duration(milliseconds: 700);

  @override
  State<HoldBuy> createState() => _HoldBuyState();
}

class _HoldBuyState extends State<HoldBuy> {
  Timer? _timer;
  bool _held = false;
  double _gap = 0;
  Offset _from = Offset.zero;

  void _down(PointerDownEvent e) {
    _held = false;
    _from = e.position;
    _gap = HoldBuy.slowest.inMilliseconds.toDouble();
    _timer?.cancel();
    _timer = Timer(HoldBuy.first, _again);
  }

  void _again() {
    _held = true;
    final did = mounted
        ? widget.onBuy?.call(true) ?? Bought.nothing
        : Bought.nothing;
    if (did == Bought.nothing) return _up();
    if (did == Bought.star) {
      _gap = HoldBuy.slowest.inMilliseconds.toDouble();
      _timer = Timer(HoldBuy.breath, _again);
      return;
    }
    _timer = Timer(Duration(milliseconds: _gap.round()), _again);
    _gap = (_gap * 0.86).clamp(
      HoldBuy.fastest.inMilliseconds.toDouble(),
      double.infinity,
    );
  }

  void _up() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    // A finger that wanders off scrolls or pans: no buying then.
    onPointerMove: (e) {
      if ((e.position - _from).distance > 18) _up();
    },
    onPointerUp: (_) => _up(),
    onPointerCancel: (_) => _up(),
    child: widget.builder(context, () {
      // The finger that held has bought enough.
      if (!_held) widget.onBuy?.call(false);
      _held = false;
    }),
  );
}
