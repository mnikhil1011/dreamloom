import 'package:dreamloom/core/number_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatNumber (letters)', () {
    test('values under 1,000 show as whole numbers', () {
      expect(formatNumber(0), '0');
      expect(formatNumber(1), '1');
      expect(formatNumber(12.9), '12');
      expect(formatNumber(999), '999');
      expect(formatNumber(999.99), '999');
    });

    test('spec examples: 1.00K, 12.3M, 1.00aa', () {
      expect(formatNumber(1000), '1.00K');
      expect(formatNumber(12.3e6), '12.3M');
      expect(formatNumber(1e15), '1.00aa');
    });

    test('three significant digits at every width', () {
      expect(formatNumber(1234), '1.23K');
      expect(formatNumber(12345), '12.3K');
      expect(formatNumber(123456), '123K');
      expect(formatNumber(1.5e9), '1.50B');
      expect(formatNumber(4.56e12), '4.56T');
    });

    test('truncates instead of rounding up', () {
      expect(formatNumber(999999), '999K');
      expect(formatNumber(1999), '1.99K');
      expect(formatNumber(999.999e6), '999M');
    });

    test('exact powers of a thousand never show 1000X', () {
      for (var e = 3; e <= 300; e += 3) {
        final text = formatNumber(double.parse('1e$e'));
        expect(text.startsWith('1.00'), isTrue, reason: '1e$e -> $text');
      }
    });

    test('two-letter suffixes continue aa, ab ... az, ba', () {
      expect(formatNumber(1e18), '1.00ab');
      expect(formatNumber(1e15 * 1e3 * 1e3 * 1e3 * 1e66), '1.00az'); // tier 30
      expect(formatNumber(1e93), '1.00ba'); // tier 31
    });

    test('the cap and anything above it show as the cap', () {
      final cap = formatNumber(1e300);
      expect(cap, isNotEmpty);
      expect(formatNumber(1e305), cap);
      expect(formatNumber(double.infinity), cap);
    });

    test('NaN and negatives are safe', () {
      expect(formatNumber(double.nan), '0');
      expect(formatNumber(-5), '-5');
      expect(formatNumber(-12.3e6), '-12.3M');
    });

    test('floating point division does not lose a digit', () {
      // 12.3e6 / 1e6 is 12.299999... in binary floating point.
      expect(formatNumber(12.3e6), '12.3M');
      expect(formatNumber(4.1e3), '4.10K');
      expect(formatNumber(0.3e6), '300K');
    });
  });

  group('formatNumber (scientific)', () {
    test('uses mantissa and exponent', () {
      expect(formatNumber(1234, style: NumberStyle.scientific), '1.23e3');
      expect(formatNumber(1e15, style: NumberStyle.scientific), '1.00e15');
      expect(formatNumber(999, style: NumberStyle.scientific), '999');
    });
  });

  group('suffixForTier', () {
    test('named then two-letter suffixes', () {
      expect(suffixForTier(0), '');
      expect(suffixForTier(1), 'K');
      expect(suffixForTier(4), 'T');
      expect(suffixForTier(5), 'aa');
      expect(suffixForTier(6), 'ab');
      expect(suffixForTier(5 + 26), 'ba');
      expect(suffixForTier(5 + 26 * 26 - 1), 'zz');
      expect(suffixForTier(10000), 'zz');
    });
  });

  group('clampValue', () {
    test('clamps into [0, cap]', () {
      expect(clampValue(double.nan), 0);
      expect(clampValue(-1), 0);
      expect(clampValue(5), 5);
      expect(clampValue(double.infinity), 1e300);
    });
  });

  group('formatDuration', () {
    test('hours, minutes, seconds', () {
      expect(formatDuration(const Duration(seconds: 12)), '12s');
      expect(formatDuration(const Duration(minutes: 4, seconds: 30)), '4m 30s');
      expect(formatDuration(const Duration(hours: 1, minutes: 5)), '1h 05m');
      expect(formatDuration(const Duration(hours: 47)), '47h 00m');
      expect(
        formatDuration(const Duration(hours: 959, minutes: 54)),
        '39d 23h',
      );
      expect(formatDuration(const Duration(seconds: -5)), '0s');
    });
  });

  test('the counter has a digit more', () {
    String four(double v) => formatNumber(v, digits: 4);
    expect(four(999), '999');
    expect(four(1234), '1.234K');
    expect(four(12345), '12.34K');
    expect(four(123456), '123.4K');
    expect(four(999999), '999.9K');
    expect(four(1e15), '1.000aa');
  });
}
