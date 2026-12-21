/// Deterministic pseudo-random numbers from integer seeds, for content that
/// must be the same for a given day, week or commission number (missions,
/// commissions, reward cards) without storing a random generator.
library;

abstract final class Seeded {
  static const int _mask = 0x7FFFFFFF;

  /// Mixes up to three integers into a well-spread 31-bit hash.
  static int hash(int a, [int b = 0, int c = 0]) {
    var h = 0x2545F491;
    for (final v in [a, b, c]) {
      h = (h ^ (v & _mask)) & _mask;
      h = (h * 0x5BD1E995) & _mask;
      h = (h ^ (h >> 13)) & _mask;
      h = (h * 0x27D4EB2F) & _mask;
      h = (h ^ (h >> 15)) & _mask;
    }
    return h;
  }

  /// A stable hash of a string (String.hashCode may differ between runs).
  static int ofString(String text) {
    var h = 17;
    for (final c in text.codeUnits) {
      h = hash(h, c);
    }
    return h;
  }

  /// A value in [0, 1) for the given seeds.
  static double unit(int a, [int b = 0, int c = 0]) =>
      hash(a, b, c) / (_mask + 1);

  /// An integer in [0, n) for the given seeds.
  static int below(int n, int a, [int b = 0, int c = 0]) =>
      n <= 0 ? 0 : hash(a, b, c) % n;

  /// The first [count] of 0..n-1 in a seeded order.
  static List<int> pick(int n, int count, int seed) {
    final order = List<int>.generate(n, (i) => i);
    for (var i = n - 1; i > 0; i--) {
      final j = below(i + 1, seed, i);
      final t = order[i];
      order[i] = order[j];
      order[j] = t;
    }
    return order.take(count).toList();
  }
}
