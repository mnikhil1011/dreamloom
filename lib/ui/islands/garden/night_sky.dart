import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/game_controller.dart';
import '../../../app/theme.dart';
import '../../../config/stargarden.dart';
import '../../../game/engine/stargarden.dart';
import '../../../game/model/garden_state.dart';
import '../../widgets/txt.dart';
import '../island_art.dart';
import '../island_parts.dart';
import 'garden_parts.dart';

/// What a constellation gives once it shines.
String giftText(int c) {
  final gift = Stargarden.giftFor(c);
  final n = (Stargarden.giftOf(gift) * 100).round();
  return switch (gift) {
    SkyGift.town => tr('The town earns {0}% more', [n]),
    SkyGift.sea => tr('The reef glows {0}% more', [n]),
    SkyGift.garden => tr('Harvests give {0}% more stardust', [n]),
    SkyGift.grow => tr('Stars grow {0}% faster', [n]),
  };
}

/// The constellations: three to work on, and the ones that shine already.
class NightSkySheet extends ConsumerWidget {
  const NightSkySheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(gameProvider.select((m) => GardenRules.of(m.game!)));
    final open = GardenRules.openSky(s);
    final done = [
      for (var c = 0; c < Stargarden.sky.length; c++)
        if (GardenRules.finished(s, c)) c,
    ];
    return IslandSheet(
      id: 'sky',
      title: 'The night sky',
      help: 'constellations',
      children: [
        Txt(
          tr(
            'Place harvested stars. Each finished constellation lifts every '
            'place by {0}%, and has a gift of its own.',
            [(Stargarden.skyStep * 100).round()],
          ),
          style: baloo(14, color: Palette.textDim),
        ),
        for (final c in open) _SkyCard(index: c, state: s),
        if (done.isNotEmpty) ...[
          IslandHeading(
            tr('Shining: {0} of {1}', [done.length, Stargarden.sky.length]),
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, box) {
              final n = (box.maxWidth / 104).floor().clamp(2, 8);
              final w = (box.maxWidth - 8 * (n - 1)) / n - 0.01;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in done)
                    SizedBox(
                      width: w,
                      child: Column(
                        children: [
                          SkyDrawing(index: c, state: s, size: w),
                          Txt(
                            Stargarden.sky[c].name,
                            textAlign: TextAlign.center,
                            style: baloo(14, weight: 700, height: 1.1),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}

class _SkyCard extends ConsumerWidget {
  const _SkyCard({required this.index, required this.state});

  final int index;
  final GardenState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final def = Stargarden.sky[index];
    final wants = Stargarden.wants[index];
    final needs = <int, int>{};
    var can = 0;
    final hand = {...state.stars};
    for (var p = 0; p < wants.length; p++) {
      if (GardenRules.isPlaced(state, index, p)) continue;
      final k = wants[p];
      if ((hand[k] ?? 0) > 0) {
        hand[k] = hand[k]! - 1;
        can++;
      }
      needs[k] = (needs[k] ?? 0) + 1;
    }
    return Container(
      key: Key('sky-$index'),
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Palette.cardHigh,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: can > 0 ? Palette.moonGold : const Color(0x33FFFFFF),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Txt(def.name, style: baloo(17, weight: 800)),
          Txt(
            giftText(index),
            style: baloo(14, weight: 700, color: gardenPink),
          ),
          const SizedBox(height: 6),
          Center(
            child: LayoutBuilder(
              builder: (_, box) => SkyDrawing(
                index: index,
                state: state,
                size: box.maxWidth.clamp(80, 240),
              ),
            ),
          ),
          const SizedBox(height: 6),
          StarWrap(
            children: [
              for (final e in needs.entries)
                StarTile(
                  kind: e.key,
                  known: state.known.contains(e.key),
                  dim: state.starsOf(e.key) == 0,
                  mark: state.starsOf(e.key) > 0,
                  label:
                      '${math.min(state.starsOf(e.key), e.value)}/${e.value}',
                  say: state.known.contains(e.key)
                      ? tr('{0}: {1} of {2}', [
                          tr(Stargarden.nameOf(e.key)),
                          state.starsOf(e.key),
                          e.value,
                        ])
                      : tr('A star not found yet'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          WideButton(
            key: Key('sky-place-$index'),
            color: Palette.moonGold,
            text: can == 0
                ? 'Harvest these stars first'
                : can == 1
                ? 'Place 1 star'
                : tr('Place {0} stars', [can]),
            onPressed: can == 0
                ? null
                : () => ref.read(gameProvider.notifier).placeStars(index),
          ),
        ],
      ),
    );
  }
}

/// A constellation: its lines, the stars in place, and where the rest go.
class SkyDrawing extends StatelessWidget {
  const SkyDrawing({
    super.key,
    required this.index,
    required this.state,
    required this.size,
  });

  final int index;
  final GardenState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    final def = Stargarden.sky[index];
    final star = size * 0.17;
    return Semantics(
      label: tr(def.name),
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _LinesPainter(index, state)),
            ),
            for (final (p, (x, y)) in def.points.indexed)
              if (GardenRules.isPlaced(state, index, p))
                Positioned(
                  left: x / 100 * size - star / 2,
                  top: y / 100 * size - star / 2,
                  width: star,
                  height: star,
                  child: IslandPic(
                    starPic(Stargarden.wants[index][p]),
                    height: star,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _LinesPainter extends CustomPainter {
  _LinesPainter(this.index, this.state);
  final int index;
  final GardenState state;

  @override
  void paint(Canvas canvas, Size size) {
    final def = Stargarden.sky[index];
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      Paint()..color = const Color(0xFF17123F),
    );
    Offset at(int p) => Offset(
      def.points[p].$1 / 100 * size.width,
      def.points[p].$2 / 100 * size.height,
    );
    for (final (a, b) in def.lines) {
      final lit =
          GardenRules.isPlaced(state, index, a) &&
          GardenRules.isPlaced(state, index, b);
      canvas.drawLine(
        at(a),
        at(b),
        Paint()
          ..color = lit ? const Color(0xE6FFE3A0) : const Color(0x44FFFFFF)
          ..strokeWidth = lit ? 2.5 : 1.5,
      );
    }
    for (var p = 0; p < def.points.length; p++) {
      if (GardenRules.isPlaced(state, index, p)) continue;
      canvas
        ..drawCircle(
          at(p),
          size.width * 0.045,
          Paint()..color = const Color(0xFF17123F),
        )
        ..drawCircle(
          at(p),
          size.width * 0.045,
          Paint()
            ..color = const Color(0x99FFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
    }
  }

  @override
  bool shouldRepaint(_LinesPainter old) =>
      old.index != index || old.state != state;
}
