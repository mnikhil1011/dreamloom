import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/ui/widgets/common.dart';
import 'package:dreamloom/ui/shop/gifts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

/// 1.9: after eight ads in one sitting there are no more until a break. A
/// button that needs one must not promise anything then.
void main() {
  Finder key(String k) => find.byKey(Key(k));

  GameState watched(int ads) {
    final g = playedFor(const Duration(minutes: 60));
    return g.copyWith(offers: g.offers.copyWith(session: ads));
  }

  testWidgets('back after ten minutes: no "Collect x2" that pays x1', (
    tester,
  ) async {
    final h = AppHarness(save: watched(Offers.perSession));
    h.clock.advance(const Duration(minutes: 10));
    await h.pump(tester);
    expect(key('collect'), findsOneWidget);
    expect(key('collect-x2'), findsNothing);
    await h.tap(tester, 'collect');
    expect(key('welcome-back'), findsNothing);
  });

  testWidgets('one ad to go, or after a real break: "Collect x2"', (
    tester,
  ) async {
    for (final (ads, away) in [
      (Offers.perSession - 1, const Duration(minutes: 10)),
      (Offers.perSession, const Duration(minutes: 40)),
    ]) {
      await tester.pumpWidget(const SizedBox());
      final h = AppHarness(save: watched(ads));
      h.clock.advance(away);
      await h.pump(tester);
      expect(key('collect-x2'), findsOneWidget, reason: '$ads $away');
    }
  });

  testWidgets('Remove ads has nothing to count', (tester) async {
    final h = AppHarness(
      save: watched(Offers.perSession).copyWith(removeAds: true),
    );
    h.clock.advance(const Duration(minutes: 10));
    await h.pump(tester);
    expect(key('collect-x2'), findsOneWidget);
  });

  for (final (ads, on) in [(0, true), (Offers.perSession, false)]) {
    testWidgets('the shop after $ads ads', (tester) async {
      final h = AppHarness(save: watched(ads));
      await h.pump(tester);
      await h.settle(tester);
      await h.openTab(tester, 'Shop');
      await tester.scrollUntilVisible(
        key('stars-ad-go'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      for (final k in ['boost-ad-go', 'stars-ad-go']) {
        expect(
          tester.widget<PopButton>(key(k)).onPressed,
          on ? isNotNull : isNull,
          reason: k,
        );
      }
      expect(
        find.text('Back after a break'),
        // All but the builder's: nobody is building.
        on ? findsNothing : findsNWidgets(Gift.values.length - 1),
      );
    });
  }
}
