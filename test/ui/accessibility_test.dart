import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/config/towns.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Tap targets of at least 44 dp, a label on everything tappable, and
/// readable contrast, on every tab and sheet.
void main() {
  const tapTarget = MinimumTapTargetGuideline(
    size: Size(44, 44),
    link: 'https://m3.material.io/foundations/designing/structure',
  );

  GameState veteran() {
    final g = quietGame(dreamlight: 4e12).copyWith(
      town: Towns.harbour,
      stars: 300,
      shards: 500,
      dawnCount: 20,
      looms: [
        for (var i = 0; i < 8; i++) LoomState(level: 60, hasHelper: i.isEven),
      ],
    );
    return Engine.refreshMissions(g, appStart);
  }

  Future<void> check(
    WidgetTester tester,
    String where, {
    bool targets = true,
  }) async {
    if (targets) {
      await expectLater(tester, meetsGuideline(tapTarget), reason: where);
    }
    await expectLater(
      tester,
      meetsGuideline(labeledTapTargetGuideline),
      reason: where,
    );
    await expectLater(
      tester,
      meetsGuideline(textContrastGuideline),
      reason: where,
    );
  }

  testWidgets('every tab', (tester) async {
    final handle = tester.ensureSemantics();
    final h = AppHarness(save: veteran());
    await h.pump(tester);
    await check(tester, 'Town');
    for (final tab in ['Build', 'Upgrades', 'Helpers', 'Shop']) {
      await h.openTab(tester, tab);
      await check(tester, tab);
    }
    handle.dispose();
  });

  testWidgets('sheets and screens', (tester) async {
    final handle = tester.ensureSemantics();
    final h = AppHarness(save: veteran());
    await h.pump(tester);
    for (final tip in ['Settings']) {
      await tester.tap(find.byTooltip(tip));
      await h.settle(tester);
      await check(tester, tip);
      await tester.tap(find.byTooltip('Close').last);
      await h.settle(tester);
    }
    await tester.tap(find.byTooltip('Journal'));
    await h.settle(tester);
    await check(tester, 'Journal');
    for (final tile in [
      'journal-missions',
      'journal-achievements',
      'journal-collections',
      'journal-cards',
      'journal-friends',
    ]) {
      await h.tap(tester, tile);
      await check(tester, tile);
      await tester.tap(find.byTooltip('Close').last);
      await h.settle(tester);
    }
    await h.tap(tester, 'journal-tree');
    // Nodes at the edge of the scrolling tree are clipped by the viewport,
    // which the size check counts; their own size is checked instead.
    await check(tester, 'Moon Tree', targets: false);
    for (final node in find.byType(GestureDetector).evaluate()) {
      final key = node.widget.key;
      if (key is ValueKey<String> && key.value.startsWith('node-')) {
        final size = tester.getSize(find.byKey(key));
        expect(size.width, greaterThanOrEqualTo(44), reason: key.value);
        expect(size.height, greaterThanOrEqualTo(44), reason: key.value);
      }
    }
    handle.dispose();
  });

  testWidgets('the event screen', (tester) async {
    final handle = tester.ensureSemantics();
    final h = AppHarness(save: veteran());
    await h.pump(tester);
    h.c.setEventPreview(true);
    await h.settle(tester);
    await h.openEvent(tester);
    await check(tester, 'event');
    // A lit festival loom says what a tap does, in its festival's word.
    final verb = GameEvents.byId(h.game.event!.id)!.verb;
    h.c.eventBuyLevels(0, 1);
    await h.settle(tester);
    expect(find.bySemanticsLabel(RegExp('^$verb ')), findsWidgets);
    await check(tester, 'event, a loom lit');
    handle.dispose();
  });
}
