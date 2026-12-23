import 'package:dreamloom/core/number_format.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';

/// QA (1.5 UX review): amounts are fractions underneath, so with 39.4 of
/// 40 dreamlight the button read "Need 0 more" and could not be pressed.
void main() {
  String line(double cost, double have) => BuyButton(
    label: 'Upgrade',
    cost: cost,
    have: have,
    format: formatNumber,
    onBuy: () {},
  ).line;

  test('a price just out of reach never says "Need 0 more"', () {
    expect(line(40, 39.4), 'Need 1 more');
    expect(line(40, 37.5), 'Need 3 more');
    expect(line(40, 30), 'Need 10 more');
    expect(line(40, 40), '40');
  });
}
