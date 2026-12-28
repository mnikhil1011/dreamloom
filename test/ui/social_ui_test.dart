// Friends, invites and profiles on screen (1.7), over the practice server
// (pictures with CAPTURE_SCREENSHOTS=1).
import 'package:dreamloom/app/social_controller.dart';
import 'package:dreamloom/config/social.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/social_state.dart';
import 'package:dreamloom/services/nudge_service.dart';
import 'package:dreamloom/services/practice_social.dart';
import 'package:dreamloom/services/push_service.dart';
import 'package:dreamloom/ui/screens/friends_sheet.dart';
import 'package:dreamloom/ui/social/social_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
import '../home/home_test_utils.dart';
import '../world/world_test_utils.dart';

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
    WidgetTester tester, {
    PracticeSocial? social,
    GameState? save,
    bool art = false,
    NudgeService nudges = const NoNudges(),
    PushService push = const NoPush(),
  }) async {
    await tester.runAsync(loadFonts);
    final bank = art ? testBank() : null;
    if (bank != null) await preloadTown(tester, bank, save!);
    final h = AppHarness(
      save: save ?? quietGame(),
      social: social,
      nudges: nudges,
      push: push,
      sprites: bank == null ? null : () => bank,
    );
    await h.pump(tester, width: 360, height: 760);
    h.c.dismissChest();
    await h.settle(tester, frames: 20);
    SocialSheet.open(tester.element(find.byKey(const Key('journal'))));
    await h.settle(tester, frames: 20);
    return h;
  }

  testWidgets('switched off, the 1.6 invites stay as they were', (
    tester,
  ) async {
    Social.on = false;
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    expect(h.social.calls, isEmpty, reason: 'no word to the server');
    await h.tap(tester, 'journal');
    await h.tap(tester, 'journal-friends');
    expect(find.byType(FriendsSheet), findsOneWidget);
  });

  testWidgets('friends at a glance, a request answered', (tester) async {
    final h = await open(tester);
    expect(find.text('Sleepy Otter 214'), findsOneWidget);
    expect(find.byKey(const Key('practice-note')), findsOneWidget);
    expect(find.text('Minna Moondust'), findsOneWidget);
    expect(find.text('wants to be friends'), findsOneWidget);
    await shot(tester, 'social_friends');
    await h.tap(tester, 'yes-df_tilly');
    await h.settle(tester);
    expect(find.text('wants to be friends'), findsNothing);
    expect(find.byKey(const Key('friend-df_tilly')), findsOneWidget);
    await tester.drag(find.byType(SocialSheet), const Offset(0, -420));
    await h.settle(tester, frames: 20);
    // The four steps stand two by two.
    final steps = [
      for (final s in Social.steps) tester.getCenter(find.text(s.label)),
    ];
    expect(steps[0].dy, moreOrLessEquals(steps[1].dy, epsilon: 20));
    expect(steps[2].dy, moreOrLessEquals(steps[3].dy, epsilon: 20));
    expect(steps[2].dy, greaterThan(steps[0].dy + 40));
    expect(steps[2].dx, moreOrLessEquals(steps[0].dx, epsilon: 1));
    await shot(tester, 'social_invites');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a friend up close; removing and blocking ask first', (
    tester,
  ) async {
    final h = await open(tester);
    await h.tap(tester, 'friend-df_oru');
    expect(find.byKey(const Key('profile')), findsOneWidget);
    await shot(tester, 'social_profile');
    await h.tap(tester, 'remove-friend');
    await tester.tap(find.text('Cancel'));
    await h.settle(tester);
    expect(h.social.friends, contains('df_oru'));
    await h.tap(tester, 'remove-friend');
    await h.tap(tester, 'sure');
    await h.settle(tester);
    expect(find.byKey(const Key('profile')), findsNothing);
    expect(find.byKey(const Key('friend-df_oru')), findsNothing);

    await h.tap(tester, 'friend-df_minna');
    await h.tap(tester, 'block-player');
    await h.tap(tester, 'sure');
    await h.settle(tester);
    expect(find.byKey(const Key('friend-df_minna')), findsNothing);
    await h.tap(tester, 'blocked');
    await h.settle(tester);
    await h.tap(tester, 'unblock-df_minna');
    await h.settle(tester);
    expect(h.social.blocked, isEmpty);
  });

  testWidgets('adding by code: wrong, then right', (tester) async {
    final h = await open(tester, save: _old());
    await h.tap(tester, 'add-friend');
    await h.settle(tester);
    await shot(tester, 'social_add');
    await tester.enterText(find.byKey(const Key('code-field')), 'zzzz');
    await tester.pump();
    await h.tap(tester, 'code-add');
    expect(find.text('That code doesn’t look right.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('code-field')), 'dream-bram');
    await tester.pump();
    await h.tap(tester, 'code-add');
    await h.settle(tester);
    expect(find.byKey(const Key('code-field')), findsNothing);
    expect(h.social.asked, {'df_bram'});
    expect(find.text('Waiting for Bram Lampkeeper'), findsOneWidget);
  });

  testWidgets('a new name: free once, then for stars', (tester) async {
    final h = await open(
      tester,
      save: _old().copyWith(
        stars: Social.nameStars + 5,
        social: const SocialState(rules: true),
      ),
    );
    Future<void> rename(String to) async {
      await h.tap(tester, 'edit-me');
      await tester.enterText(find.byKey(const Key('name-field')), to);
      await tester.pump();
      await h.tap(tester, 'save-me');
      await h.settle(tester);
    }

    await h.tap(tester, 'edit-me');
    await h.tap(tester, 'cap-cap_plum');
    await shot(tester, 'social_me');
    await h.tap(tester, 'save-me');
    await h.settle(tester);
    expect(h.game.social.avatar, 'cap_plum');
    expect(h.social.hello['avatar'], 'cap_plum');
    await rename('Luma');
    expect(find.text('Please pick another name'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialog-close')));
    await h.settle(tester);
    await rename('Moon Baker');
    expect(h.game.stars, Social.nameStars + 5, reason: 'the first is free');
    expect(model(h).me!.name, 'Moon Baker');
    await rename('Star Baker');
    expect(h.game.stars, Social.nameStars + 5 - Social.nameStars);
    await rename('Sun Baker');
    expect(find.text('Not enough gems'), findsOneWidget);
    expect(model(h).me!.name, 'Star Baker');
  });

  testWidgets('without an answer it says so, and finds its way back', (
    tester,
  ) async {
    final social = PracticeSocial(online: false);
    final h = await open(tester, social: social);
    expect(find.text('Your friends are a connection away.'), findsOneWidget);
    social.online = true;
    await h.tap(tester, 'social-retry');
    await h.settle(tester);
    expect(find.byKey(const Key('friend-df_oru')), findsOneWidget);
    social.online = false;
    await h.container.read(socialProvider.notifier).refresh();
    await h.settle(tester);
    expect(find.byKey(const Key('offline-note')), findsOneWidget);
    expect(find.byKey(const Key('friend-df_oru')), findsOneWidget);
  });

  testWidgets('gifts: one to a friend, one to everyone, and yours opened', (
    tester,
  ) async {
    final social = PracticeSocial()
      ..inbox.addAll([
        for (final (i, who) in ['Minna Moondust', 'Oru the Owl'].indexed)
          {
            'id': 'gift-$i',
            'kind': 'gift',
            'from': who,
            'avatar': i == 0 ? 'cap_rose' : 'cap_plum',
            'sticker': i == 0 ? 'heart' : 'moon',
            'minutes': 2,
          },
      ]);
    final h = await open(
      tester,
      social: social,
      save: playedFor(const Duration(minutes: 40)),
    );
    expect(find.byKey(const Key('gifts')), findsOneWidget);
    expect(social.inbox, hasLength(2), reason: 'they wait to be opened');
    await shot(tester, 'social_gifts');
    final before = h.game.dreamlight;
    await h.tap(tester, 'open-gifts');
    await h.settle(tester);
    expect(h.game.dreamlight, greaterThan(before));
    expect(find.byKey(const Key('gifts')), findsNothing);
    expect(social.inbox, isEmpty);
    expect(h.game.social.taken, isEmpty);

    await h.tap(tester, 'friend-df_oru');
    await shot(tester, 'social_friend');
    await h.tap(tester, 'sticker-heart');
    await h.settle(tester);
    expect(social.gifted, {'df_oru'});
    expect(find.text('Gift sent for today'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialog-close')));
    await h.settle(tester);
    // One friend left: no need for "everyone".
    expect(find.byKey(const Key('gift-all')), findsNothing);
    social.gifted.clear();
    await h.container.read(socialProvider.notifier).refresh();
    await h.settle(tester);
    await h.tap(tester, 'gift-all');
    await h.settle(tester);
    expect(social.gifted, {'df_oru', 'df_minna'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kindness buys a nightcap to wear', (tester) async {
    final social = PracticeSocial()..kindness = 25;
    final h = await open(tester, social: social);
    await h.tap(tester, 'edit-me');
    await h.tap(tester, 'cap-cap_kind_frost');
    expect(find.text('Send gifts to earn more Kindness'), findsOneWidget);
    await h.tap(tester, 'cap-cap_kind_gold');
    await h.settle(tester);
    expect(social.owned, {'cap_kind_gold'});
    expect(find.text('Kindness: 5'), findsOneWidget);
    await shot(tester, 'social_kindness');
    await h.tap(tester, 'save-me');
    await h.settle(tester);
    expect(h.game.social.avatar, 'cap_kind_gold');
  });

  testWidgets('a visit: look around, sparkle, water, go home', (tester) async {
    final h = await open(
      tester,
      art: true,
      save: playedFor(const Duration(hours: 3))
          .copyWith(social: const SocialState(lanterns: 2, bestFriend: true)),
    );
    await h.tap(tester, 'friend-df_oru');
    await h.tap(tester, 'visit-friend');
    await h.settle(tester, frames: 20);
    await shot(tester, 'social_visit');
    expect(find.byKey(const Key('visit')), findsOneWidget);
    expect(find.bySemanticsLabel('The town of Oru the Owl'), findsOneWidget);
    await h.tap(tester, 'visit-sparkle');
    await h.settle(tester);
    expect(h.social.sparkled, {'df_oru'});
    expect(find.text('Sparkled!'), findsOneWidget);
    final before = h.game.dreamlight;
    await h.tap(tester, 'visit-water');
    await h.settle(tester);
    expect(h.social.watered, {'df_oru'});
    expect(h.game.dreamlight, greaterThan(before), reason: 'dust as thanks');
    await h.tap(tester, 'visit-home');
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('visit')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a town that never sent a picture is asleep', (tester) async {
    final social = PracticeSocial()..towns['df_oru'] = 'not a town';
    final h = await open(tester, social: social);
    await h.tap(tester, 'friend-df_oru');
    await h.tap(tester, 'visit-friend');
    await h.settle(tester, frames: 20);
    expect(find.textContaining('still asleep'), findsOneWidget);
  });

  testWidgets('the town map: Friends, with what waits', (tester) async {
    final server = PracticeSocial()
      ..inbox.add({'id': 'g', 'kind': 'gift', 'from': 'Oru', 'minutes': 2});
    final h = AppHarness(
      save: _old().copyWith(growth: const GrowthState(town: 12)),
      social: server,
    );
    await h.pump(tester);
    await h.container.read(socialProvider.notifier).sync();
    h.c.dismissChest();
    await h.settle(tester);
    expect(find.byKey(const Key('friends-button')), findsOneWidget);
    await shot(tester, 'social_map');
    await h.tap(tester, 'friends-button');
    await h.settle(tester, frames: 20);
    expect(find.byKey(const Key('social-sheet')), findsOneWidget);
  });

  testWidgets('the Friends button fits small phones and large text', (
    tester,
  ) async {
    for (final (w, h, text) in const [
      (320.0, 568.0, 1.0),
      (320.0, 640.0, 2.0),
      (360.0, 640.0, 1.3),
    ]) {
      final g = _old();
      final a = AppHarness(
        save: g.copyWith(
          dawnCount: 2,
          islands: g.islands.copyWith(boatRepaired: true),
        ),
      );
      await a.pump(tester, width: w, height: h, textScale: text);
      a.c.dismissChest();
      await a.settle(tester);
      final friends = tester.getRect(find.byKey(const Key('friends-button')));
      final islands = tester.getRect(find.byKey(const Key('islands-button')));
      expect(friends.overlaps(islands), isFalse);
      expect(friends.left, greaterThanOrEqualTo(0));
      expect(friends.top, greaterThan(112));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('no Friends button in a very young town or in 1.6', (
    tester,
  ) async {
    final h = AppHarness(
      save: _old().copyWith(growth: const GrowthState(town: 5)),
      asIs: true,
    );
    await h.pump(tester);
    expect(find.byKey(const Key('friends-button')), findsNothing);
    Social.on = false;
    final old = AppHarness(save: _old().copyWith(dawnCount: 2));
    await old.pump(tester);
    expect(find.byKey(const Key('friends-button')), findsNothing);
  });

  testWidgets('notifications: only after a tap and Android’s yes', (
    tester,
  ) async {
    final phone = FakeNudges()..allow = false;
    final push = FakePush();
    final server = PracticeSocial();
    final h = await open(tester, social: server, nudges: phone, push: push);
    expect(server.pushTo, isNull);
    await h.tap(tester, 'notify-me');
    await h.settle(tester);
    expect(h.game.settings.notifyFriends, isFalse);
    expect(server.pushTo, isNull);

    phone.allow = true;
    await h.tap(tester, 'notify-me');
    await h.settle(tester);
    expect(server.pushTo, push.token);
    expect(find.byKey(const Key('notify-me')), findsNothing);

    // A new address is told with the next look; off means off.
    push.token = 'another-address-of-phone';
    final c = h.container.read(socialProvider.notifier);
    await c.sync();
    expect(server.pushTo, 'another-address-of-phone');
    await c.setNotify(false);
    expect(server.pushTo, isNull);
    expect(push.forgotten, 1);
    await c.sync();
    expect(server.pushTo, isNull);
  });
}

/// A player whose first week, when a code is an invite, is over.
GameState _old() {
  final g = quietGame();
  return g.copyWith(
    installMs: g.installMs - const Duration(days: 30).inMilliseconds,
  );
}
