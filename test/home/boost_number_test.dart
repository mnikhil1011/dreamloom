import 'package:dreamloom/config/balance.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA (1.7.1, new-player round): the loom's card said its boost gives x2,
/// the Upgrades tab x3 for the same boost. It is x3.
void main() {
  testWidgets('a loom card names the boost the loom really gets', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame(), cardMore: true);
    await h.pump(tester);
    await h.openCard(tester, 'loom_0');
    final times = Balance.loomUpgradeMultiplier.toInt();
    expect(times, 3);
    expect(
      find.textContaining('Once a night: x$times', skipOffstage: false),
      findsOneWidget,
    );
  });
}
