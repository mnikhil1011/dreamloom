import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/core/number_format.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

/// What each main screen shows for a given game: the right numbers, the
/// right buttons enabled, and nothing that shouldn't be there.
void main() {
  /// The button with [key]: a PopButton, or the one inside a BuyButton.
  PopButton button(WidgetTester tester, String key) => tester.widget<PopButton>(
    find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(PopButton),
      matchRoot: true,
    ),
  );

  Finder text(String s) => find.textContaining(s, findRichText: true);

  /// Looms 1–3 owned at different stages, loom 1 with a helper.
  GameState midGame({double dreamlight = 5000}) =>
      quietGame(dreamlight: dreamlight)
          .withLoom(0, const LoomState(level: 30, hasHelper: true))
          .withLoom(1, const LoomState(level: 12))
          .withLoom(2, const LoomState(level: 1));

  group('top bar', () {
    testWidgets('dreamlight, income and stars', (tester) async {
      final g = midGame().copyWith(stars: 145);
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.settle(tester, frames: 30); // count-up finishes
      final income = Engine.stationRates(
        h.game,
        h.clock.now(),
        automatedOnly: true,
      ).income;
      expect(
        find.text(formatNumber(h.game.dreamlight, digits: 4)),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('income'))).data,
        startsWith('+${formatNumber(income)}/s'),
      );
      expect(find.text('145'), findsOneWidget);
      expect(text('2x 3h'), findsNothing, reason: 'no boost running');
      expect(text('2x 1h'), findsNothing, reason: 'no boost running');
    });

    testWidgets('a running boost shows its time left', (tester) async {
      final g = midGame().copyWith(
        boostEndMs: appStart
            .add(const Duration(hours: 3, minutes: 30))
            .millisecondsSinceEpoch,
      );
      final h = AppHarness(save: g);
      await h.pump(tester);
      expect(text('2x 3h 30m'), findsOneWidget);
    });
  });

  testWidgets('the boost countdown ticks down while you watch', (tester) async {
    final g = quietGame().copyWith(
      boostEndMs: appStart
          .add(const Duration(hours: 1, minutes: 30))
          .millisecondsSinceEpoch,
    );
    final h = AppHarness(save: g);
    await h.pump(tester);
    expect(text('2x 1h 30m'), findsOneWidget);
    await h.play(tester, const Duration(minutes: 2));
    expect(text('2x 1h 28m'), findsOneWidget);
  });

  group('Town', () {
    testWidgets('owned, next and later looms', (tester) async {
      final h = AppHarness(save: midGame(dreamlight: 1e12));
      await h.pump(tester);
      // Owned looms show their level on their card.
      await h.openCard(tester, 'loom_1');
      expect(text('Lv 12'), findsOneWidget);
      // The next loom is an empty plot to build on; later ones are not on
      // the map yet.
      await h.tapMap(tester, 'loom_3'); // an empty plot opens its card
      await h.settle(tester);
      expect(text(Balance.looms[3].title), findsWidgets);
      await h.scrollTo(tester, find.byKey(const Key('build-loom_3')));
      expect(button(tester, 'build-loom_3').onPressed, isNotNull);
      expect(await h.tapMap(tester, 'loom_5'), isFalse);
    });

    testWidgets('Upgrade is enabled exactly when affordable', (tester) async {
      final g = midGame(dreamlight: 0);
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.openCard(tester, 'loom_1');
      expect(button(tester, 'card-up-x1').onPressed, isNull);
      h.c.debugSetGame(h.game.copyWith(dreamlight: 1e9));
      await h.settle(tester);
      // (So much dreamlight opens new districts, whose reveal closes the
      // card: open it again.)
      if (find.byKey(const Key('card-up-x1')).evaluate().isEmpty) {
        await h.openCard(tester, 'loom_1');
      }
      expect(button(tester, 'card-up-x1').onPressed, isNotNull);
    });

    testWidgets('tapping a manual loom starts its cycle; helped looms '
        'need no tap', (tester) async {
      final h = AppHarness(save: midGame());
      await h.pump(tester);
      // The helped loom spins on its own; tapping it changes nothing.
      await h.play(tester, const Duration(seconds: 1));
      expect(h.game.looms[0].running, isTrue);
      final before = h.game;
      await h.tapMap(tester, 'loom_0');
      expect(h.game.stats.taps, before.stats.taps);
      await h.tapMap(tester, 'loom_1');
      expect(h.game.looms[1].running, isTrue);
    });
  });

  group('Helpers', () {
    testWidgets('hired, hireable and not yet available', (tester) async {
      final h = AppHarness(
        save: midGame(dreamlight: Balance.looms[1].helperCost),
      );
      await h.pump(tester);
      await h.openTab(tester, 'Helpers');
      await h.scrollTo(tester, find.byKey(const Key('helper-1')));
      expect(find.text(Balance.looms[0].helperName), findsOneWidget);
      expect(find.byKey(const Key('hire-0')), findsNothing, reason: 'hired');
      expect(button(tester, 'hire-1').onPressed, isNotNull);
      expect(
        tester.widget<BuyButton>(find.byKey(const Key('hire-2'))).state,
        BuyState.short,
        reason: 'too dear',
      );
      await h.scrollTo(tester, find.byKey(const Key('hire-5')));
      expect(button(tester, 'hire-5').onPressed, isNull, reason: 'no loom');
      expect(text('Build the ${Balance.looms[5].title} first'), findsOneWidget);
    });
  });

  group('Shop', () {
    testWidgets('owned items say Owned; starter pack only while offered', (
      tester,
    ) async {
      final g = midGame().copyWith(removeAds: true);
      final h = AppHarness(save: g);
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      expect(find.byKey(const Key('buy-remove_ads')), findsNothing);
      await h.scrollTo(tester, find.byKey(const Key('product-remove_ads')));
      expect(find.text('Owned'), findsOneWidget);
      await h.scrollTo(tester, find.byKey(const Key('boost-ad')));
      final offered = Engine.starterPackOffered(h.game, appStart);
      expect(
        find.byKey(const Key('product-starter_pack')),
        offered ? findsOneWidget : findsNothing,
      );
      // Past the 72 h window the offer is gone.
      h.clock.advance(const Duration(hours: 73));
      h.c.debugSetGame(h.game);
      await h.openTab(tester, 'Town');
      await h.openTab(tester, 'Shop');
      expect(find.byKey(const Key('product-starter_pack')), findsNothing);
    });

    testWidgets('remove_ads turns ad buttons into free ones', (tester) async {
      final h = AppHarness(save: midGame().copyWith(removeAds: true));
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      await h.scrollTo(tester, find.byKey(const Key('stars-ad')));
      expect(find.textContaining('Watch ad'), findsNothing);
      expect(find.textContaining('Free'), findsWidgets);
    });

    testWidgets('without enough gems a tap says how to get them', (
      tester,
    ) async {
      final h = AppHarness(save: midGame().copyWith(stars: 0));
      await h.pump(tester);
      await h.openTab(tester, 'Shop');
      await h.scrollTo(tester, find.byKey(const Key('boost-stars-go')));
      await h.tap(tester, 'boost-stars-go');
      await h.settle(tester);
      expect(find.byKey(const Key('short-shop')), findsOneWidget);
      expect(h.game.stars, 0);
    });
  });
}
