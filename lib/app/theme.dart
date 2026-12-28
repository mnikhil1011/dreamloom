import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The colours of 1.8, "lilac dusk": warm violet panels with light in
/// them, cream words, honey for what can be tapped, and mint, sky, rose and
/// peach to tell things apart. It was navy on navy before.
abstract final class Palette {
  static const skyTop = Color(0xFF1F1547);
  static const skyBottom = Color(0xFF43338F);

  /// Whatever gems pay for.
  static const Color gem = Color(0xFFC9A8FF);
  static const Color gemDeep = Color(0xFF7A55C7);
  static const moonGold = Color(0xFFFFCF66);
  static const windowGlow = Color(0xFFFFEBB5);
  static const text = Color(0xFFFFFAF2);
  static const textDim = Color(0xD1EFE6FF);
  static const card = Color(0xFF3B2D80);
  static const cardHigh = Color(0xFF53439F);
  static const locked = Color(0xFF2D2364);
  static const danger = Color(0xFFFF9490);
  static const aurora = [
    Color(0xFF5FE3B8),
    Color(0xFF8FA6FF),
    Color(0xFFDF9BFF),
  ];

  /// What tells groups apart: honey, rose, sky, mint, lilac, peach.
  static const rose = Color(0xFFFF9DBF);
  static const sky = Color(0xFF8CCBFF);
  static const mint = Color(0xFF86E8C3);
  static const lilac = Color(0xFFC3A9FF);
  static const peach = Color(0xFFFFB98A);

  /// Sheets and pop-ups, from top to bottom.
  static const panel = [
    Color(0xFF5A46AE),
    Color(0xFF3F3089),
    Color(0xFF332770),
  ];

  /// Bars and pills over the map.
  static const hud = [Color(0xF0574499), Color(0xF0352A73)];
}

/// A card in the colour of what it holds, deep enough for cream words on
/// it. Honey stays on violet: a dark honey is only brown.
(Color, Color) cardColors(Color accent) =>
    _cards[accent.toARGB32()] ??= _cardColors(accent);

final Map<int, (Color, Color)> _cards = {};

(Color, Color) _cardColors(Color accent) {
  const violet = (Color(0xFF6C59BE), Color(0xFF4A3B95));
  final h = HSLColor.fromColor(accent);
  // Honey, sand and greys.
  if (h.saturation < 0.25 || (h.hue > 24 && h.hue < 75)) return violet;
  Color at(double light) {
    var c = HSLColor.fromAHSL(1, h.hue, 0.44, 0.56);
    while (c.toColor().computeLuminance() > light && c.lightness > 0.05) {
      c = c.withLightness(c.lightness - 0.01);
    }
    return c.toColor();
  }

  // A little of the page's violet keeps them one family.
  return (
    Color.lerp(at(0.145), violet.$1, 0.18)!,
    Color.lerp(at(0.075), violet.$2, 0.30)!,
  );
}

const String fontFamily = 'Baloo2';

/// The system's "bold text" setting. Flutter makes text bold by setting
/// [FontWeight.bold], which a variable font's explicit 'wght' axis
/// overrides, so [baloo] adds the weight itself. The home screen keeps
/// this in step with MediaQuery.
abstract final class BoldText {
  static bool _on = false;

  static bool get on => _on;

  /// Sets the setting; returns whether it changed.
  static bool sync(bool on) {
    final changed = on != _on;
    _on = on;
    return changed;
  }
}

/// Baloo 2 ships as a variable font, so weight goes through the 'wght' axis.
/// With "bold text" on, every weight is 300 heavier (up to the font's 800).
TextStyle baloo(
  double size, {
  double weight = 500,
  Color color = Palette.text,
  double? height,
}) {
  final w = BoldText.on && weight < 800
      ? math.min(weight + 300, 800.0)
      : weight;
  return TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    color: color,
    height: height,
    fontWeight: FontWeight.values[((w / 100).round() - 1).clamp(0, 8)],
    fontVariations: [FontVariation.weight(w)],
  );
}

extension TabularStyle on TextStyle {
  /// Fixed-width digits, so a counting number doesn't jitter (1.5).
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.moonGold,
    brightness: Brightness.dark,
    surface: Palette.skyTop,
  ).copyWith(primary: Palette.moonGold, onPrimary: Palette.skyTop);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.skyTop,
    fontFamily: fontFamily,
    textTheme: TextTheme(
      headlineSmall: baloo(24, weight: 700),
      titleLarge: baloo(20, weight: 700),
      titleMedium: baloo(16, weight: 600),
      bodyLarge: baloo(16),
      bodyMedium: baloo(14),
      bodySmall: baloo(12, color: Palette.textDim),
      labelLarge: baloo(15, weight: 700),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFF4A3A99),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: Color(0xCCFFDF9C), width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Palette.cardHigh,
      contentTextStyle: baloo(14),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.moonGold,
        foregroundColor: Palette.skyTop,
        disabledBackgroundColor: Palette.cardHigh,
        disabledForegroundColor: Palette.text,
        overlayColor: Colors.black,
        minimumSize: const Size(48, 48),
        textStyle: baloo(15, weight: 700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: baloo(14, weight: 700),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        // Dark on the gold track: gold on gold hid the knob.
        (s) => s.contains(WidgetState.selected) ? Palette.skyTop : null,
      ),
    ),
  );
}
