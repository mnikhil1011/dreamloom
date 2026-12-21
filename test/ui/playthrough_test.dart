import 'package:dreamloom/services/analytics_service.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/playthrough.dart';

void main() {
  testWidgets('a scripted player: install, tutorial, eight looms, first Dawn', (
    tester,
  ) async {
    final h = AppHarness();
    await h.pump(tester);
    final night = await runPlaythrough(tester, h);
    // Spec target: first Dawn after about 1 to 2 hours of play. This
    // player is less efficient than the simulator, so allow up to 3 h.
    expect(night, lessThan(const Duration(hours: 3)));
    expect(h.analytics.named(Events.dawn).length, 1);
    expect(h.analytics.named(Events.tutorialStep).length, 5);
    // Progress was saved along the way and survives a reload.
    await h.c.saveNow();
    final saved = decodeSave(h.saveService.text!);
    expect(saved.dawnCount, 1);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
