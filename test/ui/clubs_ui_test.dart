// The Dream League and clans on screen (1.7), over the practice server
// (pictures with CAPTURE_SCREENSHOTS=1).
import 'package:dreamloom/app/social_controller.dart';
import 'package:dreamloom/config/islands.dart';
import 'package:dreamloom/config/social.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/engine/nudges.dart';
import 'package:dreamloom/game/engine/social.dart';
import 'package:dreamloom/game/model/social_state.dart';
import 'package:dreamloom/services/nudge_service.dart';
import 'package:dreamloom/services/practice_social.dart';
import 'package:dreamloom/services/push_service.dart';
import 'package:dreamloom/ui/social/safety.dart';
import 'package:dreamloom/ui/social/social_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../world/world_test_utils.dart';

GameState islander({int pearls = 3, int missions = 5, bool rules = false}) {
  final g = quietGame();
  return g.copyWith(
    dawnCount: 4,
    social: SocialState(rules: rules),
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
    FakeNudges? nudges,
    FakePush? push,
  }) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(
      save: save ?? islander(),
      social: social,
      nudges: nudges ?? const NoNudges(),
      push: push ?? const NoPush(),
    );
    await h.pump(tester, width: 360, height: 760);
    h.c.dismissChest();
    await h.settle(tester, frames: 20);
    SocialSheet.open(
      tester.element(find.byKey(const Key('journal'))),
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
    expect(find.text('22 more points to move up'), findsOneWidget);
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
    expect(find.text('Level 2: more while you are away'), findsOneWidget);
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
    expect(h.game.stars, stars + 6, reason: 'two tiers');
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

  testWidgets('a clanmate needs help: a dot until it was seen', (tester) async {
    for (final pearls in [3, 0]) {
      final h = await open(
        tester,
        SocialTab.friends,
        save: islander(pearls: pearls),
      );
      final c = h.container.read(socialProvider.notifier);
      bool dot() => h.container.read(socialDotsProvider).clan;
      await c.quickJoin();
      await c.openChest();
      await h.settle(tester);
      expect(model(h).clanDot, isFalse);
      expect(dot(), pearls > 0, reason: 'only with something to give');
      if (pearls > 0) {
        await h.tap(tester, 'tab-clan');
        await h.settle(tester);
        expect(dot(), isFalse, reason: 'seen');
        await c.refreshClan();
        expect(dot(), isFalse);
        (h.social.clan!['help']! as List).add({
          'id': 'help-oru',
          'uid': 'df_oru',
          'name': 'Oru',
          'item': 'pearl',
          'need': 5,
          'got': 0,
          'gave': 0,
        });
        await h.tap(tester, 'tab-friends');
        await c.refreshClan();
        await h.settle(tester);
        expect(dot(), isTrue, reason: 'a new request');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the clan offers notifications, and the league its reminder', (
    tester,
  ) async {
    final phone = FakeNudges();
    final h = await open(
      tester,
      SocialTab.clan,
      social: PracticeSocial()..now = () => appStart,
      nudges: phone,
      push: FakePush(),
    );
    await h.tap(tester, 'quick-join');
    await h.settle(tester);
    expect(find.byKey(const Key('notify-me')), findsOneWidget);
    await shot(tester, 'social_clan_notify');
    final c = h.container.read(socialProvider.notifier);
    await h.tap(tester, 'notify-me');
    await h.settle(tester);
    expect(find.byKey(const Key('notify-me')), findsNothing);
    expect(h.game.settings.notifyFriends, isTrue);

    bool planned() => phone.scheduled.any((n) => n.kind == NudgeKind.league);
    await h.c.onPause();
    expect(planned(), isFalse, reason: 'no points this week');
    h.c.onResume();
    await h.c.social(
      (g) => g.copyWith(
        stats: g.stats.copyWith(missionsDone: g.stats.missionsDone + 1),
      ),
    );
    await c.score(always: true);
    expect(model(h).league!.points, greaterThan(0));
    await h.c.onPause();
    expect(planned(), isTrue);
    h.c.onResume();
    await h.settle(tester);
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

  testWidgets('practice clans have the members their line promises', (
    tester,
  ) async {
    for (final id in ['quiet_owls', 'house_moon']) {
      final h = await open(tester, SocialTab.clan);
      final line = h.social.clans.firstWhere((c) => c['id'] == id);
      await h.tap(tester, 'join-$id');
      await h.settle(tester);
      final clan = model(h).clan!;
      expect(clan.members, hasLength((line['count']! as int) + 1));
      expect(
        {for (final m in clan.members) m.card.uid}.length,
        clan.members.length,
      );
      expect(
        clan.chest.points,
        clan.members.fold(0, (sum, m) => sum + m.points),
      );
      expect(clan.chest.tiers, 2);
      if (id == 'quiet_owls') {
        await tester.drag(find.byType(SocialSheet), const Offset(0, -520));
        await h.settle(tester, frames: 20);
        await shot(tester, 'social_members');
      }
      // Nobody in it is a dead end.
      await h.tap(tester, 'member-df_crowd_0');
      await h.settle(tester);
      expect(find.byKey(const Key('profile')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the practice note stands on the Friends page only', (
    tester,
  ) async {
    final h = await open(tester, SocialTab.friends);
    const note = Key('practice-note');
    expect(find.byKey(note), findsOneWidget);
    for (final t in ['league', 'clan', 'chat']) {
      await h.tap(tester, 'tab-$t');
      await h.settle(tester);
      expect(find.byKey(note), findsNothing, reason: t);
    }
  });

  testWidgets('a clan of my own: made, changed, led, left', (tester) async {
    final h = await open(tester, SocialTab.clan, save: islander(rules: true));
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
    expect(model(h).clan!.minDawns, 5);
    expect(model(h).clan!.kind.name, 'ask');

    await h.tap(tester, 'leave-clan');
    await h.tap(tester, 'sure');
    await h.settle(tester);
    expect(find.byKey(const Key('find-clan')), findsOneWidget);
    expect(h.game.social.clanLevel, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the league reminder outlives a start without internet', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    final server = PracticeSocial();
    final base = islander();
    final wants = base.copyWith(
      settings: base.settings.copyWith(notifyFriends: true),
    );
    Future<(AppHarness, FakeNudges)> play(GameState save) async {
      final phone = FakeNudges();
      final h = AppHarness(save: save, social: server, nudges: phone);
      server.now = () => h.c.now;
      await h.pump(tester, width: 360, height: 760);
      h.c.dismissChest();
      await h.settle(tester, frames: 20);
      return (h, phone);
    }

    final (h, phone) = await play(wants);
    server.leaguePoints = 40;
    await h.container.read(socialProvider.notifier).score(always: true);
    await h.c.onPause();
    expect(phone.scheduled.map((n) => n.kind), contains(NudgeKind.league));

    // Later without internet, only for a look: leaving plans anew.
    final saved = GameState.fromJson(h.game.toJson());
    await tester.pumpWidget(const SizedBox());
    server.online = false;
    final (off, later) = await play(saved);
    await off.c.onPause();
    expect(later.scheduled.map((n) => n.kind), contains(NudgeKind.league));

    // Deleting the account ends it.
    server.online = true;
    await off.container.read(socialProvider.notifier).deleteAccount();
    await off.c.onPause();
    expect(
      later.scheduled.map((n) => n.kind),
      isNot(contains(NudgeKind.league)),
    );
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

  testWidgets('a request already looked at has no dot after a restart', (
    tester,
  ) async {
    final server = PracticeSocial();
    await server.call('joinClan', {'id': server.clans.first['id']});
    await server.call('openChest', {});
    final h = await open(tester, SocialTab.friends, social: server);
    expect(find.bySemanticsLabel('Clan, something waits'), findsOneWidget);
    await h.tap(tester, 'tab-clan');
    await h.settle(tester);
    await h.tap(tester, 'tab-friends');
    await h.settle(tester);
    expect(find.bySemanticsLabel('Clan, something waits'), findsNothing);

    // The game starts again from its save.
    final saved = GameState.fromJson(h.game.toJson());
    await tester.pumpWidget(const SizedBox());
    final again = await open(
      tester,
      SocialTab.friends,
      social: server,
      save: saved,
    );
    expect(model(again).clan!.help, isNotEmpty);
    expect(find.bySemanticsLabel('Clan, something waits'), findsNothing);

    // A new request brings it back.
    final help = (server.clan!['help']! as List).first as Map<String, Object?>;
    server.clan = {
      ...server.clan!,
      'help': [
        {...help, 'id': 'help-again'},
      ],
    };
    await again.container.read(socialProvider.notifier).refreshClan();
    await again.settle(tester);
    expect(find.bySemanticsLabel('Clan, something waits'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> agree(WidgetTester tester, AppHarness h, String year) async {
    expect(find.byKey(const Key('rules')), findsOneWidget);
    await h.tap(tester, 'birth-month');
    await h.settle(tester);
    await tester.tap(find.text('March').last);
    await h.settle(tester);
    await h.tap(tester, 'birth-year');
    await h.settle(tester);
    final item = find.text(year).last;
    await tester.scrollUntilVisible(
      find.text(year),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(item);
    await h.settle(tester);
    await h.tap(tester, 'rules-ok');
    await h.settle(tester);
  }

  testWidgets('chat for everyone: nothing is shown before the age question', (
    tester,
  ) async {
    final h = await open(tester, SocialTab.chat);
    expect(find.text('My Dream Tree is glowing tonight!'), findsNothing);
    expect(find.byKey(const Key('ready')), findsNothing);
    expect(find.byKey(const Key('chat-text')), findsNothing);
    await shot(tester, 'social_age_first');
    await h.tap(tester, 'room-rules');
    await h.settle(tester);
    await agree(tester, h, '${h.c.now.year - 20}');
    expect(find.text('My Dream Tree is glowing tonight!'), findsOneWidget);
    expect(find.byKey(const Key('chat-text')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"under 16" stays after the account was made anew', (
    tester,
  ) async {
    final h = await open(tester, SocialTab.chat);
    await h.tap(tester, 'room-rules');
    await h.settle(tester);
    await agree(tester, h, '${h.c.now.year - 13}');
    final c = h.container.read(socialProvider.notifier);
    await c.deleteAccount();
    h.social
      ..young = false
      ..rules = false;
    await c.startAnew();
    await c.acceptRules(young: false);
    expect(h.social.young, isTrue);
  });

  testWidgets('chat: phrases at once, typing after the rules', (tester) async {
    final h = await open(tester, SocialTab.chat);
    await h.tap(tester, 'room-rules');
    await h.settle(tester);
    await shot(tester, 'social_rules');
    await agree(tester, h, '${h.c.now.year - 20}');
    expect(find.text('My Dream Tree is glowing tonight!'), findsOneWidget);
    expect(find.text('From the game'), findsOneWidget);
    await h.tap(tester, 'say-heart');
    await h.settle(tester);
    expect(h.social.rooms['global']!.last['sticker'], 'heart');

    await tester.enterText(find.byKey(const Key('chat-text')), 'Sweet dreams');
    await h.tap(tester, 'chat-send');
    await h.settle(tester);
    expect(h.game.social.rules, isTrue);
    expect(h.game.social.young, isFalse);
    expect(h.social.rooms['global']!.last['text'], 'Sweet dreams');
    await shot(tester, 'social_chat');

    // Something the filter stops stays in the field.
    await tester.enterText(find.byKey(const Key('chat-text')), 'me@home');
    await h.tap(tester, 'chat-send');
    await h.settle(tester);
    expect(find.text('me@home'), findsOneWidget);
    expect(h.social.rooms['global']!.last['text'], 'Sweet dreams');

    await h.tap(tester, 'room-clan');
    await h.settle(tester);
    expect(find.byKey(const Key('room-shut')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (w, tall, keys, scale) in [
    (360.0, 760.0, 300.0, 1.0),
    (320.0, 568.0, 250.0, 1.0),
    (360.0, 640.0, 280.0, 2.0),
    (800.0, 1280.0, 400.0, 1.0), // zoomed
  ]) {
    testWidgets('the keyboard leaves the text box in sight, '
        '${w.toInt()}x${tall.toInt()}, text x$scale', (tester) async {
      await tester.runAsync(loadFonts);
      final h = AppHarness(save: islander(rules: true));
      await h.pump(tester, width: w, height: tall, textScale: scale);
      h.c.dismissChest();
      await h.settle(tester, frames: 20);
      addTearDown(tester.view.resetViewInsets);
      for (final (tab, field) in [
        (SocialTab.chat, 'chat-text'),
        (SocialTab.clan, 'clan-search'),
      ]) {
        SocialSheet.open(
          tester.element(find.byKey(const Key('journal'))),
          tab: tab,
        );
        await h.settle(tester, frames: 20);
        await tester.ensureVisible(find.byKey(Key(field)));
        await tester.showKeyboard(find.byKey(Key(field)));
        tester.view.viewInsets = FakeViewPadding(
          bottom: keys * tester.view.devicePixelRatio,
        );
        await h.settle(tester, frames: 20);
        final box = tester.getRect(find.byKey(Key(field)));
        expect(box.bottom, lessThanOrEqualTo(tall - keys), reason: field);
        expect(box.top, greaterThan(0), reason: field);
        if (tab == SocialTab.chat) {
          await tester.enterText(find.byKey(Key(field)), 'Sweet dreams');
          await h.tap(tester, 'chat-send');
          await h.settle(tester);
          expect(h.social.rooms['global']!.last['text'], 'Sweet dreams');
          if (w == 360 && scale == 1) await shot(tester, 'social_keyboard');
        }
        expect(tester.takeException(), isNull);
        tester.view.resetViewInsets();
        await h.settle(tester);
        Navigator.of(tester.element(find.byKey(Key(field)))).pop();
        await h.settle(tester, frames: 20);
      }
    });
  }

  testWidgets('away and back while typing: no gap where the keyboard was, '
      'also when Android forgets to say it closed', (tester) async {
    final h = await open(tester, SocialTab.chat, save: islander(rules: true));
    addTearDown(tester.view.resetViewInsets);
    const field = Key('chat-text');
    await tester.showKeyboard(find.byKey(field));
    await tester.enterText(find.byKey(field), 'Sweet dre');
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    await h.settle(tester);
    expect(tester.getRect(find.byKey(field)).bottom, lessThan(460));
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await h.settle(tester);
    expect(tester.getRect(find.byKey(field)).bottom, greaterThan(700));
    expect(find.byKey(const Key('ready')), findsOneWidget);
    expect(find.text('Sweet dre'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('a line that is stopped says so on top of the chat, '
        'text x$scale', (tester) async {
      await tester.runAsync(loadFonts);
      final h = AppHarness(save: islander(rules: true));
      await h.pump(tester, width: 360, height: 760, textScale: scale);
      h.c.dismissChest();
      await h.settle(tester, frames: 20);
      SocialSheet.open(
        tester.element(find.byKey(const Key('journal'))),
        tab: SocialTab.chat,
      );
      await h.settle(tester, frames: 20);
      await tester.enterText(find.byKey(const Key('chat-text')), 'me@home');
      await h.tap(tester, 'chat-send');
      await tester.pump(const Duration(milliseconds: 400));
      final why = find.text('No links, numbers or addresses here');
      expect(why, findsOneWidget);
      // Above the page, not dimmed behind it.
      expect(ModalRoute.of(tester.element(why)), isNull);
      // A Back button under it still works.
      final hit = tester.hitTestOnBinding(tester.getCenter(why));
      expect(
        hit.path.map((e) => e.target),
        isNot(contains(tester.renderObject(why))),
      );
      if (scale == 1) await shot(tester, 'social_answer');
      // It leaves by itself, and what was typed stays to be changed.
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(why, findsNothing);
      expect(find.text('me@home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('under 16: phrases in the clan, no room for everyone', (
    tester,
  ) async {
    final h = await open(tester, SocialTab.chat);
    await h.tap(tester, 'room-rules');
    await h.settle(tester);
    await agree(tester, h, '${h.c.now.year - 13}');
    expect(h.game.social.young, isTrue);
    expect(find.byKey(const Key('room-shut')), findsOneWidget);
    await h.container.read(socialProvider.notifier).quickJoin();
    await h.tap(tester, 'room-clan');
    await h.settle(tester);
    expect(find.byKey(const Key('ready')), findsOneWidget);
    expect(find.byKey(const Key('chat-text')), findsNothing);
  });

  testWidgets('a line can be reported, its writer blocked', (tester) async {
    final h = await open(tester, SocialTab.chat, save: islander(rules: true));
    await h.tap(tester, 'line-g1');
    await h.tap(tester, 'line-report');
    await h.tap(tester, 'why-rude');
    await h.settle(tester);
    expect(h.social.reports.single, {
      'room': 'global',
      'id': 'g1',
      'why': 'rude',
    });
    expect(find.byKey(const Key('line-g1')), findsNothing);
    await h.tap(tester, 'line-g3');
    await h.tap(tester, 'line-block');
    await h.settle(tester);
    expect(h.social.blocked, {'df_oru'});
    expect(find.byKey(const Key('line-g3')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new phone: the accepted rules are told again', (tester) async {
    final h = await open(tester, SocialTab.chat, save: islander(rules: true));
    expect(h.social.rules, isTrue);
    expect(h.social.calls.where((c) => c == 'chatRules'), hasLength(1));
  });

  testWidgets('muted: it says so, phrases still work', (tester) async {
    final social = PracticeSocial()
      ..rules = true
      ..mutedUntil = 8640000000000000;
    final h = await open(tester, SocialTab.chat, social: social);
    expect(find.byKey(const Key('chat-text')), findsNothing);
    expect(find.textContaining('any more'), findsOneWidget);
    await h.tap(tester, 'say-moon');
    await h.settle(tester);
    expect(h.social.rooms['global'], hasLength(4));
  });

  testWidgets('Settings: rooms off, the account deleted, started anew', (
    tester,
  ) async {
    final h = await open(tester, SocialTab.friends);
    SafetySheet.open(tester.element(find.byKey(const Key('social-sheet'))));
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'show-global');
    await h.settle(tester);
    expect(h.game.social.hideGlobal, isTrue);
    final town = h.game.dreamlight;
    await h.tap(tester, 'delete-account');
    await h.tap(tester, 'delete-account-yes');
    await h.settle(tester);
    expect(h.social.deleted, isTrue);
    expect(h.game.social.left, isTrue);
    expect(h.game.invite.myCode, isNull);
    expect(h.game.dreamlight, greaterThanOrEqualTo(town));
    final calls = h.social.calls.length;
    await h.container.read(socialProvider.notifier).sync();
    await h.container.read(socialProvider.notifier).ping(always: true);
    await h.container.read(socialProvider.notifier).score(always: true);
    expect(h.social.calls, hasLength(calls), reason: 'nothing by itself');
    Navigator.of(tester.element(find.byKey(const Key('safety')))).pop();
    await h.settle(tester, frames: 20);
    await h.tap(tester, 'start-anew');
    await h.settle(tester);
    expect(h.game.social.left, isFalse);
    expect(model(h).me, isNotNull);
  });

  test('16 is counted by month, the birth month not yet', () {
    final now = DateTime(2027, 3, 10);
    expect(SocialRules.isYoung(2011, 2, now), isFalse);
    expect(SocialRules.isYoung(2011, 3, now), isTrue);
    expect(SocialRules.isYoung(2027, 1, now), isTrue);
    expect(SocialRules.isYoung(1980, 12, now), isFalse);
  });
}
