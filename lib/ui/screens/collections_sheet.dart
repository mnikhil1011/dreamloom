import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../config/collections.dart';
import '../../game/engine/engine.dart';
import '../widgets/common.dart';
import '../../ui/widgets/txt.dart';

/// A colour per dream set, for the orbs.
Color setColor(int i) => const [
  Color(0xFFFFC9A8),
  Color(0xFF8FF0D0),
  Color(0xFF9FD8FF),
  Color(0xFF6A7CFF),
  Color(0xFFFFB3D9),
  Color(0xFFF6C75A),
  Color(0xFFFFD98A),
  Color(0xFF7FE3F0),
  Color(0xFFD9B8FF),
][i % 9];

/// The 9 sets of 6 rare dreams: found ones glow, the rest are silhouettes.
/// Shows each set's bonus and how close the next find is.
class CollectionsSheet extends ConsumerWidget {
  const CollectionsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final found = RareDreams.found(g);
    final total = Collections.allDreams.length;
    final luck = g.rareNextAt <= 0
        ? 0.0
        : (g.rareMeter / g.rareNextAt).clamp(0.0, 1.0);
    final sets = Collections.sets;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SheetTitle('Rare dreams', help: 'rare_dreams'),
        Flexible(
          child: ListView.builder(
            key: const Key('collections-list'),
            shrinkWrap: true,
            itemCount: sets.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Txt(
                        tr('{0} of {1} rare dreams found', [found, total]),
                        key: const Key('collections-summary'),
                        style: baloo(14, weight: 700),
                      ),
                      const SizedBox(height: 4),
                      SoftBar(value: found / total),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome_rounded,
                            size: 16,
                            color: Palette.windowGlow,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Txt(
                              'Dream luck: the next find comes as your looms spin.',
                              style: baloo(14, color: Palette.textDim),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SoftBar(
                        key: const Key('dream-luck'),
                        value: luck,
                        color: Palette.aurora[2],
                      ),
                    ],
                  ),
                );
              }
              final k = i - 1;
              return Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 10),
                child: _SetCard(index: k),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SetCard extends ConsumerWidget {
  const _SetCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(gameProvider.select((m) => m.game!));
    final set = Collections.sets[index];
    final color = setColor(index);
    final n = RareDreams.foundIn(g, set);
    final complete = RareDreams.setComplete(g, set);
    return GlowCard(
      key: Key('set-${set.id}'),
      glow: complete ? color : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Txt(set.name, style: baloo(16, weight: 800))),
              Txt(
                '$n/${set.dreams.length}',
                style: baloo(14, weight: 700, color: color),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SoftBar(value: n / set.dreams.length, color: color, height: 4),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) {
              // Large text gets wider tiles, so names keep to a few lines.
              final text = MediaQuery.textScalerOf(context).scale(1);
              final cols = box.maxWidth < 280 * math.max(1, text) ? 2 : 3;
              final w = (box.maxWidth - (cols - 1) * 6) / cols;
              return Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final d in set.dreams)
                    SizedBox(
                      width: w,
                      child: _DreamTile(
                        dream: d,
                        found: g.collection.contains(d.id),
                        color: color,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                complete ? Icons.verified_rounded : Icons.lock_outline_rounded,
                size: 16,
                color: complete ? color : Palette.textDim,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Txt(
                  set.late && !RareDreams.lateOpen(g)
                      ? 'Its dreams come once the first six sets are complete.'
                      : complete
                      ? tr('Set bonus: {0}', [set.bonusText])
                      : tr('Complete the set: {0}', [set.bonusText]),
                  key: Key('set-bonus-${set.id}'),
                  style: baloo(
                    14,
                    weight: complete ? 700 : 500,
                    color: complete ? color : Palette.textDim,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DreamTile extends StatelessWidget {
  const _DreamTile({
    required this.dream,
    required this.found,
    required this.color,
  });

  final RareDream dream;
  final bool found;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: trn(found ? dream.name : 'Undiscovered dream'),
    child: Column(
      key: Key('dream-${dream.id}${found ? '' : '-unfound'}'),
      children: [
        DreamOrb(color: color, found: found, seed: dream.id.hashCode),
        const SizedBox(height: 3),
        Txt(
          found ? dream.name : '? ? ?',
          textAlign: TextAlign.center,
          style: baloo(
            11,
            weight: found ? 700 : 500,
            color: found ? Palette.text : Palette.textDim,
          ),
        ),
      ],
    ),
  );
}

/// A glowing dream bubble, or a dark silhouette when not found yet.
class DreamOrb extends StatelessWidget {
  const DreamOrb({
    super.key,
    required this.color,
    required this.found,
    this.size = 44,
    this.seed = 0,
  });

  final Color color;
  final bool found;
  final double size;
  final int seed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _OrbPainter(color, found, seed)),
  );
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.color, this.found, this.seed);

  final Color color;
  final bool found;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    if (!found) {
      canvas.drawCircle(c, r * 0.92, Paint()..color = const Color(0xFF15123A));
      canvas.drawCircle(
        c,
        r * 0.92,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x55F4F1FF),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '?',
          style: baloo(r, weight: 800, color: const Color(0x66F4F1FF)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
      return;
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.6), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r * 0.7,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [Colors.white, color, color.withValues(alpha: 0.7)],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.7)),
    );
    // A few sparkles, placed from the dream's id so each orb differs.
    final rng = math.Random(seed);
    final sparkle = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (var k = 0; k < 3; k++) {
      final a = rng.nextDouble() * math.pi * 2;
      final d = r * (0.25 + rng.nextDouble() * 0.35);
      canvas.drawCircle(
        c + Offset(math.cos(a) * d, math.sin(a) * d),
        1 + rng.nextDouble() * 1.5,
        sparkle,
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.color != color || old.found != found || old.seed != seed;
}
