// Starts the real app (real services, test ad IDs) on a device and checks
// it reaches the town map and survives a minute of play, even while the
// sprites are still loading:
//   flutter test integration_test/app_launch_test.dart
import 'package:dreamloom/main.dart' as app;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the real app launches to the town', (tester) async {
    app.main();
    const world = ValueKey('world-home');
    for (var i = 0; i < 150; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byKey(world).evaluate().isNotEmpty) break;
    }
    expect(find.byKey(world), findsOneWidget);
    // A new install opens on Luma's story: skip it, then tap the middle
    // of the map (the Moon Well, where Luma points first).
    final skip = find.byKey(const ValueKey('intro-skip'));
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
      await tester.pump(const Duration(milliseconds: 300));
    }
    final box = tester.getRect(find.byKey(world));
    await tester.tapAt(box.center);
    for (var i = 0; i < 600; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(world), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
