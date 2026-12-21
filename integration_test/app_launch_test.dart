// Starts the real app (real services, test ad IDs) on a device and checks
// it reaches the town screen and survives a minute of play:
//   flutter test integration_test/app_launch_test.dart
import 'package:dreamloom/main.dart' as app;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the real app launches to the town', (tester) async {
    app.main();
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byKey(const ValueKey('loom-0')).evaluate().isNotEmpty) break;
    }
    expect(find.byKey(const ValueKey('loom-0')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tap-0')));
    for (var i = 0; i < 600; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });
}
