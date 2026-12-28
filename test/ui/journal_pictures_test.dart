import 'dart:io';

import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// The festival's tile stood in the Journal without a picture: it was looked
/// for among the 3D ones, where no festival has one.
void main() {
  testWidgets('every tile of the Journal has its picture', (tester) async {
    final h = AppHarness(save: quietGame(dreamlight: 4e12));
    await h.pump(tester, width: 411, height: 4000);
    await h.settle(tester);
    await h.tap(tester, 'journal');
    await h.settle(tester, frames: 16);
    // The festival's way in is the event button (2.0).
    expect(find.byKey(const Key('journal-event')), findsNothing);
    final list = find.byKey(const Key('journal-list'));
    final pictures = find.descendant(
      of: list,
      matching: find.byType(IslandPic),
    );
    expect(pictures, findsWidgets);
    for (final p in tester.widgetList<IslandPic>(pictures)) {
      expect(
        File(IslandPic.asset(p.name)).existsSync(),
        isTrue,
        reason: p.name,
      );
    }
  });

  test('every festival has its icon', () {
    for (final e in GameEvents.themes.values) {
      expect(
        File('assets/svg/${e.icon}.svg').existsSync() ||
            File('assets/icons/${e.icon}.png').existsSync(),
        isTrue,
        reason: e.id,
      );
    }
  });
}
