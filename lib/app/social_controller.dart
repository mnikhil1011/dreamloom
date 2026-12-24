import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/social.dart';
import '../core/i18n.dart';
import '../game/engine/engine.dart';
import '../game/engine/social.dart';
import '../game/model/game_state.dart';
import '../services/invite_service.dart';
import '../services/practice_social.dart';
import '../services/services.dart';
import '../services/social_service.dart';
import '../ui/widgets/idle.dart';
import 'game_controller.dart';

/// What the Friends screen shows. The server owns all of it; this is the
/// last answer it gave.
@immutable
class SocialModel {
  const SocialModel({
    this.me,
    this.nameIsFree = true,
    this.friends = const [],
    this.asking = const [],
    this.asked = const [],
    this.blocked = const [],
    this.invited = const [],
    this.gifts = const [],
    this.visitors = const [],
    this.sparkles = 0,
    this.kindness = 0,
    this.owned = const {},
    this.offline = false,
    this.busy = const {},
  });

  /// Null until the server answered once.
  final PlayerCard? me;
  final bool nameIsFree;
  final List<PlayerCard> friends;
  final List<PlayerCard> asking;
  final List<PlayerCard> asked;
  final List<PlayerCard> blocked;
  final List<InvitedFriend> invited;

  /// Gifts waiting to be opened.
  final List<InboxItem> gifts;
  final List<Visitor> visitors;

  /// Likes the player's town got, all time.
  final int sparkles;
  final int kindness;

  /// Nightcaps bought with Kindness.
  final Set<String> owned;

  /// The last call got no answer.
  final bool offline;

  /// Players (or 'name', 'code') with a call on its way: their buttons
  /// wait.
  final Set<String> busy;

  SocialModel copyWith({
    PlayerCard? me,
    bool? nameIsFree,
    List<PlayerCard>? friends,
    List<PlayerCard>? asking,
    List<PlayerCard>? asked,
    List<PlayerCard>? blocked,
    List<InvitedFriend>? invited,
    List<InboxItem>? gifts,
    List<Visitor>? visitors,
    int? sparkles,
    int? kindness,
    Set<String>? owned,
    bool? offline,
    Set<String>? busy,
  }) => SocialModel(
    me: me ?? this.me,
    nameIsFree: nameIsFree ?? this.nameIsFree,
    friends: friends ?? this.friends,
    asking: asking ?? this.asking,
    asked: asked ?? this.asked,
    blocked: blocked ?? this.blocked,
    invited: invited ?? this.invited,
    gifts: gifts ?? this.gifts,
    visitors: visitors ?? this.visitors,
    sparkles: sparkles ?? this.sparkles,
    kindness: kindness ?? this.kindness,
    owned: owned ?? this.owned,
    offline: offline ?? this.offline,
    busy: busy ?? this.busy,
  );
}

final socialProvider = NotifierProvider<SocialController, SocialModel>(
  SocialController.new,
);

class SocialController extends Notifier<SocialModel> {
  late Services _s;
  Timer? _pings;
  bool _disposed = false;
  int _touches = -1;
  Future<void>? _sync;

  GameController get _game => ref.read(gameProvider.notifier);
  GameState? get _save => ref.read(gameProvider).game;

  /// Dreamfolk stand in for friends: the screens say so.
  bool get practice => _s.social is PracticeSocial;

  @override
  SocialModel build() {
    _s = ref.watch(servicesProvider);
    ref.onDispose(() {
      _disposed = true;
      _pings?.cancel();
    });
    return const SocialModel();
  }

  /// The game is on screen (again).
  void onResume() {
    if (!Social.on || _disposed) return;
    unawaited(sync());
    if (!_s.autoTick) return;
    _pings?.cancel();
    _pings = Timer.periodic(Social.ping, (_) => unawaited(ping()));
  }

  void onPause() {
    _pings?.cancel();
    _pings = null;
  }

  /// One call. Null when there was no answer (and the model says so).
  Future<Object?> _ask(
    String action, [
    Map<String, Object?> data = const {},
  ]) async {
    try {
      final r = await _s.social.call(action, data);
      if (_disposed) return null;
      if (state.offline) state = state.copyWith(offline: false);
      return r ?? const <String, Object?>{};
    } on OfflineException {
      if (!_disposed && !state.offline) state = state.copyWith(offline: true);
      return null;
    } catch (e, st) {
      if (!_disposed) {
        unawaited(_s.analytics.recordError(e, st, reason: 'social_$action'));
        state = state.copyWith(offline: true);
      }
      return null;
    }
  }

