import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/home/home_controller.dart';
import 'package:dreamloom/ui/widgets/hold_buy.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// Round 5 of 2.0: every tap feels good. Price tags on the buildings, hold
/// to buy, buying many at once, and numbers from what works by itself.
void main() {
  Finder key(String k) => find.byKey(Key(k));

  GameState town({int loom = 5, double light = 1e6}) {
    final g = quietGame();
    return g
        .withLoom(0, g.looms[0].copyWith(level: loom, hasHelper: true))
        .withStation(StationId.well, g.well.copyWith(level: 5))
        .copyWith(dreamlight: light);
  }

  group('how many a button buys', () {
    final now = DateTime.fromMillisecondsSinceEpoch(1800000000000);

    test('up to the next doubling, or one before a new look', () {
      // 10 is a look (a builder makes it): 9 is as far as it goes.
      expect(Economy.levelsToStar(5), 4);
      expect(Economy.levelsToStar(9), 1);
      // 75 doubles but looks the same.
      expect(Economy.levelsToStar(60), 15);
      expect(Economy.levelsToStar(74), 1);
    });

    test('the price shown is the price paid, for every size', () {
      for (final mode in GameController.cardModes) {
        final g = town(loom: 30);
        final step = StepUps.next(g, StationId.looms, now, mode: mode)!;
        final after = Engine.buyLevels(g, 0, mode, now);
        expect(after.looms[0].level - 30, step.count, reason: '$mode');
        expect(
          g.dreamlight - after.dreamlight,
          closeTo(step.cost, step.cost * 1e-6),
          reason: '$mode',
        );
        expect(step.after, greaterThan(step.before));
      }
    });

    test('max never costs more than there is', () {
      for (final light in [1.0, 5e2, 1e4, 3e7]) {
        final g = town(loom: 30, light: light);
        final step = StepUps.next(g, StationId.looms, now, mode: BuyMode.max)!;
        if (step.count > 1) expect(step.cost, lessThanOrEqualTo(light));
      }
    });

    test('stars count the doublings', () {
      expect(StepUps.stars(town(loom: 9), StationId.looms), 0);
      expect(StepUps.stars(town(loom: 26), StationId.looms), 2);
      expect(
        StepUps.stars(town(loom: Balance.maxLevel), StationId.looms),
        Balance.milestoneLevels.length,
      );
    });
  });

  group('hold to buy', () {
    Future<List<int>> hold(
      WidgetTester tester,
      Bought Function(int n) what,
      Duration time,
    ) async {
      final at = <int>[];
      var ms = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: HoldBuy(
              onBuy: (_) {
                at.add(ms);
                return what(at.length);
              },
              builder: (context, tap) => GestureDetector(
                onTap: tap,
                child: const SizedBox(
                  key: Key('b'),
                  width: 80,
                  height: 60,
                  child: ColoredBox(color: Colors.red),
                ),
              ),
            ),
          ),
        ),
      );
      final g = await tester.startGesture(tester.getCenter(key('b')));
      while (ms < time.inMilliseconds) {
        ms += 10;
        await tester.pump(const Duration(milliseconds: 10));
      }
      await g.up();
      await tester.pump();
      return at;
    }

    testWidgets('a quick tap buys once', (tester) async {
      expect(
        await hold(tester, (_) => Bought.one, const Duration(milliseconds: 80)),
        hasLength(1),
      );
    });

    testWidgets('held, it goes faster and faster', (tester) async {
      final at = await hold(
        tester,
        (_) => Bought.one,
        const Duration(seconds: 4),
      );
      expect(at.length, greaterThan(15));
      expect(at.first, inInclusiveRange(440, 470));
      expect(at[1] - at[0], inInclusiveRange(290, 320));
      expect(at.last - at[at.length - 2], lessThanOrEqualTo(80));
    });

    testWidgets('it takes a breath at a doubling', (tester) async {
      final at = await hold(
        tester,
        (n) => n == 3 ? Bought.star : Bought.one,
        const Duration(seconds: 3),
      );
      expect(at[3] - at[2], greaterThanOrEqualTo(690));
    });

    testWidgets('it ends with the money, without one buy more', (tester) async {
      final at = await hold(
        tester,
        (n) => n < 4 ? Bought.one : Bought.nothing,
        const Duration(seconds: 4),
      );
      expect(at, hasLength(4));
    });
  });

  group('price tags on the map', () {
    testWidgets('a tap hurries the building and shows its price, no card', (
      tester,
    ) async {
      final h = AppHarness(save: town());
      await h.pump(tester);
      await h.settle(tester);
      expect(await h.tapMap(tester, 'loom_0'), isTrue);
      await h.settle(tester);
      expect(h.world.widget.home.panelSize, PanelSize.closed);
      expect(key('chip-buy-loom_0'), findsOneWidget);
      for (final k in ['chip-buy-loom_0', 'chip-more-loom_0']) {
        final s = tester.getSize(key(k));
        expect(s.height, greaterThanOrEqualTo(48));
        expect(s.width, greaterThanOrEqualTo(48));
      }

      await tester.tap(key('chip-buy-loom_0'));
      await h.settle(tester);
      expect(h.game.looms[0].level, 6);
      expect(h.world.widget.home.selected, isNull);

      await tester.tap(key('chip-more-loom_0'));
      await h.settle(tester);
      expect(h.world.widget.home.selected?.spriteId, 'loom_0');
    });

    testWidgets('held, it buys on and stops before the new look', (
      tester,
    ) async {
      final h = AppHarness(save: town());
      await h.pump(tester);
      await h.settle(tester);
      await h.tapMap(tester, 'loom_0');
      await h.settle(tester);
      final g = await tester.startGesture(
        tester.getCenter(key('chip-buy-loom_0')),
        kind: PointerDeviceKind.touch,
      );
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await g.up();
      await h.settle(tester);
      // The look at 10 went to a builder.
      expect(h.game.looms[0].level, 9);
      expect(h.game.growth.jobs.map((j) => j.id), contains('loom_0'));
      expect(key('chip-buy-loom_0'), findsNothing);
    });

    testWidgets('too poor: the tag says so and offers a way', (tester) async {
      final h = AppHarness(save: town(light: 1));
      await h.pump(tester);
      await h.settle(tester);
      await h.tapMap(tester, 'loom_0');
      await h.settle(tester);
      await tester.tap(key('chip-buy-loom_0'));
      await h.settle(tester);
      expect(h.game.looms[0].level, 5);
      expect(tester.takeException(), isNull);
    });
  });

  group('the card', () {
    testWidgets('its round switch goes x1, x10, star, Max and is kept', (
      tester,
    ) async {
      final h = AppHarness(save: town(loom: 30));
      await h.pump(tester, width: 320, height: 640, textScale: 1.3);
      await h.settle(tester);
      await h.openCard(tester, 'loom_0');
      final seen = [h.game.settings.buyMode];
      for (var i = 0; i < 3; i++) {
        await tester.tap(key('card-mode'));
        await h.settle(tester);
        seen.add(h.game.settings.buyMode);
        expect(tester.takeException(), isNull);
      }
      expect(seen, [for (final m in GameController.cardModes) m.index]);
      expect(
        Settings.fromJson(h.game.settings.toJson()).buyMode,
        BuyMode.max.index,
      );
      final before = h.game.looms[0].level;
      await tester.tap(key('card-up-x1'));
      await h.settle(tester);
      expect(h.game.looms[0].level, greaterThan(before + 1));
    });
  });

  group('what the town makes', () {
    testWidgets('helpers show their numbers, one building at a time', (
      tester,
    ) async {
      final h = AppHarness(save: town());
      await h.pump(tester);
      await h.settle(tester);
      final w = h.world;
      final t = h.c.now;
      w.earnings(h.game, t);
      final n = w.popTexts.length;
      w.earnings(h.game, t.add(const Duration(milliseconds: 3000)));
      expect(w.popTexts.length, n + 1);
      expect(w.popTexts.last, startsWith('+'));
      w.earnings(h.game, t.add(const Duration(milliseconds: 3200)));
      expect(w.popTexts.length, n + 1, reason: 'too soon for the next');
    });

    testWidgets('a newcomer waits in a crate until it is tapped', (
      tester,
    ) async {
      final h = AppHarness(save: town());
      await h.pump(tester);
      await h.settle(tester);
      h.world.deliver('helper_0', 'loom_0');
      await tester.pump();
      expect(key('crate-helper_0'), findsOneWidget);
      await tester.tap(key('crate-helper_0'));
      await h.settle(tester);
      expect(key('crate-helper_0'), findsNothing);
      expect(h.world.popTexts, contains('Works by itself now!'));
      await tester.pump(const Duration(seconds: 9));
    });
  });

  testWidgets('for a left hand the buttons change sides', (tester) async {
    final g = town();
    final h = AppHarness(
      save: g.copyWith(settings: g.settings.copyWith(leftHand: true)),
    );
    await h.pump(tester);
    await h.settle(tester);
    expect(tester.getCenter(key('open-boost')).dx, greaterThan(180));
    expect(tester.takeException(), isNull);
  });
}
