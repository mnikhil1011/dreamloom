import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'bubble.dart';
import 'txt.dart';

/// Lays cards side by side, two or more to a row when they fit, all of a
/// row as high as its highest.
class TileGrid extends StatelessWidget {
  const TileGrid({super.key, required this.children, this.tile = 150});

  final List<Widget> children;

  /// The least width of a card, at the normal text size.
  final double tile;

  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    final text = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, box) {
        final least = tile * (text > 1 ? text : 1);
        final n = ((box.maxWidth + gap) / (least + gap)).floor().clamp(1, 4);
        return Column(
          children: [
            for (var i = 0; i < children.length; i += n)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: gap / 2),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var k = i; k < i + n; k++) ...[
                        if (k > i) const SizedBox(width: gap),
                        Expanded(
                          child: k < children.length
                              ? children[k]
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The card everything in a grid lies on.
class TileCard extends StatelessWidget {
  const TileCard({
    super.key,
    required this.child,
    this.accent = Palette.moonGold,
    this.lit = false,
    this.padding = const EdgeInsets.all(10),
  });

  final Widget child;
  final Color accent;

  /// Something can be done here now: a bright edge.
  final bool lit;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(Palette.cardHigh, accent, lit ? 0.26 : 0.10)!,
          Palette.cardHigh.withValues(alpha: 0.75),
        ],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: accent.withValues(alpha: lit ? 0.9 : 0.25),
        width: lit ? 1.6 : 1,
      ),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// A picture on a soft disc of light.
class Medal extends StatelessWidget {
  const Medal({
    super.key,
    required this.child,
    this.color = Palette.moonGold,
    this.size = 44,
  });

  final Widget child;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(
        colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0.12)],
      ),
      border: Border.all(color: color.withValues(alpha: 0.7), width: 1.2),
    ),
    child: child,
  );
}

/// One upgrade as a card: a picture, what it is now, what it becomes, and
/// the price. What it does in words is one tap away, on the picture.
class UpgradeTile extends StatelessWidget {
  const UpgradeTile({
    super.key,
    required this.picture,
    required this.accent,
    required this.name,
    required this.what,
    required this.now,
    required this.next,
    required this.buy,
    this.level,
    this.lit = false,
  });

  final Widget picture;
  final Color accent;
  final String name;

  /// Null for what is bought once.
  final int? level;
  final String what;
  final String now;
  final String? next;
  final Widget buy;
  final bool lit;

  @override
  Widget build(BuildContext context) => TileCard(
    accent: accent,
    lit: lit,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Builder(
          builder: (context) => Semantics(
            button: true,
            hint: tr(what),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => unawaited(
                showBubble<void>(
                  context,
                  at: globalRect(context),
                  builder: (_) => BubbleHead(
                    picture: Medal(color: accent, size: 60, child: picture),
                    title: tr(name),
                    line: what,
                    color: Palette.text,
                  ),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Medal(color: accent, child: picture),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Txt(name, style: baloo(15, weight: 800, height: 1.1)),
                          if (level != null)
                            Txt(
                              tr('Lv\u00A0{0}', [level]),
                              style: baloo(
                                14,
                                weight: 700,
                                color: Palette.textDim,
                                height: 1.15,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Spacer(),
        Txt(
          now,
          textAlign: TextAlign.center,
          style: baloo(
            14,
            weight: 600,
            color: next == null ? accent : Palette.textDim,
            height: 1.15,
          ),
        ),
        if (next != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.arrow_upward_rounded, size: 15, color: accent),
              const SizedBox(width: 2),
              Flexible(
                child: Txt(
                  next!,
                  textAlign: TextAlign.center,
                  style: baloo(15, weight: 800, color: accent, height: 1.2),
                ),
              ),
            ],
          ),
        const SizedBox(height: 6),
        Center(child: buy),
      ],
    ),
  );
}
