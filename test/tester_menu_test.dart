import 'package:dreamloom/config/test_tools.dart';
import 'package:dreamloom/game/engine/islands.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/app_harness.dart';

/// Run with: flutter test test/tester_menu_test.dart
///   --dart-define=TEST_TOOLS=true
void main() {
  testWidgets('holding the version opens it; days and Dawns skip', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    final day = IslandRules.day(h.game, h.c.now);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester, frames: 20);
    await h.scrollTo(tester, find.byKey(const Key('version')));
    await tester.longPress(find.byKey(const Key('version')));
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'skip-7');
    await h.settle(tester, frames: 20);
    expect(IslandRules.day(h.game, h.c.now), day + 7);
    expect(tester.takeException(), isNull);
    final dawns = h.game.dawnCount;
    await h.c.skipDawns(3);
    expect(h.game.dawnCount, dawns + 3);
    // Kept in the save, and the game goes on from the later day.
    expect(decodeSave(encodeSave(h.game)).testSkipDays, 7);
    await h.settle(tester, frames: 5);
    expect(IslandRules.day(h.game, h.c.now), day + 7);
    // A new save starts today, not in the skipped future.
    final ahead = h.c.now;
    await h.c.deleteSave();
    expect(h.game.testSkipDays, 0);
    expect(IslandRules.day(h.game, h.c.now), 1);
    expect(ahead.difference(h.c.now).inDays, greaterThanOrEqualTo(6));
  }, skip: !TestTools.enabled);
}
