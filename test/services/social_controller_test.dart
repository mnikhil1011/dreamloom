// What the social side does to the save: invites handed in, rewards paid
// once, whatever the connection does.
import 'dart:async';

import 'package:dreamloom/app/game_controller.dart';
import 'package:dreamloom/app/social_controller.dart';
import 'package:dreamloom/config/social.dart';
import 'package:dreamloom/game/engine/engine.dart';
import 'package:dreamloom/game/engine/social.dart';
import 'package:dreamloom/game/model/game_state.dart';
import 'package:dreamloom/game/model/social_state.dart';
import 'package:dreamloom/services/invite_service.dart';
import 'package:dreamloom/services/practice_social.dart';
import 'package:dreamloom/services/save_service.dart';
import 'package:dreamloom/services/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart' show appStart, quietGame;

class _Lossy extends PracticeSocial {
  /// Actions done on the server whose answer never arrives.
  final Set<String> lose = {};

  @override
  Future<Object?> call(
    String action, [
    Map<String, Object?> data = const {},
  ]) async {
    final r = await super.call(action, data);
    if (lose.contains(action)) throw const OfflineException();
    return r;
  }
}

/// Holds one answer back until the test lets it go.
class _Slow extends PracticeSocial {
  String? hold;
  final Completer<void> gate = Completer();

  @override
  Future<Object?> call(
    String action, [
    Map<String, Object?> data = const {},
  ]) async {
    final r = await super.call(action, data);
    if (action == hold) await gate.future;
    return r;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => Social.on = true);
  tearDown(() => Social.on = false);

