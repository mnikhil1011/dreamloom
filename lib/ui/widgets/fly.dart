import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'common.dart';
import 'txt.dart';

/// How much of something that fades is still there at [t] of its time (0 to
/// 1): all of it up to [from], none at the end. Never a hair above 1, which
/// a plain division gives and Opacity refuses.
double fadeOut(double t, double from) =>
    t <= from ? 1 : ((1 - t) / (1 - from)).clamp(0.0, 1.0);

/// The counters that rewards fly to, by the name of their icon. A counter
/// on the page puts itself here while it shows.
class Counters {
  Counters._();

  static final Map<String, List<GlobalKey>> _at = {};

  static GlobalKey? of(String icon) => _at[icon]?.lastOrNull;
}

/// Marks [child] as the place where [icon] is counted, and makes it hop
/// when something lands on it.
class Counter extends StatefulWidget {
  const Counter({super.key, required this.icon, required this.child});

  final String icon;
  final Widget child;

  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> with SingleTickerProviderStateMixin {
  final GlobalKey _spot = GlobalKey();
  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  @override
  void initState() {
    super.initState();
    (Counters._at[widget.icon] ??= []).add(_spot);
  }

  @override
  void dispose() {
    Counters._at[widget.icon]?.remove(_spot);
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _hop,
    builder: (_, child) => Transform.scale(
      scale: 1 + 0.22 * math.sin(_hop.value * math.pi),
      child: child,
    ),
    child: KeyedSubtree(key: _spot, child: widget.child),
  );
}

/// Sends a handful of [icon]s from [from] (on the screen) to their counter.
/// Nothing flies when animations are off or the counter isn't showing.
void flyToCounter(
  BuildContext context, {
  required String icon,
  required Offset from,
  int count = 7,
}) {
  if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
  final key = Counters.of(icon);
  final box = key?.currentContext?.findRenderObject();
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (box is! RenderBox || !box.attached || overlay == null) return;
  final to = box.localToGlobal(
    Offset(math.min(18, box.size.width / 2), box.size.height / 2),
  );
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Flight(
      icon: icon,
      from: from,
      to: to,
      count: count,
      onLand: () {
        final s = key!.currentContext?.findAncestorStateOfType<_CounterState>();
        if (s != null && s.mounted) unawaited(s._hop.forward(from: 0));
      },
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _Flight extends StatefulWidget {
  const _Flight({
    required this.icon,
    required this.from,
    required this.to,
    required this.count,
    required this.onLand,
    required this.onDone,
  });

  final String icon;
  final Offset from;
  final Offset to;
  final int count;
  final VoidCallback onLand;
  final VoidCallback onDone;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _landed = false;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(() {
        if (!_landed && _c.value > 0.66) {
          _landed = true;
          widget.onLand();
        }
      })
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      });
    unawaited(_c.forward());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      child: GameIcon(widget.icon, size: 26),
      builder: (_, icon) => Stack(
        children: [for (var i = 0; i < widget.count; i++) _one(i, icon!)],
      ),
    ),
  );

  Widget _one(int i, Widget icon) {
    final late_ = i / widget.count * 0.34;
    final t = ((_c.value - late_) / 0.66).clamp(0.0, 1.0);
    if (t >= 1) return const SizedBox.shrink();
    // First a burst outwards, then home in a curve.
    final a = i * 2.4;
    final burst =
        widget.from + Offset(math.cos(a), math.sin(a) * 0.8) * (34 + i * 3);
    final p = t < 0.35
        ? Offset.lerp(widget.from, burst, Curves.easeOut.transform(t / 0.35))!
        : Offset.lerp(
            burst,
            widget.to,
            Curves.easeInCubic.transform((t - 0.35) / 0.65),
          )!;
    return Positioned(left: p.dx - 13, top: p.dy - 13, child: icon);
  }
}

/// The stars and shards of a reward leave the pressed button for their
/// counters. [context] is the button's own.
void flyReward(BuildContext context, {int stars = 0, int shards = 0}) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.attached) return;
  final from = box.localToGlobal(box.size.center(Offset.zero));
  if (stars > 0) flyToCounter(context, icon: 'cur_star', from: from);
  if (shards > 0) flyToCounter(context, icon: 'cur_shard', from: from);
}

/// A "Claim" button whose reward flies up.
class ClaimButton extends StatelessWidget {
  const ClaimButton({
    super.key,
    required this.onPressed,
    this.semanticLabel,
    this.stars = 0,
    this.shards = 0,
    this.child,
  });

  final VoidCallback? onPressed;
  final String? semanticLabel;
  final int stars;
  final int shards;
  final Widget? child;

  @override
  Widget build(BuildContext context) => PopButton(
    minWidth: 72,
    semanticLabel: semanticLabel,
    onPressed: onPressed == null
        ? null
        : () {
            flyReward(context, stars: stars, shards: shards);
            onPressed!();
          },
    child: child ?? const Txt('Claim'),
  );
}