  /// Says hello, hands in the invite this player came with, collects what
  /// waits, and reads the lists. Safe any time; a second call joins the
  /// first.
  Future<void> sync() {
    if (!Social.on || _disposed || _save == null) return Future.value();
    return _sync ??= _doSync().whenComplete(() => _sync = null);
  }

  Future<void> _doSync() async {
    final g = _save!;
    final r = await _ask('hello', {
      'avatar': avatar(g),
      'town': townLevel(g),
      'dawns': g.dawnCount,
      'islands': g.islands.visited.length,
      'showcase': g.claimedAchievements.toList().reversed.take(3).toList(),
    });
    if (r is! Map) return;
    state = state.copyWith(
      me: PlayerCard.fromJson(r['me']),
      nameIsFree: r['nameIsFree'] == true,
    );
    final code = state.me?.code;
    if (code != null) _game.social((g) => SocialRules.myCode(g, code));
    await _handInInvite();
    await ping(always: true);
    await _sendTown();
    await refresh();
  }

  static String avatar(GameState g) =>
      Social.avatars.containsKey(g.social.avatar) ||
          Social.kindCaps.containsKey(g.social.avatar)
      ? g.social.avatar
      : Social.avatars.keys.first;

  static int townLevel(GameState g) =>
      g.looms.fold(0, (sum, l) => sum + l.level);

  Future<void> refresh() async {
    final r = await _ask('friends');
    if (r is! Map) return;
    state = state.copyWith(
      friends: PlayerCard.list(r['friends']),
      asking: PlayerCard.list(r['asking']),
      asked: PlayerCard.list(r['asked']),
      blocked: PlayerCard.list(r['blocked']),
      kindness: _int(r['kindness']),
      owned: _names(r['owned']),
    );
    if (state.friends.any((f) => Social.friendLevel(f.points) >= 5)) {
      await _game.social(SocialRules.bestFriend);
    }
    final invited = await _ask('invited');
    if (invited != null) {
      state = state.copyWith(invited: InvitedFriend.list(invited));
    }
    final came = await _ask('visitors');
    if (came is Map) {
      state = state.copyWith(
        visitors: Visitor.list(came['visitors']),
        sparkles: _int(came['sparkles']),
      );
    }
  }

  // ------------------------------------------------------------- invites

  /// The code from the link this player installed with, or one they typed
  /// in their first week. Asked again until the server answers.
  Future<void> _handInInvite() async {
    final g = _save!;
    if (g.social.linkSent) return;
    var code = g.invite.appliedCode;
    if (code == null && Engine.canEnterInviteCode(g, _game.now)) {
      final link = await _s.invites.installReferrerCode();
      if (_disposed) return;
      code = link == null ? null : normaliseInviteCode(link);
    }
    // A code the 1.6 server already took keeps its 1.6 reward.
    if (code == null || g.invite.codeConfirmed) return;
    await _applyInvite(code);
  }

  Future<String?> _applyInvite(String code) async {
    final r = await _ask('applyInvite', {'code': code});
    if (r is! Map) return 'offline';
    final ok = r['ok'] == true;
    final reason = ok ? null : '${r['reason']}';
    // A mistyped code may be typed again; everything else is final.
    if (ok || reason == 'already-applied' || reason == 'window-closed') {
      _game.social((g) => SocialRules.linked(g, ok ? code : null));
    }
    if (ok) {
      final who = PlayerCard.fromJson(r['inviter'])?.name ?? '';
      if (who.isNotEmpty) _game.say(tr('You and {0} are friends now!', [who]));
    }
    return reason;
  }

  // ------------------------------------------------------------- rewards

  /// "Still playing": only when the screen was touched since the last one.
  Future<void> ping({bool always = false}) async {
    if (!Social.on || _disposed || _save == null) return;
    if (!always && IdleWatch.touches == _touches) return;
    _touches = IdleWatch.touches;
    final g = _save!;
    final r = await _ask('ping', {
      'offset': _game.now.timeZoneOffset.inMinutes,
      'dawns': g.dawnCount,
      'islands': g.islands.visited.length,
    });
    if (r is! Map) return;
    final waiting = r['inbox'];
    if ((waiting is num && waiting > 0) || _save!.social.taken.isNotEmpty) {
      await collect();
    }
  }

