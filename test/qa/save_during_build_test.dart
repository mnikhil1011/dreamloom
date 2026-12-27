import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA: going to the background (which saves) in the middle of the town's
/// build animations keeps every purchase, and a reopen from that save
/// renders cleanly without replaying the effects.
void main() {
  testWidgets('saving mid build and milestone animations keeps everything', (
    tester,
  ) async {
    final start = quietGame(dreamlight: 1e6).copyWith(
      looms: [
        const LoomState(level: 24),
        for (var i = 1; i < 8; i++) const LoomState(),
      ],
    );
    final h = AppHarness(save: start);
    await h.pump(tester, animateScene: true);
    // A builder starts on loom two and another on loom one's third look;
    // then the app goes to the background while both are at it.
    await h.buildLoom(tester, 1);
    await h.levelLoom(tester, 0);
    await tester.pump(const Duration(milliseconds: 300));
    final before = h.game;
    expect({for (final j in before.growth.jobs) j.id}, {'loom_0', 'loom_1'});
    await h.c.onPause();
    final saved = decodeSave(h.saveService.text!);
    expect(saved.growth.toJson(), before.growth.toJson());
    expect(saved.dreamlight, closeTo(before.dreamlight, 1e-6));
    expect(tester.takeException(), isNull);

    // Reopen from that save, like a kill during the work: once the time is
    // over both stand.
    await tester.pumpWidget(const SizedBox());
    final again = AppHarness(save: saved);
    again.clock.set(h.clock.now().add(const Duration(hours: 1)));
    await again.pump(tester, animateScene: true);
    await tester.pump(const Duration(seconds: 3));
    expect(again.game.growth.jobs, isEmpty);
    expect(again.game.looms[1].owned, isTrue);
    expect(again.game.looms[0].level, 25);
    expect(again.world.town.scene.byId('loom_1'), isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rapid buys during a build animation are all saved', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame(dreamlight: 1e9));
    await h.pump(tester, animateScene: true);
    await h.buildLoom(tester, 1);
    await h.openCard(tester, 'loom_0');
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.byKey(const Key('card-up-x1')));
      await tester.pump(const Duration(milliseconds: 30));
    }
    final level = h.game.looms[0].level;
    expect(level, greaterThan(1));
    await h.c.onPause();
    expect(decodeSave(h.saveService.text!).looms[0].level, level);
    expect(tester.takeException(), isNull);
  });
}
