import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'bounce.dart';
import 'bubble.dart';
import 'txt.dart';

/// Lays cards side by side, two or more to a row when they fit, all of a
/// row as high as its highest.
class TileGrid extends StatelessWidget {
  const TileGrid({
    super.key,
    required this.children,
    this.tile = 150,
    this.most = 4,
  });

  final List<Widget> children;

  /// The least width of a card, at the normal text size.
  final double tile;

  /// At most so many side by side.
  final int most;

  static const double gap = 8;

  @override
  Widget build(BuildContext context) {
    final text = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, box) {
        final least = tile * (text > 1 ? text : 1);
        final n = ((box.maxWidth + gap) / (least + gap)).floor().clamp(1, most);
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
          Color.lerp(cardColors(accent).$1, accent, lit ? 0.10 : 0)!,
          cardColors(accent).$2,
        ],
      ),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: lit
            ? accent.withValues(alpha: 0.95)
            : Color.lerp(accent, Colors.white, 0.45)!.withValues(alpha: 0.30),
        width: lit ? 2 : 1.2,
      ),
      // Lies on the page like a real card.
      boxShadow: [
        const BoxShadow(
          color: Color(0x401A1040),
          blurRadius: 6,
          offset: Offset(0, 3),
        ),
        if (lit)
          BoxShadow(color: accent.withValues(alpha: 0.28), blurRadius: 12),
      ],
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

/// One thing of the town as a card (1.6.2): a big picture that opens it,
/// its name, a few words, and one button. Everything else is a tap away.
class PicTile extends StatelessWidget {
  const PicTile({
    super.key,
    required this.picture,
    required this.name,
    this.tapKey,
    this.onTap,
    this.line,
    this.lineKey,
    this.lineColor = Palette.textDim,
    this.tag,
    this.tagKey,
    this.corner,
    this.extra = const [],
    this.button,
    this.accent = Palette.moonGold,
    this.lit = false,
    this.height = 82,
  });

  final Widget picture;
  final String name;
  final Key? tapKey;
  final VoidCallback? onTap;

  /// A few words under the name.
  final String? line;
  final Key? lineKey;
  final Color lineColor;

  /// "Lv 12", on the picture's left corner.
  final String? tag;
  final Key? tagKey;

  /// A small button in the right corner.
  final Widget? corner;
  final List<Widget> extra;
  final Widget? button;
  final Color accent;
  final bool lit;

  /// The picture's room.
  final double height;

  @override
  Widget build(BuildContext context) {
    final face = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: height + 6,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // A pool of the card's own light to stand in.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, 0.25),
                      radius: 0.75,
                      colors: [
                        accent.withValues(alpha: 0.42),
                        accent.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              picture,
            ],
          ),
        ),
        const SizedBox(height: 4),
        Txt(
          name,
          textAlign: TextAlign.center,
          style: baloo(15, weight: 800, height: 1.12),
        ),
        if (line != null)
          Txt(
            line!,
            key: lineKey,
            textAlign: TextAlign.center,
            style: baloo(14, weight: 600, color: lineColor, height: 1.2),
          ),
        ...extra,
      ],
    );
    return TileCard(
      accent: accent,
      lit: lit,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (onTap == null)
                KeyedSubtree(key: tapKey, child: face)
              else
                Semantics(
                  container: true,
                  button: true,
                  child: Bounce(key: tapKey, onTap: onTap, child: face),
                ),
              const Spacer(),
              if (button != null) ...[
                const SizedBox(height: 8),
                Center(child: button),
              ],
            ],
          ),
          if (tag != null)
            Positioned(
              left: 0,
              top: 0,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xD92F2468),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: accent.withValues(alpha: 0.6)),
                  ),
                  child: Txt(
                    tag!,
                    key: tagKey,
                    style: baloo(14, weight: 800, height: 1.4),
                  ),
                ),
              ),
            ),
          if (corner != null) Positioned(right: 0, top: 0, child: corner!),
        ],
      ),
    );
  }
}

/// A heading between groups of tiles.
class TileHeading extends StatelessWidget {
  const TileHeading(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 10, 0, 4),
    child: Row(
      children: [
        Expanded(
          child: Row(
            children: [
              // A bead of honey before the words.
              Container(
                width: 6,
                height: 18,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: Palette.moonGold,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Flexible(child: Txt(title, style: baloo(19, weight: 800))),
            ],
          ),
        ),
        if (trailing != null)
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              widthFactor: 1,
              heightFactor: 1,
              child: FittedBox(fit: BoxFit.scaleDown, child: trailing),
            ),
          ),
      ],
    ),
  );
}

/// Something to do, on one line: its picture in a ring that fills, a few
/// words, what it pays, and the button.
class QuestCard extends StatelessWidget {
  const QuestCard({
    super.key,
    required this.picture,
    required this.title,
    required this.value,
    this.line,
    this.reward,
    this.trailing,
    this.accent = Palette.moonGold,
    this.lit = false,
    this.dim = false,
  });

  final Widget picture;
  final String title;
  final String? line;

  /// How far, 0 to 1.
  final double value;
  final Widget? reward;
  final Widget? trailing;
  final Color accent;
  final bool lit;
  final bool dim;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: dim ? 0.6 : 1,
    child: TileCard(
      accent: accent,
      lit: lit,
      padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 60,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Medal(color: accent, size: 56, child: const SizedBox.shrink()),
                SizedBox.square(
                  dimension: 56,
                  child: CircularProgressIndicator(
                    value: value.isFinite ? value.clamp(0.0, 1.0) : 0,
                    strokeWidth: 5,
                    strokeCap: StrokeCap.round,
                    color: accent,
                    backgroundColor: const Color(0x33F4F1FF),
                  ),
                ),
                SizedBox.square(
                  dimension: 38,
                  child: FittedBox(child: picture),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Txt(title, style: baloo(15, weight: 700, height: 1.15)),
                if (line != null)
                  Txt(
                    line!,
                    style: baloo(14, color: Palette.textDim, height: 1.2),
                  ),
                if (reward != null) ...[const SizedBox(height: 4), reward!],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    ),
  );
}

/// The tick on something collected.
class DoneTick extends StatelessWidget {
  const DoneTick({super.key});

  @override
  Widget build(BuildContext context) =>
      const Icon(Icons.check_circle_rounded, color: Palette.moonGold, size: 30);
}

/// Large words in a narrow place grow only this far: beyond it they would
/// break in the middle.
class ShortWords extends StatelessWidget {
  const ShortWords({super.key, required this.child, this.max = 1.4});

  final Widget child;
  final double max;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.withClampedTextScaling(maxScaleFactor: max, child: child);
}
