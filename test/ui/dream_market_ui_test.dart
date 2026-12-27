import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

void main() {
  // The harness starts on some day; the market needs a Wednesday.
  final wednesday = DateTime(
    appStart.year,
    appStart.month,
    appStart.day + (DateTime.wednesday - appStart.weekday) % 7,
    12,
  );

  AppHarness town({double rest = 0}) {
    final g = quietGame();
    return AppHarness(
      now: wednesday,
      save: g.copyWith(
        dreamlight: 1e12,
        lastSeenMs: wednesday.millisecondsSinceEpoch,
        growth: g.growth.copyWith(town: 20, rest: rest),
      ),
    );
  }

  testWidgets('a stall of the market gives its goods for light', (
    tester,
  ) async {
    final h = town();
    await h.pump(tester);
    await h.openTab(tester, 'Shop');
    await h.scrollTo(tester, find.byKey(const Key('market-buy-shards')));
    final shards = h.game.shards;
    await h.tap(tester, 'market-buy-shards');
    expect(h.game.shards, shards + 3);
    expect(MarketRules.ready(h.game, h.clock.now()), lessThan(4));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a decoration goes up from the Build menu', (tester) async {
    final h = town();
    await h.pump(tester);
    await h.openTab(tester, 'Build');
    await h.tap(tester, 'group-weave');
    await h.scrollTo(tester, find.byKey(const Key('decor-buy-weave')));
    await h.tap(tester, 'decor-buy-weave');
    expect(DecorRules.count(h.game, BuildGroup.weave), 1);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a rested town says so on its level', (tester) async {
    final h = town(rest: 0.3);
    await h.pump(tester);
    expect(find.byKey(const Key('town-rested')), findsOneWidget);
    await h.tap(tester, 'town-level');
    expect(find.byKey(const Key('town-rested-line')), findsOneWidget);
  });
}
