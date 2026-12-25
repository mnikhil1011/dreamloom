import 'package:dreamloom/core/number_format.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA (1.5 on the Android 8 emulator): a new Moon Well's card said "Draws
/// 1 moonlight/s" (it is 1.5) and "Upgrade +0 moonlight/s", as if the
/// first upgrades did nothing.
void main() {
  testWidgets('a first upgrade never promises +0', (tester) async {
    final h = AppHarness(save: quietGame(), cardMore: true);
    await h.pump(tester);
    h.c.debugSetGame(
      Engine.skipTutorial(
        GameState.initial(appStart.millisecondsSinceEpoch),
        appStart,
      ).copyWith(hintsSeen: h.game.hintsSeen, dreamlight: 100),
    );
    await h.settle(tester);
    h.world.openCard('well');
    await h.settle(tester);
    expect(find.textContaining('Draws 1.5 moonlight/s'), findsOneWidget);
    expect(find.textContaining('+0 moonlight/s'), findsNothing);
    expect(
      find.textContaining(RegExp(r'^\+0\.\d+ moonlight/s')),
      findsOneWidget,
    );
  });

  test('rates keep two decimals only while small', () {
    expect(formatRate(0.107), '0.11');
    expect(formatRate(1.5), '1.5');
    expect(formatRate(3), '3');
    expect(formatRate(0), '0');
    expect(formatRate(250.7), '250');
    expect(formatRate(12300), '12.3K');
  });
}
