// 1.9.1: a 2x boost that ended while the game asked "Spend 80 gems?" doubled
// what was taken; a bag from the Shop then held half of what it promised.
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/shop/get_sheet.dart';
import 'package:dreamloom/ui/shop/short_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

GameState _boosted() {
  final g = Engine.addBoost(quietGame().copyWith(stars: 4000), appStart, 1);
  return g.copyWith(settings: g.settings.copyWith(confirmSpend: true));
}

void main() {
  testWidgets('the gems shown are the gems taken', (tester) async {
    final h = AppHarness(save: _boosted());
    await h.pump(tester);
    final now = h.clock.now();
    final cost = h.game.dreamlight + LightRules.bag(h.game, 0, now) * 6;
    ShortSheet.open(h.world.context, cost: cost, gems: false).ignore();
    await h.settle(tester);
    await h.tap(tester, 'short-gems');
    await h.settle(tester);
    final dialog = tester.widget<Text>(
      find
          .descendant(
            of: find.byKey(const Key('spend-dialog')),
            matching: find.textContaining('Spend '),
          )
          .first,
    );
    final shown = int.parse(
      RegExp(r'\d+')
          .firstMatch(dialog.data ?? dialog.textSpan!.toPlainText())!
          .group(0)!,
    );
    h.c.debugSetGame(h.game.copyWith(boostEndMs: 0));
    await h.tap(tester, 'spend-yes');
    await h.settle(tester);
    expect(4000 - h.game.stars, inInclusiveRange(1, shown));
    expect(h.game.dreamlight, greaterThanOrEqualTo(cost));
  });

  testWidgets('a bag holds what it promised', (tester) async {
    final h = AppHarness(save: _boosted());
    await h.pump(tester, height: 1400);
    GetSheet.open(h.world.context).ignore();
    await h.settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('bag-1-go')),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('get-sheet')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final promised = LightRules.bag(h.game, 1, h.clock.now());
    await h.tap(tester, 'bag-1-go');
    await h.settle(tester);
    final light = h.game.dreamlight;
    h.c.debugSetGame(h.game.copyWith(boostEndMs: 0));
    await h.tap(tester, 'spend-yes');
    await h.settle(tester);
    expect(h.game.stars, 4000 - LightRules.bagGems(1));
    expect(h.game.dreamlight - light, greaterThanOrEqualTo(promised * 0.99));
  });
}
