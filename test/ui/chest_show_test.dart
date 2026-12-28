// The dream chest's opening (1.9): it plays on top of the game and never
// takes a tap. Pictures with CAPTURE_SCREENSHOTS=1.
import 'dart:io';

import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/islands/island_art.dart';
import 'package:dreamloom/ui/widgets/chest_show.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';
import '../world/world_test_utils.dart';

final chestDir = Platform.environment['CHEST_DIR'] ?? 'docs/screens19';

void main() {
  if (captureScreens) setUpAll(loadFonts);

  test('every chest has both pictures', () {
    for (final c in ChestLook.values) {
      for (final n in [c.shut, c.open]) {
        expect(File(IslandPic.asset(n)).existsSync(), isTrue, reason: n);
      }
    }
  });

  GameState save() => Engine.skipTutorial(
    GameState.initial(ms(appStart)),
    appStart,
  ).copyWith(installMs: ms(appStart.subtract(const Duration(days: 2))));

  testWidgets('claiming opens the chest, gives at once and tidies up', (
    tester,
  ) async {
    final h = AppHarness(save: save());
    await h.pump(tester);
    final before = h.game.shards;
    await tester.tap(find.byKey(const Key('claim-chest')));
    await tester.pump();
    expect(h.game.shards, greaterThan(before));
    expect(find.byType(ChestShow), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ChestShow),
        matching: find.byType(IgnorePointer),
      ),
      findsWidgets,
    );
    if (captureScreens) await settleReal(tester, ms: 900);
    for (final n in ['1', '2', '3']) {
      await tester.pump(const Duration(milliseconds: 380));
      if (captureScreens) {
        await capture(tester, const Key('screen'), 'chest_$n', dir: chestDir);
      }
    }
    expect(
      find.byWidgetPredicate((w) => w is IslandPic && w.name.endsWith('_open')),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.byType(ChestShow), findsNothing);
  });

  testWidgets('no show when animations are off', (tester) async {
    final h = AppHarness(save: save());
    await h.pump(tester, reduceMotion: true);
    await tester.tap(find.byKey(const Key('claim-chest')));
    await tester.pump();
    expect(find.byType(ChestShow), findsNothing);
  });
}
