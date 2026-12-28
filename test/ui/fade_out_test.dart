import 'package:dreamloom/ui/widgets/fly.dart';
import 'package:flutter_test/flutter_test.dart';

/// (1 - 0.7) / 0.3 is 1.0000000000000002, and Opacity stops on that.
void main() {
  test('a fade never leaves 0 to 1', () {
    expect((1 - 0.7) / 0.3, greaterThan(1));
    for (final from in [0.4, 0.6, 0.7, 0.85, 0.9]) {
      expect(fadeOut(0, from), 1);
      expect(fadeOut(1, from), 0);
      for (var i = -50; i <= 50; i++) {
        expect(fadeOut(from + i * 1e-16, from), inInclusiveRange(0, 1));
      }
      for (var t = 0.0; t <= 1; t += 0.001) {
        expect(fadeOut(t, from), inInclusiveRange(0, 1));
      }
    }
    expect(fadeOut(0.85, 0.7), closeTo(0.5, 1e-9));
  });
}
