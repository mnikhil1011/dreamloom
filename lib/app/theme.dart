import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Colours from SPEC.md "Style guide".
abstract final class Palette {
  static const skyTop = Color(0xFF14123A);
  static const skyBottom = Color(0xFF2B2560);
  static const moonGold = Color(0xFFF6C75A);
  static const windowGlow = Color(0xFFFFE7A3);
  static const text = Color(0xFFF4F1FF);
  static const textDim = Color(0xB3F4F1FF);
  static const card = Color(0xFF221E52);
  static const cardHigh = Color(0xFF332C73);
  static const locked = Color(0xFF1B1842);
  static const danger = Color(0xFFFF8A80);
  static const aurora = [
    Color(0xFF39D3A6),
    Color(0xFF6A7CFF),
    Color(0xFFC86BFA),
  ];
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
      backgroundColor: Palette.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
