import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/home_controller.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// QA (1.4 on the Android 8 emulator): Luma's hint bar ("Helpers are
/// coming!") had Flutter's yellow double underline, and it lay on top of
/// the small upgrade card, over its name and Upgrade button.
void main() {
  /// After the first upgrade: Luma waits for the loom helpers.
  Future<AppHarness> waiting(WidgetTester tester) async {
    var g = GameState.initial(appStart.millisecondsSinceEpoch);
    g = Engine.skipTutorial(g, appStart);
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    h.c.debugSetGame(
      g.copyWith(
        tutorialStep: 4,
        unlocked: {'well', 'loom', 'post'},
        hintsSeen: h.game.hintsSeen,
        dreamlight: 13,
      ),
    );
    await h.settle(tester);
    expect(find.byKey(const Key('luma-wait')), findsOneWidget);
    return h;
  }

  testWidgets('the hint text is not underlined', (tester) async {
    await waiting(tester);
    final text = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('luma-wait')),
        matching: find.textContaining('hire your first helper'),
      ),
    );
    final style = text.text.style!;
    expect(style.decoration ?? TextDecoration.none, TextDecoration.none);
  });

  testWidgets('the hint bar makes way for an open card', (tester) async {
    final h = await waiting(tester);
    final home = tester.widget<WorldHome>(find.byType(WorldHome)).home;
    for (final size in [PanelSize.peek, PanelSize.full]) {
      home
        ..select(StationRef.fromSprite('well'))
        ..setPanelSize(size);
      await h.settle(tester);
      expect(find.byKey(const Key('station-panel')), findsOneWidget);
      expect(find.byKey(const Key('luma-wait')), findsNothing, reason: '$size');
    }
    home.select(null);
    await h.settle(tester);
    expect(find.byKey(const Key('luma-wait')), findsOneWidget);
  });

  testWidgets('the bar never jumps back once helpers are there', (
    tester,
  ) async {
    final h = await waiting(tester);
    double bar() => tester
        .widget<SoftBar>(
          find.descendant(
            of: find.byKey(const Key('luma-wait')),
            matching: find.byType(SoftBar),
          ),
        )
        .value;
    // 69 of 70 earned, but most of it went into upgrades.
    h.c.debugSetGame(h.game.copyWith(totalEarned: 69));
    await h.settle(tester);
    final before = bar();
    h.c.debugSetGame(
      h.game.copyWith(
        dreamlight: h.game.dreamlight,
        unlocked: {...h.game.unlocked, 'loom_helper'},
      ),
    );
    await h.settle(tester);
    expect(bar(), greaterThanOrEqualTo(before - 0.02));
  });
}
