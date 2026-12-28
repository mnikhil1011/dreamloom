import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/ui/home/world_home.dart';
import 'package:dreamloom/ui/build/build_sheet.dart';
import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/config/goals.dart';
import 'package:dreamloom/config/offers.dart';
import 'package:dreamloom/config/social.dart';
import 'package:dreamloom/config/stations.dart';
import 'package:dreamloom/config/taps.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/services/audio_service.dart';
import 'package:dreamloom/services/nudge_service.dart';
import 'package:dreamloom/ui/home/station_cards.dart';
import 'package:dreamloom/ui/home/town_map.dart';
import 'package:dreamloom/ui/widgets/town_dock.dart';
import 'package:dreamloom/ui/world/world_painter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fixtures.dart';

/// A town after a few Dawns: every place open, someone at work in all.
GameState veteran() {
  final g = quietGame(dreamlight: 1e6);
  return withTown(
    g.copyWith(
      dawnCount: 3,
      totalEarned: 1e14,
      unlocked: {for (final u in Unlocks.schedule) u.id},
      looms: [
        for (var i = 0; i < g.looms.length; i++)
          const LoomState(level: 20, hasHelper: true),
      ],
      venues: g.venues.copyWith(goal: Goals.chain.length + 3),
      stats: g.stats.copyWith(playSeconds: 7200),
    ),
  );
}

