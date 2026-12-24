// Friends, invites and profiles on screen (1.7), over the practice server
// (pictures with CAPTURE_SCREENSHOTS=1).
import 'package:dreamloom/app/social_controller.dart';
import 'package:dreamloom/config/social.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/practice_social.dart';
import 'package:dreamloom/ui/screens/friends_sheet.dart';
import 'package:dreamloom/ui/social/social_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';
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
  }) async {
    await tester.runAsync(loadFonts);
    final h = AppHarness(save: save ?? quietGame(), social: social);
    await h.pump(tester, width: 360, height: 760);
    SocialSheet.open(tester.element(find.byKey(const Key('goals-button'))));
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
    final h = await open(tester, save: _old().copyWith(stars: 60));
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
    expect(h.game.stars, 60, reason: 'the first is free');
    expect(model(h).me!.name, 'Moon Baker');
    await rename('Star Baker');
    expect(h.game.stars, 60 - Social.nameStars);
    await rename('Sun Baker');
    expect(find.text('Not enough stars'), findsOneWidget);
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
}

/// A player whose first week, when a code is an invite, is over.
GameState _old() {
  final g = quietGame();
  return g.copyWith(
    installMs: g.installMs - const Duration(days: 30).inMilliseconds,
  );
}