  Future<(ProviderContainer, GameController, SocialController)> start(
    PracticeSocial server, {
    GameState? save,
    FakeInviteService? invites,
    MemorySaveService? saves,
  }) async {
    final box = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(
          Services.fake(
            social: server,
            invites: invites,
            save: saves ?? MemorySaveService(encodeSave(save ?? quietGame())),
          ),
        ),
      ],
    );
    addTearDown(box.dispose);
    final c = box.read(gameProvider.notifier);
    await c.start();
    final s = box.read(socialProvider.notifier);
    await s.sync();
    return (box, c, s);
  }

  const stars = {
    'id': 'invite-x-1',
    'kind': 'invite',
    'from': 'Asha',
    'stars': 50,
  };

  test('the link you installed with makes friends, once', () async {
    final server = PracticeSocial();
    final (box, c, s) = await start(
      server,
      invites: FakeInviteService(referrer: 'DREAM-BRAM'),
    );
    expect(server.inviter, 'df_bram');
    expect(c.game.social.linkSent, isTrue);
    expect(c.game.invite.inviteeGiftClaimed, isTrue, reason: 'no 1.6 gift too');
    expect(box.read(gameProvider).message, contains('Bram'));
    await s.sync();
    expect(server.calls.where((a) => a == 'applyInvite'), hasLength(1));
    // The first Dawn brings no second gift.
    final before = c.game.stars;
    expect(Engine.grantInviteeGift(c.game, appStart).stars, before);
  });

  test('offline, the link waits for a connection', () async {
    final server = PracticeSocial(online: false);
    final (_, c, s) = await start(
      server,
      invites: FakeInviteService(referrer: 'DREAM-BRAM'),
    );
    expect(c.game.social.linkSent, isFalse);
    server.online = true;
    await s.sync();
    expect(server.inviter, 'df_bram');
  });

  test('rewards are paid once, also when the answer is lost', () async {
    final server = _Lossy()
      ..inbox.add(stars)
      ..lose.add('taken');
    final (box, c, s) = await start(server);
    expect(c.game.stars, 50);
    expect(box.read(gameProvider).message, contains('Asha'));
    // The server struck it off and is not heard; nothing is paid again.
    expect(c.game.social.taken, {'invite-x-1'});
    server.lose.clear();
    await s.ping(always: true);
    expect(c.game.stars, 50);
    expect(c.game.social.taken, isEmpty);
  });

  test('a reward survives the app closing before the server knows', () async {
    final server = PracticeSocial()..inbox.add(stars);
    final saves = MemorySaveService(encodeSave(quietGame()));
    final lossy = _Lossy()
      ..inbox.add(stars)
      ..lose.add('taken');
    await start(lossy, saves: saves);
    // A new start from that save, with the item still waiting.
    final (_, c, _) = await start(server, saves: saves);
    expect(c.game.stars, 50);
    expect(server.inbox, isEmpty);
  });

  test('a rung of the ladder brings its perk and stars', () {
    final g = quietGame();
    const five = InboxItem(id: 'ladder-5', kind: 'ladder', ladder: 5);
    final got = SocialRules.receive(g, [five], appStart);
    expect(got.stars, g.stars + 500);
    expect(got.friendsWhoCount, 5);
    expect(Engine.hasGoldenNightcaps(got), isTrue);
    expect(SocialRules.receive(got, [five], appStart).stars, got.stars);
    // Someone who had five friends in 1.6 has these already.
    final old = g.copyWith(invite: g.invite.copyWith(friendsRewarded: 5));
    expect(SocialRules.receive(old, [five], appStart).stars, old.stars);
  });

  test('odd items are left alone or cut to size', () {
    expect(InboxItem.fromJson({'id': 'a', 'kind': 'later'}), isNull);
    expect(InboxItem.fromJson({'id': '', 'kind': 'invite'}), isNull);
    expect(InboxItem.fromJson('x'), isNull);
    final big = InboxItem.fromJson({
      'id': 'a',
      'kind': 'invite',
      'stars': 1e12,
      'boostHours': double.nan,
    })!;
    expect((big.stars, big.boostHours), (1000, 0));
  });

  test('league, chest and help pay once; unknown things wait', () {
    final now = DateTime(2027, 3, 9);
    final g = quietGame();
    final items = [
      for (final raw in [
        {'id': 'l', 'kind': 'league', 'stars': 30, 'place': 2, 'zone': 'up'},
        {'id': 'c', 'kind': 'chest', 'stars': 10},
        {'id': 'h1', 'kind': 'help', 'item': 'pearl', 'from': 'Oru'},
        {'id': 'h2', 'kind': 'help', 'item': 'fruit', 'from': 'Oru'},
        {'id': 'h3', 'kind': 'help', 'item': 'sand', 'from': 'Oru'},
        {'id': 'h4', 'kind': 'help', 'item': 'gold bars', 'from': 'Oru'},
      ])
        InboxItem.fromJson(raw)!,
    ];
    var next = SocialRules.receive(g, items, now);
    next = SocialRules.receive(next, items, now);
    expect(next.stars, g.stars + 40);
    expect(next.islands.sea.pearls.first, g.islands.sea.pearls.first + 1);
    expect(next.islands.garden.fruit, g.islands.garden.fruit + 1);
    expect(next.islands.dunes.sleep, g.islands.dunes.sleep + 1);
    expect(InboxItem.fromJson({'id': 'x', 'kind': 'from the future'}), isNull);
    for (final m in SocialRules.materials) {
      final empty = SocialRules.addMaterial(g, m, -99);
      expect(empty.islands.sea.pearls.first, greaterThanOrEqualTo(0));
      expect(empty.islands.garden.fruit, greaterThanOrEqualTo(0));
      expect(empty.islands.dunes.sleep, greaterThanOrEqualTo(0));
    }
  });

  test('a clan earns more while away, by its level', () {
    final g = quietGame();
    final now = DateTime.fromMillisecondsSinceEpoch(g.lastSeenMs)
        .add(const Duration(hours: 2));
    final alone = Engine.computeOffline(g, now).earned;
    final clan = Engine.computeOffline(SocialRules.clanLevel(g, 5), now).earned;
    expect(clan, closeTo(alone * 1.1, alone * 1e-6 + 1e-9));
  });

  test('the league hears only about news', () async {
    final server = PracticeSocial();
    final (_, _, s) = await start(server);
    await s.sync();
    final n = server.calls.where((a) => a == 'score').length;
    await s.score();
    await s.score();
    expect(server.calls.where((a) => a == 'score').length, n);
  });

  test('the town picture shows the town and tells nothing else', () {
    final g = quietGame().copyWith(
      stars: 777,
      dawnCount: 3,
      social: const SocialState(taken: {'secret'}, bestFriend: true),
    );
    final text = SocialRules.townPicture(g);
    for (final private in ['stars', 'secret', 'invite', 'token', 'settings']) {
      expect(text, isNot(contains(private)));
    }
    expect(text.length, lessThan(8000));
    final back = SocialRules.townFrom(text)!;
    expect(back.dawnCount, 3);
    expect(back.social.bestFriend, isTrue);
    expect(
      [for (final l in back.looms) l.level],
      [for (final l in g.looms) l.level],
    );
    for (final bad in [null, '', '[]', '{}', '{"schemaVersion":99}']) {
      expect(SocialRules.townFrom(bad), isNull);
    }
  });

  test('the town goes out now and then, only when it changed', () async {
    final server = PracticeSocial();
    final (_, _, s) = await start(server);
    await s.sync();
    await s.sync();
    expect(server.calls.where((a) => a == 'putTown'), hasLength(1));
  });

  test('"still playing" is said only when somebody plays', () async {
    final server = PracticeSocial();
    final (_, _, s) = await start(server);
    final n = server.calls.where((a) => a == 'ping').length;
    await s.ping();
    await s.ping();
    expect(server.calls.where((a) => a == 'ping'), hasLength(n));
  });

  for (final action in ['hello', 'ping', 'friends']) {
    test('deleting the account while "$action" is on its way: nothing more '
        'is said, or a new account would be made at once', () async {
      final server = _Slow();
      final (box, _, s) = await start(server);
      server
        ..calls.clear()
        ..hold = action;
      final sync = s.sync();
      await pumpEventQueue();
      expect(server.calls.last, action);
      final gone = s.deleteAccount();
      await pumpEventQueue();
      server.gate.complete();
      expect(await gone, isTrue);
      await sync;
      await pumpEventQueue();
      expect(server.calls.last, 'deleteMe');
      expect(box.read(socialProvider).me, isNull);
      expect(box.read(gameProvider).game!.social.left, isTrue);
      // Anew when the player wants it, with every call.
      server.calls.clear();
      await s.startAnew();
      await pumpEventQueue();
      expect(server.calls, contains('hello'));
    });
  }

  test('a deletion without an answer changes nothing', () async {
    final server = PracticeSocial();
    final (box, _, s) = await start(server);
    server.online = false;
    expect(await s.deleteAccount(), isFalse);
    expect(box.read(gameProvider).game!.social.left, isFalse);
    server
      ..online = true
      ..calls.clear();
    await s.sync();
    expect(server.calls, contains('hello'));
  });

  test('switched off, not a word goes out', () async {
    Social.on = false;
    final server = PracticeSocial();
    final (_, _, s) = await start(server);
    s.onResume();
    await s.ping(always: true);
    expect(server.calls, isEmpty);
  });
}
