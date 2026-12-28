import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../shop/short_sheet.dart';
import '../../app/game_controller.dart';
import '../../app/theme.dart';
import '../../services/audio_service.dart';
import '../guide/how_things_work.dart' show HowToButton;
import '../../game/model/game_state.dart';
import '../../game/engine/light.dart';
import '../home/calm.dart';
import '../home/resources.dart';
import '../islands/island_art.dart';
import '../islands/scene/scene_data.g.dart';
import 'ui_zoom.dart';
import '../../ui/widgets/txt.dart';

/// An SVG from assets/svg/. An unknown name (a loom added to the config
/// before its art) shows a generic sparkle instead of failing.
class GameIcon extends StatelessWidget {
  const GameIcon(this.name, {super.key, this.size = 24, this.semantics});

  final String name;
  final double size;
  final String? semantics;

  /// Icons with a gradient, shown as a picture made from their SVG
  /// (tool/render_icons.js). Drawn live at 17 dp, the see-through gradient
  /// of the dreamlight icon killed the Android 11 to 17 emulators.
  static const Set<String> pictures = {'cur_dreamlight'};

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
        : pictures.contains(name)
        ? Image.asset(
            'assets/icons/$name.png',
            width: size,
            height: size,
            filterQuality: FilterQuality.medium,
            semanticLabel: semantics,
            excludeFromSemantics: semantics == null,
            errorBuilder: (context, error, stack) => fallback(size),
          )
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

/// The sleepy helper portrait (1.6.2: a 3D one), its nightcap tinted per
/// loom.
class HelperPortrait extends StatelessWidget {
  const HelperPortrait({
    super.key,
    required this.color,
    this.size = 48,
    this.golden = false,
    this.silhouette = false,
  });

  final Color color;
  final double size;

  /// Golden nightcaps from the invite ladder.
  final bool golden;

  /// Nobody met yet: only the shape.
  final bool silhouette;

  // Matrices, not blend modes: from Android 11 on (Impeller) a blended
  // picture gets a thin line in the colour all around its edge.
  static ColorFilter _tinted(Color c) => ColorFilter.matrix([
    ...[c.r, 0, 0, 0, 0],
    ...[0, c.g, 0, 0, 0],
    ...[0, 0, c.b, 0, 0],
    ...[0, 0, 0, 1, 0],
  ]);

  static ColorFilter _flat(Color c) => ColorFilter.matrix([
    ...[0, 0, 0, 0, c.r * 255],
    ...[0, 0, 0, 0, c.g * 255],
    ...[0, 0, 0, 0, c.b * 255],
    ...[0, 0, 0, 1, 0],
  ]);

