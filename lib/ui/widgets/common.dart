import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import 'ui_zoom.dart';

/// An SVG from assets/svg/. An unknown name (a loom added to the config
/// before its art) shows a generic sparkle instead of failing.
class GameIcon extends StatelessWidget {
  const GameIcon(this.name, {super.key, this.size = 24, this.semantics});

  final String name;
  final double size;
  final String? semantics;

  /// What shows when the SVG can't be loaded.
  static Widget fallback(double size) => Icon(
    Icons.auto_awesome_rounded,
    key: const Key('icon-fallback'),
    size: size * 0.8,
    color: Palette.windowGlow,
  );

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: name.isEmpty
        ? fallback(size)
        : SvgPicture.asset(
            'assets/svg/$name.svg',
            width: size,
            height: size,
            semanticsLabel: semantics,
            excludeFromSemantics: semantics == null,
            errorBuilder: (context, error, stack) => fallback(size),
          ),
  );
}

/// A game icon inside a line of text, e.g. a price of "50 [star]". Use
/// it for stars and shards: the font has no star or sparkle glyph.
WidgetSpan iconSpan(String name, {double size = 15}) => WidgetSpan(
  alignment: PlaceholderAlignment.middle,
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 1),
    child: GameIcon(name, size: size),
  ),
);

/// The sleepy helper portrait, its nightcap tinted per loom.
class HelperPortrait extends StatelessWidget {
  const HelperPortrait({
    super.key,
    required this.color,
    this.size = 48,
    this.golden = false,
  });

  final Color color;
  final double size;

  /// Golden nightcaps from the invite ladder.
  final bool golden;

  static String? _template;

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final cap = golden ? Palette.moonGold : color;
    final cached = _template;
    if (cached != null) {
      return SvgPicture.string(
        cached.replaceAll('#CAPCOL', _hex(cap)),
        width: size,
        height: size,
      );
    }
    return FutureBuilder<String>(
      future: DefaultAssetBundle.of(context)
          .loadString('assets/svg/helper.svg'),
      builder: (context, snap) {
        final text = snap.data;
        if (text == null) return SizedBox.square(dimension: size);
        _template = text;
        return SvgPicture.string(
          text.replaceAll('#CAPCOL', _hex(cap)),
          width: size,
          height: size,
        );
      },
    );
  }
}

/// A rounded card with a soft glow, the base of every panel.
class GlowCard extends StatelessWidget {
  const GlowCard({
    super.key,
    required this.child,
    this.color = Palette.card,
    this.glow,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final Color color;
  final Color? glow;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        if (glow != null)
          BoxShadow(color: glow!.withValues(alpha: 0.35), blurRadius: 14),
      ],
    ),
    child: child,
  );
}

/// A button that pops slightly when tapped and glows when enabled.
class PopButton extends StatefulWidget {
  const PopButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.color = Palette.moonGold,
    this.semanticLabel,
    this.minWidth = 88,
    this.maxWidth = 128,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Color color;
  final String? semanticLabel;
  final double minWidth;
  final double maxWidth;

  @override
  State<PopButton> createState() => _PopButtonState();
}

class _PopButtonState extends State<PopButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
    lowerBound: 0.92,
    upperBound: 1,
    value: 1,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _tap() {
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      _c.reverse().then((_) => _c.forward());
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: ScaleTransition(
        scale: _c,
        child: GestureDetector(
          onTap: enabled ? _tap : null,
          child: AnimatedContainer(
            duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            // The width is capped so a long price or a big font shrinks
            // the label instead of squeezing the rest of the row.
            constraints: BoxConstraints(
              minWidth: widget.minWidth,
              maxWidth: widget.maxWidth < widget.minWidth
                  ? widget.minWidth
                  : widget.maxWidth,
              minHeight: 44,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: enabled ? widget.color : Palette.cardHigh,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                if (enabled)
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.45),
                    blurRadius: 12,
                  ),
              ],
            ),
            child: DefaultTextStyle(
              style: baloo(
                14,
                weight: 700,
                color: enabled ? Palette.skyTop : Palette.textDim,
              ),
              textAlign: TextAlign.center,
              // Long prices shrink rather than overflow at large fonts.
              child: Center(
                widthFactor: 1,
                child: FittedBox(fit: BoxFit.scaleDown, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lays [child] out at full width and, if it is taller than
/// [maxFraction] of the screen (big fonts on a small or landscape
/// window), shrinks it to fit rather than pushing the rest off screen.
class ShrinkToFit extends StatelessWidget {
  const ShrinkToFit({super.key, required this.child, this.maxFraction = 0.3});

  final Widget child;
  final double maxFraction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * maxFraction,
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(width: box.maxWidth, child: child),
      ),
    ),
  );
}

/// Keeps [child] at a readable width on tablets and landscape windows
/// (large screens ignore the portrait lock), centred at the top.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child});

  /// Wide enough for every card on a phone, narrow enough that bars and
  /// rows don't stretch across a tablet.
  static const double max = 720;

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: max),
      child: child,
    ),
  );
}

/// A thin rounded progress bar.
class SoftBar extends StatelessWidget {
  const SoftBar({
    super.key,
    required this.value,
    this.color = Palette.moonGold,
    this.height = 6,
  });

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0x33FFFFFF)),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value.isFinite ? value.clamp(0.0, 1.0) : 0,
            child: ColoredBox(color: color),
          ),
        ],
      ),
    ),
  );
}

/// An amount that counts up smoothly over 0.3 s when it changes.
class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.fit = false,
  });

  final double value;
  final String Function(double) format;
  final TextStyle? style;

  /// Shrink to fit the width instead of ending in "...".
  final bool fit;

  Widget _text(double v) {
    final text = Text(
      format(v),
      style: style,
      maxLines: 1,
      overflow: fit ? null : TextOverflow.ellipsis,
    );
    return fit
        ? FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: text,
          )
        : text;
  }

  @override
  Widget build(BuildContext context) {
    // With "remove animations" the number simply changes: no tween, and no
    // ticker running on every game tick.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return _text(value);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: const Duration(milliseconds: 300),
      builder: (context, v, _) => _text(v),
    );
  }
}

/// Title row used at the top of sheets and dialogs.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.title, {super.key, this.onClose});

  final String title;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      IconButton(
        tooltip: 'Close',
        onPressed: onClose ?? () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.close_rounded, color: Palette.text),
      ),
    ],
  );
}

/// Opens a rounded bottom sheet that scrolls with large fonts.
Future<T?> showGameSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      // Tablets zoom the sheet like the screen behind it.
      builder: (_) => UiZoom(
        child: Builder(
          builder: (context) => SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.85,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
                child: builder(context),
              ),
            ),
          ),
        ),
      ),
    );

/// A chip's close button: a small X centred in a 48 dp tap target.
class CloseX extends StatelessWidget {
  const CloseX({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Close',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox.expand(
        key: Key('chip-close'),
        child: Icon(Icons.close_rounded, size: 15, color: Palette.textDim),
      ),
    ),
  );
}