/// 1.9, round 1: the small fixes a player sees.
void main() {
  Finder key(String k) => find.byKey(Key(k));
  bool washes(WidgetTester tester) => find
      .byWidgetPredicate((w) {
        final k = w.key;
        return k is ValueKey<String> && k.value.startsWith('level-glow-');
      })
      .evaluate()
      .isNotEmpty;

  testWidgets('the glow of a new Town Level plays once, not at every tab', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.settle(tester);
    h.c.debugSetGame(GrowthRules.addLevels(h.game, 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(washes(tester), isTrue);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(washes(tester), isFalse);
    for (final tab in ['Upgrades', 'Helpers', 'Shop', 'Town']) {
      await h.openTab(tester, tab);
      expect(washes(tester), isFalse, reason: tab);
    }
  });

  testWidgets('three round buttons in a column, away while a card is open', (
    tester,
  ) async {
    Social.on = true;
    addTearDown(() => Social.on = false);
    final v = veteran();
    final h = AppHarness(
      save: GrowthRules.raise(
        v.copyWith(islands: v.islands.copyWith(boatRepaired: true)),
        'game_bottle',
      ),
    );
    await h.pump(tester, width: 360, height: 800);
    await h.settle(tester);
    // Those of the places; what earns stands at the top.
    // The 2x button stands alone at the bottom left (2.0).
    final all = find.descendant(
      of: find.byType(WorldHome),
      matching: find.byWidgetPredicate(
        (w) => w is RoundButton && w.key != const Key('open-boost'),
      ),
    );
    expect(all, findsNWidgets(3));
    final xs = {
      for (final e in all.evaluate())
        tester.getCenter(find.byWidget(e.widget)).dx.round(),
    };
    expect(xs, hasLength(1), reason: 'one tidy column');
    for (final e in all.evaluate()) {
      final size = tester.getSize(find.byWidget(e.widget));
      expect(size.shortestSide, greaterThanOrEqualTo(48));
    }
    h.world.openCard('well');
    await h.settle(tester);
    expect(find.byType(RoundButton), findsNothing);
  });

  group('the arrows', () {
    test('small, smaller far out, then a dot', () {
      expect(StationFxLayout.badgeSize(1), 18);
      expect(StationFxLayout.badgeSize(1.6), 18);
      expect(StationFxLayout.badgeSize(0.7), closeTo(12.6, 1e-9));
      expect(StationFxLayout.badgeSize(0.69), 6);
      expect(StationFxLayout.badgeSize(1, dot: true), 6);
    });

    testWidgets('at most three, the rest dots; no hand once learned', (
      tester,
    ) async {
      final h = AppHarness(save: veteran().copyWith(dreamlight: 1e15));
      await h.pump(tester);
      await h.play(tester, const Duration(seconds: 1));
      final fx = [
        for (final s in h.world.town.scene.sprites)
          if (s.fx?.badge ?? false) s.fx!,
      ];
      expect(fx.length, greaterThan(3));
      expect(fx.where((f) => !f.dot), hasLength(3));
      expect(fx.where((f) => f.best && f.dot), isEmpty);
      expect(h.world.town.scene.hands, isFalse);
      // A Go brings the hand out for a moment.
      h.world.town.showHand();
      await h.play(tester, const Duration(seconds: 1));
      expect(h.world.town.scene.hands, isTrue);
      await h.play(tester, const Duration(seconds: 10));
      expect(h.world.town.scene.hands, isFalse);
    });
  });

  testWidgets('taps add up, a mote is caught, and no card opens', (
    tester,
  ) async {
    final h = AppHarness(save: veteran());
    await h.pump(tester);
    await h.settle(tester);
    int n() =>
        TapRules.stack(h.game, 'well', h.clock.now().millisecondsSinceEpoch);
    h.world.tapSprite('well');
    expect(n(), 1);
    expect(h.world.popTexts, contains('+10%'));
    expect(h.world.widget.home.selected, isNull);
    expect(h.world.widget.home.focus, 'well');
    h.world.tapSprite('well'); // too fast: a bounce
    expect(n(), 1);
    await h.play(tester, const Duration(seconds: 2));
    h.world.tapSprite('well');
    expect(n(), 2);
    await h.play(tester, const Duration(milliseconds: 200));
    expect(h.world.town.scene.byId('well')!.fx!.taps, 2);
    // One that hurries; the golden ones pay light instead.
    var turn = 1e6;
    while (TapRules.moteIsLight(
      h.game.copyWith(venues: h.game.venues.copyWith(nextMote: turn)),
    )) {
      turn++;
    }
    h.c.debugSetGame(
      h.game.copyWith(
        venues: h.game.venues.copyWith(mote: 'well', nextMote: turn),
      ),
    );
    await h.play(tester, const Duration(milliseconds: 200));
    expect(h.world.town.scene.byId('well')!.fx!.mote, isTrue);
    h.world.tapSprite('well');
    expect(h.game.venues.mote, isEmpty);
    expect(
      TapRules.factor(h.game, 'well', h.clock.now().millisecondsSinceEpoch),
      greaterThanOrEqualTo(Taps.moteMultiplier),
    );
  });

  testWidgets('Go: a locked place says what it needs', (tester) async {
    final g = gameWithLooms();
    final h = AppHarness(
      save: g.copyWith(
        unlocked: {'well', 'loom', 'post', 'upgrades'},
        totalEarned: 30,
      ),
    );
    await h.pump(tester);
    await h.settle(tester);
    h.world.goTo(const StationRef(StationId.library));
    await tester.pump(const Duration(milliseconds: 300));
    expect(h.world.widget.home.selected, isNull);
    await h.settle(tester);
    // The plot's own sheet: what it is, and the Town Level it opens at.
    expect(find.byType(BuildSheet), findsOneWidget);
    expect(find.textContaining('Town Level 17'), findsWidgets);
  });

  testWidgets('someone knocks when a request arrives, and a letter hangs '
      'over the board', (tester) async {
    final v = veteran();
    final h = AppHarness(
      save: v.copyWith(
        commissions: const [],
        commissionNextMs: appStart.millisecondsSinceEpoch + 1000,
        unlocked: {for (final u in Unlocks.schedule) u.id},
      ),
    );
    await h.pump(tester);
    await h.play(tester, const Duration(seconds: 3));
    expect(h.game.commissions, isNotEmpty);
    expect(h.audio.played, contains(Sfx.knock));
    expect(TownMap.workplace('helper_3'), 'loom_3');
  });

  testWidgets('the first press of 2x is a free hour, once', (tester) async {
    final g = quietGame();
    final h = AppHarness(
      save: g.copyWith(hintsSeen: g.hintsSeen.difference({Offers.giftHint})),
    );
    await h.pump(tester);
    expect(h.game.boostEndMs, 0);
    expect(find.text('Free!'), findsOneWidget);
    await h.tap(tester, 'open-boost');
    await tester.pump(const Duration(milliseconds: 300));
    final ends = h.game.boostEndMs;
    expect(ends, greaterThan(h.clock.now().millisecondsSinceEpoch));
    expect(find.text(Messages.giftHour), findsOneWidget);
    expect(h.ads.shown, isEmpty);
    // The next one is asked for, and only its own button plays the ad.
    await h.tap(tester, 'open-boost');
    await h.settle(tester);
    expect(h.ads.shown, isEmpty);
    expect(h.game.boostEndMs, ends);
    await h.tap(tester, 'ask-yes');
    await h.settle(tester);
    expect(h.ads.shown, [AdPlacement.boost]);
    expect(h.game.boostEndMs, greaterThan(ends));
  });

  testWidgets('the first show is when the game asks about notifications', (
    tester,
  ) async {
    final g = quietGame();
    final h = AppHarness(
      nudges: FakeNudges(),
      save: g.copyWith(
        settings: g.settings.copyWith(notifyAsked: false),
        venues: g.venues
            .copyWith(goal: Goals.chain.length)
            .withVenue('theater', const VenueState(level: 1)),
      ),
    );
    await h.pump(tester);
    await h.settle(tester);
    expect(key('nudge-ask'), findsNothing);
    h.c.startShow(Venues.theater, 0);
    await h.settle(tester);
    expect(key('nudge-ask'), findsOneWidget);
    await h.tap(tester, 'nudge-no');
    await h.settle(tester);
    expect(h.game.settings.notifyAsked, isTrue);
    expect(key('nudge-ask'), findsNothing);
  });
}