  @override
  Widget build(BuildContext context) {
    // Three pictures laid over each other by their foot points.
    final unit = size / 1.36;
    Widget layer(String name, [Color? tint]) {
      final (w, h, x, y) = islandPics[name]!;
      final dpr = MediaQuery.devicePixelRatioOf(context);
      return Positioned(
        left: size / 2 - x * unit,
        top: size * 0.985 - y * unit,
        width: w * unit,
        height: h * unit,
        child: DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: ResizeImage(
                AssetImage(IslandPic.asset(name)),
                height: (h * unit * dpr).ceil().clamp(1, 400),
              ),
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
              colorFilter: silhouette
                  ? _flat(const Color(0xFF4A4488))
                  : tint == null
                  ? null
                  : _tinted(tint),
              // Without its picture a layer is just not there.
              onError: (_, _) {},
            ),
          ),
        ),
      );
    }

    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          layer('menu_face'),
          layer('menu_brim'),
          layer('menu_cap', golden ? Palette.moonGold : color),
        ],
      ),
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
    this.onLongPress,
    this.minWidth = 88,
    this.maxWidth = 128,
    this.outline = false,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Color color;
  final String? semanticLabel;

  /// Works on a disabled button too (what is this price?).
  final VoidCallback? onLongPress;
  final double minWidth;
  final double maxWidth;

  /// Only its edge, as big as a full one: the calmer of two answers.
  final bool outline;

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

  bool _down = false;

  bool get _still => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Darkens and squashes while the finger is down (1.5).
  void _press(bool down) {
    if (_down == down || !mounted) return;
    setState(() => _down = down);
    if (_still) return;
    down ? _c.reverse() : _c.forward();
  }

  void _tap() {
    _press(false);
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: trn(widget.semanticLabel),
      // The label says it all once; without one the child's text reads.
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.semanticLabel != null && enabled ? _tap : null,
      onLongPress: widget.semanticLabel != null ? widget.onLongPress : null,
      child: ScaleTransition(
        scale: _c,
        child: GestureDetector(
          onTapDown: enabled ? (_) => _press(true) : null,
          onTapCancel: () => _press(false),
          onTap: enabled ? _tap : null,
          onLongPress: widget.onLongPress,
          child: AnimatedContainer(
            duration: _still
                ? Duration.zero
                : const Duration(milliseconds: 120),
            // The width is capped so a long price or a big font shrinks
            // the label instead of squeezing the rest of the row.
            constraints: BoxConstraints(
              minWidth: widget.minWidth,
              maxWidth: widget.maxWidth < widget.minWidth
                  ? widget.minWidth
                  : widget.maxWidth,
              minHeight: 48,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: widget.minWidth == 0 ? 6 : 12,
              vertical: 6,
            ),
            // Thick like a real button: light on top, a dark edge below
            // that goes in while it is pressed.
            transform: Matrix4.translationValues(0, _down ? 3 : 0, 0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.5, 0.5, 1],
                colors: widget.outline && enabled
                    ? List.filled(
                        4,
                        _down ? Palette.cardHigh : const Color(0xFF3F3089),
                      )
                    : !enabled
                    ? const [
                        Palette.cardHigh,
                        Palette.cardHigh,
                        Palette.cardHigh,
                        Palette.cardHigh,
                      ]
                    : [
                        for (final light
                            in _down
                                ? const [-0.18, -0.18, -0.22, -0.22]
                                : const [0.32, 0.12, 0.0, -0.04])
                          Color.lerp(
                            widget.color,
                            light > 0 ? Colors.white : Colors.black,
                            light.abs(),
                          )!,
                      ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: widget.outline && enabled
                  ? Border.all(color: widget.color, width: 1.5)
                  : enabled
                  ? null
                  : Border.all(color: const Color(0x66F4F1FF)),
              boxShadow: [
                if (enabled && !widget.outline) ...[
                  BoxShadow(
                    color: Color.lerp(widget.color, Colors.black, 0.45)!,
                    offset: Offset(0, _down ? 1 : 4),
                  ),
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ],
            ),
            child: DefaultTextStyle(
              style: baloo(
                14,
                weight: 700,
                color: enabled && !widget.outline
                    ? Palette.skyTop
                    : Palette.text,
              ),
              textAlign: TextAlign.center,
              // Long prices shrink rather than overflow at large fonts.
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: FittedBox(fit: BoxFit.scaleDown, child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What a [BuyButton] can do now; each state has its own icon as well as
/// its own colour.
enum BuyState {
  /// Affordable: bright, with the price.
  ready,

  /// Affordable later: "Need 1.2K more".
  short,

  /// Something else comes first: a lock.
  locked,

  /// Nothing left to buy: a tick.
  done,
}

/// The one buy button (1.5): bright with its price when you can pay, and
/// otherwise saying in readable words what is missing.
class BuyButton extends StatelessWidget {
  const BuyButton({
    super.key,
    required this.label,
    required this.cost,
    required this.have,
    required this.format,
    required this.onBuy,
    this.lockedText,
    this.doneText = 'Max',
    this.icon = 'cur_dreamlight',
    this.color = Palette.moonGold,
    this.semanticLabel,
    this.minWidth = 96,
    this.maxWidth = 150,
  });

  /// What pressing does ("Hire", "x10"); empty shows the price alone.
  final String label;

  /// The price, or null when there is nothing left to buy.
  final double? cost;
  final double have;
  final String Function(double) format;
  final VoidCallback? onBuy;

  /// What must happen first, when that is not money.
  final String? lockedText;
  final String doneText;

  /// The currency's icon.
  final String icon;
  final Color color;
  final String? semanticLabel;
  final double minWidth;
  final double maxWidth;

  BuyState get state => cost == null
      ? BuyState.done
      : lockedText != null
      ? BuyState.locked
      : cost! > have
      ? BuyState.short
      : BuyState.ready;

  /// The line under the label.
  String get line => switch (state) {
    BuyState.ready => format(cost!),
    // Rounded up: a fraction short is "Need 1 more", never "Need 0".
    BuyState.short => tr('Need {0} more', [
      format((cost! - have).ceilToDouble()),
    ]),
    BuyState.locked => lockedText!,
    BuyState.done => doneText,
  };

  int? _fillGems(BuildContext context) {
    try {
      final box = ProviderScope.containerOf(context, listen: false);
      final g = box.read(gameProvider).game;
      return g == null || Calm.learning(g)
          ? null
          : LightRules.shortGems(g, cost!, box.read(gameProvider.notifier).now);
    } on StateError {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = state;
    final ready = st == BuyState.ready && onBuy != null;
    // Out of reach, but there is a way to have it now (1.9.1).
    final gems = st == BuyState.short && onBuy != null ? shortKind(icon) : null;
    // Its price in gems, on a button that turns purple (2.0).
    final fill = gems == false ? _fillGems(context) : null;
    final ink = ready ? Palette.skyTop : Palette.text;
    final mark = switch (st) {
      BuyState.ready => GameIcon(icon, size: label.isEmpty ? 22 : 18),
      BuyState.short => GameIcon(icon, size: 13),
      BuyState.locked => Icon(Icons.lock_rounded, size: 13, color: ink),
      BuyState.done => const Icon(
        Icons.check_rounded,
        size: 15,
        color: Palette.moonGold,
      ),
    };
    final what = semanticLabel ?? label;
    // Press and hold a price: what is this, and how do I get it?
    final res = Resource.values.where((r) => r.icon == icon).firstOrNull;
    return PopButton(
      onLongPress: res == null || st == BuyState.done
          ? null
          : () => ResourceSheet.open(context, res),
      semanticLabel:
          '${what.isEmpty ? '' : '$what: '}$line'
          '${fill == null ? '' : '. ${tr('Finish with {0}', [gemWords(fill)])}'}',
      minWidth: minWidth,
      maxWidth: maxWidth,
      color: fill != null ? Palette.gemDeep : color,
      outline: gems != null && fill == null,
      onPressed: ready
          ? onBuy
          : gems != null
          ? () => unawaited(
              ShortSheet.open(
                context,
                cost: cost!,
                gems: gems,
                what: what,
                onBuy: onBuy,
              ),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (label.isNotEmpty)
            Txt(label, style: baloo(14, weight: 800, color: ink)),
          if (fill != null)
            Row(
              key: const Key('gem-price'),
              mainAxisSize: MainAxisSize.min,
              children: [
                GameIcon(icon, size: 14),
                const SizedBox(width: 2),
                Txt(format(cost!), style: baloo(14, weight: 700, color: ink)),
                const SizedBox(width: 7),
                const GameIcon('cur_star', size: 17),
                const SizedBox(width: 2),
                Txt('$fill', style: baloo(16, weight: 800, color: ink)),
              ],
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                mark,
                const SizedBox(width: 3),
                Txt(
                  line,
                  style: baloo(
                    // A price alone is the whole button: bigger.
                    ready && label.isEmpty ? 17 : 14,
                    weight: ready ? 800 : 700,
                    color: ink,
                  ),
                ),
              ],
            ),
        ],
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
          const ColoredBox(color: Color(0x59170E3D)),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value.isFinite ? value.clamp(0.0, 1.0) : 0,
            // Rounded like syrup in a tube, lighter on top.
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color.lerp(color, Colors.white, 0.35)!, color],
                ),
              ),
            ),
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
    final text = Txt(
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
  const SheetTitle(
    this.title, {
    super.key,
    this.onClose,
    this.help,
    this.picture,
    this.purse,
  });

  /// Stands at the left, bigger than the line.
  final Widget? picture;

  /// The money in hand, under the title.
  final Widget? purse;

  final String title;
  final VoidCallback? onClose;

  /// The HowTo entry its "?" opens, if it has one.
  final String? help;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      // With large text the words need its room.
      if (picture != null &&
          MediaQuery.textScalerOf(context).scale(14) < 20) ...[
        SizedBox(width: 60, height: 64, child: FittedBox(child: picture)),
        const SizedBox(width: 10),
      ],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Titles are large already: past 1.5x a long word broke in two.
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.5,
              child: Txt(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: baloo(22, weight: 800, height: 1.15),
              ),
            ),
            ?purse,
          ],
        ),
      ),
      if (help != null) HowToButton(help!),
      IconButton(
        tooltip: tr('Close'),
        onPressed: onClose ?? () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.close_rounded, color: Palette.text),
      ),
    ],
  );
}

