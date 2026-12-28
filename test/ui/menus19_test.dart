// 1.9 round 3: the six kinds over Build and Upgrades, the best three, the
// cards of a plot with a choice, and a rebuild.
import 'package:dreamloom/config/roster.dart';
import 'package:dreamloom/config/venues.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/venues_state.dart';
import 'package:dreamloom/ui/build/choices_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';

Finder key(String k) => find.byKey(Key(k));

GameState town(int level, {double light = 1e12, int gems = 0}) {
  var g = quietGame(dreamlight: light);
  g = g.copyWith(
    stars: gems,
    growth: g.growth.copyWith(town: level + 0.2, jobs: const []),
  );
  for (final b in Roster.all.where((b) => b.level < level)) {
    g = GrowthRules.raise(g, b.id);
  }
  return g;
}

/// Without [id], as if never built.
GameState without(GameState g, String id) =>
    g.copyWith(venues: g.venues.withVenue(id, const VenueState()));

void main() {
  Future<AppHarness> open(WidgetTester t, GameState g, String tab) async {
    final h = AppHarness(save: g, asIs: true);
    await h.pump(t);
    await h.openTab(t, tab);
    return h;
  }

  testWidgets('any building is two taps away, in both menus', (tester) async {
    final g = town(12);
    final h = await open(tester, g, 'Upgrades');
    for (final group in BuildGroup.values) {
      await h.tap(tester, 'group-${group.name}');
      final all = Upgrades.buildings(g, group);
      if (all.isEmpty) {
        await h.scrollTo(tester, key('upgrades-none'));
        continue;
      }
      await h.scrollTo(tester, key('station-row-${all.last}'));
      expect(key('station-row-${all.last}'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: group.name);
    }
  });

  testWidgets('a dot says "new here", and goes once looked at', (tester) async {
    final g = without(without(town(6), 'theater'), 'well2');
    final h = await open(tester, g, 'Build');
    final kinds = {
      for (final b in GrowthRules.open(g))
        if (GrowthRules.canBuild(g, b)) b.tab,
    };
    expect(kinds.length, greaterThan(1));
    for (final k in kinds) {
      await h.tap(tester, 'group-${k.name}');
      expect(key('group-dot-${k.name}'), findsNothing);
    }
    for (final k in BuildGroup.values) {
      expect(key('group-dot-${k.name}'), findsNothing);
    }
  });

  testWidgets('three best on top; Go flies to the building', (tester) async {
    final h = await open(tester, town(9, light: 1e15), 'Upgrades');
    expect(key('recommended'), findsOneWidget);
    final best = Upgrades.best(h.game, h.clock.now());
    expect(best, hasLength(3));
    final first = key('best-${best.first.building}');
    expect(first, findsOneWidget);
    // The first is bought right here (2.0).
    final light = h.game.dreamlight;
    await tester.tap(key('best-buy'));
    await h.settle(tester);
    expect(h.game.dreamlight, lessThan(light));
    // The others show the way.
    final go = find.descendant(
      of: key('recommended'),
      matching: find.text('Go'),
    );
    await tester.tap(go.first);
    await h.settle(tester, frames: 20);
    expect(key('upgrades-list').hitTestable(), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Can buy now" hides what is too dear', (tester) async {
    final h = await open(tester, town(9, light: 0), 'Upgrades');
    await h.tap(tester, 'group-weave');
    await h.scrollTo(tester, key('station-row-loom_0'));
    h.c.debugSetGame(h.game.copyWith(dreamlight: 0));
    await h.scrollTo(tester, key('can-buy-now'));
    await h.tap(tester, 'can-buy-now');
    expect(key('station-row-loom_0'), findsNothing);
    await h.scrollTo(tester, key('upgrades-none'));
    h.c.debugSetGame(h.game.copyWith(dreamlight: 1e20));
    await h.settle(tester);
    await h.scrollTo(tester, key('station-row-loom_0'));
    expect(key('station-row-loom_0'), findsOneWidget);
  });

  testWidgets('one level from the list', (tester) async {
    final h = await open(tester, town(9, light: 1e15), 'Upgrades');
    await h.tap(tester, 'group-weave');
    final before = h.game.looms[0].level;
    await h.scrollTo(tester, key('station-up-loom_0'));
    await h.tap(tester, 'station-up-loom_0');
    expect(
      h.game.looms[0].level > before ||
          GrowthRules.jobAt(h.game, 'loom_0') != null,
      isTrue,
    );
  });

  testWidgets('pick a well: a tap on a card, a tap on Build', (tester) async {
    final h = await open(tester, without(town(6), 'well2'), 'Build');
    await h.tap(tester, 'group-gather');
    // Its button on the tile shows the choice first.
    await h.scrollTo(tester, key('choose-venue_well2'));
    await h.tap(tester, 'choose-venue_well2');
    await h.settle(tester);
    expect(find.byType(ChoiceCards), findsOneWidget);
    expect(h.game.growth.jobs, isEmpty);
    expect(find.text('Suits you'), findsOneWidget);
    await h.tap(tester, 'choice-water');
    await h.tap(tester, 'build-venue_well2');
    await h.settle(tester);
    expect(h.game.growth.picks['venue_well2'], 'water');
    expect(h.game.growth.jobs.single.id, 'venue_well2');
    // The site has the name of what was picked, and asks nothing more.
    final face = VenueRules.face(h.game, Venues.well2);
    expect(face.pick, 'water');
    final site = find.byKey(const Key('build-sheet'));
    expect(
      find.descendant(of: site, matching: find.text(face.name)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: site, matching: find.text(face.line)),
      findsOneWidget,
    );
    expect(find.textContaining('You pick which'), findsNothing);
  });

  testWidgets('change it: one free a day, the level stays', (tester) async {
    final g = town(7, gems: 100);
    final h = await open(
      tester,
      g.copyWith(
        venues: g.venues.withVenue('well2', const VenueState(level: 5)),
      ),
      'Town',
    );
    h.world.openCard('venue_well2');
    await h.settle(tester);
    await h.tap(tester, 'choice-change');
    await h.settle(tester);
    expect(key('change-sheet'), findsOneWidget);
    await h.tap(tester, 'choice-mist');
    await h.tap(tester, 'change-go');
    await h.settle(tester);
    expect(h.game.growth.jobs.single.to, 'mist');
    expect(h.game.stars, 100);
    await h.play(tester, const Duration(seconds: 125));
    await h.settle(tester);
    expect(h.game.growth.picks['venue_well2'], 'mist');
    expect(h.game.venues.venue('well2').level, 5);
    expect(tester.takeException(), isNull);
  });
}
