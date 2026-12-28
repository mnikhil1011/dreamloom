// 1.9.1: with gems rare, the chest said "Claim 1 gems", and achievements
// that pay shards alone showed "+0" gems.
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/content.dart';
import 'package:dreamloom/ui/screens/achievements_sheet.dart';
import 'package:dreamloom/ui/screens/dialogs.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  testWidgets('the chest says "1 gem"', (tester) async {
    expect(Balance.dailyChestStars.first, 1);
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    // Tomorrow's.
    h.clock.advance(const Duration(days: 1));
    ChestDialog.open(h.world.context, h.clock.now()).ignore();
    await h.settle(tester);
    expect(find.text('Claim 1 gems'), findsNothing);
    expect(find.text('Claim 1 gem'), findsOneWidget);
  });

  test('a prize in words', () {
    expect(rewardText(const Reward(stars: 1, shards: 1)), '1 gem, 1 shard');
    expect(rewardText(const Reward(stars: 5, shards: 2)), '5 gems, 2 shards');
  });

  testWidgets('no achievement offers 0 gems', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester, height: 2400);
    showGameSheet<void>(
      h.world.context,
      (_) => const AchievementsSheet(),
    ).ignore();
    await h.settle(tester);
    final claims = [
      for (final t in tester.widgetList<RichText>(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('claim-'),
          ),
          matching: find.byType(RichText),
        ),
      ))
        t.text.toPlainText(),
    ];
    expect(claims, isNotEmpty);
    expect(claims.where((t) => t.startsWith('0 ')), isEmpty);
  });
}