/// Opens a rounded bottom sheet that scrolls with large fonts. Every
/// sheet closes the same way (1.5): its X, a tap outside, a swipe down
/// (also from inside a list that is already at its top) and Back.
Future<T?> showGameSheet<T>(BuildContext context, WidgetBuilder builder) {
  final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  try {
    unawaited(
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(servicesProvider).audio.play(Sfx.page),
    );
  } on StateError {
    // A sheet shown by itself in a test: no services, no sound.
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    // The place it was opened from stays in sight above it.
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x73080618),
    sheetAnimationStyle: still
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            curve: Curves.easeOutCubic,
            duration: Duration(milliseconds: 250),
            reverseCurve: Curves.easeInCubic,
            reverseDuration: Duration(milliseconds: 200),
          ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    // Tablets zoom the sheet like the screen behind it.
    builder: (_) => DuskPanel(
      child: UiZoom(
        child: _OnKeyboard(
          builder: (context) {
            final keyboard = MediaQuery.viewInsetsOf(context).bottom;
            final height = MediaQuery.sizeOf(context).height;
            final top = MediaQuery.viewPaddingOf(context).top;
            return Padding(
              padding: EdgeInsets.only(bottom: keyboard),
              child: SafeArea(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: max(
                      0,
                      min(height * 0.8, height - keyboard - top),
                    ),
                  ),
                  child: PullToClose(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 8, 16),
                      child: builder(context),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// What every sheet and pop-up is made of (1.8): dusk from violet to plum,
/// a warm rim, and a few far stars in the corners.
class DuskPanel extends StatelessWidget {
  const DuskPanel({
    super.key,
    required this.child,
    this.radius = const BorderRadius.vertical(top: Radius.circular(30)),
  });

  final Widget child;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: radius,
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: Palette.panel,
      ),
      border: const Border.fromBorderSide(
        BorderSide(color: Color(0xCCFFDF9C), width: 2),
      ),
      boxShadow: const [BoxShadow(color: Color(0x80100830), blurRadius: 24)],
    ),
    child: CustomPaint(painter: const _FarStars(), child: child),
  );
}

class _FarStars extends CustomPainter {
  const _FarStars();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final (x, y, r, a) in const [
      (0.62, 14.0, 1.6, 0.55),
      (0.70, 34.0, 1.1, 0.4),
      (0.55, 40.0, 1.0, 0.3),
      (0.78, 18.0, 1.2, 0.45),
      (0.04, 90.0, 1.2, 0.3),
      (0.97, 110.0, 1.4, 0.3),
      (0.03, 210.0, 1.0, 0.22),
      (0.98, 260.0, 1.1, 0.22),
    ]) {
      if (y > size.height) continue;
      paint.color = Color.fromRGBO(255, 240, 205, a);
      canvas.drawCircle(Offset(size.width * x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(_FarStars old) => false;
}

/// Lets a sheet stand on the keyboard, so a text box in it stays in sight
/// while somebody types. The keyboard counts only while a text box has the
/// focus: a game that went away with it open is not always told it closed
/// (seen on Android 17), which left an empty gap.
class _OnKeyboard extends StatefulWidget {
  const _OnKeyboard({required this.builder});

  final WidgetBuilder builder;

  @override
  State<_OnKeyboard> createState() => _OnKeyboardState();
}

class _OnKeyboardState extends State<_OnKeyboard> {
  late final AppLifecycleListener _life;
  bool _typing = false;

  static bool get _inTextBox =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorStateOfType<EditableTextState>() !=
      null;

  @override
  void initState() {
    super.initState();
    _typing = _inTextBox;
    FocusManager.instance.addListener(_look);
    _life = AppLifecycleListener(
      onHide: () {
        if (_inTextBox) FocusManager.instance.primaryFocus?.unfocus();
      },
    );
  }

  void _look() {
    if (mounted && _typing != _inTextBox) setState(() => _typing = !_typing);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_look);
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: _typing ? mq : mq.copyWith(viewInsets: EdgeInsets.zero),
      child: Builder(builder: widget.builder),
    );
  }
}

/// Closes its route when a list inside is pulled down past its top.
class PullToClose extends StatefulWidget {
  const PullToClose({super.key, required this.child});

  final Widget child;

  @override
  State<PullToClose> createState() => _PullToCloseState();
}

class _PullToCloseState extends State<PullToClose> {
  double _pull = 0;
  bool _closing = false;

  /// Whether this drag began with the list at its top: scrolling back up
  /// to the top is not a swipe to close.
  bool _fromTop = false;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis != Axis.vertical) return false;
          if (n is ScrollStartNotification) {
            _pull = 0;
            _fromTop = n.metrics.pixels <= n.metrics.minScrollExtent;
          }
          if (_fromTop &&
              n is OverscrollNotification &&
              n.dragDetails != null) {
            _pull += n.overscroll;
            if (_pull < -56 && !_closing) {
              _closing = true;
              Navigator.of(context).maybePop();
            }
          }
          return false;
        },
        child: widget.child,
      );
}

