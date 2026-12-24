// The Dream League and clans on screen (1.7), over the practice server
// (pictures with CAPTURE_SCREENSHOTS=1).
import 'package:dreamloom/app/social_controller.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/social.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/practice_social.dart';
import 'package:dreamloom/ui/social/social_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';

GameState islander({int pearls = 3, int missions = 5}) {
  final g = quietGame();
  return g.copyWith(
    dawnCount: 4,
    stats: g.stats.copyWith(missionsDone: missions),
    islands: g.islands.copyWith(
      boatRepaired: true,
      visited: {IslandId.sleepsea},
      sea: g.islands.sea.copyWith(
        pearls: [pearls, ...g.islands.sea.pearls.skip(1)],
      ),
    ),
  );
}

void main() {
  setUp(() => Social.on = true);
  tearDown(() => Social.on = false);

  Future<void> shot(WidgetTester tester, String name) async {
    for (var i = 0; i < 3; i++) {
      await settleReal(tester, ms: 250);
      await tester.pump(const Duration(milliseconds: 30));
    }
    await capture(tester, const Key('screen'), name);
  }

  SocialModel model(AppHarness h) => h.container.read(socialProvider);

  Future<AppHarness> open(
    WidgetTester tester,
    SocialTab tab, {
    PracticeSocial? social,
    GameState? save,
  }) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(save: save ?? islander(), social: social);
    await h.pump(tester, width: 360, height: 760);
    h.c.dismissChest();
    await h.settle(tester, frames: 20);
    SocialSheet.open(
      tester.element(find.byKey(const Key('goals-button'))),
      tab: tab,
    );
    await h.settle(tester, frames: 20);
    return h;
  }

  testWidgets('the league: a seat with the first point, then the climb', (
    tester,
  ) async {
    final h = await open(tester, SocialTab.league);
    expect(find.byKey(const Key('league-start')), findsOneWidget);
    expect(find.text('Lantern League'), findsOneWidget);
    // Ways that need an island not reached yet stay out of the list.
    expect(find.text('Dive'), findsOneWidget);
    expect(find.text('Caravan'), findsNothing);

    final c = h.container.read(socialProvider.notifier);
    Future<void> missions(int n) async {
      await h.c.social(
        (g) => g.copyWith(
          stats: g.stats.copyWith(missionsDone: g.stats.missionsDone + n),
        ),
      );
      await c.score();
      await h.settle(tester);
    }

    await missions(9);
    expect(find.byKey(const Key('league-start')), findsNothing);
    expect(find.byKey(const Key('league-me')), findsOneWidget);
    expect(find.text('40 more points to move up'), findsOneWidget);
    expect(find.text('Dreamfolk'), findsWidgets);
    await missions(6);
    expect(find.text('You are moving up!'), findsOneWidget);
    await shot(tester, 'social_league');
    expect(tester.takeException(), isNull);
  });

  testWidgets('without a clan: look, ask, join', (tester) async {
    final h = await open(tester, SocialTab.clan);
    expect(find.byKey(const Key('find-clan')), findsOneWidget);
    await shot(tester, 'social_find_clan');
    await h.tap(tester, 'join-tide_folk');
    await h.settle(tester);
    expect(model(h).clan, isNull, reason: 'they answer first');
    await tester.enterText(find.byKey(const Key('clan-search')), 'nobody');
    await tester.pump(const Duration(milliseconds: 500));
    await h.settle(tester);
    expect(find.byKey(const Key('no-clans')), findsOneWidget);
    await h.tap(tester, 'quick-join');
    await h.settle(tester);
    expect(find.byKey(const Key('clan-title')), findsOneWidget);
    expect(h.game.social.clanLevel, 2);
    expect(find.text('Level 2: +4% while you are away'), findsOneWidget);
    await shot(tester, 'social_clan');
  });

  testWidgets('the chest pays, help is given and asked for', (tester) async {
    final h = await open(tester, SocialTab.clan);
    await h.tap(tester, 'quick-join');
    await h.settle(tester);
    expect(model(h).clanDot, isTrue);
    final stars = h.game.stars;
    await h.tap(tester, 'open-chest');
    await h.settle(tester);
    expect(h.game.stars, stars + 30, reason: 'two tiers');
    expect(find.byKey(const Key('open-chest')), findsNothing);
    expect(model(h).clanDot, isFalse);

    await h.tap(tester, 'give-help-minna');
    await h.settle(tester);
    expect(h.game.islands.sea.pearls.first, 2);
    await h.tap(tester, 'give-help-minna');
    await h.settle(tester);
    expect(h.game.islands.sea.pearls.first, 1);
    expect(find.byKey(const Key('give-help-minna')), findsNothing);
    expect(model(h).kindness, 14);

    await h.tap(tester, 'ask-pearl');
    await h.settle(tester);
    expect(find.byKey(const Key('my-help')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nothing to give: the button waits', (tester) async {
    final h = await open(tester, SocialTab.clan, save: islander(pearls: 0));
    await h.tap(tester, 'quick-join');
    await h.settle(tester);
    await tester.ensureVisible(find.byKey(const Key('give-help-minna')));
    await tester.tap(find.byKey(const Key('give-help-minna')));
    await h.settle(tester);
    expect(h.social.calls, isNot(contains('giveHelp')));
    expect(h.game.islands.sea.pearls.first, 0);
  });

  testWidgets('a clan of my own: made, changed, led, left', (tester) async {
    final h = await open(tester, SocialTab.clan);
    await h.tap(tester, 'make-clan');
    await tester.enterText(find.byKey(const Key('clan-name')), 'Tide Folk');
    await h.tap(tester, 'save-clan');
    await h.settle(tester);
    expect(find.text('Another clan has this name'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('clan-name')), 'Cloud Cats');
    await h.tap(tester, 'shape-5');
    await h.tap(tester, 'back-2');
    await shot(tester, 'social_make_clan');
    await h.tap(tester, 'save-clan');
    await h.settle(tester);
    expect(find.text('Cloud Cats'), findsOneWidget);
    expect(model(h).clan!.emblem.shape, 5);

    // Somebody asks to come in.
    h.social.clan!['asking'] = [
      {'uid': 'df_bram', 'name': 'Bram Lampkeeper', 'avatar': 'cap_sun'},
    ];
    await h.container.read(socialProvider.notifier).refreshClan();
    await h.settle(tester);
    expect(model(h).clanDot, isTrue);
    await h.tap(tester, 'clan-yes-df_bram');
    await h.settle(tester);
    await h.tap(tester, 'member-df_bram');
    await h.tap(tester, 'role');
    await h.settle(tester);
    expect(model(h).clan!.members.last.role.name, 'co');

    await h.tap(tester, 'edit-clan');
    await h.tap(tester, 'kind-ask');
    await h.tap(tester, 'dawns-more');
    await h.tap(tester, 'save-clan');
    await h.settle(tester);
    expect(model(h).clan!.minDawns, 1);
    expect(model(h).clan!.kind.name, 'ask');

    await h.tap(tester, 'leave-clan');
    await h.tap(tester, 'sure');
    await h.settle(tester);
    expect(find.byKey(const Key('find-clan')), findsOneWidget);
    expect(h.game.social.clanLevel, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tabs switch and show where something waits', (tester) async {
    final h = await open(tester, SocialTab.friends);
    expect(model(h).friendsDot, isTrue, reason: 'Tilly asks');
    expect(find.bySemanticsLabel('Friends, something waits'), findsOneWidget);
    await h.tap(tester, 'tab-league');
    await h.settle(tester);
    expect(find.byKey(const Key('league')), findsOneWidget);
    await h.tap(tester, 'tab-clan');
    await h.settle(tester);
    expect(find.byKey(const Key('find-clan')), findsOneWidget);
    await h.tap(tester, 'tab-friends');
    await h.settle(tester);
    expect(find.byKey(const Key('edit-me')), findsOneWidget);
  });
}
