import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/game/model/islands_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';

/// QA 1.6 review: Welcome back plays on the town's map. With the game left
/// on an island it waits unseen behind the island, and Back collected it
/// there, x1, without a word.
void main() {
  setUp(() => Islands.previewUnbuilt = true);
  tearDown(() => Islands.previewUnbuilt = false);

  testWidgets('Back on an island goes home, where Welcome back waits', (
    tester,
  ) async {
    final h = AppHarness(
      save: playedFor(const Duration(minutes: 40)).copyWith(
        dawnCount: 4,
        islands: const IslandsState(
          boatRepaired: true,
          visited: {IslandId.sleepsea},
          place: IslandId.sleepsea,
        ),
      ),
      asIs: true,
    );
    h.clock.advance(const Duration(hours: 5));
    await h.pump(tester);
    await h.settle(tester, frames: 10);
    expect(h.c.state.welcomeBack, isNotNull);

    await tester.binding.handlePopRoute();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(h.game.islands.place, isNull, reason: 'back in the town');
    expect(h.c.state.welcomeBack, isNotNull, reason: 'not collected unseen');
    expect(find.text('Welcome back!').hitTestable(), findsOneWidget);
  });
}
