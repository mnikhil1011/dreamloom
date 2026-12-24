import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/widgets/home_overlay.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// QA finding 33 (1.4): the town-news line and the "Rare dream" chip had
/// no X.
void main() {
  Finder key(String k) => find.byKey(Key(k));
  Finder closeOf(String k) =>
      find.descendant(of: key(k), matching: key('chip-close'));

  testWidgets('the town news closes, stays closed, and Settings brings it '
      'back', (tester) async {
    var h = AppHarness(save: quietGame().copyWith(dawnCount: 1));
    await h.pump(tester);
    expect(tester.getSize(closeOf('murmur')).shortestSide, 48);
    await tester.tap(closeOf('murmur'));
    await h.settle(tester);
    expect(key('murmur'), findsNothing);

    // After a restart too.
    final saved = h.game;
    await tester.pumpWidget(const SizedBox());
    h = AppHarness(save: saved, asIs: true);
    await h.pump(tester);
    expect(key('murmur'), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    await h.tap(tester, 'set-town-news');
    await tester.tap(find.byTooltip('Close').last);
    await h.settle(tester);
    expect(key('murmur'), findsOneWidget);
  });

  testWidgets('a swipe closes the town news', (tester) async {
    final h = AppHarness(save: quietGame().copyWith(dawnCount: 1));
    await h.pump(tester);
    await tester.fling(key('murmur'), const Offset(-300, 0), 1500);
    await h.settle(tester, frames: 20);
    expect(key('murmur'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the rare dream chip has an X', (tester) async {
    final h = AppHarness(
      save: quietGame()
          .withLoom(0, const LoomState(level: 5, hasHelper: true))
          .copyWith(rareNextAt: 50, rareMeter: 49.9),
    );
    await h.pump(tester);
    await h.play(tester, const Duration(seconds: 1));
    await h.settle(tester, frames: 4);
    await tester.pump(RevealToast.showFor);
    await h.settle(tester, frames: 4);
    expect(key('reveal-chip'), findsOneWidget);
    final x = find.descendant(
      of: find.ancestor(
        of: key('reveal-chip'),
        matching: find.byType(Dismissible),
      ),
      matching: key('chip-close'),
    );
    expect(tester.getSize(x).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(x);
    await h.settle(tester, frames: 2);
    expect(key('reveal-chip'), findsNothing);
    expect(key('reveal-chip-open'), findsNothing);
  });
}
