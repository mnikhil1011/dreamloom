import 'package:dreamloom/config/balance.dart';
import 'package:dreamloom/config/events.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/services/invite_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/app_harness.dart';

/// 1.5: buttons name what they give, and a failure says what happened and
/// offers Retry.
void main() {
  Finder key(String k) => find.byKey(Key(k));

  testWidgets('no invite code yet: says why, and Retry fetches it', (
    tester,
  ) async {
    final invites = FakeInviteService(online: false);
    final h = AppHarness(save: quietGame(), invites: invites);
    await h.pump(tester);
    await tester.tap(find.byTooltip('Journal'));
    await h.settle(tester);
    await h.tap(tester, 'journal-friends');
    await h.settle(tester);
    expect(find.textContaining('online once'), findsOneWidget);
    await h.tap(tester, 'code-retry');
    await h.settle(tester);
    expect(h.game.invite.myCode, isNull);
    expect(find.textContaining('Still no connection'), findsOneWidget);
    invites.online = true;
    await h.tap(tester, 'code-retry');
    await h.settle(tester);
    expect(h.game.invite.myCode, isNotNull);
    expect(key('code-retry'), findsNothing);
  });

  testWidgets('shop ads name the reward and what is left today', (
    tester,
  ) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await h.openTab(tester, 'Shop');
    await h.scrollTo(tester, key('stars-ad'));
    expect(find.text('All earnings'), findsOneWidget);
    expect(
      find.text('${Balance.freeStarAdsPerDay} left today'),
      findsOneWidget,
    );
    for (var i = 0; i < Balance.freeStarAdsPerDay; i++) {
      h.c.debugSetGame(Engine.grantFreeStars(h.game, h.c.now));
    }
    await h.settle(tester);
    expect(find.text('All taken. More tomorrow.'), findsOneWidget);
  });

  testWidgets('Settings has a help and feedback entry', (tester) async {
    final h = AppHarness(save: quietGame());
    await h.pump(tester);
    await tester.tap(find.byTooltip('Settings'));
    await h.settle(tester);
    await h.scrollTo(tester, key('support'));
    expect(find.text('Help and feedback'), findsOneWidget);
  });

  testWidgets('event looms say how much more they need', (tester) async {
    final e = GameEvents.edition(1);
    final at = DateTime.fromMillisecondsSinceEpoch(e.startMs + 3600000);
    final h = AppHarness(save: quietGame(now: at))..clock.set(at);
    await h.pump(tester);
    await h.tap(tester, 'event-chip');
    final p = h.game.event!;
    expect(p, isA<EventProgress>());
    expect(find.textContaining(RegExp(r'^Need .* more$')), findsWidgets);
    // The one next to buy says its own word for it.
    expect(find.textContaining('Wake it for'), findsWidgets);
  });
}