  /// Pays what waits on the server: into the save first, struck off after,
  /// so a lost answer can't pay twice.
  Future<void> collect() async {
    final raw = await _ask('inbox');
    if (raw is! List) return;
    final items = [for (final v in raw) ?InboxItem.fromJson(v)];
    final taken = _save!.social.taken;
    final fresh = [
      for (final i in items)
        if (!taken.contains(i.id) && !i.isGift) i,
    ];
    state = state.copyWith(
      gifts: [
        for (final i in items)
          if (!taken.contains(i.id) && i.isGift) i,
      ],
    );
    if (fresh.isNotEmpty) {
      await _game.social(
        (g) => SocialRules.receive(g, fresh, _game.now),
        reward: true,
      );
      if (_disposed) return;
      _game.say(_thanks(fresh));
    }
    await _strikeOff();
  }

  Future<void> _strikeOff() async {
    final ids = _save!.social.taken;
    if (ids.isEmpty) return;
    if (await _ask('taken', {'ids': ids.toList()}) == null) return;
    await _game.social((g) => SocialRules.settled(g, ids));
  }

  static String _thanks(List<InboxItem> items) {
    final stars = items.fold(0, (sum, i) => sum + i.stars);
    final from = {
      for (final i in items)
        if (i.kind == 'invite' && i.from.isNotEmpty) i.from,
    };
    if (items.any((i) => i.lantern)) {
      return 'A Kindred Lantern now glows for you and your friend!';
    }
    if (from.length == 1 && stars > 0) {
      return tr('{0} keeps dreaming with you: +{1} stars', [from.first, stars]);
    }
    if (stars > 0) return tr('Your friends bring you {0} stars', [stars]);
    if (items.every((i) => i.kind == 'thanks')) {
      return 'Dream dust for your kindness!';
    }
    final watered = [
      for (final i in items)
        if (i.kind == 'water') i.from,
    ];
    if (watered.isNotEmpty) {
      return tr('{0} watered your Dream Tree!', [watered.first]);
    }
    return 'A gift from your friends!';
  }

  /// Opens every gift that waits; returns the dreamlight they held.
  Future<double> openGifts() async {
    final gifts = state.gifts;
    if (gifts.isEmpty) return 0;
    state = state.copyWith(gifts: const []);
    final before = _save!.dreamlight;
    await _game.social(
      (g) => SocialRules.receive(g, gifts, _game.now),
      reward: true,
    );
    if (_disposed) return 0;
    final got = _save!.dreamlight - before;
    unawaited(_strikeOff());
    return got;
  }

  // ------------------------------------------------------ gifts, visits

  static int _int(Object? v) => v is num && v.isFinite ? v.toInt() : 0;
  static Set<String> _names(Object? v) => {
    if (v is List)
      for (final x in v)
        if (x is String) x,
  };

  DateTime? _townSent;
  String _townText = '';

  /// A new picture of the town, when it changed and some time has passed.
  Future<void> _sendTown() async {
    final last = _townSent;
    final now = _game.now;
    if (last != null && now.difference(last).abs() < Social.townEvery) return;
    final text = SocialRules.townPicture(_save!);
    if (text == _townText) return;
    if (await _ask('putTown', {'town': text}) == null) return;
    _townSent = now;
    _townText = text;
  }

  Future<String?> sendGift(String uid, {String sticker = 'hug'}) =>
      _busy(uid, () async {
        final r = await _ask('sendGift', {'uid': uid, 'sticker': sticker});
        if (r is! Map) return noServer;
        if (r['ok'] == true) {
          _game.say('Gift sent! You earned a Kindness token.');
          await refresh();
          return null;
        }
        return switch (r['reason']) {
          'sent' => 'One gift a day: tomorrow again',
          'enough' => 'That’s all the gifts for today',
          'full' => 'Their gift box is full',
          _ => 'You are not friends any more',
        };
      });

  /// One tap for every friend who can get a gift today.
  Future<void> sendGifts() async {
    await _busy('gifts', () async {
      var n = 0;
      for (final f in state.friends) {
        if (!f.canGift) continue;
        final r = await _ask('sendGift', {'uid': f.uid, 'sticker': 'hug'});
        if (r == null || (r is Map && r['reason'] == 'enough')) break;
        if (r is Map && r['ok'] == true) n++;
      }
      if (_disposed) return null;
      _game.say(n == 0 ? noServer : tr('Gifts sent: {0}', [n]));
      await refresh();
      return null;
    });
  }

  Future<String?> buyCap(String id) => _busy('name', () async {
    final r = await _ask('buyKind', {'item': id});
    if (r is! Map) return noServer;
    if (r['ok'] != true) return 'Send gifts to earn more Kindness';
    state = state.copyWith(
      kindness: _int(r['kindness']),
      owned: _names(r['owned']),
    );
    return null;
  });

