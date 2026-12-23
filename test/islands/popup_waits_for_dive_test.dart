import 'package:dreamloom/game/engine/sleepsea.dart';
import 'package:dreamloom/ui/islands/sea/dive_screen.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'sea_test_utils.dart';

/// QA 1.6: back in the app on a new day in the middle of a dive, the daily
/// chest opened over it. The air ran out behind it, the dive closed the
/// chest instead of itself, and then stood still for good.
void main() {
  testWidgets('the daily chest waits until the dive is home', (tester) async {
    final h = AppHarness(save: atSea(seaMid), asIs: true);
    await h.pump(tester, width: 360, height: 800);
    h.c.dismissChest();
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'dive');
    await h.settle(tester, frames: 10);
    final dive = tester.state<DiveScreenState>(find.byType(DiveScreen));

    const away = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    away.forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
    h.clock.advance(const Duration(hours: 16));
    for (final s in [...away.reversed.skip(1), AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await h.settle(tester, frames: 20);
    expect(h.c.state.showChest, isTrue, reason: 'a new day');
    expect(find.byType(GameDialog), findsNothing, reason: 'not over a dive');

    // Out of air.
    dive.advance(1e4);
    await h.settle(tester, frames: 30);
    expect(find.byType(DiveScreen), findsNothing);
    expect(find.byKey(const Key('haul')), findsOneWidget);
    expect(SeaRules.of(h.game).dives, seaMid.dives + 1);

    // The haul put away, the chest has its turn.
    expect(h.c.state.showChest, isTrue);
    await tester.binding.handlePopRoute();
    await h.settle(tester, frames: 30);
    expect(find.byKey(const Key('haul')), findsNothing);
    expect(find.byType(GameDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
