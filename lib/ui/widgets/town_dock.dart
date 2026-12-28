import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../game/engine/engine.dart';
import '../home/calm.dart';
import '../home/home_controller.dart';
import '../islands/island_art.dart';
import '../islands/island_parts.dart';
import 'common.dart';
import 'txt.dart';
import 'content_widgets.dart';

/// The town's five places along the bottom, a big picture each (1.6.2).
/// It floats over the map like the docks of the islands.
class TownDock extends ConsumerWidget {
  const TownDock({super.key, required this.home, required this.tab});

  final HomeController home;
  final int tab;

  /// About how high it stands, with its margin.
  static const double height = 78;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = ref.read(gameProvider.notifier);
    final shown = ref.watch(gameProvider.select((m) => Calm.dock(m.game!)));
    // Still learning: the town and Luma's finger are all there is.
    if (shown.isEmpty && tab == 0) return const SizedBox.shrink();
    final claim = ref.watch(gameProvider.select((m) => Claimables.of(m.game!)));
    // What a builder could begin right now.
    final builds = ref.watch(
      gameProvider.select(
        (m) =>
            GrowthRules.open(m.game!)
                .where((b) => GrowthRules.canBuild(m.game!, b))
                .length +
            // And today's decoration.
            (DecorRules.ready(m.game!, c.now) == null ? 0 : 1),
      ),
    );
    // Stalls of the Wednesday market that can be paid for.
    final market = ref.watch(
      gameProvider.select((m) => MarketRules.ready(m.game!, c.now)),
    );
    final places = [
      ('Town', 'map_town', 0),
      // Town orders live at the top of Upgrades.
      ('Upgrades', 'menu_upgrade', claim.commissions),
      ('Helpers', 'portraits/portrait_wellkeeper_l1', claim.cardsReady),
      ('Build', 'menu_build', builds),
      ('Shop', 'menu_shop', market),
    ];
    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ReadableWidth.max),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: HudPill(
                key: const Key('nav'),
                radius: 24,
                edge: Palette.moonGold.withValues(alpha: 0.5),
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 3),
                child: Row(
                  children: [
                    for (final i in {0, ...shown, tab})
                      if (places[i] case (
                        final label,
                        final picture,
                        final count,
                      ))
                        Expanded(
                          child: DockButton(
                            key: home.navKeys[i],
                            label: label,
                            count: count,
                            selected: i == tab,
                            onTap: () {
                              home.select(null);
                              c.setTab(i);
                            },
                            picture: IslandPic(picture, height: 40),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A round button floating at the map's edge (1.9): Games, Friends,
/// Islands. A flat icon in a 44 dp disc, with a short name under it.
class RoundButton extends StatefulWidget {
  const RoundButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.count = 0,
    this.say,
    this.film = false,
  });

  final String label;

  /// What a screen reader says instead of [label].
  final String? say;

  /// A small film sign: an ad is behind it.
  final bool film;
  final Widget icon;
  final int count;
  final VoidCallback onTap;

  static const double size = 44;

  @override
  State<RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends State<RoundButton> {
  bool _down = false;

  void _press(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  Widget _film(Widget disc) => !widget.film
      ? disc
      : Stack(
          clipBehavior: Clip.none,
          children: [
            disc,
            const Positioned(
              right: -5,
              bottom: -2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF2F2468),
                ),
                child: Icon(
                  Icons.play_circle_fill_rounded,
                  size: 20,
                  color: Color(0xFF7FE0B0),
                ),
              ),
            ),
          ],
        );

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.2,
    child: Semantics(
      button: true,
      label: widget.count == 0
          ? widget.say ?? tr(widget.label)
          : tr('{0}, {1} ready', [
              widget.say ?? tr(widget.label),
              widget.count,
            ]),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(true),
        onTapCancel: () => _press(false),
        onTap: () {
          _press(false);
          widget.onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints.tightFor(width: 76),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: _down ? 0.88 : 1,
                duration: const Duration(milliseconds: 90),
                child: CountBadge(
                  count: widget.count,
                  child: _film(
                    Container(
                      width: RoundButton.size,
                      height: RoundButton.size,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xF24B3C92), Color(0xF22F2468)],
                        ),
                        border: Border.all(
                          color: Palette.moonGold.withValues(alpha: 0.7),
                          width: 1.5,
                        ),
                        boxShadow: const [
                          BoxShadow(color: Color(0x66000010), blurRadius: 8),
                        ],
                      ),
                      child: widget.icon,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              // On a dark pill: read over grass, roofs and clouds alike.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                decoration: BoxDecoration(
                  color: const Color(0xD92F2468),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Txt(
                  widget.label,
                  maxLines: 1,
                  style: baloo(14, weight: 700, height: 1.25),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The games icon: a joystick with a star on top.
class StarJoystick extends StatelessWidget {
  const StarJoystick({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _JoystickPainter());
}

class _JoystickPainter extends CustomPainter {
  const _JoystickPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 28;
    final cream = Paint()..color = const Color(0xFFFFF4D6);
    canvas
      ..drawRRect(
        RRect.fromLTRBAndCorners(
          3 * u,
          19 * u,
          25 * u,
          26 * u,
          topLeft: Radius.circular(5 * u),
          topRight: Radius.circular(5 * u),
          bottomLeft: Radius.circular(2.5 * u),
          bottomRight: Radius.circular(2.5 * u),
        ),
        cream,
      )
      ..drawRRect(
        RRect.fromLTRBR(12.6 * u, 11 * u, 15.4 * u, 20 * u, Radius.zero),
        cream,
      );
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final r = (i.isEven ? 8.2 : 4.1) * u;
      final p = Offset(14 * u + math.cos(a) * r, 8.6 * u + math.sin(a) * r);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    final gold = Paint()..color = Palette.moonGold;
    canvas
      ..drawPath(star, gold)
      ..drawPath(
        star,
        gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * u
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(_JoystickPainter old) => false;
}
