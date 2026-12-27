// Runs the scripted play-through on a real phone or emulator, with fake
// services and the fake clock:
//   flutter test integration_test
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/app_harness.dart';
import '../test/helpers/playthrough.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('new install to Town Level 10 on a device', (tester) async {
    final h = AppHarness();
    await h.pump(tester);
    final night = await runPlaythrough(tester, h);
    expect(night, lessThan(const Duration(hours: 3)));
    // Levels take the place of the first Dawn since 1.9, as in
    // test/ui/playthrough_test.dart.
    expect(h.game.growth.level, greaterThanOrEqualTo(10));
    expect(h.game.growth.built, greaterThanOrEqualTo(5));
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
