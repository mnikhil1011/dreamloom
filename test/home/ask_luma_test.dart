// 1.8, played as a new player: the mission said "Hire a helper", and Luma,
// asked what to do, "Next up: The Postmaster. Earn 75 more".
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/ui/home/ask_luma.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  testWidgets('Luma names the same thing to do as the mission card', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester, width: 360, height: 780);
    final goal = GoalRules.current(h.game)!;
    expect(goal.done, isFalse);
    AskLumaSheet.open(tester.element(find.byType(WorldHome)));
    await h.settle(tester);
    final said = find.descendant(
      of: find.byKey(const Key('ask-luma-next')),
      matching: find.byType(RichText),
    );
    String words() => tester.widget<RichText>(said).text.toPlainText();
    expect(words(), 'Do this now: ${goal.def.text}');
    expect(find.textContaining('Next up'), findsNothing);
  });
}
