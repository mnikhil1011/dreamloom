import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../config/bedtime.dart';
import '../../config/roster.dart';
import '../../game/model/bedtime_state.dart';
import '../../game/model/game_state.dart';
import '../build/builder_look.dart';
import '../islands/island_art.dart';
import '../widgets/txt.dart';

/// The colours of a dream: its sky from top to bottom, and its light.
(List<Color>, Color) dreamColors(BuildGroup g) => switch (g) {
  BuildGroup.homes => (
    const [Color(0xFF43276F), Color(0xFFB65A8E), Color(0xFFFFB38A)],
    const Color(0xFFFFD9A8),
  ),
  BuildGroup.gather => (
    const [Color(0xFF17265F), Color(0xFF2F6FA8), Color(0xFF8FE0E6)],
    const Color(0xFFC9F4FF),
  ),
  BuildGroup.weave => (
    const [Color(0xFF2F2468), Color(0xFF7A4DB8), Color(0xFFF2A3D8)],
    const Color(0xFFFFD3F0),
  ),
  BuildGroup.deliver => (
    const [Color(0xFF123F5C), Color(0xFF2E8C96), Color(0xFFB7F0C8)],
    const Color(0xFFE2FFD9),
  ),
  BuildGroup.fun => (
    const [Color(0xFF3C1F66), Color(0xFFA8447F), Color(0xFFFFC76B)],
    const Color(0xFFFFE9A8),
  ),
  BuildGroup.helpers => (
    const [Color(0xFF1F2F63), Color(0xFF5B62B5), Color(0xFFC5B4F5)],
    const Color(0xFFE8E0FF),
  ),
};

/// A Dream Postcard: the town as it was dreamt last night. Drawn at one
/// size and scaled, so the one that is shared looks like the one on screen.
class PostcardView extends StatelessWidget {
  const PostcardView({
    super.key,
    required this.card,
    required this.g,
    this.mini = false,
  });

  final Postcard card;
  final GameState g;

  /// The picture alone, for the album.
  final bool mini;

  static const Size size = Size(300, 380);
  static const Size miniSize = Size(300, 270);

  @override
  Widget build(BuildContext context) {
    final (sky, light) = dreamColors(card.dream);
    final (name, line) = Bedtime.dreams[card.dream]!;
    final box = mini ? miniSize : size;
    final edge = card.framed ? Palette.moonGold : const Color(0xFFFFF6E6);
    // The biggest in the middle, a little lower.
    final places = card.places;
    Widget place(int i, double height) => i < places.length
        ? IslandPic(buildingPicture(g, places[i]), height: height)
        : const SizedBox.shrink();
    return MediaQuery.withNoTextScaling(
      child: FittedBox(
        child: SizedBox.fromSize(
          size: box,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: edge,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: sky,
                              ),
                            ),
                          ),
                          CustomPaint(
                            painter: _DreamSky(card.day, light, sky[1]),
                          ),
                          Align(
                            alignment: const Alignment(-1.02, 0.55),
                            child: place(1, 108),
                          ),
                          Align(
                            alignment: const Alignment(1.02, 0.55),
                            child: place(2, 108),
                          ),
                          Align(
                            alignment: const Alignment(0, 0.86),
                            child: place(0, 152),
                          ),
                          const Align(
                            alignment: Alignment(0.82, -0.86),
                            child: IslandPic('luma/luma_happy', height: 64),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!mini) ...[
                    const SizedBox(height: 6),
                    Txt(
                      name,
                      style: baloo(20, weight: 800, color: Palette.skyTop),
                    ),
                    Txt(
                      line,
                      textAlign: TextAlign.center,
                      style: baloo(14, weight: 700, color: Palette.skyTop),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.nightlight_round,
                          size: 16,
                          color: Palette.skyTop,
                        ),
                        const SizedBox(width: 4),
                        Txt(
                          tr('Dreamloom, Town Level {0}', [card.town]),
                          style: baloo(14, weight: 800, color: Palette.skyTop),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Moon, stars, clouds and the hill the town stands on; other stars every
/// morning.
class _DreamSky extends CustomPainter {
  const _DreamSky(this.seed, this.light, this.hill);

  final int seed;
  final Color light;
  final Color hill;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final p = Paint();
    for (var i = 0; i < 34; i++) {
      p.color = Colors.white.withValues(alpha: 0.35 + rng.nextDouble() * 0.6);
      canvas.drawCircle(
        Offset(
          rng.nextDouble() * size.width,
          rng.nextDouble() * size.height * 0.55,
        ),
        0.7 + rng.nextDouble() * 1.4,
        p,
      );
    }
    final moon = Offset(size.width * 0.24, size.height * 0.22);
    canvas
      ..drawCircle(
        moon,
        52,
        Paint()
          ..color = light.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      )
      ..drawCircle(moon, 32, Paint()..color = light);
    for (var i = 0; i < 3; i++) {
      final at = Offset(
        size.width * (0.15 + 0.35 * i + rng.nextDouble() * 0.1),
        size.height * (0.36 + rng.nextDouble() * 0.1),
      );
      p.color = Colors.white.withValues(alpha: 0.28);
      for (final (dx, r) in const [(-22.0, 11.0), (0.0, 17.0), (22.0, 12.0)]) {
        canvas.drawCircle(at + Offset(dx, 0), r, p);
      }
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, size.height * 1.08),
        width: size.width * 1.5,
        height: size.height * 0.56,
      ),
      Paint()..color = Color.lerp(hill, const Color(0xFF1B1440), 0.45)!,
    );
  }

  @override
  bool shouldRepaint(_DreamSky old) =>
      old.seed != seed || old.light != light || old.hill != hill;
}
