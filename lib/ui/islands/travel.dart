import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/islands.dart';
import '../../config/trade.dart';
import '../../game/engine/trade.dart';
import '../widgets/txt.dart';
import 'island_art.dart';
import 'island_ride.dart';

/// Takes the player to [to] (the town for null): the interactive ride the
/// first time, a two-second wipe after that. Any open page closes on the
/// way.
Future<void> travelTo(BuildContext context, WidgetRef ref, IslandId? to) async {
  final c = ref.read(gameProvider.notifier);
  final from = c.game.islands.place;
  if (from == to) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    return;
  }
  final nav = Navigator.of(context);
  void arrive() {
    nav.popUntil((r) => r.isFirst);
    c.travel(to);
  }

  if (to != null && !c.game.islands.visited.contains(to)) {
    await nav.push(IslandRide.route(to, onArrive: arrive));
    return;
  }
  // The look of the way there; going home shows the way back up.
  final g = c.game;
  final n = TradeRules.shows(g, to) ? TradeRules.have(g, to) : 0;
  await TravelWipe.play(
    context,
    to ?? from!,
    to: to,
    // The Great Loom is on the map, not in the town.
    cargo: to == null || n == 0 ? null : (Trade.landmarkOf(to).good, n),
    onCovered: arrive,
  );
}

/// The two-second trip: bubbles, clouds or sand close over the screen, the
/// place changes behind them, and they part again.
class TravelWipe extends StatefulWidget {
  const TravelWipe({
    super.key,
    required this.look,
    this.to,
    this.cargo,
    required this.onCovered,
    required this.onDone,
  });

  final IslandId look;

  /// Where to: the town for null.
  final IslandId? to;

  /// What the boat brings for the landmark there.
  final (TradeGood, int)? cargo;
  final VoidCallback onCovered;
  final VoidCallback onDone;

  static const Duration length = Duration(milliseconds: 1900);

