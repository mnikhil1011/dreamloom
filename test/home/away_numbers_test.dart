import 'dart:async';

import 'package:dreamloom/config/moon_tree.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/core/clock.dart';
import 'package:dreamloom/game/engine/economy.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/home/venue_sheet.dart';
import 'package:dreamloom/ui/screens/moon_tree_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import 'home_test_utils.dart';

/// 1.8: helpers earn a share of playing while the player is away, with a
/// limit. What the clock tower and the Moon Tree promise must be what comes
/// in after a night.
void main() {
  double night(GameState s) {
    final from = DateTime.fromMillisecondsSinceEpoch(s.lastSeenMs);
    return Engine.computeOffline(s, from.add(const Duration(hours: 8))).earned;
  }

  GameState rich() {
    final q = playedFor(const Duration(minutes: 90));
    return Engine.tick(
      q,
      0,
      DateTime.fromMillisecondsSinceEpoch(q.lastSeenMs),
      DartRandomSource(1),
    ).copyWith(
      dawnCount: 3,
      skills: {for (final n in MoonTree.nodes) n.id},
      dreamlight: 1e12,
    );
  }

  GameState clock(GameState s, int level) => s.copyWith(
    venues: s.venues.withVenue(Venues.clock.id, VenueState(level: level)),
  );

  List<String> texts(WidgetTester tester) => [
    for (final p in tester.renderObjectList<RenderParagraph>(
      find.byType(RichText),
    ))
      p.text.toPlainText(),
  ];

  test('the clock tower adds what its tag says', () {
    for (final level in [1, 3, 9]) {
      final s = rich();
      final more = night(clock(s, level)) / night(clock(s, 0)) - 1;
      expect(
        VenueRules.percent(clock(s, level), Venues.clock),
        closeTo(more * 100, 0.51),
        reason: 'level $level',
      );
    }
  });

  testWidgets('its card says what one more level brings', (tester) async {
    final h = AppHarness(save: clock(rich(), 2));
    await h.pump(tester);
    showModalBottomSheet<void>(
      context: tester.element(find.byKey(const Key('dreamlight'))),
      builder: (_) => VenueSheet(venue: Venues.clock),
    );
    await h.settle(tester);
    final (now, then) = VenueRules.awayShares(h.game);
    expect(now, isNot(then));
    expect(texts(tester), contains('Upgrade: $now → $then'));
    expect(texts(tester), contains('$now of your earnings while away'));
  });

  testWidgets('a rank of the Moon Tree promises the real share', (
    tester,
  ) async {
    final h = AppHarness(save: rich().copyWith(moonRanks: {'helpers': 4}));
    await h.pump(tester);
    unawaited(MoonTreeScreen.open(tester.element(find.byTooltip('Journal'))));
    await h.settle(tester);
    await h.tap(tester, 'open-ranks');
    await tester.scrollUntilVisible(
      find.byKey(const Key('rank-helpers')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await h.settle(tester);
    String share(int rank) => VenueRules.shareText(
      Economy.offlineShare(h.game.copyWith(moonRanks: {'helpers': rank})),
    );
    expect(
      texts(tester),
      contains('${share(4)} → ${share(5)} of your earnings while away'),
    );
  });
}
