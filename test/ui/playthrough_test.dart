import 'package:dreamloom/services/analytics_service.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/simulator.dart';
import '../helpers/app_harness.dart';
import '../helpers/playthrough.dart';

void main() {
  testWidgets('a scripted player: install, tutorial, eight looms, first Dawn', (
    tester,
  ) async {
    final h = AppHarness();
    await h.pump(tester);
    final night = await runPlaythrough(tester, h);
    // 1.9: the first Dawn after 28 to 90 minutes of play (50 before the
    // gift of a 2x hour at twenty minutes), and the
    // simulator's playtest-like player within 25% of this run (measured:
    // 53 min here, 57 in the simulator; 1.3's QA run took 155 min
    // while the simulator said 85).
    final minutes = night.inSeconds / 60;
    expect(minutes, inInclusiveRange(28, 90));
    final sim = Simulator.playtest().run(dawns: 1).dawnTimes.single / 60;
    expect((sim - minutes).abs() / minutes, lessThanOrEqualTo(0.25));
    expect(h.analytics.named(Events.dawn).length, 1);
    expect(h.analytics.named(Events.tutorialStep).length, 5);
    // Progress was saved along the way and survives a reload.
    await h.c.saveNow();
    final saved = decodeSave(h.saveService.text!);
    expect(saved.dawnCount, 1);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('a casual player (no catching, cheapest levels) still gets '
      'there', (tester) async {
    final h = AppHarness();
    await h.pump(tester);
    final night = await runPlaythrough(tester, h, shopper: Shopper.casual);
    // About 1.5x the guided player (measured: 109 min).
    expect(night, lessThan(const Duration(hours: 2, minutes: 30)));
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
