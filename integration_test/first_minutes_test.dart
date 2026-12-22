// A new player's first fifteen minutes on a real phone or emulator, played
// through the screen with the fake clock and fake services:
//   flutter test integration_test/first_minutes_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/app_harness.dart';
import '../test/helpers/first_minutes.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first fifteen minutes on a device', (tester) async {
    final h = AppHarness();
    await h.pump(tester);
    final log = await playFirstMinutes(tester, h, minutes: 15);
    // The same pacing as test/ui/first_minutes_test.dart.
    expect(log.tutorialDoneAt, isNotNull);
    expect(log.tutorialDoneAt!, lessThan(12 * 60));
    expect(log.thirdLoomAt, isNotNull);
    expect(log.thirdLoomAt!, lessThan(15 * 60));
    expect(log.firstHelperAt, isNotNull);
    expect(log.firstHelperAt!, lessThan(8 * 60));
    expect(log.longestWait, lessThanOrEqualTo(240));
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 15)));
}
