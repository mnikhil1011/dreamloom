import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';

/// QA (1.5 on the Android 8 emulator): with Settings open the whole sheet
/// was rebuilt on each game tick, and its volume sliders told the screen
/// reader so ten times a second. Android's own accessibility reader gave up
/// waiting for the screen to settle.
void main() {
  testWidgets('an open Settings sheet stays quiet while the town works', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final h = AppHarness(save: playedFor(const Duration(minutes: 12)));
    await h.pump(tester);
    h.c.dismissChest();
    await h.settle(tester, frames: 20);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester, frames: 30);
    expect(find.byKey(const Key('set-sound-volume')), findsOneWidget);

    var updates = 0;
    void count() => updates++;
    final owner =
        RendererBinding.instance.renderViews.first.owner!.semanticsOwner!
          ..addListener(count);
    final before = h.game.dreamlight;
    for (var i = 0; i < 50; i++) {
      h.clock.advance(const Duration(milliseconds: 100));
      h.c.advance();
      await tester.pump(const Duration(milliseconds: 100));
    }
    owner.removeListener(count);
    expect(h.game.dreamlight, greaterThan(before), reason: 'the town works');
    expect(updates, lessThanOrEqualTo(5));

    // It still follows its own settings.
    final was = h.game.settings.sound;
    await tester.tap(find.byKey(const Key('set-sound')));
    await h.settle(tester);
    final now = tester.widget<SwitchListTile>(
      find.byKey(const Key('set-sound')),
    );
    expect(now.value, !was);
    semantics.dispose();
  });
}