/// Opens a [GameDialog]. Like the sheets it closes by its X, a tap
/// outside, a swipe down and Back.
Future<T?> showGameDialog<T>(BuildContext context, WidgetBuilder builder) =>
    showDialog<T>(
      context: context,
      builder: (context) => UiZoom(child: Builder(builder: builder)),
    );

/// The one pop-up (1.5): a title with a 48 dp X at the top right, a body
/// that scrolls, and its buttons.
class GameDialog extends StatelessWidget {
  const GameDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
    this.onClose,
    this.centreActions = false,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;

  /// What closing does; by default the dialog pops with no answer.
  final VoidCallback? onClose;
  final bool centreActions;

  @override
  Widget build(BuildContext context) {
    void close() =>
        onClose != null ? onClose!() : Navigator.of(context).maybePop();
    return GestureDetector(
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 300) close();
      },
      child: AlertDialog(
        scrollable: true,
        titlePadding: const EdgeInsets.fromLTRB(20, 6, 6, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
        title: Row(
          children: [
            Expanded(child: Txt(title, style: baloo(20, weight: 800))),
            IconButton(
              key: const Key('dialog-close'),
              tooltip: tr('Close'),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: close,
              icon: const Icon(Icons.close_rounded, color: Palette.text),
            ),
          ],
        ),
        content: content,
        actionsAlignment: centreActions ? MainAxisAlignment.center : null,
        actions: actions.isEmpty ? null : actions,
      ),
    );
  }
}

/// A chip's close button: a small X centred in a 48 dp tap target.
class CloseX extends StatelessWidget {
  const CloseX({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: tr('Close'),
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

/// A small "New" on a building whose card hasn't been opened yet (1.5).
class NewTag extends StatelessWidget {
  const NewTag({super.key});

  static String hint(String id) => 'visited-$id';

  /// Only while it is still level 1: a save from before 1.5 doesn't light
  /// up every building it has long known.
  static bool show(GameState g, String id, int level) =>
      level <= 1 && !g.hintsSeen.contains(hint(id));

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 2),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    decoration: BoxDecoration(
      color: Palette.moonGold,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Txt(
      'New',
      style: baloo(14, weight: 800, color: Palette.skyTop, height: 1.3),
    ),
  );
}
