import 'dart:math' as math;

import '../config/balance.dart';

/// How big numbers are shown to the player (Settings > Number format).
enum NumberStyle { letters, scientific }

const List<String> _namedSuffixes = ['', 'K', 'M', 'B', 'T'];

/// The suffix for a power-of-1000 tier: '', K, M, B, T, then aa, ab ... zz.
String suffixForTier(int tier) {
  if (tier < _namedSuffixes.length) return _namedSuffixes[tier];
  final index = tier - _namedSuffixes.length;
  const a = 97; // 'a'
  final first = index ~/ 26;
  final second = index % 26;
  if (first >= 26) return 'zz';
  return String.fromCharCodes([a + first, a + second]);
}

/// Clamps [value] into the range the game can show: NaN and negatives
/// become 0, anything above the cap (including infinity) becomes the cap.
double clampValue(double value) {
  if (value.isNaN || value <= 0) return 0;
  if (value > Balance.valueCap) return Balance.valueCap;
  return value;
}

/// Formats an amount with three significant digits: 999, 1.00K, 12.3M,
/// 1.00aa. Digits are truncated rather than rounded so the display never
/// shows more than the player has.
///
/// [digits] is 4 for the counter at the top, which has the room.
String formatNumber(
  double value, {
  NumberStyle style = NumberStyle.letters,
  int digits = 3,
}) {
  final negative = !value.isNaN && value < 0;
  final v = clampValue(negative ? -value : value);
  final sign = negative ? '-' : '';
  if (v < 1000) return '$sign${v.floor()}';
  // Small epsilon guards against 12.3e6 / 1e6 == 12.2999999.
  final exponent = (math.log(v) / math.ln10 + 1e-12).floor();
  if (style == NumberStyle.scientific) {
    final mantissa = _truncate(v / math.pow(10.0, exponent), 2);
    return '$sign${mantissa.toStringAsFixed(2)}e$exponent';
  }
  var tier = exponent ~/ 3;
  var scaled = v / math.pow(10.0, tier * 3);
  if (scaled >= 1000) {
    tier += 1;
    scaled /= 1000;
  }
  final after =
      digits -
      (scaled >= 100
          ? 3
          : scaled >= 10
          ? 2
          : 1);
  final shown = _truncate(scaled, after).toStringAsFixed(after);
  return '$sign$shown${suffixForTier(tier)}';
}

/// A whole number inside a sentence: exact while it is short ("+1240%"),
/// shortened like every other number from 100,000 up.
String formatCount(int value) =>
    value.abs() < 100000 ? '$value' : formatNumber(value.toDouble());

/// A rate ("1.5 a second"): under 100 it keeps up to two decimals, so a
/// small gain is not shown as 0.
String formatRate(double value) => value >= 100 || !value.isFinite
    ? formatNumber(value)
    : value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

double _truncate(double value, int decimals) {
  final factor = math.pow(10.0, decimals);
  return (value * factor * (1 + 1e-12)).floorToDouble() / factor;
}

/// Formats a duration as 39d 23h (from two days), 1h 05m, 4m 30s or 12s.
String formatDuration(Duration d) {
  if (d.isNegative) return '0s';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  if (h >= 48) return '${d.inDays}d ${h % 24}h';
  if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
  if (m > 0) return '${m}m ${s.toString().padLeft(2, '0')}s';
  return '${s}s';
}
