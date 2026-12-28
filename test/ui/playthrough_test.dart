import 'package:dreamloom/services/analytics_service.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/long_sim.dart';
import '../helpers/app_harness.dart';
import '../helpers/playthrough.dart';

void main() {
  testWidgets('a scripted player: install, tutorial, Town Level 10', (
    tester,
  ) async {
    final h = AppHarness();
    await h.pump(tester);
    final took = await runPlaythrough(tester, h);
    // The simulator's players reach level 10 after 17 to 28 minutes.
    final minutes = took.inSeconds / 60;
    expect(minutes, inInclusiveRange(15, 50));
    final sim = LongSimulator(PlayerProfile.free).run(days: 1);
    expect(sim.levels[10]!.play / 60, inInclusiveRange(15, 40));
    expect(h.analytics.named(Events.tutorialStep).length, 5);
    // Progress was saved along the way and survives a reload.
    await h.c.saveNow();
    final saved = decodeSave(h.saveService.text!);
    expect(saved.growth.level, greaterThanOrEqualTo(10));
    expect(saved.growth.built, greaterThanOrEqualTo(5));
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('a casual player (no catching, cheapest levels) still gets '
      'there', (tester) async {
    final h = AppHarness();
    await h.pump(tester);
    final took = await runPlaythrough(tester, h, shopper: Shopper.casual);
    expect(took, lessThan(const Duration(hours: 1, minutes: 30)));
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