  Future<TownVisit?> visit(String uid) async =>
      TownVisit.fromJson(await _ask('visit', {'uid': uid}));

  Future<bool> sparkle(String uid) async {
    final r = await _ask('sparkle', {'uid': uid});
    return r is Map && r['ok'] == true;
  }

  Future<bool> water(String uid) async {
    final r = await _ask('water', {'uid': uid});
    if (r is! Map || r['ok'] != true) return false;
    await collect();
    await refresh();
    return true;
  }

  // ------------------------------------------------------------- actions

  /// One call at a time for each [what]; a second tap gets a "wait".
  Future<String?> _busy(String what, Future<String?> Function() f) async {
    if (state.busy.contains(what)) return 'One moment…';
    state = state.copyWith(busy: {...state.busy, what});
    try {
      return await f();
    } finally {
      if (!_disposed) {
        state = state.copyWith(busy: {...state.busy}..remove(what));
      }
    }
  }

  static const String noServer = 'No connection. Try again in a moment.';

  /// Changes the name; null when it worked, else what to tell the player.
  Future<String?> rename(String wanted) async {
    final free = state.nameIsFree;
    if (!free && _save!.stars < Social.nameStars) return 'Not enough stars';
    return await _busy('name', () async {
      final r = await _ask('setName', {'name': wanted});
      if (r is! Map) return noServer;
      if (r['ok'] != true) {
        return switch (r['reason']) {
          'too-short' => tr('At least {0} letters', [Social.nameMin]),
          'too-long' => tr('At most {0} letters', [Social.nameMax]),
          'too-soon' => 'You can change it again tomorrow',
          'letters' => 'Letters and numbers only',
          _ => 'Please pick another name',
        };
      }
      if (r['wasFree'] != true) {
        await _game.social((g) => SocialRules.payName(g, Social.nameStars));
      }
      await sync();
      return null;
    });
  }

  Future<void> pickAvatar(String id) async {
    await _game.social((g) => SocialRules.pickAvatar(g, id));
    await sync();
  }

  /// Adds by a code; null when it worked, else what to tell the player.
  Future<String?> addByCode(String text) async {
    final code = normaliseInviteCode(text);
    if (code == null) return Messages.codeInvalid;
    return await _busy('code', () async {
      // In the first week a code is an invite: friends at once, and
      // rewards for both.
      final g = _save!;
      if (!g.social.linkSent && Engine.canEnterInviteCode(g, _game.now)) {
        final why = await _applyInvite(code);
        if (why == null) {
          await refresh();
          return null;
        }
        if (why == 'offline') return noServer;
        if (why == 'own-code') return Messages.codeOwn;
        if (why == 'invalid') return Messages.codeInvalid;
      }
      return _asked(await _ask('addByCode', {'code': code}));
    });
  }

  Future<String?> addPlayer(String uid) async => await _busy(
    uid,
    () async => _asked(await _ask('addPlayer', {'uid': uid})),
  );

  Future<String?> _asked(Object? r) async {
    if (r is! Map) return noServer;
    if (r['ok'] == true) {
      _game.say(
        r['friends'] == true ? 'You are friends now!' : 'Friend request sent',
      );
      await refresh();
      return null;
    }
    return switch (r['reason']) {
      'own-code' => Messages.codeOwn,
      'already-friends' => 'You are friends already',
      'already-sent' => 'You asked them already',
      'blocked' => 'You blocked this player',
      'full' => tr('{0} friends is the most', [Social.maxFriends]),
      'too-many' => 'Wait for a few answers first',
      _ => Messages.codeInvalid,
    };
  }

  Future<void> answer(String uid, {required bool yes}) =>
      _change(uid, 'answer', {'yes': yes});
  Future<void> removeFriend(String uid) => _change(uid, 'removeFriend');
  Future<void> block(String uid) => _change(uid, 'block');
  Future<void> unblock(String uid) => _change(uid, 'unblock');

  Future<void> _change(
    String uid,
    String action, [
    Map<String, Object?> data = const {},
  ]) => _busy(uid, () async {
    final r = await _ask(action, {...data, 'uid': uid});
    if (r == null) {
      _game.say(noServer);
      return null;
    }
    if (r is Map && r['reason'] == 'full') {
      _game.say(tr('{0} friends is the most', [Social.maxFriends]));
    }
    await refresh();
    return null;
  });
}
