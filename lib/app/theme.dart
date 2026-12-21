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

/// Baloo 2 ships as a variable font, so weight goes through the 'wght' axis.
TextStyle baloo(
  double size, {
  double weight = 500,
  Color color = Palette.text,
  double? height,
}) => TextStyle(
  fontFamily: fontFamily,
  fontSize: size,
  color: color,
  height: height,
  fontWeight: FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)],
  fontVariations: [FontVariation.weight(weight)],
);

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
        disabledForegroundColor: Palette.textDim,
        minimumSize: const Size(48, 44),
        textStyle: baloo(15, weight: 700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.moonGold : null,
      ),
    ),
  );
}