  static Future<void> play(
    BuildContext context,
    IslandId look, {
    IslandId? to,
    (TradeGood, int)? cargo,
    required VoidCallback onCovered,
  }) {
    final done = Completer<void>();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => TravelWipe(
        look: look,
        to: to,
        cargo: cargo,
        onCovered: onCovered,
        onDone: () {
          entry.remove();
          done.complete();
        },
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(entry);
    return done.future;
  }

  @override
  State<TravelWipe> createState() => _TravelWipeState();
}

class _TravelWipeState extends State<TravelWipe>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a =
      AnimationController(vsync: this, duration: TravelWipe.length)
        ..addListener(_tick)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) widget.onDone();
        });
  bool _covered = false;
  bool _still = false;

  void _tick() {
    if (_covered || _a.value < 0.5) return;
    _covered = true;
    widget.onCovered();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!_a.isAnimating && !_covered) {
      if (_still) _a.duration = const Duration(milliseconds: 500);
      _a.forward();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AbsorbPointer(
    key: const Key('travel-wipe'),
    child: AnimatedBuilder(
      animation: _a,
      builder: (_, _) {
        final shut = ((0.5 - (_a.value - 0.5).abs()) / 0.5 - 0.62) / 0.25;
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              size: Size.infinite,
              painter: WipePainter(widget.look, _a.value, still: _still),
            ),
            if (shut > 0)
              Center(
                child: Opacity(
                  opacity: shut.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: _still ? 1 : 0.86 + 0.2 * _a.value,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IslandPic(IslandPic.mapName(widget.to), height: 130),
                        const SizedBox(height: 6),
                        Txt(
                          widget.to == null
                              ? 'Dream town'
                              : Islands.of(widget.to!).name,
                          style: baloo(24, weight: 800),
                        ),
                        if (widget.cargo case (final good, final n))
                          Row(
                            key: const Key('travel-cargo'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IslandPic(Trade.goodOf(good).picture, height: 34),
                              const SizedBox(width: 6),
                              Txt(
                                '×$n',
                                style: baloo(
                                  20,
                                  weight: 800,
                                  color: Palette.moonGold,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class WipePainter extends CustomPainter {
  const WipePainter(this.look, this.t, {this.still = false});

  final IslandId look;
  final double t;

  /// A plain fade when the phone asks for less motion.
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    final base = Color(Islands.of(look).color);
    final dark = Color.lerp(base, Palette.skyTop, 0.55)!;
    // Closed from 0.4 to 0.6, so the change behind it is never seen.
    final cover = t < 0.5
        ? (t / 0.4).clamp(0.0, 1.0)
        : ((1 - t) / 0.4).clamp(0.0, 1.0);
    if (still) {
      canvas.drawRect(all, Paint()..color = dark.withValues(alpha: cover));
      return;
    }
    final ease = Curves.easeInOutCubic.transform(cover);
    final leaving = t >= 0.5;
    final r = math.Random(look.index + 7);
    switch (look) {
      case IslandId.sleepsea:
        // Water rises over the screen, then drains upward past the Bell.
        final h = size.height * ease * 1.1;
        final edge = leaving ? h : size.height - h;
        final path = Path()..moveTo(0, leaving ? -20 : size.height + 20);
        for (var x = 0.0; x <= size.width + 12; x += 12) {
          path.lineTo(x, edge + math.sin(x / 46 + t * 14) * 9);
        }
        path
          ..lineTo(size.width + 12, leaving ? -20 : size.height + 20)
          ..close();
        canvas.drawPath(path, Paint()..color = dark);
        final bubble = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: 0.5 * ease);
        canvas
          ..save()
          // Not the wavy line: see the Sleepsea's water.
          ..clipRect(
            leaving
                ? Rect.fromLTRB(0, 0, size.width, math.max(0, edge))
                : Rect.fromLTRB(0, edge, size.width, size.height),
          );
        for (var i = 0; i < 34; i++) {
          final x = r.nextDouble() * size.width;
          final y =
              (r.nextDouble() * 1.6 - t * (0.9 + r.nextDouble())) %
              1.2 *
              size.height;
          canvas.drawCircle(Offset(x, y), 3 + r.nextDouble() * 11, bubble);
        }
        canvas.restore();
      case IslandId.stargarden:
        // Clouds puff in from both sides.
        final soft = Color.lerp(base, Colors.white, 0.35)!;
        for (var i = 0; i < 30; i++) {
          final left = i.isEven;
          final y = (i / 29) * size.height;
          final rad = size.width * (0.34 + r.nextDouble() * 0.14);
          final reach = size.width * 0.62 * ease - rad * (1 - ease);
          final x = left ? reach - rad * 0.4 : size.width - reach + rad * 0.4;
          canvas.drawCircle(
            Offset(x, y),
            rad,
            Paint()..color = Color.lerp(dark, soft, r.nextDouble())!,
          );
        }
        canvas.drawRect(
          all,
          Paint()
            ..color = dark.withValues(
              alpha: ((ease - 0.7) / 0.3).clamp(0.0, 1.0),
            ),
        );
      case IslandId.dunes:
        // Sand pours down from the top, then falls away.
        final h = size.height * ease * 1.1;
        final path = Path()..moveTo(0, leaving ? size.height + 20 : -20);
        for (var x = 0.0; x <= size.width + 12; x += 12) {
          final mound = math.sin(x / size.width * math.pi) * 40;
          final y = leaving
              ? size.height - h - mound * ease + 40
              : h + mound - 40 * (1 - ease);
          path.lineTo(x, y);
        }
        path
          ..lineTo(size.width + 12, leaving ? size.height + 20 : -20)
          ..close();
        canvas.drawPath(path, Paint()..color = dark);
        final grain = Paint()..color = base.withValues(alpha: 0.8 * ease);
        for (var i = 0; i < 90; i++) {
          final x = r.nextDouble() * size.width;
          final y =
              (r.nextDouble() + t * (0.8 + r.nextDouble())) % 1 * size.height;
          canvas.drawCircle(Offset(x, y), 1 + r.nextDouble() * 1.6, grain);
        }
    }
  }

  @override
  bool shouldRepaint(WipePainter old) => old.t != t || old.look != look;
}
