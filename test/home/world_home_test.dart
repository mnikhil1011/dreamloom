import 'package:dreamloom/ui/home/world_home.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  testWidgets('the world home mounts with slow sprites', (tester) async {
    final h = AppHarness(save: quietGame(dreamlight: 100));
    await h.pump(tester);
    expect(find.byKey(const Key('world-home')), findsOneWidget);
    expect(find.byType(WorldHome), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
